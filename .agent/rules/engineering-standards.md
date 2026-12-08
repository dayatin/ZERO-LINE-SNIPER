---
description: Coding standards, typed GDScript rules, testing coverage, and C++ GDExtension policy.
---

# Engineering Standards Rule

- **Engine Pin:** Godot `4.7.2-stable` (`ADR-006`). Do not introduce unapproved engine versions or plugins.
- **Typed GDScript:** All scripts under `game/` must use explicit static typing on parameters, return values, and fields.
- **Architecture Boundaries:** Domain code (`game/core`, `ballistics`, `weapons`, `ai`, `world`, `missions`, `ui`, etc.) must never directly access OS-specific APIs, raw keycodes, or platform storage paths—route through `game/platform/` adapter contracts (`ADR-007`).
- **Profiling-Gated C++ GDExtension:** Introduce C++ modules only when profiler traces show `> 2.5 ms/frame` sustained CPU cost after algorithmic optimization (`REQ-ENG-004`), and verify all 5 platform builds in CI.
- **Testing & Coverage:** Target `>90%` coverage on core simulation logic with `100%` of critical paths tested. Never skip or weaken tests to meet budgets.
- **Validation Command:** Run `python tools/validate_repo.py` and relevant Godot headless test suites before committing.
