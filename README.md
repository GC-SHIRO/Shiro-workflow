# Shiro Workflow

一套个人使用的 Claude Code 工作流：两条工作原则、固定的解释方式、文件放置规则和七个命令。

## 命令

| 命令 | 什么时候用 | 你会得到 |
|---|---|---|
| `/optim-task <任务>` | 任务想法还比较粗 | 可复制的专业提示词，不执行 |
| `/swarm-it <任务>` | 任务能拆成独立的几块 | 先确认切分表，再得到一份报告 |
| `/night-check <任务>` | 夜间循环开跑前 | 能不能跑、还缺什么，不启动 |
| `/where-we-are` | 不清楚现状或概念 | 由浅入深的现状解释，不改文件 |
| `/pardon <没听懂的部分>` | 没听懂刚才的回复 | 换个讲法重讲，按需配公式、代码、图或 HTML |
| `/workflow-update <原则>` | 想增改规则或命令 | 改动对比，同意后写入 |
| `/shiro-help` | 忘了怎么用 | 使用说明 |

## 默认规则

- 先解释，用户明确说执行才动手。
- 发现做法或理解可能有偏差时，先指出并停下。
- 解释顺序：结论 → 为什么 → 要做什么 → 需要用户决定什么。
- 任务完成后的报告不超过一千字；用户问具体细节时才展开。
- 实验图放 `figure/`，计划和成果放 `doc/`，归档到 `doc/archive/`。

完整内容见 [CLAUDE.md](CLAUDE.md)，修改原因见 [workflow-changelog.md](workflow-changelog.md)。

## 安装（Windows）

```powershell
git clone https://github.com/GC-SHIRO/Shrio-workflow.git
cd Shrio-workflow
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

脚本会把文件复制到 `~/.claude`。**已有的 `CLAUDE.md` 和同名命令会被替换**，原文件先备份到 `~/.claude/workflow-backup/`。安装后新开一个会话。

其他系统：把 `CLAUDE.md`、`workflow-changelog.md` 和 `skills/` 下的文件夹复制到 `~/.claude/`，注意先备份自己的 `CLAUDE.md`。

## 更新

`/workflow-update` 修改的是 `~/.claude` 里的文件，不会自动同步到本仓库，需要手动复制后提交。
