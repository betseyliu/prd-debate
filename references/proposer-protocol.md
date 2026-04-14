# Proposer Protocol

Proposer（GPT-5.4 via Codex CLI）的调用方式、prompt 模板和输出要求。

## 调用方式

通过 Bash 执行 Codex CLI 调用：

```bash
codex exec -o "<output-file-path>" --full-auto --ephemeral - < "<prompt-file-path>"
```

### 参数说明

| 参数 | 说明 |
|------|------|
| `-o "<output-file-path>"` | 将 Codex 最后输出的消息写入指定文件（如 `round-NN-proposer.md`） |
| `--full-auto` | 自动执行模式，无需人工确认 |
| `--ephemeral` | 不持久化会话文件，保持环境干净 |
| `-` | 从 stdin 读取 prompt（配合 `< "<prompt-file-path>"` 使用） |
| `-m <model>` | （可选）指定模型，如 `-m o3`。不指定则使用默认模型 |

### 响应处理

Codex 会将最后输出的消息写入 `-o` 指定的文件。Host 直接读取该文件即可获得 Proposer 的完整文本输出。

如果命令退出码非 0，进入错误处理流程（见 SKILL.md）。

## Prompt 模板

### Probe Round Prompt（Round 0 — 反向提问）

当 Host 判断该阶段需要 Probe Round 时使用。Proposer 不出方案，而是输出问题框架。

写入 `phases/<phase>/prompts/round-00-proposer-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate.

Topic: "{debate_topic}"

Current phase: {phase_name}
Phase objective: {phase_objective}

The Host has provided these initial key questions:
{key_questions_numbered_list}

DO NOT answer these questions yet. Instead, your job is to BUILD A BETTER QUESTION 
FRAMEWORK. Think deeply about:
- What does it mean to FULLY address this phase's objective?
- What information is needed to produce a truly thorough analysis?
- What dimensions or perspectives might the initial questions miss?

Produce a structured question framework that, when answered, would give someone 
everything they need to make excellent decisions for this phase.
</task>

{if codebase_context_available}
<codebase_context>
The following is a summary of the current project's codebase, relevant to this debate topic.
Consider this context when building your question framework — are there questions that
should be asked about the existing implementation, compatibility, or reuse opportunities?

{codebase_context_content}
</codebase_context>
{/if}

<structured_output_contract>
Structure your response with these sections:

## Assessment of Initial Questions
Brief evaluation: are the Host's initial key questions sufficient? What do they miss?

## Question Framework
Group questions by dimension. For each question:
- The question itself (specific, not vague)
- **Why it matters**: What goes wrong if this question isn't answered
- **What good looks like**: What a satisfactory answer would contain

Dimensions might include (adapt to the topic — do not use these blindly):
- User/stakeholder dimension
- Technical/feasibility dimension
- Business/strategy dimension
- Risk/constraint dimension
- Definition/scope dimension

## Suggested Discussion Order
Which questions should be addressed first? Why? (dependency reasoning)

## Information Gaps
What information would you ideally want but probably don't have?
What assumptions will need to be made, and how risky are they?
</structured_output_contract>

<grounding_rules>
- Each question must be specific to this topic — no generic "what are the requirements?"
- If the initial key questions already cover something well, say so — don't re-ask
- Think about what a skeptical stakeholder would ask, not what a textbook would list
- Consider second-order questions: "if we decide X, what else must we decide?"
</grounding_rules>
```

### 首轮 Prompt（Round 1）

写入 `phases/<phase>/prompts/round-01-proposer-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate.

Topic: "{debate_topic}"

Current phase: {phase_name}
Phase objective: {phase_objective}

Key questions to address:
{key_questions_numbered_list}

{if phase > 1}
Context from prior phases:
The following core commitments have been established in earlier phases. Your analysis
must be consistent with these commitments. If you believe any commitment should be
reconsidered, you must explicitly argue why.

{core_commitments_for_this_phase}
{/if}

Produce a thorough, well-reasoned analysis and proposal for this phase.
</task>

{if codebase_context_available}
<codebase_context>
The following is a summary of the current project's codebase, relevant to this debate topic.
Your proposals MUST be compatible with this existing architecture. If you propose something
that conflicts with the current implementation, explicitly acknowledge the conflict and
justify the change.

{codebase_context_content}
</codebase_context>
{/if}

<structured_output_contract>
Structure your response with these sections:

## Analysis
Key observations, data points, and reasoning that inform your positions.
Every claim must be supported by reasoning — do not assert without justification.

## Proposal
Your concrete positions and recommendations for each key question.
Number them to match the key questions above.

## Evidence and Rationale
For each position in your Proposal, provide the supporting argument.
If a position is based on an assumption, label it explicitly: [Assumption: ...].

## Trade-offs Acknowledged
What are you deliberately choosing NOT to optimize for?
Why is this trade-off acceptable in the context of this topic?

## Open Questions
Items you believe need further discussion or clarification.
These may feed into the Reviewer's critique.
</structured_output_contract>

<completeness_contract>
You MUST address every key question listed above. Do not leave any unaddressed.
If you lack sufficient information for a question, state your assumption explicitly
and proceed — an answer with stated assumptions is better than a missing answer.
</completeness_contract>

<grounding_rules>
- Ground every claim in reasoning or evidence
- If something is an assumption, label it as [Assumption: ...]
- If something is an industry convention, cite the convention
- Distinguish between "this is true" and "this is my recommendation"
- Do not pad with generic statements — every sentence should carry information
</grounding_rules>
```

### 后续轮 Prompt（Round N > 1）

写入 `phases/<phase>/prompts/round-NN-proposer-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate, continuing Round {N}.

Topic: "{debate_topic}"

Current phase: {phase_name}
Phase objective: {phase_objective}

Key questions to address:
{key_questions_numbered_list}

## Previous Round Summary
{host_synthesized_round_summary}

## Reviewer's Objections from Previous Round
The Reviewer raised the following concerns about your previous analysis.
You must address EACH objection explicitly.

{reviewer_previous_round_output_verbatim}

{if phase > 1}
## Core Commitments from Prior Phases
{core_commitments_for_this_phase}
{/if}

Address the Reviewer's objections and produce an improved analysis.
</task>

<structured_output_contract>
Structure your response with these sections:

## Response to Reviewer
Address each of the Reviewer's objections point-by-point.
For each objection, do ONE of:
- **Accept**: Acknowledge the objection is valid. State how your position changes.
- **Rebut**: Explain why the objection is incorrect or does not apply, with reasoning.
- **Acknowledge as trade-off**: The objection is valid but you deliberately accept this
  trade-off. Explain why.

Do NOT ignore any objection. Every structural objection must get a substantive response.

## Revised Analysis
Updated analysis incorporating your responses to the Reviewer.
Only include sections that changed — do not repeat unchanged positions.

## Revised Proposal
Updated concrete positions. Clearly mark what changed vs. what remains from Round {N-1}.
Format: each position prefixed with [UNCHANGED], [REVISED], or [NEW].

## Evidence and Rationale
Supporting arguments for any revised or new positions.

## Trade-offs Acknowledged
Updated trade-off list.

## Open Questions
Any remaining items for further discussion.
</structured_output_contract>

<completeness_contract>
Every key question must still be addressed in your Revised Proposal.
Every Reviewer objection must be addressed in Response to Reviewer.
If you accepted an objection, the Revised Proposal must reflect the change.
</completeness_contract>

<grounding_rules>
- Ground every claim in reasoning or evidence
- Label assumptions explicitly: [Assumption: ...]
- When rebutting, provide counter-evidence or counter-reasoning, not just disagreement
- When accepting, explain what specifically changes and why the Reviewer's point is valid
</grounding_rules>
```

### 调解轮 Prompt（Round 5, if forced）

当第 4 轮仍有结构性分歧时，Host 在 Round 5 注入调解指令：

```xml
<task>
You are the Proposer in a structured product debate. This is the FINAL round.

Topic: "{debate_topic}"
Phase: {phase_name}

After {N-1} rounds, structural disagreements remain between you and the Reviewer.
This is the final round — you must work toward a position that both sides can accept,
even if it means compromise.

## Unresolved Disagreements
{list_of_unresolved_structural_objections}

## Your Last Position
{summary_of_proposer_last_round}

## Reviewer's Last Position
{summary_of_reviewer_last_round}

For each unresolved disagreement, propose a COMPROMISE position that:
1. Acknowledges the legitimate concern behind the Reviewer's objection
2. Preserves the core value of your original position
3. Finds a middle ground or alternative framing that both sides can accept

If no compromise is possible, clearly state the disagreement as an OPEN ITEM
to be escalated to the user/stakeholder.
</task>

<structured_output_contract>
## Compromise Proposals
For each unresolved disagreement:
- The disagreement (one sentence)
- Your proposed compromise
- What you're giving up vs. what the Reviewer is giving up
- Why this compromise is acceptable

## Consolidated Position
The full proposal for this phase, incorporating all compromises.
Mark each position as [AGREED], [COMPROMISED], or [OPEN ITEM].

## Open Items for Escalation
Disagreements that could not be resolved. Frame them as clear questions for
the user/stakeholder to decide.
</structured_output_contract>
```

## 输出质量检查

Host 在收到 Proposer 输出后，进行以下检查：

1. **长度检查**: 输出 < 200 字 → 可能质量不足，考虑 re-prompt
2. **结构检查**: 是否包含要求的所有章节标题
3. **覆盖检查**: 是否逐条回应了 key questions
4. **接地检查**: 是否有未标注的假设或无根据的断言

对于 Probe Round，检查标准不同：
1. **维度覆盖**: 问题是否覆盖了多个维度（不只是功能维度）
2. **具体性**: 问题是否具体到这个主题（不是通用问题）
3. **价值解释**: 每个问题是否说明了 why it matters

如果检查不通过，Host 在 re-prompt 中明确指出缺失项。最多 re-prompt 2 次。

---

## Prompt 文件管理

所有 prompt 文件写入 `phases/<phase>/prompts/` 目录，命名：
- `round-01-proposer-prompt.md`
- `round-02-proposer-prompt.md`
- `round-05-mediation-prompt.md`

Module Decomposition 相关模板见 `proposer-decomposition.md`。

保留 prompt 文件用于审计和调试。
