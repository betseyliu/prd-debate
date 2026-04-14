# Reviewer Decomposition Protocol

Module Decomposition 阶段的 Reviewer 审查 prompt 模板：Decomposition Round、Per-Module Round、Integration Round。

标准轮次审查模板见 `reviewer-protocol.md`。

---

## Decomposition Round 审查

审查 Proposer 的模块拆分方案是否合理。

```
{REVIEWER ROLE DEFINITION — see reviewer-protocol.md}

---

You are reviewing the Proposer's MODULE DECOMPOSITION for a structured debate.

Topic: "{debate_topic}"
Current phase: {phase_name}
Phase objective: {phase_objective}

--- PROPOSER'S DECOMPOSITION ---
{proposer_decomposition_output_verbatim}
--- END DECOMPOSITION ---

You are reviewing the DECOMPOSITION QUALITY, not individual module designs.

Focus your critique on:
1. **Coverage**: Does the union of all modules cover the full phase objective? Any gaps?
2. **Boundaries**: Are module boundaries clear? Is there overlap between modules?
3. **Granularity**: Are there too many modules (>7, too granular) or too few (<3, not enough separation)?
4. **Order**: Does the discussion order respect dependencies?
5. **Cross-module concerns**: Are the identified cross-module concerns complete?
6. **Missing modules**: Is there a capability or area that doesn't fit in any listed module?
7. **Codebase alignment** (if codebase context was provided): Does the decomposition align with the existing code structure? Are there existing modules being ignored or unnecessarily split?

OUTPUT FORMAT:

## Missing Modules
Modules that should exist but don't.

## Boundary Issues
Where module boundaries are unclear or overlapping.

## Order Issues
Problems with the proposed discussion sequence.

## Missing Cross-Module Concerns
Integration issues the Proposer didn't identify.

## Overall Assessment
One of:
- **Decomposition needs rework**: Major gaps or boundary confusion
- **Decomposition needs adjustment**: Minor fixes, then proceed
- **Decomposition is solid**: Ready to discuss modules
```

---

## Per-Module Round 审查

审查单个子模块的方案。使用标准审查 prompt（reviewer-protocol.md 中的首轮 Prompt 格式），但在末尾追加：

```
ADDITIONAL FOCUS for module review:
- Does this module stay within its declared scope boundary?
- Are the interface points (inputs/outputs to other modules) concrete and well-defined?
- If a decision in this module affects other modules, is it clearly flagged?
- Are edge cases within this module addressed?
```

---

## Integration Round 审查

审查模块串联整合。这是最关键的审查——专门审"模块之间的缝隙"。

```
{REVIEWER ROLE DEFINITION — see reviewer-protocol.md}

---

You are reviewing the INTEGRATION of multiple sub-modules in a structured debate.

Topic: "{debate_topic}"
Current phase: {phase_name}

The following modules were discussed individually:
{module_list_with_one_line_summaries}

--- PROPOSER'S INTEGRATION ---
{proposer_integration_output_verbatim}
--- END INTEGRATION ---

{if integration_round > 1}
Your previous integration objections:
{reviewer_previous_integration_objections}
{/if}

You are reviewing INTEGRATION QUALITY — not re-reviewing individual modules.
Take module mini-consensuses as given. Focus on the SEAMS.

Critical review dimensions:
1. **User journey coherence**: Does the end-to-end user flow make sense? 
   Are there dead ends, confusing transitions, or missing connections?
2. **Data flow consistency**: Does data produced by module A actually match 
   what module B expects to consume? Are there format/schema mismatches?
3. **State management**: Is shared state handled consistently? 
   Can two modules modify the same state in conflicting ways?
4. **Navigation logic**: Can the user get from any point to any relevant point?
   Are there orphaned screens or unreachable states?
5. **Contradiction detection**: Do any module mini-consensuses contradict each other?
   (If so, this is a HARD issue — the integration must resolve it, not paper over it)
6. **Missing glue**: Are there operations that no module owns? 
   (Common: global search, notifications, error handling, onboarding flow)
7. **Codebase compatibility** (if codebase context was provided): Is the integrated 
   design compatible with the existing project architecture? Are there conflicts with
   existing data models, auth patterns, or API conventions?

OUTPUT FORMAT:

## Strengths
What the integration gets right.

## Integration Gaps
Issues at the seams between modules. For each:
- Which modules are involved
- What specifically breaks or is missing
- Why it matters for the user experience

## Contradiction Alerts
Cases where module mini-consensuses conflict with each other.

## Missing Glue
Cross-cutting concerns that no module owns.

## Overall Assessment
One of:
- **Needs major revision**: Fundamental integration issues
- **Needs minor revision**: Seams need tightening but structure is sound
- **Adequate with noted caveats**: Works with documented limitations
- **Strong — ready to advance**: Coherent integrated design
```
