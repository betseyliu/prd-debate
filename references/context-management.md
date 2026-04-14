# Context Management

解决 sub-agent 上下文窗口有限的核心策略：文件作为外部记忆，每个 agent 只看它需要的。

## 核心原则

1. **有界上下文**：每个 agent 每轮只看固定上限的内容，不随讨论轮次线性增长
2. **文件即记忆**：所有讨论产出都写入文件，需要时从文件读取
3. **Host 做中枢**：Host 在主会话中，有能力读取任何文件，负责为每个 agent 组装上下文
4. **摘要而非全文**：传递给下一轮的是 Host 合成的摘要，不是完整的讨论历史

## 每个角色的上下文边界

### Proposer（每轮）

| 内容 | 来源 | 大小限制 |
|------|------|---------|
| 阶段目标和关键问题 | `debate-framework.md` | ~200 字 |
| 上轮摘要 | Host 合成 | ~500 字 |
| Reviewer 上轮反馈 | `round-(N-1)-reviewer.md` 原文 | 不限（通常 500-1500 字）|
| 相关核心承诺 | `core-commitments.md` 中相关段 | ~300 字 |
| 代码库上下文 | `codebase-context.md`（仅 Round 1） | ≤1000 字 |
| **总计** | | **~1500-3500 字** |

**不传递**：
- 完整讨论历史（任何阶段）
- 其他阶段的细节
- Proposer 自己前几轮的完整输出（用摘要替代）
- Reviewer 的内部推理过程
- backtrack-check.md 结果（如有违规，Host 将违规信息融入 prompt 的约束部分）
- 代码库上下文在 Round 2+ 不重复传递（Round 1 已建立上下文）

### Reviewer（每轮）

| 内容 | 来源 | 大小限制 |
|------|------|---------|
| 角色定义 | reviewer-protocol.md 模板 | ~500 字（固定） |
| 阶段目标和关键问题 | `debate-framework.md` | ~200 字 |
| Proposer 本轮产出 | `round-NN-proposer.md` 原文 | 不限（通常 1000-3000 字）|
| 自己上轮反馈 | `round-(N-1)-reviewer.md` 原文 | 不限（用于连续性）|
| 代码库上下文（精简版） | `codebase-context.md` 精简（仅 Round 1） | ≤500 字 |
| **总计** | | **~2000-4500 字** |

**不传递**：
- Proposer 的 prompt（Reviewer 不需要知道 Proposer 被问了什么）
- 上轮摘要（这是给 Proposer 的，不是给 Reviewer 的）
- 其他阶段的任何内容
- core-commitments.md（回溯校验是 Host 的职责）

### Host（主会话）

Host 运行在主会话中，可以读取工作空间中的任何文件。Host 的上下文管理不是限制读取，而是：

1. **每轮结束后更新 `.debate-state`** — 确保状态持久化
2. **每轮结束后合成 round summary** — 压缩本轮信息为 ~500 字
3. **阶段结束后写 consensus.md** — 压缩整个阶段为核心结论
4. **阶段结束后更新 core-commitments.md** — 提取最重要的决策点

## 文件管道

### 写入时序

**Codebase Research**（Stage 1 完成后）：
```
  1. Host 判断是否需要 → 跳过则 research_done: false
  2. Explore Agent(s) 扫描 → Host 综合
  3. Host 写 → codebase-context.md                        (代码库上下文)
  4. Host 更新 → .debate-state: research_done: true
```

**标准轮次（Standard Round）**：
```
Round N 开始:
  1. Host 写 → prompts/round-NN-proposer-prompt.md    (Proposer 的输入)
  2. Codex 产出 → Host 写 → round-NN-proposer.md      (Proposer 的输出)
  3. Host 写 → Agent prompt (内存, 不落盘)             (Reviewer 的输入)
  4. Agent 产出 → Host 写 → round-NN-reviewer.md       (Reviewer 的输出)
  5. Host 更新 → .debate-state                         (状态检查点)

Round N 结束, 如果继续:
  6. Host 合成 → round summary (在主会话记忆中, 也可写入 prompts/ 用于调试)

Round N 结束, 如果推进:
  6. Host 写 → consensus.md                            (阶段共识)
  7. Host 追加 → core-commitments.md                   (核心承诺)
  8. Host 写 → backtrack-check.md                      (回溯校验结果)
  9. Host 更新 → .debate-state                         (阶段完成)
```

**Probe Round（Round 0）**：
```
  1. Host 写 → prompts/round-00-proposer-prompt.md
  2. Codex 产出 → Host 写 → round-00-proposer.md      (问题框架)
  3. Host 写 → Agent prompt (内存)
  4. Agent 产出 → Host 写 → round-00-reviewer.md       (框架审查)
  5. Host 综合两方框架 → 更新 debate-framework.md 中该阶段的 key questions
  6. Host 更新 → .debate-state
```

**Module Decomposition**：
```
Decomposition Round:
  1. Host 写 → prompts/round-D-decomposition-prompt.md
  2. Codex 产出 → Host 写 → round-D-decomposition-proposer.md
  3. Agent 产出 → Host 写 → round-D-decomposition-reviewer.md
  4. Host 确认模块列表 → 创建 modules/ 子目录

Per-Module Round (for module M):
  5. Host 写 → prompts/module-MM-proposer-prompt.md
  6. Codex 产出 → Host 写 → modules/MM-name/round-01-proposer.md
  7. Agent 产出 → Host 写 → modules/MM-name/round-01-reviewer.md
  8. Host 写 → modules/MM-name/mini-consensus.md

Integration Round (round I):
  9. Host 写 → prompts/round-I-NN-integration-prompt.md
  10. Codex 产出 → Host 写 → round-I-NN-integration-proposer.md
  11. Agent 产出 → Host 写 → round-I-NN-integration-reviewer.md
  12. (如果推进) Host 写 → consensus.md (从整合结果编译)
```

### 读取依赖

```
Proposer Round N 需要读取:
  ← debate-framework.md (当前阶段段落)
  ← round-(N-1) summary (Host 合成, 在 prompt 中)
  ← round-(N-1)-reviewer.md
  ← core-commitments.md (相关段落, 如果 phase > 1)

Reviewer Round N 需要读取:
  ← debate-framework.md (当前阶段段落)
  ← round-NN-proposer.md (本轮)
  ← round-(N-1)-reviewer.md (自己上轮)

Host 阶段推进时需要读取:
  ← debate-framework.md
  ← round-NN-proposer.md (最新轮)
  ← round-NN-reviewer.md (最新轮)
  ← core-commitments.md (全文)
  ← consensus.md (刚写的, 用于校验)
```

## 轮次摘要合成规则

Host 在每轮结束后（决定继续时）合成一个 round summary。

### 合成方法

1. 读取 Proposer 本轮输出的 "Proposal" 段 → 提取核心立场（每个立场一句话）
2. 读取 Reviewer 本轮输出 → 分类反馈为 structural / clarification / minor
3. 合成：

```markdown
## Round {N} Summary

### Positions Established
{对于每个 key question, Proposer 的当前立场, 一句话}

### Resolved This Round
{Reviewer 上轮的 structural objections 中, 本轮被 satisfactorily addressed 的}

### Open Objections (must address next round)
{Reviewer 本轮的 structural objections, 原文引用关键句}

### Key Changes
{Proposer 本轮相比上轮的实质性立场变化}
```

### 质量标准

- **300-500 字**：太短会丢信息，太长会占用 Proposer 的上下文预算
- **只记录 delta**：不重复已确认的内容
- **引用而非解读**：关键分歧引用原文，不做主观解读
- **明确标注 open items**：确保 Proposer 知道下一轮的必答题

## 跨阶段上下文

### 阶段间传递的内容

后续阶段的 Proposer 不直接看前序阶段的讨论。它通过两个文件间接获取前序信息：

1. **core-commitments.md**：前序阶段的核心决策，每条一句话
2. **debate-framework.md**：框架本身已暗含了阶段之间的逻辑关系

### 什么时候传递更多跨阶段信息

如果当前阶段的 key questions 明确引用了前序阶段的结论，Host 在 Proposer prompt 中额外添加：

```xml
<prior_phase_context>
In Phase {X} ("{phase_name}"), the following was established:
{relevant excerpt from that phase's consensus.md, max 300 words}
</prior_phase_context>
```

仅在必要时添加，不是每次都有。

---

## Probe Round 上下文

Probe Round 的产出（enriched key questions）成为后续所有轮次的基础上下文。

**Proposer Round 1 额外看到的**（如果 Probe Round 发生了）：
- 更新后的 key questions（已融合 Reviewer 的补充维度）
- Host 可在 prompt 中标注哪些是 Probe Round 新增的问题

**Reviewer 不看 Probe Round 产出**。Reviewer 只看当前 Round 的 Proposer 输出 + 阶段目标 + key questions（已是更新后的版本）。

## Module Decomposition 上下文

### Per-Module Round 的上下文

每个子模块的 Proposer 看到的：

| 内容 | 来源 | 说明 |
|------|------|------|
| 该模块的 scope 和 key questions | Decomposition Round 确认的模块列表 | 模块边界 |
| 前序模块的 mini-consensus | `modules/<prior>/mini-consensus.md` | 跨模块感知 |
| 阶段目标 | `debate-framework.md` | 大方向 |
| 相关核心承诺 | `core-commitments.md` | 约束 |

**不传递**：前序模块的完整 Proposer/Reviewer 输出。只传 mini-consensus（核心决策 + 关键争议）。

每个子模块的 Reviewer 看到的：

| 内容 | 来源 |
|------|------|
| 该模块的 scope 和 key questions | 模块列表 |
| Proposer 本轮对该模块的输出 | 原文 |
| 该模块声明的 interface points | Proposer 输出中的 Interface Points 段 |

### Integration Round 的上下文

Integration 的 Proposer 看到的：

| 内容 | 来源 | 大小 |
|------|------|------|
| 所有模块的 mini-consensus | `modules/*/mini-consensus.md` | 每个 ~200 字 |
| Decomposition 时识别的 cross-module concerns | Decomposition Round 输出 | ~200 字 |
| 上一轮整合的 Reviewer 反馈 | `round-I(N-1)-integration-reviewer.md` | 原文 |
| 阶段目标 | `debate-framework.md` | ~100 字 |

**关键**：Integration Proposer 不看每个模块的完整讨论记录，只看 mini-consensus。这确保它聚焦在串联问题上，而非重新讨论模块内部设计。

Integration 的 Reviewer 看到的：

| 内容 | 来源 |
|------|------|
| 模块列表（含一句话摘要） | 从 mini-consensus 提取 |
| Proposer 的整合方案 | 本轮原文 |
| 自己上轮的反馈 | 上轮原文（连续性跟踪） |

---

## Codebase Research 上下文

当 `research_done: true` 时，`codebase-context.md` 的内容需要注入到 agent prompt 中。

### 注入时机

| 轮次类型 | Proposer | Reviewer |
|---------|----------|----------|
| 每阶段 Round 1 | 完整版 ≤1000 字 | 精简版 ≤500 字 |
| Round 2+ | 不注入 | 不注入 |
| Probe Round (Round 0) | 完整版 | 精简版 |
| Decomposition Round | 完整版 | 精简版 |
| Per-Module Round | 相关模块片段 ≤300 字 | 不注入 |
| Integration Round | 完整版 | 精简版 |

### 精简版提取规则

从 `codebase-context.md` 提取以下段落，合计 ≤500 字：
1. Tech Stack（全部）
2. Relevant Modules（每个模块只保留 Location + Purpose + Key interfaces）
3. Architectural Constraints（全部）

省略：Project Structure, Data Models, Reusable Components（这些在 Proposer 的完整版中）。

### Per-Module 片段提取规则

1. 始终包含 Tech Stack 段
2. 从 Relevant Modules 中提取与当前讨论模块名称匹配的条目
3. 从 Data Models 中提取与该模块相关的部分
4. 总长度 ≤300 字
5. 如果找不到匹配的模块信息，不注入

### 不注入的情况

- `research_done: false`（Codebase Research 被跳过）→ 所有 prompt 均不注入
- Round 2+ 的标准轮次 → 已在 Round 1 建立上下文
- Per-Module Round 无匹配代码信息 → 不注入
