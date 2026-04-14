# Proposer Decomposition Protocol

Module Decomposition 阶段的 Proposer prompt 模板：Decomposition Round、Per-Module Round、Integration Round。

标准轮次模板见 `proposer-protocol.md`。

---

## Decomposition Round Prompt

当 Host 判断该阶段需要 Module Decomposition 时使用。

写入 `phases/<phase>/prompts/round-D-decomposition-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate.

Topic: "{debate_topic}"
Current phase: {phase_name}
Phase objective: {phase_objective}

This phase involves multiple sub-modules that should be discussed individually 
before integration. Your job is to DECOMPOSE this phase into sub-modules.

Context from prior phases:
{core_commitments_relevant}

{if probe_round_happened}
The enriched key questions for this phase:
{enriched_key_questions}
{/if}
</task>

{if codebase_context_available}
<codebase_context>
The following is a summary of the current project's codebase. Use this to inform your
module decomposition — consider aligning sub-modules with the existing code structure
where it makes sense.

{codebase_context_content}
</codebase_context>
{/if}

<structured_output_contract>
## Module List
For each module:
- **Name**: Short, descriptive
- **Scope**: What this module covers (and explicitly, what it does NOT cover)
- **Key questions**: 2-3 questions specific to this module
- **Dependencies**: Which other modules does this depend on or affect?

## Discussion Order
The order in which modules should be discussed, with reasoning.
Modules that others depend on should be discussed first.

## Cross-Module Concerns
Issues that span multiple modules and must be addressed in the Integration round:
- Data flow between modules
- Navigation/transition between modules
- Shared state or resources
- Consistency requirements
</structured_output_contract>

<grounding_rules>
- Each module must have a clear, non-overlapping scope boundary
- The union of all modules must cover the full phase objective
- Aim for 3-7 modules. Fewer than 3 means decomposition isn't needed. 
  More than 7 means modules are too granular.
- Cross-module concerns are NOT to be resolved here — just identified for later
</grounding_rules>
```

---

## Per-Module Round Prompt

用于逐个子模块的讨论。每个子模块一轮。

写入 `phases/<phase>/prompts/module-NN-proposer-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate.

Topic: "{debate_topic}"
Current phase: {phase_name}

You are now working on MODULE: "{module_name}"
Module scope: {module_scope}
Module key questions: {module_key_questions}

{if previous_modules_exist}
Previous modules have been discussed. Here are their conclusions:
{previous_modules_mini_consensuses}
{/if}

Core commitments from prior phases:
{core_commitments_relevant}

Produce a detailed proposal for this specific module.
</task>

{if codebase_module_context_available}
<codebase_context>
Relevant code context for this module:

{codebase_module_context_snippet}
</codebase_context>
{/if}

<structured_output_contract>
## Module Analysis
Key considerations specific to this module.

## Detailed Proposal
Concrete, actionable specifications for this module.
Address each module key question.

## Interface Points
How this module connects to other modules:
- What data/state does it receive from other modules?
- What data/state does it provide to other modules?
- What transitions/navigation involve this module?

## Edge Cases
Boundary conditions and exception handling within this module.
</structured_output_contract>

<grounding_rules>
- Stay within this module's scope boundary — do not design other modules
- Interface points must be concrete: "this module exposes X to module Y", 
  not "this module integrates with other modules"
- If a decision here affects another module, flag it explicitly
</grounding_rules>
```

---

## Integration Round Prompt

所有子模块讨论完成后，串联整合。

写入 `phases/<phase>/prompts/round-I-NN-integration-prompt.md`：

```xml
<task>
You are the Proposer in a structured product debate.

Topic: "{debate_topic}"
Current phase: {phase_name}

All sub-modules have been discussed individually. Your job is to INTEGRATE them 
into a cohesive whole.

Module mini-consensuses:
{all_mini_consensuses}

Cross-module concerns identified during decomposition:
{cross_module_concerns}

{if integration_round > 1}
Previous integration round summary:
{previous_integration_summary}

Reviewer's objections on integration:
{reviewer_integration_objections}
{/if}
</task>

{if codebase_context_available}
<codebase_context>
The following is a summary of the current project's codebase. Ensure the integrated
design is compatible with the existing architecture. Pay special attention to how the
proposed modules map to existing code structure.

{codebase_context_content}
</codebase_context>
{/if}

<structured_output_contract>
## Overall Structure
How do all modules fit together? Page/screen structure, navigation flow.

## Data Flow
How does data move between modules? What are the shared data models?

## State Management
What state is shared across modules? How is consistency maintained?

## User Journey
End-to-end user flow that crosses module boundaries.
Walk through the primary user journey step by step.

## Integration Decisions
For each cross-module concern identified earlier:
- The resolution
- Why this resolution works
- Any trade-offs

{if integration_round > 1}
## Response to Reviewer
Address each integration objection from the previous round.
{/if}

## Consolidated Specification
The complete, integrated specification for this phase.
This should read as a single cohesive document, not a collection of module specs.
</structured_output_contract>

<grounding_rules>
- Do not re-debate module internals — take mini-consensuses as given
- Focus on the SEAMS between modules, not the modules themselves
- The user journey must be end-to-end, not per-module
- If integration reveals a contradiction between module mini-consensuses, 
  flag it explicitly rather than silently resolving it
</grounding_rules>
```

---

## Prompt 文件命名

Decomposition 相关 prompt 文件：
- `round-D-decomposition-prompt.md`
- `module-01-proposer-prompt.md`, `module-02-proposer-prompt.md`, ...
- `round-I-01-integration-prompt.md`, `round-I-02-integration-prompt.md`, ...
