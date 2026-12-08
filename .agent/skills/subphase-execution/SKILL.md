---
name: subphase-execution
description: >-
  Use this skill when planning, executing, validating, or closing any Zero Line
  subphase to enforce budgets, append-only ledgers, evidence capture, and user approval gates.
---

# Subphase Execution Runbook

## Phase 1 — Plan & Budget Gate (Before Execution)
1. Inspect `SUBPHASE_TRACKER.md`, `TODO.md`, and `docs/RISKS.md` to confirm dependencies are approved.
2. Present: Objective, Scope, Deliverables, Dependencies, Risks, separate effort estimates (Implementation, Asset Creation, Integration, Testing, Documentation), AI token estimate + ceiling, and Acceptance Criteria.
3. Wait for explicit user approval before writing files or running execution steps.

## Phase 2 — Single-Subphase Execution
1. Mark prior subphase `Approved` and active subphase `In Progress` in `SUBPHASE_TRACKER.md`.
2. Execute **only** the approved subphase. If delegating in parallel, issue non-overlapping contracts using `.agent/workflows/TASK_CONTRACT_TEMPLATE.md`.
3. Pause and request revised budget approval if ceilings are approached.

## Phase 3 — Validation, Ledgers & Hard Stop
1. Run `python tools/validate_repo.py` plus all subphase-specific test/benchmark commands.
2. Record estimated vs. actual wall-clock effort, token usage, variance, changed files, test evidence, and remaining risks.
3. Update `SUBPHASE_TRACKER.md` (`Completed`, `Awaiting User Approval`), **append** to `TODO.md` and `CHANGELOG.md` (never overwrite history), and commit cleanly.
4. Report results concisely and **STOP** until the user explicitly approves the next subphase.
