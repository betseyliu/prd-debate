# Backtracking Validation Algorithm

回溯校验：确保讨论越深入、前面的承诺不会被"偷偷架空"。

## 问题定义

上下文退化的决策层面表现：讨论到后面阶段时，早期阶段确认的核心承诺可能被：
- 直接矛盾：后面的结论推翻了前面的决定
- 静默丢失：前面说要做的事情，在 scope 裁剪时悄悄消失了
- 优先级漂移：前面定为高优的东西，在实现阶段变成了低优

回溯校验在每次阶段推进时自动检查这些退化。

## 触发时机

1. **阶段转换时**：每个阶段的 consensus.md 写入后、推进到下一阶段前
2. **调解轮后**：如果 Round 5 产生了妥协方案，校验妥协是否架空了核心承诺

## core-commitments.md 维护

### 格式

```markdown
# Core Commitments

## Phase 1: {phase_name}
- **C1.1**: {commitment statement}
- **C1.2**: {commitment statement}
- **C1.3**: {commitment statement}

## Phase 2: {phase_name}
- **C2.1**: {commitment statement}
- **C2.2**: {commitment statement} [Modified in Phase 3: {reason}]
```

### 提取规则

从每阶段 consensus.md 中提取核心承诺。一个"核心承诺"是：

- **明确的决策**：选了 A 方案而非 B
- **确认的约束**：某个条件是不可妥协的
- **确认的范围**：某个功能/能力是必须包含的
- **确认的优先级**：某些事情比其他事情更重要
- **确认的定义**：关键概念的定义已对齐

**不是核心承诺的**：
- 讨论中的中间想法
- 被否决的方案
- 标注为"待进一步讨论"的项

### 编号规则

`C{phase_number}.{sequential_index}`，例如 C1.1, C1.2, C2.1

如果后续阶段修改了一个承诺，在原始承诺后添加标注 `[Modified in Phase N: reason]`，但不删除原始承诺。

## 校验算法

### 输入

- `core_commitments`: 所有已确认的核心承诺（从 core-commitments.md 读取）
- `new_consensus`: 当前阶段的 consensus.md 内容

### 步骤

```
FOR each commitment C in core_commitments:

  STEP 1: Alignment Check
    Question: Does new_consensus SUPPORT, create TENSION with, or CONTRADICT C?
    
    SUPPORTED: new_consensus explicitly or implicitly supports C
      → The consensus builds on C, references C, or is consistent with C
    
    TENSION: new_consensus introduces elements that create friction with C
      → Not a direct contradiction, but the direction is diverging
      → Example: C says "prioritize simplicity", consensus introduces complex workflow
    
    CONTRADICTED: new_consensus directly contradicts C
      → A position that cannot coexist with C
      → Example: C says "must support offline mode", consensus says "requires real-time connection"
    
    Result → alignment_status: SUPPORTED | TENSION | CONTRADICTED

  STEP 2: Scope Check (only for commitments about features/capabilities)
    Question: If C committed to including a feature/capability, is it still included?
    
    PRESENT: The feature/capability is still part of the scope
    ABSENT: The feature/capability has been dropped without explanation
    WEAKENED: The feature/capability is still mentioned but significantly reduced
      → Example: "full text search" → "basic keyword filter"
    N/A: C is not about scope (skip this check)
    
    Result → scope_status: PRESENT | ABSENT | WEAKENED | N/A

  STEP 3: Priority Check (only for commitments that established priorities)
    Question: If C established a priority ordering, is it maintained?
    
    MAINTAINED: The priority ordering is the same
    SHIFTED: The ordering has changed but the items are all still present
    REVERSED: High-priority items became low-priority or vice versa
    N/A: C is not about priority (skip this check)
    
    Result → priority_status: MAINTAINED | SHIFTED | REVERSED | N/A

  STEP 4: Classify
    Based on (alignment_status, scope_status, priority_status):
    
    HARD VIOLATION:
      - alignment_status == CONTRADICTED
    
    SOFT VIOLATION:
      - scope_status == ABSENT
      - priority_status == REVERSED
    
    WARNING:
      - alignment_status == TENSION
      - scope_status == WEAKENED
      - priority_status == SHIFTED
    
    OK:
      - Everything else (SUPPORTED, PRESENT, MAINTAINED, N/A)
```

### 输出

写入 `phases/<phase>/backtrack-check.md`：

```markdown
# Backtracking Validation — Phase {N}: {phase_name}

Validated against {count} core commitments from Phases 1-{N-1}.

## Results Summary
- OK: {count}
- Warnings: {count}
- Soft Violations: {count}
- Hard Violations: {count}

## Hard Violations (must resolve before advancing)

### C{X}.{Y}: "{commitment text}"
- **Check**: Alignment → CONTRADICTED
- **Evidence**: The consensus states "{quote}" which directly contradicts this commitment.
- **Required action**: Proposer must address this contradiction in a supplementary round.

## Soft Violations (must acknowledge in consensus)

### C{X}.{Y}: "{commitment text}"
- **Check**: Scope → ABSENT
- **Evidence**: This capability was committed in Phase {X} but does not appear in the current scope.
- **Required action**: Either restore it or add an explicit "Deviation from Core Commitment" 
  section to the consensus explaining why it was dropped and confirming this is intentional.

## Warnings (logged for traceability)

### C{X}.{Y}: "{commitment text}"
- **Check**: Alignment → TENSION
- **Evidence**: The consensus direction toward "{quote}" creates friction with this commitment.
- **Note**: Not blocking, but worth monitoring in subsequent phases.

## OK
{list of commitments that passed all checks}
```

## 违规处理

### Hard Violation 处理

1. **阻止阶段推进** — 不写入 `phase_statuses` 为 completed
2. Host 发起**补充轮**（Supplementary Round）：
   - 向 Proposer 发送补充 prompt，明确要求解决矛盾
   - 补充 prompt 包含：矛盾的承诺、当前共识中矛盾的部分、要求选择一个立场并论证
3. Reviewer 审查补充轮的输出
4. 如果矛盾解决 → 更新 consensus.md → 重新运行校验
5. 如果矛盾无法解决 → 标记为 OPEN ITEM，写入 consensus，推进但在 backtrack-check.md 中保留记录

### Soft Violation 处理

1. **不阻止推进**，但要求在 consensus.md 中添加：
   ```markdown
   ## Deviations from Core Commitments
   
   ### C{X}.{Y}: "{commitment text}"
   **Deviation**: {what changed}
   **Justification**: {why this deviation is acceptable}
   **Impact**: {what this means for the overall debate conclusions}
   ```
2. 如果 deviation 是合理的，更新 `core-commitments.md` 中原始承诺的标注

### Warning 处理

仅记录在 `backtrack-check.md` 中，不要求任何行动。但在后续阶段的校验中继续跟踪。

## Host 执行要点

1. **Host 自己执行校验**，不委托给 Proposer 或 Reviewer
   - Host 在主会话中有完整上下文，最适合做交叉检查
   - 委托给 Proposer/Reviewer 会引入偏见（Proposer 倾向于辩护，Reviewer 倾向于挑刺）

2. **校验必须逐条进行**，不能笼统地说"基本一致"
   - 每个承诺都必须有明确的状态标记

3. **校验结果对用户可见**
   - backtrack-check.md 保留在工作空间中
   - 如果有 hard/soft violations，在推进前向用户简要报告
