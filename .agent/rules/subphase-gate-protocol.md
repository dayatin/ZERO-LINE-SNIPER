---
description: Mandatory subphase planning, budget ceilings, evidence logging, and explicit user approval gate.
---

# Subphase Gate Protocol Rule

1. **Before Execution:** Present objective, scope, deliverables, dependencies, risks, separate effort estimates (implementation, asset creation, integration, testing, documentation), AI token estimate + ceiling, and acceptance criteria. Wait for explicit approval.
2. **During Execution:** Execute **one subphase only**. Pause immediately if budget/token ceiling is insufficient or an unapproved architectural change is required.
3. **Completion & Evidence:** Validate all deliverables with real commands/tests; record estimated vs. actual time/tokens, variance, changed files, test outputs, and remaining risks.
4. **Ledger Updates:** Update `SUBPHASE_TRACKER.md`, append to `TODO.md` and `CHANGELOG.md` (never overwrite history), and commit cleanly on `main` or the active subphase branch.
5. **STOP:** Present the completion report and wait for explicit user confirmation before proceeding to the next subphase.
