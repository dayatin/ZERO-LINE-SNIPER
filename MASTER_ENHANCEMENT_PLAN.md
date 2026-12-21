# ZERO LINE SNIPER — Master Enhancement Plan (`v3.2+`, Stages 26–35)

- **Document ID:** `DOC-MEP-002`
- **Version:** `3.2.0-plan`
- **Baseline:** `v3.1.0` @ commit `1fb8d62` (`99 / 99` Stages `0`–`25` completed, `613 / 613` tests passing, `109 / 109` SHA-256 assets)
- **Engine & 3D Toolchain:** `Godot 4.7.2-stable (official)` + `Blender 4.5.10 LTS`
- **Target Platforms:** Windows (`x86_64`), Linux (`x86_64`), macOS (`Universal`), Android (`arm64-v8a`), iOS (`arm64`)
- **Governance:** Strictly **one subphase at a time**, pre-approved complexity/time/token budgets with hard `70%`/`85%`/`100%` controls, zero placeholder/mocked production features, and append-only `TODO.md`/`CHANGELOG.md`.

---

## 1. Program Scope & Stage Overview

Preserves 100% of verified `v1.0.0`–`v3.1.0` systems (Stages `0`–`25`) and executes **10 stages / 66 individually executable subphases** (Stages `26`–`34` plus justified addition **Stage 35**, scheduled before Stage `33` QA):

| Stage | Title | Subphases | Key Gaps Closed |
| --- | --- | --- | --- |
| **26** | Gameplay & Mission Architecture | `P26.1`–`P26.8` (`8`) | Mission phases, branching, vantage points, checkpoints/recovery, Ch. III Subarctic Fortress + Ch. IV linkage, Recon Drone & Intel DB |
| **27** | Career, Progression & Survival | `P27.1`–`P27.6` (`6`) | Profile v2, medals/ranks, perk/skill tree, equipment economy, localized injuries/bleeding/lives/medkits, career stats |
| **28** | Advanced Human AI & Tactical Combat | `P28.1`–`P28.7` (`7`) | Behavior trees, gadget/drone perception, suppress-and-flank, adaptive counter-snipers, `PhysicalBone3D` ragdolls + IK/warp, AI LOD |
| **29** | Wildlife & Living Ecosystem | `P29.1`–`P29.6` (`6`) | Multi-biome species, terrain-aligned locomotion, feeding/drinking/resting/fleeing, flocking/migration/predator-prey, human alarms, wildlife LOD |
| **30** | Realism & Contextual Asset Overhaul | `P30.1`–`P30.7` (`7`) | Blender `4.5.10` anatomical humans, biome/faction uniforms & gear, walkable interiors (lighthouse/bunker), biome flora, animations, PBR/ORM |
| **31** | Rendering & Performance Optimization | `P31.1`–`P31.8` (`8`) | `1%`/`0.1%` low telemetry, HLOD, `OccluderInstance3D` (Boreal `921 -> <= 700` draws), texture streaming, lighting/GI, scope/NVG/thermal opt, pooling, profiles |
| **32** | UX, Audio & Immersion | `P32.1`–`P32.7` (`7`) | UI/UX audit, weapon feel/feedback, spatial acoustics/occlusion, cinematics, intel briefings/debriefs, WCAG accessibility, polish |
| **35** | *(Added)* Co-Op Spotter v2 & Extensible Content | `P35.1`–`P35.2` (`2`) | Replicated 3D spotter avatar, synced weather/wind seed, ping wheel; data-driven mission variations & replay modifiers |
| **33** | Comprehensive QA & Production Validation | `P33.1`–`P33.8` (`8`) | `>= 95%` critical logic tests, ballistics/AI/progression/soak-leak/perf/security validation, zero P0/P1 defect closure |
| **34** | Release Engineering & Distribution | `P34.1`–`P34.7` (`7`) | Build audit, 5-platform validation, non-nested GitHub Actions standalone artifacts (fixing macOS nested ZIP), signing/manifests/docs |

---

## 2. Execution Order & Critical Path

1. **Foundation & World Loop:** `Stage 26` -> `Stage 27` & `Stage 28` -> `Stage 29`
2. **Realism & Performance:** `Stage 30` (Assets) -> `Stage 31` (Rendering & Optimization) -> `Stage 32` (UX, Audio & Immersion)
3. **Multiplayer & Extensibility:** `Stage 35` (`P35.1`–`P35.2`, executed prior to Stage 33 QA)
4. **Release Gates:** `Stage 33` (Comprehensive QA) -> `Stage 34` (Release Engineering & Distribution)

---

## 3. Budget & Calibration Framework

- **Historical Baseline (Stages 19–25):** `1.50 h–2.75 h` aggregate engineering effort (`0.60 h–1.00 h` elapsed) and `25k–36k` estimated tokens per subphase.
- **Complexity Tiers:** `XS` (`30–45 min`), `S` (`50–80 min`), `M` (`90–140 min`), `L` (`145–205 min`), `XL` (`210–270 min`), each with an explicit `15%–30%` uncertainty reserve.
- **Hard Budget Controls:** Review progress at `70%`, cut optional work at `85%`, hard stop at `100%` and report incomplete work rather than compromising correctness or silently raising caps.
- **Machine-Readable Source of Truth:** All `66` subphases (`P26.1`–`P35.2`), dependencies, complexity classes, estimates, and actuals are tracked in [SUBPHASE_TRACKER.json](file:///h:/sniper/SUBPHASE_TRACKER.json) and synchronized in [SUBPHASE_TRACKER.md](file:///h:/sniper/SUBPHASE_TRACKER.md).

---

## 4. Universal Acceptance Gates (Every Subphase)

1. `godot --headless --path game -- --run-tests` passes with `Failed=0` (baseline `613` + all new tests).
2. `python tools/validate_repo.py`, `validate_enhancement_tracker.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py` exit `0`.
3. Zero mocked, stubbed, or placeholder production features/assets; all new 3D assets authored in Blender `4.5.10 LTS` and SHA-256 registered in [assets/PROVENANCE.json](file:///h:/sniper/assets/PROVENANCE.json).
4. Performance guardrails preserved: Desktop `Medium`/`High` `>= 60 FPS` (`<= 800` draws on `Medium`), `Forward Mobile` `<= 250` draws & `<= 1.8 GB` RAM.
5. Append-only updates to [TODO.md](file:///h:/sniper/TODO.md) and [CHANGELOG.md](file:///h:/sniper/CHANGELOG.md) recording estimated vs. actual time, tokens, variance, and calibration lessons.
