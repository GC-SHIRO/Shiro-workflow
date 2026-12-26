# Copies the workflow into ~/.claude. Existing files are backed up first.
param([string]$Target = (Join-Path $env:USERPROFILE '.claude'))
$ErrorActionPreference = 'Stop'
$backup = Join-Path $Target ('workflow-backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))

$files = @('CLAUDE.md', 'workflow-changelog.md')
$files += Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'skills') -Directory |
    ForEach-Object { 'skills\' + $_.Name + '\SKILL.md' }

foreach ($f in $files) {
    $src = Join-Path $PSScriptRoot $f
    $dst = Join-Path $Target $f
    if (Test-Path -LiteralPath $dst) {
        $bak = Join-Path $backup $f
        New-Item -ItemType Directory -Force -Path (Split-Path $bak) | Out-Null
        Copy-Item -LiteralPath $dst -Destination $bak
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Force
    Write-Host "installed $f"
}
if (Test-Path -LiteralPath $backup) { Write-Host "previous files saved in $backup" }
