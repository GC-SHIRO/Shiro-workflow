# Installs the workflow for Claude Code, Codex, Antigravity CLI (agy) and Grok Build.
# AGENTS.md and skills/ are the only source; each tool gets versions generated from them.
# CLAUDE.md in this repo only imports AGENTS.md, so it is never installed.
# Existing files are backed up first. Keep this script ASCII-only: Windows PowerShell 5.1
# misreads UTF-8 scripts without a BOM. Chinese text lives in adapters.json.
#
#   -Tool      claude (default), codex, agy, grok, all; separate several with commas
#   -HomeRoot  home folder to install into (for testing)
#   -GrokCopy  give Grok its own copy even if it can already read ~/.claude
param(
    [string[]]$Tool = @('claude'),
    [string]$HomeRoot = $HOME,
    [switch]$GrokCopy
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$customHome = $PSBoundParameters.ContainsKey('HomeRoot')

$known = 'claude', 'codex', 'agy', 'grok'
$tools = @($Tool | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$all = $tools -contains 'all'
if ($all) { $tools = $known }
foreach ($t in $tools) {
    if ($known -notcontains $t) { throw "Unknown tool '$t'. Use: $($known -join ', '), all" }
}

function Read-Text([string]$Path) { [IO.File]::ReadAllText($Path, $utf8).Replace("`r`n", "`n") }

# Writes one file, saving the previous version under <backup root>/workflow-backup/<time>/.
function Install-Text([string]$Root, [string]$Relative, [string]$Text) {
    $dst = Join-Path $Root $Relative
    if (Test-Path -LiteralPath $dst) {
        if ((Read-Text $dst) -ceq $Text) { Write-Host "  unchanged $Relative"; return }
        $bak = Join-Path $script:backup $Relative
        New-Item -ItemType Directory -Force -Path (Split-Path $bak) | Out-Null
        Copy-Item -LiteralPath $dst -Destination $bak
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    [IO.File]::WriteAllText($dst, $Text, $utf8)
    Write-Host "  installed $Relative"
}

function Get-ToolDir([string]$EnvName, [string]$Default) {
    $value = [Environment]::GetEnvironmentVariable($EnvName)
    if ($value -and -not $customHome) { return $value }
    Join-Path $HomeRoot $Default
}

$adapt = Read-Text (Join-Path $PSScriptRoot 'adapters.json') | ConvertFrom-Json
$rules = Read-Text (Join-Path $PSScriptRoot 'AGENTS.md')
$log = Read-Text (Join-Path $PSScriptRoot 'workflow-changelog.md')
$skills = [ordered]@{}
foreach ($d in Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'skills') -Directory | Sort-Object Name) {
    $skills[$d.Name] = Read-Text (Join-Path $d.FullName 'SKILL.md')
}
# A command such as /pardon, but not the same name inside a path such as skills/pardon.
$commandPattern = '(?<![A-Za-z0-9_/\\.~-])/(?=(?:' + (($skills.Keys | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')(?![A-Za-z0-9_/-]))'

# Points the rules and skills at the tool's own files.
function Convert-Text([string]$Text, [string]$RulesPath, [string]$RulesName, [string]$LogPath, [string]$SkillsPath) {
    $Text = $Text.Replace('~/.claude/CLAUDE.md', $RulesPath)
    $Text = $Text.Replace('~/.claude/workflow-changelog.md', $LogPath)
    $Text = $Text.Replace('~/.claude/skills', $SkillsPath)
    $Text = $Text.Replace($adapt.projectRulesFrom, $adapt.projectRulesTo)
    $Text.Replace('CLAUDE.md', $RulesName)
}

$claudeDir = Join-Path $HomeRoot '.claude'
$codexDir = Get-ToolDir 'CODEX_HOME' '.codex'
$grokDir = Get-ToolDir 'GROK_HOME' '.grok'
$geminiDir = Join-Path $HomeRoot '.gemini'
$dirs = @{ claude = $claudeDir; codex = $codexDir; agy = $geminiDir; grok = $grokDir }

foreach ($t in $tools) {
    Write-Host "[$t]"
    if ($all -and -not (Test-Path -LiteralPath $dirs[$t])) {
        Write-Host "  skipped: $($dirs[$t]) not found"
        continue
    }
    $script:backup = Join-Path $dirs[$t] "workflow-backup/$stamp"

    switch ($t) {
        'claude' {
            Install-Text $claudeDir 'CLAUDE.md' $rules
            Install-Text $claudeDir 'workflow-changelog.md' $log
            foreach ($n in $skills.Keys) { Install-Text $claudeDir "skills/$n/SKILL.md" $skills[$n] }
        }

        'codex' {
            # Codex calls skills with $name and does not fill in $ARGUMENTS.
            $convert = {
                param($text)
                $text = Convert-Text $text '~/.codex/AGENTS.md' 'AGENTS.md' '~/.codex/workflow-changelog.md' '~/.codex/skills'
                [regex]::Replace($text, $commandPattern, '$$').Replace('$ARGUMENTS', $adapt.argumentText)
            }
            # AGENTS.md may hold the user's own rules, so only the marked block is replaced.
            $start = '<!-- shiro-workflow:start -->'
            $end = '<!-- shiro-workflow:end -->'
            $body = [regex]::Replace((& $convert $rules).Trim(), '(?m)^#', '###')
            $block = "$start`n$($adapt.legacyHeading)`n`n$body`n$end"
            $path = Join-Path $codexDir 'AGENTS.md'
            $old = ''
            if (Test-Path -LiteralPath $path) { $old = Read-Text $path }
            $marked = [regex]('(?s)' + [regex]::Escape($start) + '.*?' + [regex]::Escape($end))
            $legacy = [regex]('(?ms)^' + [regex]::Escape($adapt.legacyHeading) + '[ \t]*$.*?(?=^#{1,2} |\z)')
            $literal = $block.Replace('$', '$$')
            if ($marked.IsMatch($old)) { $new = $marked.Replace($old, $literal, 1) }
            elseif ($legacy.IsMatch($old)) { $new = $legacy.Replace($old, "$literal`n`n", 1) }
            elseif ($old.Trim()) { $new = $old.TrimEnd() + "`n`n$block" }
            else { $new = $block }
            Install-Text $codexDir 'AGENTS.md' ($new.TrimEnd() + "`n")
            if (Test-Path -LiteralPath (Join-Path $codexDir 'AGENTS.override.md')) {
                Write-Warning 'AGENTS.override.md exists; Codex reads it instead of AGENTS.md.'
            }
            Install-Text $codexDir 'workflow-changelog.md' (& $convert $log)
            foreach ($n in $skills.Keys) {
                $text = & $convert $skills[$n]
                Install-Text $codexDir "skills/$n/SKILL.md" $text
                if ($text -match '(?m)^disable-model-invocation: true$') {
                    $yaml = "skills/$n/agents/openai.yaml"
                    if (-not (Test-Path -LiteralPath (Join-Path $codexDir $yaml))) {
                        Install-Text $codexDir $yaml "policy:`n  allow_implicit_invocation: false`n"
                    }
                }
            }
        }

        'agy' {
            # One plugin folder, so it can be switched off or deleted as a whole.
            $root = Join-Path $geminiDir 'config/plugins/shrio-workflow'
            $short = '~/.gemini/config/plugins/shrio-workflow'
            $convert = {
                param($text)
                $text = Convert-Text $text "$short/rules/shrio-workflow.md" 'shrio-workflow.md' "$short/workflow-changelog.md" "$short/skills"
                $text.Replace('$ARGUMENTS', $adapt.argumentText)
            }
            $manifest = @(
                '{'
                '  "name": "shrio-workflow",'
                '  "displayName": "Shiro Workflow",'
                '  "version": "1.1.0",'
                '  "description": "Workflow rules and commands from GC-SHIRO/Shrio-workflow."'
                '}'
                ''
            ) -join "`n"
            Install-Text $root 'plugin.json' $manifest
            Install-Text $root 'rules/shrio-workflow.md' ("---`ntrigger: always_on`n---`n`n" + (& $convert $rules))
            Install-Text $root 'workflow-changelog.md' (& $convert $log)
            foreach ($n in $skills.Keys) {
                $text = & $convert $skills[$n]
                # agy has no switch for "only when the user asks", so the description
                # must say it. Only shiro-help gets a replacement description.
                # Other commands keep their own wording.
                if ($text -match '(?m)^disable-model-invocation: true$') {
                    if ($n -eq 'shiro-help') {
                        $text = [regex]::Replace($text, '(?m)^description: .*$', "description: $($adapt.agyHelpDescription)")
                    }
                    $text = [regex]::Replace($text, '(?m)^disable-model-invocation: true\n', '')
                }
                Install-Text $root "skills/$n/SKILL.md" $text
            }
        }

        'grok' {
            # Grok reads ~/.claude by default; a second copy would load the rules twice.
            if ((Test-Path -LiteralPath (Join-Path $claudeDir 'skills/shiro-help/SKILL.md')) -and -not $GrokCopy) {
                Write-Host '  nothing to do: Grok reads the workflow from ~/.claude (use -GrokCopy if [compat.claude] is off)'
                break
            }
            $convert = {
                param($text)
                Convert-Text $text '~/.grok/rules/shiro-workflow.md' 'shiro-workflow.md' '~/.grok/workflow-changelog.md' '~/.grok/skills'
            }
            Install-Text $grokDir 'rules/shiro-workflow.md' (& $convert $rules)
            Install-Text $grokDir 'workflow-changelog.md' (& $convert $log)
            foreach ($n in $skills.Keys) { Install-Text $grokDir "skills/$n/SKILL.md" (& $convert $skills[$n]) }
        }
    }
    if (Test-Path -LiteralPath $script:backup) { Write-Host "  previous files saved in $script:backup" }
}
Write-Host 'Done. Start a new session in each tool.'
