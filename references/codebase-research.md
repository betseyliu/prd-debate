# Codebase Research

Host 在 debate 开始前对项目代码库进行研究，产出 grounding context 注入到后续讨论中。

## 触发规则

Host 在 Stage 1（Framework Design）完成后判断是否需要 Codebase Research。

### 触发条件（满足任一）

1. **功能演进**：讨论主题涉及对现有项目的功能演进、新增功能、架构调整
2. **技术依赖**：框架中有阶段的 key questions 涉及"现有实现"、"技术约束"、"兼容性"、"现有架构"
3. **具体指向**：用户的原始主题描述中提到了具体模块名、功能名或技术组件

### 跳过条件（满足任一）

1. **纯概念讨论**：讨论主题是纯策略/商业/流程类，与代码无关（如"公司应该优先扩展哪个市场"）
2. **全新项目**：主题是全新产品从零开始，没有现有代码可参考
3. **非代码仓库**：当前工作目录不是一个有意义的产品代码仓库

### 判断示例

| 主题 | 判断 | 理由 |
|------|------|------|
| "给项目增加评论功能" | 触发 | 功能演进，需了解现有用户体系、数据模型 |
| "重构认证模块" | 触发 | 直接指向代码模块 |
| "设计一个新的 AI 产品" | 跳过 | 全新产品，无现有代码 |
| "公司技术栈迁移策略" | 触发 | 需了解现有技术栈 |
| "团队协作流程优化" | 跳过 | 纯流程类 |

---

## 研究维度

中度深度研究，覆盖 5 个维度：

### 1. 技术栈识别

- 编程语言和版本
- 框架及其版本（如 Next.js 14, Django 4.2）
- 核心依赖（从 package.json / requirements.txt / go.mod 等）
- 数据库和存储（从配置文件或 schema）
- 部署方式（从 Dockerfile / CI 配置）

### 2. 目录结构

- 2-3 层深度的目录树
- 每个主要目录的用途标注
- 模块划分方式（按功能 / 按层 / 按领域）

### 3. 相关模块实现

- 与讨论主题直接相关的模块源码
- 模块的入口文件、核心逻辑、对外接口
- 模块间的依赖关系

### 4. 数据模型

- 与主题相关的数据结构定义（types, interfaces, schemas）
- 数据库 model / migration（如果有）
- API 接口定义（request/response 结构）

### 5. 可复用组件

- 已有的 UI 组件库（如果是前端项目）
- 通用工具函数和服务层模式
- 已有的设计模式和约定

### 不做

- 不读全部源码（只读相关模块）
- 不做 POC 验证或可行性测试
- 不分析性能指标、测试覆盖率
- 不分析 git 历史或 blame

---

## 执行流程

### Step 1: 判断是否需要

Host 读取 `debate-framework.md` 和用户原始主题，按触发规则判断。

如果跳过，直接进入 Stage 2，`.debate-state` 中设置 `research_done: false`。

### Step 2: 使用 Explore Agent 扫描

Host 使用 1-2 个 Explore agent 并行扫描代码库。

**Agent 1 — 项目概览**：

```
Agent({
  description: "Codebase scan — project overview",
  subagent_type: "Explore",
  prompt: "Scan this project to understand its architecture. Report:
    1. Tech stack: language, framework, key dependencies (read package.json/requirements.txt/go.mod etc.)
    2. Directory structure: 2-3 levels deep with purpose annotations
    3. Architecture pattern: monolith/microservice, frontend/backend split, etc.
    4. Key configuration: database, auth, deployment

    Be concise. Output a structured summary, not raw file contents.
    Focus on facts, not opinions. Max 800 words."
})
```

**Agent 2 — 相关模块深入**（仅当能从主题确定具体模块时）：

```
Agent({
  description: "Codebase scan — topic-related modules",
  subagent_type: "Explore",
  prompt: "The debate topic is: \"{debate_topic}\"

    Find and analyze the modules/code most relevant to this topic. Report:
    1. Related modules: location, purpose, key files
    2. Key interfaces: exported types, API endpoints, function signatures
    3. Data models: schemas, types, database models related to the topic
    4. Reusable components: existing patterns the debate should reference
    5. Constraints: known limitations, tech debt, coupling issues

    Read actual source code, not just file names. Be specific about
    what exists and how it works. Max 1000 words."
})
```

### Step 3: 合成 codebase-context.md

Host 综合 agent 的研究结果，按下面的格式规范写入 `debates/<slug>/codebase-context.md`。

关键原则：
- **1000-2000 字**：这个文件会被注入到 prompt 中，不能太长
- **事实导向**：只记录代码中实际存在的内容，不做推测
- **主题聚焦**：优先描述与讨论主题直接相关的内容
- **接口优先**：强调模块边界和接口，而非内部实现细节

### Step 4: 更新状态

```yaml
# .debate-state 新增字段
research_done: true
research_at: "<ISO timestamp>"
```

---

## codebase-context.md 格式规范

```markdown
# Codebase Context

> Generated for debate: "{debate_name}"
> Research date: {date}

## Tech Stack
- Language: {e.g., TypeScript 5.x}
- Framework: {e.g., Next.js 14, App Router}
- Key dependencies: {top 5-8 relevant ones with versions}
- Database: {e.g., PostgreSQL via Prisma ORM}
- Deployment: {e.g., Vercel, Docker + K8s}

## Project Structure
```
{directory tree, 2-3 levels, annotated}
```

## Relevant Modules

### {Module 1 name}
- **Location**: `{path}`
- **Purpose**: {1-2 sentences}
- **Key interfaces**: {exported types, API endpoints}
- **Current state**: {working / has known issues / under refactor}

### {Module 2 name}
...

## Data Models
{Key data structures/schemas/types relevant to the debate topic.
Include actual type definitions or schema excerpts where helpful.}

## Reusable Components
{Existing UI components, utility functions, service patterns that
the debate should consider when proposing solutions.}

## Architectural Constraints
{Non-negotiable constraints derived from the codebase:
- Auth/authorization patterns
- State management approach
- API design conventions
- Database access patterns
- Deployment constraints}
```

---

## 上下文注入策略

### 注入时机

| 轮次类型 | Proposer 注入 | Reviewer 注入 |
|---------|--------------|--------------|
| 每阶段 Round 1 | 完整版（≤1000 字） | 精简版（≤500 字） |
| Round 2+ | 不注入 | 不注入 |
| Probe Round (Round 0) | 完整版 | 精简版 |
| Decomposition Round | 完整版 | 精简版 |
| Per-Module Round | 该模块相关片段（≤300 字） | 不注入 |
| Integration Round | 完整版 | 精简版 |

### Proposer 注入格式

在 prompt 的 `<task>` 段之后、`<structured_output_contract>` 段之前插入：

```xml
<codebase_context>
The following is a summary of the current project's codebase, relevant to this debate topic.
Your proposals MUST be compatible with this existing architecture. If you propose something
that conflicts with the current implementation, explicitly acknowledge the conflict and
justify the change.

{codebase-context.md 内容}
</codebase_context>
```

### Reviewer 注入格式

在 Reviewer prompt 的角色定义之后、审查指令之前插入：

```
CODEBASE CONTEXT: The debate topic relates to an existing codebase. Key technical 
facts are provided below. Use this to:
- Verify the Proposer's claims about technical feasibility
- Flag proposals that ignore existing constraints
- Flag proposals that duplicate existing functionality
- Check whether proposed data models conflict with existing schemas

{codebase-context.md 精简版: 只包含 Tech Stack + Relevant Modules + Architectural Constraints}
```

### Per-Module 片段提取

当 Module Decomposition 进入 Per-Module Round 时，Host 从 `codebase-context.md` 中提取与当前模块相关的片段：

1. 查找 "Relevant Modules" 段中与当前讨论模块名称匹配的条目
2. 加上 "Tech Stack" 段（始终包含）
3. 加上 "Data Models" 段中相关的部分
4. 总长度 ≤ 300 字

如果找不到匹配的模块信息，不注入。

### 不注入的情况

- `codebase-context.md` 不存在（research_done: false）→ 所有 prompt 均不注入
- Round 2+ 的标准轮次 → 不重复注入（Proposer 已在 Round 1 获得上下文）
- Per-Module Round 无匹配模块信息 → 不注入

---

## 与其他机制的交互

### 与 Probe Round 的交互

如果一个阶段同时触发了 Codebase Research 和 Probe Round：
- Probe Round 的 Proposer 也能看到 codebase context
- 这使得 Proposer 构建的问题框架能考虑到现有代码的约束和能力
- 效果：问题框架更具体，如 "现有的认证模块使用 JWT，新方案是扩展现有模块还是替换？"

### 与 Module Decomposition 的交互

- Decomposition Round：Proposer 看到完整 codebase context，有助于基于实际代码结构做模块拆分
- Per-Module Round：只看该模块相关的代码片段
- Integration Round：看到完整 codebase context，有助于检查整合方案与现有架构的兼容性

### 与 Backtracking 的交互

代码库上下文本身不是 commitment，不参与 backtracking 检查。但如果某个 commitment 基于代码库的特定技术约束（如 "使用现有的 Prisma schema"），该约束在后续阶段仍通过 core-commitments.md 保护。
