# Task Delegation Contract Template

Use this contract whenever the Chief AI Orchestrator delegates work to a specialist agent (`invoke_subagent`).

```markdown
## Task Contract: <CONTRACT-ID>
- **Subphase:** <Stage.Subphase>
- **Assigned Specialist:** <role-id from .agent/agents/ROSTER.md>
- **Objective:** <Single clear deliverable outcome>
- **Inputs / References:** <Exact doc/file paths to read>
- **Owned Write Paths (Allowed):** <Exact paths this specialist may create/edit>
- **Forbidden Paths:** <All other paths, especially shared governance/ledger files>
- **Budget / Token Ceiling:** <Time & token cap; pause if exceeded>
- **Required Validation:** <Exact command(s) or visual QA checks to run>
- **Definition of Done:**
  1. Real integrated code/assets (zero placeholders/mocks).
  2. Required validation passes with captured output.
  3. Concise handoff summary listing changed files, test evidence, and open risks.
```
