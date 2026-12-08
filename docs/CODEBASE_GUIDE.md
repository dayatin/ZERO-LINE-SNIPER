# ZERO LINE — Codebase Guide & Engineering Standards

- **Document ID:** `DOC-CBG-001`
- **Version:** `0.4.0`
- **Last Updated:** 2026-12-08
- **Engine:** Godot `4.7.2-stable` (Typed GDScript + Profiling-Gated C++ GDExtension)

---

## 1. Directory Boundaries & Ownership

- **`game/core/` & Domain Folders (`ballistics/`, `weapons/`, `characters/`, `animation/`, `gameplay/`, `ai/`, `world/`, `missions/`, `cinematics/`, `audio/`, `ui/`, `data/`):** Strictly platform-agnostic gameplay and simulation code. Never reference OS-specific paths, raw keycodes, or platform SDKs directly inside domain modules.
- **`game/platform/{windows,linux,macos,android,ios}/`:** Concrete implementations of `IInputAdapter`, `IQualityAdapter`, `ILifecycleAdapter`, `IStorageAdapter`, and `IHapticsAdapter`.
- **`art-source/` vs. `assets/`:** Editable production sources (`.blend`, `.kra`, `.ptex`, `.arm`, raw `.wav`) live in `art-source/`. Exported game-ready files (`.glb`, ORM/Normal textures, `.ogg`) live in `assets/` and MUST be registered in `assets/PROVENANCE.json`.
- **`tools/` & `scripts/`:** Python 3.11 and PowerShell/Bash automation for Blender headless exports, Visual QA checks, repo validation, and local packaging.
- **`tests/`:** Mirrors the domain structure across `unit/`, `integration/`, `gameplay/`, `asset/`, `platform/`, and `performance/`.

---

## 2. Typed GDScript Coding Conventions

1. **Strict Static Typing:** Always annotate function parameters, return types, and member variables (`var muzzle_velocity: float = 860.0`, `func step(dt: float) -> Dictionary:`).
2. **Naming:**
   - Files & directories: `snake_case.gd`, `snake_case.tscn`.
   - Classes & Nodes: `PascalCase` (`BallisticsSolver`, `WeaponController`).
   - Functions & variables: `snake_case`; private helpers prefixed with `_`.
   - Constants & Enums: `SCREAMING_SNAKE_CASE`.
3. **Scene & Signal Discipline:**
   - Call down (parent invokes child methods); signal up (child emits typed signals to parent or `EventBus`).
   - Avoid fragile hardcoded `get_node("../../Foo")` paths; use `@export` node references or dependency injection.
4. **Zero Placeholders:** Never commit stubbed buttons, fake timers simulating work, or hardcoded demo values in `game/`.

---

## 3. Git Branching & Commit Discipline

- **`main`:** Always green, validated, and releasable per stage gate.
- **Feature/Subphase Branches:** `stage-<N>/subphase-<N.M>-<short-slug>` (e.g., `stage-1/subphase-1.1-bootstrap`).
- **Commit Messages:** Conventional Commits (`feat(ballistics): ...`, `fix(optics): ...`, `docs(arch): ...`, `ci(export): ...`, `art(weapons): ...`).
- **Append-Only Ledgers:** Never delete or rewrite historical entries in `TODO.md` or `CHANGELOG.md`.
- **Pre-Commit Checks:** Run `python tools/validate_repo.py` and relevant test suites before committing or pushing.
