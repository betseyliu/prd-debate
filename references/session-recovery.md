# Session Recovery

断点恢复：debate 因 session 中断后如何恢复。

## 恢复检测

当 `/debate` 被调用时，Host 首先检查是否有进行中的 debate：

```
1. 检查 debates/ 目录是否存在
2. 如果存在，扫描子目录中的 .debate-state 文件
3. 读取每个 .debate-state，筛选 status != "completed" 的
4. 如果有多个进行中的 debate，列出供用户选择
5. 如果有一个进行中的 debate，直接提示恢复
```

## 状态文件格式

`.debate-state` 完整字段：

```yaml
version: "1.0"
debate_name: "AI 客服系统设计"
debate_slug: "ai-customer-support"
topic: "设计一个 AI 驱动的客户支持系统，支持 SaaS 产品"
created_at: "2026-04-13T10:00:00Z"
current_phase: 2
current_round: 1
total_phases: 5
status: "in_progress"           # initializing | in_progress | paused | completed | failed
research_done: true             # false if skipped, true if codebase research was performed
research_at: "2026-04-13T10:15:00Z"   # ISO timestamp, only present if research_done: true
phase_statuses:
  1: "completed"                # pending | in_progress | completed | completed_with_open_items | skipped
  2: "in_progress"
  3: "pending"
  4: "pending"
  5: "pending"
last_action: "proposer_round_1_phase_2"
last_action_at: "2026-04-13T11:30:00Z"
user_interventions: 0
backtrack_violations_total: 0
backtrack_hard_violations: 0
```

## 状态检查点

`.debate-state` 在以下时间点更新：

| 事件 | last_action 值 | 其他更新 |
|------|---------------|---------|
| 初始化完成 | `"init"` | status → "initializing" |
| 框架确认 | `"framework_confirmed"` | total_phases, status → "in_progress" |
| 代码库研究完成 | `"codebase_research"` | research_done → true, research_at |
| 代码库研究跳过 | `"codebase_research_skipped"` | research_done → false |
| Proposer 输出写入 | `"proposer_round_N_phase_P"` | current_round |
| Reviewer 输出写入 | `"reviewer_round_N_phase_P"` | — |
| 阶段共识写入 | `"consensus_phase_P"` | phase_statuses.P → "completed" |
| 回溯校验完成 | `"backtrack_phase_P"` | backtrack_violations_total |
| 推进到下一阶段 | `"advance_to_phase_P"` | current_phase, current_round → 1 |
| 最终文档生成 | `"synthesis_complete"` | status → "completed" |
| 用户干预 | `"user_intervention"` | user_interventions++ |
| 用户暂停 | `"user_paused"` | status → "paused" |

## 恢复流程

### Step 1: 读取状态

```
读取 .debate-state → 获取 current_phase, current_round, last_action, status
```

### Step 2: 确定恢复点

根据 `last_action` 确定从哪里继续：

| last_action | 恢复方式 |
|---|---|
| `"init"` | 重新开始 Stage 1（框架设计） |
| `"framework_confirmed"` | 开始 Stage 2（第一阶段第一轮） |
| `"proposer_round_N_phase_P"` | 从 Reviewer 审查开始（Proposer 已完成） |
| `"reviewer_round_N_phase_P"` | 从 Host 判断推进开始（Reviewer 已完成） |
| `"consensus_phase_P"` | 从回溯校验开始 |
| `"backtrack_phase_P"` | 从推进到下一阶段开始 |
| `"advance_to_phase_P"` | 从该阶段 Round 1 Proposer 开始 |
| `"user_paused"` | 恢复到暂停前的状态 |

### Step 3: 获取上下文

根据恢复点，读取必要的文件来重建上下文：

```
必读文件：
  - .debate-state
  - debate-framework.md
  - core-commitments.md (如果 phase > 1)

按需读取：
  - 当前阶段最新的 round-NN-proposer.md
  - 当前阶段最新的 round-NN-reviewer.md
  - 前一阶段的 consensus.md (如果阶段刚切换)
```

### Step 4: 向用户确认

恢复时必须向用户展示状态并获得确认：

```
Found in-progress debate: "{debate_name}"

Status:
  - Phase: {current_phase}/{total_phases} — {phase_name}
  - Round: {current_round}
  - Last action: {human_readable_last_action}
  - Completed phases: {list}
  - Core commitments so far: {count}
  
  A) Continue from where we left off
  B) Review current phase's progress before continuing
  C) Start a new debate (this one will be preserved)
```

等待用户选择后再继续。**禁止不确认就继续**。

### Step 5: 恢复执行

用户确认后，根据恢复点进入相应的流程步骤。

**关键**：恢复时不需要重新运行已完成的步骤。例如，如果 Proposer Round 2 已完成，直接从 Reviewer Round 2 开始。

## 异常处理

### 状态文件损坏

如果 `.debate-state` 无法解析：
1. 尝试从文件系统推断状态（检查哪些 round-NN 文件存在）
2. 如果可以推断，重建 `.debate-state` 并向用户确认
3. 如果无法推断，告知用户状态丢失，建议从最后一个有 consensus.md 的阶段重新开始

### 文件缺失

如果某个 round 文件缺失（如 `round-02-proposer.md` 存在但 `round-02-reviewer.md` 不存在）：
- 说明 Reviewer 的输出缺失
- 从 Reviewer Round 2 重新开始

### 长时间中断

如果 debate 中断超过 24 小时：
- 除了状态展示外，额外展示最近一个阶段的 consensus 摘要
- 帮助用户快速回忆讨论到了哪里
