# Parallel Specialist Delegation Protocol

Parallel subagent execution is allowed **only** when the Chief AI Orchestrator verifies all four safety invariants:

1. **Strict Write-Path Disjointness:** No two concurrent specialists may write to the same file or overlapping directory subtree. Refer to `.agent/agents/ROSTER.md` for canonical ownership boundaries.
2. **Governance Lock:** Only `chief-orchestrator` may edit `SUBPHASE_TRACKER.md`, `TODO.md`, `CHANGELOG.md`, `docs/ARCHITECTURE.md`, `docs/DECISIONS.md`, and `project.godot` during parallel waves.
3. **Contract First:** Every delegated worker receives a completed `.agent/workflows/TASK_CONTRACT_TEMPLATE.md` specifying scope, allowed write paths, validation command, and token ceiling.
4. **Orchestrator Integration Gate:** After parallel workers return, `chief-orchestrator` reviews diffs, runs full integration + `python tools/validate_repo.py`, resolves cross-domain interfaces, updates ledgers, and requests user approval.
