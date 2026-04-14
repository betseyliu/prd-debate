# PRD Debate

Cross-model adversarial debate skill for Claude Code — produces high-quality PRDs through structured GPT-5.4 vs Claude argumentation.

跨模型对抗式辩论 skill，通过 GPT-5.4 提案 + Claude 审查的结构化辩论，产出高质量产品需求文档（PRD）。

---

## How It Works / 工作原理

Three AI roles collaborate through structured adversarial debate:

| Role | Model | Responsibility |
|------|-------|----------------|
| **Host** | Claude (main session) | Orchestrates debate, designs framework, judges progression, runs backtracking validation |
| **Proposer** | GPT-5.4 (via Codex CLI) | Generates analysis and proposals |
| **Reviewer** | Claude (sub-agent) | Adversarial review — finds weaknesses, gaps, and contradictions |

三个 AI 角色通过结构化对抗辩论协作：

| 角色 | 模型 | 职责 |
|------|------|------|
| **主持人 (Host)** | Claude（主会话） | 编排辩论、设计框架、判断推进、执行回溯校验 |
| **提案者 (Proposer)** | GPT-5.4（通过 Codex） | 产出分析和方案 |
| **审查者 (Reviewer)** | Claude（子代理） | 对抗式审查，发现弱点和盲区 |

## Process / 流程

```
Phase 1: Init           → Create workspace & state
Phase 2: Intent         → Clarify product intent with user (mandatory)
Phase 3: Framework      → Design 4-7 custom discussion phases
     Codebase Research  → (conditional) Scan existing code for grounding
Phase 4: Debate         → 2-5 rounds of Proposer ↔ Reviewer per phase
                           with backtracking validation at each advance
Phase 5: Synthesis      → Compile consensus into PRD + decision log
Phase 6: Deliver        → Present results, support revision
```

## Key Features / 核心特性

- **Intent-first**: Deep intent clarification before any framework design
- **Product perspective only**: Focuses on *what* and *why*, never technical implementation
- **Cross-model adversarial tension**: Different models catch different blind spots
- **Backtracking validation**: Automatic check that new conclusions don't undermine earlier commitments
- **Codebase grounding**: Optionally analyzes project code to ground product design in reality
- **File-based state**: All debate state persisted to disk — supports session recovery
- **User intervention**: Runs automatically, but the user can step in at any time

## Prerequisites / 前置条件

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- [Codex CLI](https://github.com/openai/codex) installed and configured

## Installation / 安装

### Option A: Install Script / 脚本安装

```bash
# Clone the repository / 克隆仓库
git clone git@github.com:betseyliu/prd-debate.git ~/prd-debate

# Project-level install (run inside your project) / 项目级安装
cd your-project
~/prd-debate/install.sh

# Or global install / 或全局安装
~/prd-debate/install.sh --global

# Uninstall / 卸载
~/prd-debate/install.sh --uninstall
~/prd-debate/install.sh --uninstall --global
```

### Option B: Manual Symlink / 手动符号链接

```bash
# Clone / 克隆
git clone git@github.com:betseyliu/prd-debate.git ~/prd-debate

# Global install / 全局安装
mkdir -p ~/.claude/skills
ln -s ~/prd-debate ~/.claude/skills/debate

# Or project-level install / 或项目级安装
cd your-project
mkdir -p .claude/skills
ln -s ~/prd-debate .claude/skills/debate
```

### Update / 更新

Skills are installed via symlink, so updating is just:

```bash
cd ~/prd-debate
git pull
```

## Usage / 使用

In Claude Code, trigger the skill by:

```
/debate "Design an AI-powered customer support system"
/debate "How should we systematically solve these 6 UX issues"
```

Or simply describe your PRD needs — the skill auto-triggers when it detects relevant intent.

在 Claude Code 中触发：

```
/debate "设计一个 AI 驱动的客户支持系统"
/debate "这6个体验问题应该怎么系统性解决"
```

或直接描述你的产品需求，skill 会在检测到相关意图时自动触发。

## Best For / 适用场景

- Product PRD creation / 产品 PRD 制定
- Strategy decisions requiring multi-perspective analysis / 需要多视角分析的策略决策
- Problem diagnosis / 问题诊断
- Process design / 流程设计

## Not For / 不适用

- Simple questions / 简单问题
- Code review / 代码审查
- Single-pass document generation / 单次文档生成
- Technical architecture design / 技术架构设计

## Project Structure / 项目结构

```
prd-debate/
├── SKILL.md                          # Main skill definition / 主 skill 定义
├── references/                       # Supporting protocols / 支撑协议
│   ├── backtracking-algorithm.md     # Backtracking validation / 回溯校验算法
│   ├── codebase-research.md          # Codebase analysis protocol / 代码库调研协议
│   ├── context-management.md         # Agent context strategy / 代理上下文策略
│   ├── framework-design.md           # Discussion framework design / 讨论框架设计
│   ├── intent-clarification.md       # Intent clarification protocol / 意图澄清协议
│   ├── phase-progression.md          # Phase advancement rules / 阶段推进规则
│   ├── prd-template.md               # PRD output template / PRD 输出模板
│   ├── proposer-decomposition.md     # Proposer decomposition prompts / 提案者拆分提示
│   ├── proposer-protocol.md          # Proposer invocation protocol / 提案者调用协议
│   ├── reviewer-decomposition.md     # Reviewer decomposition prompts / 审查者拆分提示
│   ├── reviewer-protocol.md          # Reviewer invocation protocol / 审查者调用协议
│   └── session-recovery.md           # Session recovery protocol / 会话恢复协议
├── install.sh                        # Installation script / 安装脚本
├── LICENSE
└── README.md
```

## License

MIT
