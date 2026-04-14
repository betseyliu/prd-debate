# Phase Progression

Host 如何判断一个阶段是否可以推进到下一阶段。

## 轮次类型和计数规则

一个阶段可能包含多种轮次类型：

| 轮次类型 | 编号 | 计入最大 5 轮限制？ | 说明 |
|---------|------|-------------------|------|
| Probe Round | Round 0 | 否 | 反向提问，构建问题框架 |
| Decomposition Round | Round D | 否 | 模块拆分 |
| Per-Module Round | Round M1, M2... | 否 | 每个子模块 1 轮 |
| Standard/Integration Round | Round 1-5 / I1-I5 | 是 | 方案对抗，受推进标准约束 |

**最大 5 轮限制仅适用于 Standard/Integration Rounds。** Probe、Decomposition、Per-Module 轮次不计入。

---

## Probe Round 推进判断

Probe Round 只跑 1 轮（Proposer 出框架 + Reviewer 审框架），不需要多轮对抗。

Host 在 Probe Round 后判断框架质量：

1. **读取 Reviewer 的 Overall Assessment**：
   - "Framework is comprehensive" → 直接使用 Proposer 框架 + Reviewer 补充
   - "Framework needs minor additions" → Host 综合两方后更新 key questions
   - "Framework needs major expansion" → Host 综合后更新 key questions，并在下一轮 prompt 中特别强调被遗漏的维度

2. **Host 综合两方问题框架**：
   - 合并 Proposer 的问题和 Reviewer 指出的缺失问题
   - 去除重复和已被前序阶段回答的问题
   - 更新 `debate-framework.md` 中该阶段的 key questions

3. **无论评估结果如何，都推进到 Round 1**。Probe Round 的目的是丰富 key questions，不是达成共识。

---

## Module Decomposition 推进判断

### Decomposition Round

同样只跑 1 轮。Host 判断拆分质量：

1. **读取 Reviewer 的 Overall Assessment**：
   - "Decomposition is solid" → 直接使用 Proposer 的模块列表
   - "Decomposition needs adjustment" → Host 根据 Reviewer 反馈调整模块列表
   - "Decomposition needs rework" → Host 综合后重新定义模块列表

2. **Host 确认最终模块列表** → 创建 `modules/` 子目录 → 开始 Per-Module Rounds

### Per-Module Rounds

每个子模块只跑 1 轮（Proposer + Reviewer）。不做多轮对抗。

Host 在每个子模块完成后：
1. 写入 `mini-consensus.md`（核心决策 + 关键争议点）
2. 如果 Reviewer 发现了影响其他模块的问题，记录到 cross-module concerns
3. 进入下一个子模块

**不做多轮的理由**：子模块的深度问题会在 Integration Rounds 中暴露和解决。单轮足以建立每个模块的基本方案。

### Integration Rounds

使用与标准轮次相同的推进标准（下面的 5 选 3），但 Reviewer 的关注点不同（见 reviewer-protocol.md Integration 审查 prompt）。

---

## 推进标准（5 选 3）

满足以下 5 条中的至少 3 条，即可推进：

### 1. 关键问题覆盖（Coverage）

**判断方法**：读取 `debate-framework.md` 中当前阶段的 key questions，逐条检查 Proposer 最新轮次的输出是否回答了每个问题。

- 全部 key questions 被 Proposer 回应 → 满足
- 有 key question 未被回应 → 不满足

**注意**：Reviewer 的 "Key Question Coverage" 段可以辅助判断，但 Host 应独立验证。

### 2. 反馈收敛（Diminishing Objections）

**判断方法**：分类 Reviewer 最新轮次的所有反馈项（见 reviewer-protocol.md 分类标准）。

- Structural 占比 < 20%（即 minor + clarification ≥ 80%）→ 满足
- Structural 占比 ≥ 20% → 不满足

**分类示例**：

Reviewer 提了 10 条反馈：
- 2 条 structural → 20% → 恰好满足
- 3 条 structural → 30% → 不满足

### 3. 立场稳定（Proposer Stability）

**判断方法**：比较 Proposer 最近两轮的核心立场。

- 核心立场（Proposal 段的每个 numbered position）在两轮之间没有实质性变化 → 满足
- 有 position 被撤回、根本性修改、或新增了改变结论方向的 position → 不满足

**"实质性变化"的判断**：
- 措辞修改、补充细节、增加 evidence → 不算变化
- 结论方向改变、scope 缩减/扩大、优先级调整 → 算变化

### 4. 最低轮次（Minimum Rounds）

**判断方法**：当前轮次 ≥ 2。

- Round 2 或更高 → 满足
- Round 1 → 不满足

**理由**：即使 Reviewer 在 Round 1 就完全同意，第二轮也能检验 Proposer 的稳定性和 Reviewer 是否遗漏了什么。

### 5. Reviewer 认可（Reviewer Acknowledgment）

**判断方法**：读取 Reviewer 最新轮次的 "Overall Assessment"。

- "Adequate with noted caveats" 或 "Strong — ready to advance" → 满足
- "Needs major revision" 或 "Needs minor revision" → 不满足

## 决策流程

```
After Round N completes:

  Count satisfied criteria (1-5 above)

  IF satisfied >= 3:
    → ADVANCE: Write consensus, extract commitments, run backtracking validation
    
  ELIF N < 5:
    → CONTINUE: Synthesize round summary, prepare next round
    
    IF N == 4 AND structural objections persist:
      → MEDIATE: Use mediation prompt template for Round 5
      
  ELIF N == 5:
    → FORCE ADVANCE: Write partial consensus
    → Document all unresolved disagreements as OPEN ITEMS
    → Mark phase as "completed_with_open_items" in .debate-state
```

## 轮次摘要合成

当决定 CONTINUE 时，Host 必须合成一个轮次摘要（round summary），作为下一轮 Proposer 的上下文。

### 摘要内容（300-500 字）

```markdown
## Round {N} Summary

### Established Positions
{List of positions where Proposer and Reviewer agree or Proposer has provided
satisfactory justification}

### Resolved Disagreements
{Objections from Reviewer that were satisfactorily addressed this round}

### Unresolved Objections
{Structural objections that remain open — these MUST be addressed in the next round}

### Key Pivot Points
{Any significant position changes or new insights from this round}
```

### 摘要原则

1. **不超过 500 字** — 这是 Proposer 下一轮的上下文预算
2. **聚焦 delta** — 记录本轮的变化，不重复已确认的内容
3. **明确未解决项** — 确保 Proposer 知道下一轮必须回应什么
4. **中立语气** — Host 不评判谁对谁错，只记录事实

## 调解机制（Round 5）

当第 4 轮结束后仍有结构性分歧（criteria 2 不满足），Host 在 Round 5 使用调解模式：

### 调解 Prompt 调整

1. **Proposer**: 使用 proposer-protocol.md 中的调解轮模板
   - 明确要求对每个分歧提出妥协方案
   - 要求标注 [AGREED] / [COMPROMISED] / [OPEN ITEM]

2. **Reviewer**: 额外指令
   ```
   This is the FINAL round. The Proposer has proposed compromise positions.
   For each compromise:
   - Is this compromise acceptable? (Yes/No/Needs adjustment)
   - If not, what is the MINIMUM change that would make it acceptable?
   - If no compromise is possible, acknowledge this as an OPEN ITEM.
   
   Do not raise NEW objections in this round unless they are critical.
   Focus on evaluating the compromises.
   ```

### 调解后的共识

即使 Round 5 没有完全收敛，也写 consensus.md：

```markdown
# Phase {N} Consensus

## Agreed Positions
{Positions both sides accept}

## Compromised Positions
{Positions where a middle ground was reached}
For each: what was given up by each side

## Open Items (Unresolved)
{Disagreements that could not be resolved}
For each: both sides' positions and the core of the disagreement
→ These will be escalated to the user if relevant to later phases

## Note
This consensus was reached after {N} rounds, including a mediation round.
{M} items remain open and are documented above.
```

## Partial Consensus

当 Round 5 结束且仍不满足 3/5 标准：

1. 写 consensus.md 格式同上，明确标注 open items
2. 在 `.debate-state` 中：`phase_statuses.{P}: "completed_with_open_items"`
3. 向用户简要报告：
   ```
   Phase {N} completed after 5 rounds. {M} core positions agreed,
   {K} items remain open. These will be carried as open items.
   Proceeding to Phase {N+1}.
   ```
4. Open items 不纳入 core-commitments.md（它们不是"承诺"）
