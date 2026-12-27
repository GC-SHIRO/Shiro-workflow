# Shiro Workflow

一套个人使用的工作流，支持 Claude Code、Codex、agy 和 Grok Build：两条工作原则、固定的解释方式、文件放置规则和八个命令。

## 命令

Codex 里把 `/` 换成 `$`，例如 `$pardon`。

| 命令 | 什么时候用 | 你会得到 |
|---|---|---|
| `/optim-task <任务>` | 任务想法还比较粗 | 可复制的专业提示词，不执行 |
| `/swarm-it <任务>` | 任务能拆成独立的几块 | 先确认切分表，再得到一份报告 |
| `/night-check <任务>` | 夜间循环开跑前 | 能不能跑、还缺什么，不启动 |
| `/where-we-are` | 不清楚现状或概念 | 由浅入深的现状解释，不改文件 |
| `/pardon <没听懂的部分>` | 没听懂刚才的回复 | 换个讲法重讲，按需配公式、代码、图或 HTML |
| `/cleanup` | 你输入 `/cleanup` 时 | 先说明要改的文档、外部耦合和提交推送计划；你确认后才执行 |
| `/workflow-update <原则>` | 想增改规则或命令 | 改动对比，同意后写入 |
| `/shiro-help` | 忘了怎么用 | 使用说明 |

## 默认规则

- 先解释，用户明确说执行才动手。
- `/cleanup` 只在用户输入时运行，第一轮只说明，用户确认后才执行。
- 发现做法或理解可能有偏差时，先指出并停下。
- 解释顺序：结论 → 为什么 → 要做什么 → 需要用户决定什么。
- 任务完成后的报告不超过一千字；用户问具体细节时才展开。
- 实验图放 `figure/`，计划和成果放 `doc/`，归档到 `doc/archive/`。

完整内容见 [AGENTS.md](AGENTS.md)，修改原因见 [workflow-changelog.md](workflow-changelog.md)。

## 支持的工具

| 工具 | 命令写法 | 规则装到哪里 | 命令装到哪里 |
|---|---|---|---|
| Claude Code | `/pardon` | `~/.claude/CLAUDE.md` | `~/.claude/skills/` |
| Codex | `$pardon` | `~/.codex/AGENTS.md` 中的一段 | `~/.codex/skills/` |
| agy（Antigravity CLI） | `/pardon` | `~/.gemini/config/plugins/shrio-workflow/rules/` | 同一插件的 `skills/` |
| Grok Build | `/pardon` | 默认直接读取 `~/.claude` | 默认直接读取 `~/.claude` |

- **Codex**：只替换 `AGENTS.md` 里 `shiro-workflow` 标记之间的内容，你自己写的规则会保留。
- **agy**：装成一个插件，可以用 `agy plugin disable shrio-workflow` 整体关闭。
- **Grok Build**：默认兼容 Claude Code 的文件，装好 Claude Code 版就能用。没有 Claude Code 版时，脚本会单独装到 `~/.grok/`。

## 安装（Windows）

### 方式一：让 AI 安装

在 Claude Code、Codex、agy 或 Grok Build 里新开一个会话，把下面这段发给它：

```text
请帮我安装这套工作流：https://github.com/GC-SHIRO/Shrio-workflow

1. 把仓库克隆到一个临时目录，先读 README.md 和 install.ps1。
2. 判断你自己是哪个工具，对应的参数是：Claude Code 用 claude，Codex 用 codex，agy 用 agy，Grok Build 用 grok。只安装到你自己这个工具。
3. 先告诉我会新增或替换哪些文件、备份放在哪里，等我同意后再执行。
4. 我同意后，在仓库目录运行：powershell -ExecutionPolicy Bypass -File .\install.ps1 -Tool <参数>
5. 核对文件是否写入，告诉我结果和备份位置。出错时把原始报错给我，不要自己改写安装脚本，也不要手动拼凑文件。
```

想一次装到所有工具，把第 2 步的最后一句改成"安装到所有工具，参数用 all"。

安装需要联网，还要写入用户目录下的配置文件夹。如果工具开了沙盒（限制 AI 能访问的范围），它会请求授权；无法授权时改用方式二。

### 方式二：手动安装

```powershell
git clone https://github.com/GC-SHIRO/Shrio-workflow.git
cd Shrio-workflow
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Tool all
```

`-Tool` 可以写 `claude`、`codex`、`agy`、`grok`，用逗号分隔。`all` 会跳过没有配置目录的工具。不写 `-Tool` 时只装 Claude Code。

**已有的 `~/.claude/CLAUDE.md`、修改记录和同名命令会被替换**，原文件先备份到各工具目录下的 `workflow-backup/`。安装后新开一个会话。

如果在 Grok 里关闭了 Claude 兼容（`[compat.claude]`），加上 `-GrokCopy` 单独安装一份。

其他系统：Claude Code 用户可以把 `AGENTS.md` 复制为 `~/.claude/CLAUDE.md`，再把 `workflow-changelog.md` 和 `skills/` 下的文件夹复制到 `~/.claude/`，注意先备份自己的 `CLAUDE.md`。脚本没有在 macOS 和 Linux 上测试过。

## 更新

`AGENTS.md` 和 `skills/` 是唯一的来源，各工具的版本由 `install.ps1` 按 `adapters.json` 生成。仓库里的 `CLAUDE.md` 只有一行 `@AGENTS.md`，让 Claude Code 打开本仓库时读到同一份规则，不要在里面写规则。

`/workflow-update` 只修改当前工具里的文件，不会自动同步到本仓库或其他工具。要让所有工具一致：

1. 在 Claude Code 里用 `/workflow-update` 修改。
2. 把 `~/.claude` 里改过的文件复制到本仓库并提交，其中 `~/.claude/CLAUDE.md` 对应仓库的 `AGENTS.md`。
3. 运行 `install.ps1 -Tool all`。

只在其他工具里做的修改，下次安装时会被替换（有备份）。
