# ZERO LINE — Test Strategy & Quality Assurance Plan

- **Document ID:** `DOC-TST-001`
- **Version:** `0.4.0`
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-GOV-002`, `REQ-GOV-003`, `REQ-ART-004`, `REQ-XPL-005`

---

## 1. Quality Philosophy & Coverage Targets

- **Zero Fake Completion:** No feature or subphase is marked complete without real implementation, integration, passing automated tests, and verifiable evidence.
- **Coverage Goal:** Exceed **90% line/branch coverage** on platform-agnostic core simulation modules (`ballistics/`, `weapons/`, `ai/`, `missions/`, `save/`, `core/`) with **100% of critical paths** tested.
- **No Skipped Tests:** Tests may never be disabled or weakened to meet time or performance budgets.

---

## 2. Six-Layer Test Pyramid (`tests/`)

| Layer | Directory | Tooling | What Is Verified | Gate Frequency |
| --- | --- | --- | --- | --- |
| **1. Unit Tests** | `tests/unit/` | GUT / Godot Headless CLI | RK4 ballistics accuracy, wind field math, zeroing, recoil curves, camouflage index, AI state transitions, save serialization & SHA-256 corruption recovery | Every commit & PR |
| **2. Integration Tests** | `tests/integration/` | Godot Headless / Windowed CLI | Weapon + optic + ballistic + impact VFX/audio flow; AI perception + acoustic delay + squad alert; mission objective graph + regional persistence | Every PR & Subphase |
| **3. Gameplay / E2E Tests** | `tests/gameplay/` | Automated Godot scenario runner | Deterministic mission playthroughs, locomotion/IK stance transitions, stealth detection loops, UI navigation (zero dead buttons) | Stage gates & Release |
| **4. 3D Asset & Visual QA** | `tests/asset/` | Python + Blender CLI (`bpy`) | Poly/LOD budgets, applied transforms, UV bounds, ORM/Normal presence, rig bone naming, max 4 bone weights, `PROVENANCE.json` registration, headless turntable preview renders | Every asset PR & CI |
| **5. Cross-Platform Tests** | `tests/platform/` | GitHub Actions + Representative Devices | Standalone artifact launch checks, safe-area/DPI layout checks, input adapter smoke tests, suspend/resume & lifecycle resilience across Win/Linux/macOS/Android/iOS | CI (`workflow_dispatch`) & Stage 1/10 |
| **6. Performance & Soak Tests** | `tests/performance/` | Automated GPU benchmark harness | Avg/p95/p99 frame time, draw calls, VRAM/RAM footprint, shader warmup spikes, thermal/battery stability over 30-min soak | Stage 1, 2, 4, 7, 10 |

---

## 3. Defect Severity & Release Blocking Rules

- **Critical / High Defects** (crashes, save corruption, broken rigs/clipping, broken exports, severe frame-time regressions, dead UI controls): **Hard release blockers**—must be resolved before subphase acceptance unless explicitly waived by the user.
- **Medium / Low Defects:** Logged in `TODO.md` / `docs/RISKS.md` with target resolution subphase.
