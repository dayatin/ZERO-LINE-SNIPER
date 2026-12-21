# ZERO LINE — Changelog (Strictly Append-Only)

> **POLICY:** This file is **strictly append-only**. Never erase, delete, or overwrite historical entries. Append new entries chronologically at the bottom (or under new dated release/subphase sections without altering prior records).

---

## [Stage 0 — Subphase 0.1] — 2026-12-08
### Added
- Created `docs/REQUIREMENTS.md` (`DOC-REQ-001` v0.1.0) defining original IP identity (*Zero Line*), core pillars, 4 innovative sniper/world-simulation systems, and traceable `REQ-*` requirements across gameplay, 5-platform parity, engine governance, Blender-first 3D pipeline, adaptive performance, UI/UX, accessibility, CI/CD, and security.
- Created `docs/RISKS.md` (`DOC-RSK-001` v0.1.0) registering initial project risks (`RISK-001` through `RISK-010`) with severity and mitigations.
- Created `docs/DECISIONS.md` (`DOC-ADR-001` v0.1.0) with ADR template and foundational decisions (`ADR-001` through `ADR-005`).
- Created `SUBPHASE_TRACKER.md` mapping Stages 0–10 with dependencies, effort/token tracking columns, and approval gates.
- Created strictly append-only `TODO.md` with baseline Stage 0–10 backlog (`TODO-001` through `TODO-018`).
- Created strictly append-only `CHANGELOG.md`.
### Validated
- Automated Python validation verified all 6 deliverables: 52 unique `REQ-*` IDs, 10 unique `RISK-*` IDs, 5 unique `ADR-*` IDs, 18 unique `TODO-*` IDs, all 5 target platforms and core tool/governance terms covered, zero forbidden stub markers.

## [Stage 0 — Subphase 0.2] — 2026-12-08
### Added
- Created `docs/ENGINE_EVALUATION.md` (`DOC-ENG-001` v0.2.0) comparing Godot `4.7.2-stable`, O3DE, and Bevy across all 5 mandatory platforms, licensing, 3D/Blender workflow, and 16 GB RAM / Intel Arc iGPU ergonomics.
- Built isolated vertical-slice sniper POC under `poc/godot4-sniper-slice/` (`ballistics_solver.gd`, `sniper_poc.gd`, `wind_foliage.gdshader`, `sniper_poc.tscn`, `export_presets.cfg`, `run_exports.ps1`).
- Appended `ADR-006` to `docs/DECISIONS.md` locking Godot `4.7.2-stable` (typed GDScript + profiling-gated C++ GDExtension).
### Validated
- Installed Godot `4.7.2-stable` and 35 official export templates locally.
- Headless ballistics unit test suite passed (`exit 0`, 4/4 suites, `< 2 cm` zeroing error at 100 m / 300 m / 600 m, `0.718 m` crosswind drift at 600 m).
- Measured real GPU/RAM telemetry on Intel Arc 130T (`benchmark_results.json`, `benchmark_results_mobile.json`, `benchmark_results_standalone.json`), 3/3 target hits.
- Validated 5-platform exports (`Windows x86_64`, `Linux x86_64`, `macOS universal` with `ETC2/ASTC`, `Android ARM64` pack, `iOS ARM64` pack) and executed standalone `ZeroLinePOC.exe` locally (`exit 0`).

## [Stage 0 — Subphase 0.3] — 2026-12-08
### Added
- Created `docs/ARCHITECTURE.md` (`DOC-ARC-001` v0.3.0) defining the Godot `4.7.2-stable` shared core, 5-platform adapter interfaces, adaptive quality & shader pre-warming engine, data-driven schemas, and profiling-gated GDExtension boundary.
- Created `docs/GAME_DESIGN_DOCUMENT.md` (`DOC-GDD-001` v0.3.0) defining original IP (*Zero Line*), core tactical loop, 6-DOF ballistics/optics, 4 innovative simulation features, original weapon roster, 10-biome matrix, modes, and multi-device UX/accessibility.
- Created `docs/ART_BIBLE.md` (`DOC-ART-001` v0.3.0) defining ACES PBR calibration, ORM packing, LOD0–LOD3 triangle/draw-call/texture budgets per hardware tier, character/weapon rigging standards, 10-step Blender-first pipeline, and Visual QA rejection gates.
- Created `docs/TECH_STACK.md` (`DOC-STK-001` v0.3.0) locking engine, scripting, open-source 3D toolchain, testing, CI/CD, and App Store–compatible licensing policy.
- Promoted `ADR-005` to Accepted and appended `ADR-007` in `docs/DECISIONS.md`.
### Validated
- Automated Python validation verified all 4 new specifications (`exit 0`), confirming required sections, budgets, 5-platform/10-biome/tool coverage, and zero stub markers.

## [Stage 0 — Subphase 0.4] — 2026-12-08
### Added
- Initialized Git repository (`main`) with `.gitignore`, `.gitattributes`, `.editorconfig`, `LICENSE` (MIT), and root `README.md`.
- Scaffolded 47 canonical directories across `.agent/`, `.github/workflows/`, `docs/`, `game/`, `assets/`, `art-source/`, `tools/`, `tests/`, and `scripts/`.
- Initialized `assets/PROVENANCE.json` asset provenance & license manifest schema.
- Created `docs/CODEBASE_GUIDE.md`, `docs/USER_GUIDE.md`, `docs/TEST_STRATEGY.md`, `docs/PERFORMANCE.md`, `docs/SECURITY.md`, and `docs/RELEASE_NOTES.md`.
- Created reusable repository/documentation/provenance validator `tools/validate_repo.py`.
### Validated
- `python tools/validate_repo.py` passed (`exit 0`: 47 directories, 19 documents, valid `PROVENANCE.json`, zero tracked secrets or binaries `> 10 MB`).
- Created clean initial Git baseline commit on `main`.

## [Stage 0 — Subphase 0.5] — 2026-12-08
### Added
- Created root `AGENTS.md` constitution and 4 modular workspace rules under `.agent/rules/` (`engineering-standards.md`, `asset-pipeline-qa.md`, `cross-platform-governance.md`, `subphase-gate-protocol.md`).
- Created all 16 specialist agent definitions and ownership matrix (`.agent/agents/ROSTER.md`) preventing parallel write-path collisions.
- Created 4 native Antigravity skill runbooks (`.agent/skills/{subphase-execution,blender-asset-pipeline,godot-test-and-benchmark,multiplatform-export-qa}/SKILL.md`).
- Created `.agent/workflows/TASK_CONTRACT_TEMPLATE.md` and `.agent/workflows/PARALLEL_DELEGATION_PROTOCOL.md`.
- Extended `tools/validate_repo.py` to validate rule size caps (`< 24 KB`), all 16 specialist definitions, skill YAML frontmatter, and workflow contracts.
### Validated
- `python tools/validate_repo.py` passed (`exit 0`: 47 dirs, 20 docs, 5 rules, 16 specialist agents, 4 skills, `PROVENANCE.json`, Git hygiene).
- Committed cleanly on `main`.

## [Stage 0 — Subphase 0.6] — 2026-12-08
### Added
- Created `.github/workflows/ci.yml` running repo validation, security/license auditing, and Godot `4.7.2-stable` headless unit tests on `ubuntu-latest`.
- Created `.github/workflows/build-multiplatform.yml` with `workflow_dispatch` inputs (`target`: `all|windows|linux|macos|android|ios`, `configuration`: `development|release`, `project_path`) uploading 5 independent standalone platform artifacts with checksums, metadata, logs, and explicit `unsigned-validation` vs. `signed-release` status.
- Created `.github/PULL_REQUEST_TEMPLATE.md` and `.github/CODEOWNERS`.
- Created `scripts/package_artifact.py` (cross-platform `SHA256SUMS.txt` + `build-metadata.json` generator) and `tools/audit_security_licenses.py` (secret/license/YAML auditor).
- Extended `tools/validate_repo.py` to enforce CI workflow and packaging/audit script presence.
### Validated
- `python tools/validate_repo.py` (`exit 0`) and `python tools/audit_security_licenses.py` (`exit 0`, 110 files scanned, 0 secrets; negative test verified secret pattern detection).
- Executed `scripts/package_artifact.py` locally against Windows POC release build (`ZeroLinePOC.exe` + `.pck`), generating verified `SHA256SUMS.txt` and `build-metadata.json`.
- Committed cleanly on `main`.

## [Stage 0 — Subphase 0.7] — 2026-12-08
### Added
- Installed and verified **Blender `4.5.10 LTS`** portable on the Windows 11 / 16 GB RAM / Intel Arc 130T workstation.
- Created headless Blender Python (`bpy`) automation & QA suite: `tools/blender/validate_asset.py`, `tools/blender/render_preview.py`, `tools/blender/export_glb.py`, and `tools/blender/build_range_target_prop.py`.
- Authored Stage 0.7 end-to-end 10-step proof asset `prop_steel_target_v1` (`art-source/props/prop_steel_target_v1.blend`, studio preview render `prop_steel_target_v1_preview.png`, QA report `prop_steel_target_v1_qa.json`, exported `assets/props/prop_steel_target_v1.glb`, registered in `assets/PROVENANCE.json`).
- Created `tests/asset/test_asset_pipeline.py` (provenance + glTF 2.0 header + Godot `4.7.2-stable` headless import verification) and `scripts/validate_stage0.ps1` (unified Stage 0 sign-off runner).
### Validated
- Visual QA preview inspection caught and corrected a plate-pivot detachment and occluded center scoring ring before final export (`LOD0: 724 tris`, `LOD1: 316 tris`, `LOD2: 72 tris`, `COL: 12 tris`, 0 QA errors/warnings, Cycles CPU preview in `3.35 s` / `97 MB` peak RAM).
- `scripts/validate_stage0.ps1` passed all 4 suites (`exit 0`): repo structure/docs/agents, security/secrets/licenses, 3D asset pipeline + Godot `.glb` import, and Godot headless ballistics unit tests.
- Committed cleanly on `main`. **Stage 0 — Foundation complete (awaiting final user sign-off).**

## [Stage 1 — Subphase 1.1] — 2026-12-08
### Added
- Bootstrapped production Godot `4.7.2-stable` project in `game/` (`project.godot`, `export_presets.cfg`, `scenes/main.tscn`, `core/app_root.gd`).
- Implemented core services: `EventBus`, `ServiceRegistry`, `PoolManager`, `PerfTelemetry`, `ShaderPrewarmer`, and `TestHarness`.
- Implemented Five-Platform Abstraction Layer (`game/platform/contracts/` + `PlatformFactory` + `windows/`, `linux/`, `macos/`, `android/`, `ios/` adapters) covering 5-tier adaptive quality + hysteresis, SHA-256 atomic crash-safe save/load with `.bak` corruption recovery, OS lifecycle state machine, and haptics routing.
- Added automated test suites in `tests/unit/test_core_and_platform.gd` and `tests/integration/test_bootstrap_flow.gd`.
- Updated `.github/workflows/build-multiplatform.yml` default `project_path` to `game` and ignored `game/build/` in `.gitignore`.
### Validated
- Godot `4.7.2-stable` headless test run (`-- --run-tests`): `Passed=16 Failed=0` (`exit 0`, zero parser or script errors).
- Windowed Intel Arc 130T GPU smoke boot (`-- --smoke-boot`): `exit 0` (Vulkan 1.4.325 Forward+, auto-selected `Medium` balanced tier).
- Exported standalone `ZeroLine.exe` (`Windows Desktop`) and verified `-- --smoke-boot` (`exit 0`), packaged with `SHA256SUMS.txt` and `build-metadata.json`.
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 1 — Subphase 1.2] — 2026-12-08
### Added
- Implemented `InputAdapter` (`game/platform/contracts/input_adapter.gd`) with canonical tactical actions, automatic active-device & glyph-family switching (`kb_mouse`, `xbox`, `playstation`, `switch`, `touch`), radial gamepad deadzone + response curve, ADS sensitivity scaling, Hold vs. Toggle accessibility modes, touch/pinch gestures, and ADS-gated gyroscope sampling.
- Implemented `InputProfileManager` (`game/core/input_profile_manager.gd`) for programmatic `InputMap` defaults, conflict-free runtime rebinding, and atomic persistence via `StorageAdapter`.
- Implemented `TouchControlsOverlay` (`game/ui/touch_controls_overlay.gd`) with safe-area inset compliance, left virtual thumbstick, right touch-aim pad, two-finger pinch-to-zoom, and thumb-zone action buttons (`F9` desktop toggle in `AppRoot`).
- Added `tests/unit/test_input_adapter.gd` and `tests/integration/test_input_persistence.gd`; excluded `build/*` from `game/export_presets.cfg` packing.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=25 Failed=0` (`exit 0`, zero script errors).
- Windowed Intel Arc 130T GPU smoke boot and standalone `ZeroLine.exe -- --smoke-boot`: `exit 0`.
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 1 — Subphase 1.3] — 2026-12-08
### Added
- Implemented `PlayerController` (`game/characters/player_controller.gd`) with `CharacterBody3D` locomotion (walk, jog, sprint, crouch, prone crawl), dynamic capsule collider resizing, multi-ray overhead clearance checks, stamina/heart-rate/noise/silhouette coupling, and breath-hold stabilization.
- Implemented `PlayerCameraRig` (`game/cinematics/player_camera_rig.gd`) with Art Bible stance eye heights (`1.68 m / 1.10 m / 0.38 m`), pitch clamping, ADS FOV scaling, headbob/sway, FP/TP traversal toggle (`V`, auto-returning to FP on ADS), and anti-clipping raycast.
- Created `game/scenes/player_rig.tscn` and wired grounded traversal & vitals HUD into `AppRoot`, plus `toggle_camera_view` action in `InputProfileManager` and stance/vitals signals in `EventBus`.
- Upgraded `TestHarness` (`game/core/test_harness.gd`) for async `SceneTree` physics integration suites; added `tests/unit/test_locomotion_and_camera.gd` and `tests/integration/test_player_controller_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): all unit & real `PhysicsServer3D` integration suites passed (`exit 0`, zero errors).
- Exported standalone `ZeroLine.exe` (`Windows Desktop`) and verified `-- --smoke-boot` (`exit 0`).
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 1 — Subphase 1.4] — 2026-12-08
### Added
- Implemented `TraversalProbe` (`game/characters/traversal_probe.gd`) for multi-ray obstacle vaulting (`0.45–1.35 m`) and ledge mantling (`0.45–2.15 m`) with headroom & landing clearance validation.
- Implemented `ClimbableVolume` (`game/world/climbable_volume.gd`) for vertical climbing and clean top/bottom dismounts.
- Implemented `Interactable` (`game/gameplay/interactable.gd`) and `InteractionScanner` (`game/gameplay/interaction_scanner.gd`) for `2.6 m` eye-ray object interaction and HUD prompt updates.
- Added collision-safe directional leaning (`±0.38 m`, `±10°` roll) in `PlayerCameraRig` and integrated traversal + interaction into `PlayerController`, `EventBus`, `TouchControlsOverlay`, and `AppRoot`.
- Added `tests/unit/test_traversal_and_interact.gd` and `tests/integration/test_world_interaction_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=40 Failed=0` (`exit 0`, zero errors).
- Windowed Intel Arc 130T GPU smoke boot and standalone `ZeroLine.exe --smoke-boot`: `exit 0`.
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 1 — Subphase 1.5] — 2026-12-08
### Added
- Authored 3 new editable Blender `4.5.10 LTS` production assets via `tools/blender/build_{watchtower_asset,concrete_barrier_prop,range_bench_prop}.py`, exported `.glb`s (`env_watchtower_v1.glb`, `prop_concrete_barrier_v1.glb`, `prop_range_bench_v1.glb`), rendered previews, passed automated QA, and registered in `assets/PROVENANCE.json`.
- Created `scripts/sync_assets_to_game.py` (syncing canonical `assets/` into `.gitignore`d `game/assets/` across local & CI builds) and wired into `.github/workflows/{ci,build-multiplatform}.yml`.
- Built `game/scenes/proving_ground.tscn`, `game/world/proving_ground.gd`, and `game/world/glb_collider_helper.gd` integrating all 4 production Blender `.glb` assets, watchtower `ClimbableVolume`, `Interactable` Range Floodlight Switch (`SpotLight3D` target illumination), concrete barriers, and `100 m / 200 m / 300 m / 500 m` AR500 targets, mounted in `AppRoot`.
- Added `tests/integration/test_proving_ground_level.gd` and extended `tools/validate_repo.py`.
### Validated
- Visual QA preview inspection caught and fixed a coplanar corner rim overlap on `env_watchtower_v1` (`LOD0: 924 tris`).
- `python tests/asset/test_asset_pipeline.py` passed (`4` registered assets, `4` glTF 2.0 `.glb` files verified with Godot `4.7.2-stable` import).
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=43 Failed=0` (`exit 0`, zero errors).
- Windowed Intel Arc 130T GPU smoke boot and standalone `ZeroLine.exe --smoke-boot`: `exit 0`.
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 1 — Subphase 1.6] — 2026-12-08
### Added
- Created `tests/gameplay/test_stage1_e2e.gd` exercising the full Stage 1 playable loop (input, sprint/crouch/stance, barrier vault, watchtower climb + dismount, floodlight toggle, SHA-256 atomic save/reload) and registered in `TestHarness`.
- Added `--benchmark-stage1` telemetry harness to `game/core/app_root.gd` and created `scripts/validate_stage1.ps1` (unified Stage 1 QA, profiling, and 5-platform export script).
- Captured real Intel Arc 130T telemetry reports in `tests/performance/stage1_benchmark_{forward_plus,mobile,standalone}.json` and documented profiling findings in `docs/PERFORMANCE.md` and `docs/RISKS.md`.
### Validated
- `scripts/validate_stage1.ps1` passed all 6 steps (`exit 0`): repo/security/asset checks (`4/4` `.glb`s), Godot headless tests (`Passed=46 Failed=0`, zero errors), `Forward+` / `Mobile` / standalone `ZeroLine.exe` GPU benchmarks, 5-platform standalone exports (`Windows x64`, `Linux x64`, `macOS universal`, `Android` pack, `iOS` pack), and `SHA256SUMS.txt` + `build-metadata.json` packaging.
- **Stage 1 — Playable Foundation complete (awaiting user sign-off).**

## [Stage 2 — Subphase 2.1] — 2026-12-08
### Added
- Created versioned data-driven weapon & ammunition JSON schemas under `game/data/weapons/` (`MR-762 Talon`, `S-90 Whisper`, `P-9C Kestrel`) and `game/data/ammunition/` (`7.62 Match`, `7.62 AP`, `7.62 Subsonic`, `9mm Subsonic`).
- Implemented `AmmoSpec`, `AttachmentSpec`, `WeaponSpec`, `WeaponDatabase`, and `WeaponController` under `game/weapons/` with `+1` chamber/magazine accounting, bolt cycling, tactical vs. dry reloads, weapon slot switching, ammo cycling, recoil impulse/recovery, barrel obstruction raycast, and cover/prone bracing stability multipliers.
- Integrated weapon handling, recoil camera kick, haptics shot impulse, `switch_weapon`/`cycle_ammo`/`toggle_bipod` inputs, and HUD ammo/state readout across `PlayerController`, `PlayerCameraRig`, `InputProfileManager`, `EventBus`, and `AppRoot`.
- Added `tests/unit/test_weapon_architecture.gd` and `tests/integration/test_weapon_handling_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=53 Failed=0` (`exit 0`, zero errors).
- Exported standalone `ZeroLine.exe` (`data/*.json` verified packed inside `.pck`) and passed `--smoke-boot` (`exit 0`).
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 2 — Subphase 2.2] — 2026-12-08
### Added
- Created versioned optic JSON definitions under `game/data/optics/` (`optic_ffp_4_16`, `optic_ffp_1_8`, `optic_sfp_6_24`, `iron_sights`) and extended `WeaponDatabase`.
- Implemented `OpticSpec` and `OpticController` (`game/weapons/`) modeling FFP vs. SFP angular reticle scaling, cartridge-aware elevation zeroing (`100–1000 m`), `0.1 MIL` / `0.25 MOA` windage clicks, eye-box parallax shadow, zoom-compensated aim sensitivity, and sun glint intensity.
- Created `game/world/shaders/scope_lens.gdshader` and `ScopeOverlay` (`game/ui/scope_overlay.gd`) supporting both `FOV + Lens Shader` (`Medium`/`Low`/`Mobile-Battery`) and `SubViewport` PiP (`Ultra`/`High` tiers), integrated across `PlayerController`, `PlayerCameraRig`, `InputProfileManager`, `EventBus`, and `AppRoot`.
- Added `tests/unit/test_optics_and_zeroing.gd` and `tests/integration/test_optic_aiming_flow.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=60 Failed=0` (`exit 0`, zero errors) — unit tests caught and resolved an analytic time-of-flight drag denominator clamp bug in `OpticController.compute_zero_pitch_rad()`.
- Exported standalone `ZeroLine.exe` (`data/optics/*.json` + `scope_lens.gdshader` packed cleanly) and passed `--smoke-boot` (`exit 0`).
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 2 — Subphase 2.3] — 2026-12-08
### Added
- Implemented `WindField3D` (`game/ballistics/wind_field_3d.gd`) modeling baseline wind, altitude shear, gust modulation, and micro-climate `WindCorridor` zones.
- Implemented `BallisticsSolver` (`game/ballistics/ballistics_solver.gd`) with 4th-order Runge-Kutta (`RK4`), barometric altitude/temperature/humidity air density, G7 drag, `WindField3D` sampling, Spin Drift, Coriolis deflection, and exact RK4 zero-pitch solver (`< 2 cm` error from `100 m` to `1000 m`).
- Implemented `ProjectileManager` (`game/ballistics/projectile_manager.gd`) using `PoolManager` pooling, `4x` substeps/frame, swept raycasts, kinetic energy calculation, and clean `_exit_tree()` pool cleanup.
- Wired ballistics + wind corridors into `OpticController`, `PlayerController`, `ProvingGroundLevel` (`ValleyFunnel_200m` & `RidgeShear_400m`), `EventBus`, and `AppRoot` HUD; fixed `GlbColliderHelper` to hide Godot auto-generated `_COL` proxy meshes.
- Added `tests/unit/test_ballistics_and_wind.gd` and `tests/integration/test_live_shooting_range.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=66 Failed=0` (`exit 0`, zero ObjectDB leaks or errors), proving live zeroed hits on `SteelTarget_100m` and `SteelTarget_300m` (`prop_steel_target_v1.glb`).
- Exported standalone `ZeroLine.exe` and passed `--smoke-boot` (`exit 0`).
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 2 — Subphase 2.4] — 2026-12-08
### Added
- Created `game/data/ballistics/surface_materials.json` and `SurfaceMaterialTable` (`game/ballistics/surface_material_table.gd`) calibrating penetration RHA, grazing ricochet angles, velocity retention, and scatter across 9 surfaces.
- Implemented `TerminalBallistics` (`game/ballistics/terminal_ballistics.gd`) for shallow grazing ricochets, same-collider exit-ray barrier penetration, and post-penetration flight continuation inside `ProjectileManager`.
- Implemented `HitZoneTarget` (`game/gameplay/hit_zone_target.gd`) with `HEAD (3.0x)`, `VITAL_TORSO (1.5x)`, `TORSO (1.0x)`, `LIMB (0.65x)`, and `ARMOR_PLATE` RHA penetration checks (`7.62 AP` vs. `7.62 Subsonic`).
- Tagged `ProvingGroundLevel` terrain/cover/bench/targets and added `projectile_penetrated`, `projectile_ricocheted`, and `hit_zone_damaged` signals on `EventBus` + HUD readout in `AppRoot`.
- Added `tests/unit/test_terminal_ballistics.gd` and `tests/integration/test_penetration_and_ricochet_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=73 Failed=0` (`exit 0`, zero errors) verifying `7.62 AP` wood penetration into `HitZoneTarget`, `7.62 Subsonic` thick-wood stop, `10°` concrete ricochet, and armor plate defeat.
- Exported standalone `ZeroLine.exe` (`surface_materials.json` packed) and passed `--smoke-boot` (`exit 0`).
- `python tools/validate_repo.py` and `python tools/audit_security_licenses.py` passed (`exit 0`).

## [Stage 2 — Subphase 2.5] — 2026-12-08
### Added
- Authored headless Blender `4.5.10 LTS` production generators `tools/blender/build_mr762_talon_weapon.py` and `tools/blender/build_p9c_kestrel_weapon.py`, producing editable `.blend` sources and glTF 2.0 `.glb` exports (`wpn_mr762_talon_v1.glb` at `1,148` LOD0 tris / `68` LOD1 tris; `wpn_p9c_kestrel_v1.glb` at `164` LOD0 tris / `40` LOD1 tris) with articulated child parts and calibrated ACES PBR materials; registered both in `assets/PROVENANCE.json` (`6/6` registered assets).
- Implemented `WeaponViewmodelRig` (`game/weapons/weapon_viewmodel_rig.gd`) and integrated into `PlayerController` + `AppRoot` (`res://weapons/weapon_viewmodel_rig.gd`), driving first-person ADS/hipfire pose blending, magnified optic hide gate, recoil kickback, breath/walk sway, bolt handle lift/pull/return, magazine drop/re-seat, bipod fold/deploy, pistol slide blowback, and wall barrel-obstruction retraction.
- Improved `tools/blender/render_preview.py` floor elevation and compact-weapon light energy scaling after Visual QA studio inspection caught submerged grips and tight-radius overexposure.
- Added `tests/integration/test_weapon_viewmodel_rig.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=78 Failed=0` (`exit 0`, zero errors or ObjectDB leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot` (`Vulkan 1.4.325 Forward+`) and standalone `ZeroLine.exe -- --smoke-boot` passed (`exit 0`, both weapon `.glb`s verified packed).
- `python tools/validate_repo.py`, `python tools/audit_security_licenses.py`, and `python tests/asset/test_asset_pipeline.py` (`6/6` assets) all passed (`exit 0`).

## [Stage 2 — Subphase 2.6] — 2026-12-08
### Added
- Implemented `ImpactVfxManager` (`game/vfx/impact_vfx_manager.gd`) using `PoolManager`-pooled `CPUParticles3D` bursts and `ShaderPrewarmer`-registered materials routing `ar500_steel`/`armor_plate` -> `metal_sparks`, `concrete` -> `concrete_dust`, `wood` -> `wood_splinters`, `soil` -> `soil_plume`, `glass` -> `glass_shards`, plus `muzzle_suppressed` vs. `muzzle_unsuppressed` flashes.
- Implemented `ProceduralAudioBank` (`game/audio/procedural_audio_bank.gd`) synthesizing 11 16-bit 44.1 kHz mono `AudioStreamWAV` clips (`gunshot_suppressed`, `gunshot_unsuppressed`, `pistol_suppressed`, `supersonic_crack`, `subsonic_whiz`, `impact_steel`, `impact_concrete`, `impact_wood`, `impact_soil`, `bolt_action`, `reload_click`).
- Implemented `AcousticBallisticsController` (`game/audio/acoustic_ballistics_controller.gd`) modeling speed-of-sound propagation delay (`distance / 343.0 m/s`), supersonic crack preceding muzzle blast report, subsonic crack suppression, `-14 dB` suppressor attenuation, weapon Foley clicks, and delayed downrange impact echoes across 16 pooled `AudioStreamPlayer3D` + 6 `AudioStreamPlayer` voices.
- Added `impact_vfx_spawned` and `acoustic_event_triggered` signals on `EventBus`, wired into `ProvingGroundLevel`, `PlayerController`, and `AppRoot` HUD telemetry.
- Added `tests/unit/test_acoustic_ballistics_and_vfx.gd` and `tests/integration/test_impact_vfx_and_audio_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=86 Failed=0` (`exit 0`, zero errors or ObjectDB leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot` and standalone `ZeroLine.exe -- --smoke-boot` passed (`exit 0`).
- `python tools/validate_repo.py`, `python tools/audit_security_licenses.py`, and `python tests/asset/test_asset_pipeline.py` passed (`exit 0`).

## [Stage 2 — Subphase 2.7] — 2026-12-08
### Added
- Added Stage 2 End-to-End Sniper Gameplay regression suite `tests/gameplay/test_stage2_e2e.gd` verifying full integrated loop (`WeaponViewmodelRig` + Prone/Bipod + `ScopeOverlay` hide gate + 300 m zero + windage clicks + bolt cycle + `SteelTarget_300m` RK4 wind hit + `metal_sparks` VFX + speed-of-sound delayed `impact_steel` echo + `7.62 AP` armor defeat + `P9C Kestrel` swap/blowback).
- Added `--benchmark-stage2` and `--no-vsync` profiling support to `AppRoot` (`game/core/app_root.gd`) plus full 6-step automation gate `scripts/validate_stage2.ps1` (registered in `tools/validate_repo.py`).
- Updated `docs/PERFORMANCE.md` (§1.6 Stage 2.7 Intel Arc 130T benchmarks) and `docs/RISKS.md` (`RISK-002` mitigated, `RISK-007` partially mitigated).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=90 Failed=0` (`exit 0`, zero errors or ObjectDB/RID leaks).
- Intel Arc `130T` GPU benchmarks (`tests/performance/stage2_benchmark_*.json`): uncapped `--no-vsync` `Forward+` achieved **`647.8 FPS`** (`1.54 ms` avg, `2.41 ms` p99, `61.0 MB` peak RAM, `108` draw calls) on `Medium` tier; VSync `Forward+` (`31.8 FPS`, `60.6 MB` peak RAM); `Forward Mobile` (`31.6 FPS`, `45` draw calls, `59.5 MB` peak RAM); standalone `ZeroLine.exe` (`32.2 FPS`, `83.33 ms` p99).
- Verified 5-platform exports (`dist/stage2/{windows,linux,macos,android,ios}`) + `SHA256SUMS.txt` + `build-metadata.json`; `validate_repo.py`, `audit_security_licenses.py`, and `test_asset_pipeline.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.1] — 2026-12-08
### Added
- Created `docs/CHARACTER_PIPELINE.md` (`DOC-CHR-001`) specifying `1.80 m` stature / `1.68 m` eye height anatomical metrics, 27-bone `SkeletonProfileHumanoid` + socket hierarchy (`WeaponMount_R`, `BackSlingMount`), `<= 4` bone influences per vertex rule, and LOD/hit-zone bindings.
- Extended `tools/blender/validate_asset.py` with `--require-humanoid-rig` skeletal/skin-weight verification and updated `tools/blender/export_glb.py` for clean glTF 2.0 skinning/animation export (`export_skins=True`, `export_all_influences=False`, `export_animations=True`).
- Authored `tools/blender/build_humanoid_rig_spec.py` generating `art-source/characters/chr_humanoid_ref_v1.blend` and `assets/characters/chr_humanoid_ref_v1.glb` (`836` LOD0 tris, `488` LOD1 tris, `27` bones, `max_vertex_influences=1`, `0` unskinned/unnormalized vertices, `PASS`); registered in `assets/PROVENANCE.json` (`7/7` assets).
- Implemented `HumanoidRigSpec` (`game/characters/humanoid_rig_spec.gd`) and `tests/integration/test_character_rig_spec.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=92 Failed=0` (`exit 0`, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`7/7` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.2] — 2026-12-08
### Added
- Created `tools/blender/build_operator_sniper_character.py` producing `art-source/characters/chr_operator_sniper_v1.blend` and `assets/characters/chr_operator_sniper_v1.glb` (`996` LOD0 / `708` LOD1 / `360` LOD2 tris, `12` COL tris, 6 ACES PBR materials, 27 `SkeletonProfileHumanoid` bones, `PASS`).
- Created `tools/blender/build_enemy_rifleman_character.py` producing `art-source/characters/chr_enemy_rifleman_v1.blend` and `assets/characters/chr_enemy_rifleman_v1.glb` (`900` LOD0 / `612` LOD1 / `360` LOD2 tris, `12` COL tris, 6 ACES PBR materials, 27 `SkeletonProfileHumanoid` bones, `PASS`).
- Registered both characters in `assets/PROVENANCE.json` (`9/9` registered assets) and `tools/validate_repo.py`, synced via `scripts/sync_assets_to_game.py`, and visually verified Cycles previews (`art-source/characters/previews/chr_{operator_sniper,enemy_rifleman}_v1_preview.png`).
- Added `tests/integration/test_production_character_models.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=94 Failed=0` (`exit 0`, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`9/9` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.3] — 2026-12-08
### Added
- Upgraded `tools/blender/build_humanoid_rig_spec.py` with `apply_smooth_joint_blending` (smooth `<= 2`-bone joint falloff, normalized sums `1.0`) and origin-aligned transform bake, rebuilding `chr_operator_sniper_v1`, `chr_enemy_rifleman_v1`, and `chr_humanoid_ref_v1`.
- Created `tools/blender/validate_rig_rom.py` testing `T_POSE`, `CROUCH_AIM`, `PRONE_AIM`, and `VAULT_STRIDE` depsgraph mesh deformation (`max_edge_stretch=1.058`, `min_edge_compress=0.882`, `invalid_vertices=0`, `PASS`) and rendering `CROUCH_AIM` Cycles previews.
- Implemented `CharacterVisualRig` (`game/characters/character_visual_rig.gd`) supporting `Skeleton3D` LOD0/1/2 switching (`< 25m / 25–75m / >= 75m`), `BoneAttachment3D` weapon mounting (`WeaponMount_R`, `BackSlingMount`), bone-attached `HitZoneTarget` evaluation (`Head 3.0x`, `Chest Armor`), procedural stance/aim posing, and `PlayerController` 1st/3rd-person integration.
- Added `tests/integration/test_skeleton_deformation_and_attachments.gd` (registered in `TestHarness` and `validate_repo.py`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=99 Failed=0` (`exit 0`, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`character_visual_rig.gdc` verified packed), `test_asset_pipeline.py` (`9/9` assets), `validate_repo.py`, and `audit_security_licenses.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.4] — 2026-12-08
### Added
- Created `tools/blender/build_humanoid_locomotion_anims.py` producing `art-source/characters/chr_humanoid_anims_v1.blend` and `assets/characters/chr_humanoid_anims_v1.glb` with 8 cyclic NLA tracks (`Idle_Standing`, `Walk_Fwd`, `Sprint_Fwd`, `Crouch_Idle`, `Crouch_Walk`, `Prone_Idle`, `Prone_Crawl`, `Aim_Rifle_Idle`); registered in `assets/PROVENANCE.json` (`10/10` assets) and `tools/validate_repo.py`.
- Implemented `LocomotionAnimController` (`game/characters/locomotion_anim_controller.gd`) rebinding NLA animation tracks dynamically onto character `Skeleton3D` instances and driving an `AnimationNodeStateMachine` + `AnimationNodeBlendSpace1D` speed/stance state graph (`StandingLocomotion`, `CrouchLocomotion`, `ProneLocomotion`, `AimRifle`, `VaultClimb`).
- Integrated `LocomotionAnimController` into `CharacterVisualRig` (`game/characters/character_visual_rig.gd`) and `PlayerController` (`game/characters/player_controller.gd`).
- Added `tests/integration/test_locomotion_state_machine.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=103 Failed=0` (`exit 0`, zero errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`chr_humanoid_anims_v1.glb` & `locomotion_anim_controller.gdc` verified packed), `test_asset_pipeline.py` (`10/10` assets), `validate_repo.py`, and `audit_security_licenses.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.5] — 2026-12-08
### Added
- Implemented `FullBodyIKSolver` (`game/characters/full_body_ik_solver.gd`) performing downward physics foot raycasts, pelvis drop compensation, analytic two-bone thigh/knee flexion, slope ankle tilt alignment, and distributed upper-body aim pitch/yaw look-at.
- Implemented `MotionWarper` (`game/characters/motion_warper.gd`) driving Hermite-smooth vault/mantle arcs with obstacle-normal yaw alignment and ladder climbing XZ anchor blending inside `PlayerController`.
- Wired `FullBodyIKSolver` into `CharacterVisualRig` (`game/characters/character_visual_rig.gd`).
- Added `tests/integration/test_ik_and_motion_warping.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=107 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`full_body_ik_solver.gdc` & `motion_warper.gdc` verified packed), `test_asset_pipeline.py` (`10/10` assets), `validate_repo.py`, and `audit_security_licenses.py` all passed (`exit 0`).

## [Stage 3 — Subphase 3.6] — 2026-12-08
### Added
- Authored ARKit facial shape keys (`Basis`, `eyeBlinkLeft`, `eyeBlinkRight`, `jawOpen`) in `tools/blender/build_humanoid_rig_spec.py` and enabled `export_morph=True` in `tools/blender/export_glb.py`, re-exporting `chr_operator_sniper_v1.glb`, `chr_enemy_rifleman_v1.glb`, and `chr_humanoid_ref_v1.glb`.
- Implemented `CharacterDamageReactor` (`game/characters/character_damage_reactor.gd`) driving periodic eye blinks, breath-hold jaw tension, non-lethal directional impact flinches, and lethal skeletal collapse (floor drop, eye closure, `WeaponMount_R` unequip), wired to live skeletal `HeadHitBody`/`ChestHitBody` `HitZoneTarget`s in `CharacterVisualRig`.
- Added Stage 3 E2E test `tests/gameplay/test_stage3_e2e.gd`, `--benchmark-stage3` in `AppRoot`, and automation gate `scripts/validate_stage3.ps1` (registered in `tools/validate_repo.py`).
- Updated `docs/PERFORMANCE.md` (§1.7 Stage 3 Intel Arc 130T telemetry) and `docs/RISKS.md` (`RISK-003` mitigated).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=110 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU benchmarks (`tests/performance/stage3_benchmark_*.json`): uncapped `--no-vsync` `Forward+` achieved **`667.1 FPS`** (`1.50 ms` avg, `1.52 ms` p99, `62.8 MB` peak RAM, `137` draw calls) on `Medium` tier; VSync `Forward+` (`32.4 FPS`, `57.35 ms` p99); `Forward Mobile` (`32.4 FPS`, `39.08 ms` p99, `46` draw calls, `54.9 MB` peak RAM); standalone `ZeroLine.exe` (`32.2 FPS`, `68.27 ms` p99).
- Verified 5-platform exports (`dist/stage3/{windows,linux,macos,android,ios}`) + `SHA256SUMS.txt` + `build-metadata.json`; `validate_repo.py`, `audit_security_licenses.py`, and `test_asset_pipeline.py` (`10/10` assets) all passed (`exit 0`).

## [Stage 4 — Subphase 4.1] — 2026-12-08
### Added
- Created multi-biome JSON configs (`game/data/biomes/{boreal_alpine,arid_canyon,subarctic_snow}.json`), `TerrainBiomeSpec` (`game/world/terrain_biome_spec.gd`), slope/altitude splat shader `game/world/shaders/terrain_biome_splat.gdshader`, and `TerrainChunkBuilder` (`game/world/terrain_chunk_builder.gd`) building synchronized `ArrayMesh` + `HeightMapShape3D` physics terrain chunks.
- Created Blender `4.5.10 LTS` modular biome kit generators `tools/blender/build_boulder_cluster_asset.py` (`env_boulder_cluster_v1`, `1,120` LOD0 tris, `PASS`) and `tools/blender/build_cliff_modular_asset.py` (`env_cliff_modular_asset.py` / `env_cliff_modular_v1`, `792` LOD0 tris, `PASS`); verified Cycles previews, registered in `assets/PROVENANCE.json` (`12/12` assets) & `tools/validate_repo.py`, and synced to `game/assets/`.
- Added `tests/unit/test_terrain_pipeline.gd` and `tests/integration/test_terrain_and_biome_kit_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=117 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`terrain_chunk_builder.gdc`, `terrain_biome_spec.gdc`, & biome `.glb`s verified packed), `test_asset_pipeline.py` (`12/12` assets), `validate_repo.py`, and `audit_security_licenses.py` all passed (`exit 0`).

## [Stage 4 — Subphase 4.2] — 2026-12-08
### Added
- Created Blender `4.5.10 LTS` generators `tools/blender/build_field_outpost_asset.py` (`env_field_outpost_v1`, `264` LOD0 tris, `PASS`), `tools/blender/build_radar_dish_asset.py` (`env_radar_dish_v1`, `276` LOD0 tris, `PASS`), and `tools/blender/build_pine_tree_asset.py` (`prop_pine_tree_v1`, `220` LOD0 tris, `PASS`); rendered & visually QA-checked Cycles studio previews, exported `.glb`s to `assets/{environments,props}/`, registered in `assets/PROVENANCE.json` (`15/15` verified assets) & `tools/validate_repo.py`, and synced via `scripts/sync_assets_to_game.py`.
- Added smoothstep pad leveling `TerrainChunkBuilder.add_flat_pad()` (`game/world/terrain_chunk_builder.gd`).
- Implemented `BorealOutpostLevel` (`game/world/boreal_outpost_level.gd`, `game/scenes/boreal_outpost.tscn`) with `256m x 256m` `boreal_alpine` terrain, `BallisticsSolver` atmosphere (`1650 m`, `6.0°C`, `52%` RH) + `AlpineGap_70m` wind corridor, all 5 environment/prop kits (`env_field_outpost_v1`, `env_radar_dish_v1`, `env_cliff_modular_v1`, `env_boulder_cluster_v1`, `prop_pine_tree_v1`), shatterable `OutpostWindowGlass` (`glass` penetration & `glass_shards` VFX), `OutpostCommsInteractable` & `RadarControlConsole` objectives, and patrolling `CharacterVisualRig` enemy rifleman.
- Added `tests/integration/test_boreal_outpost_environment.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=120 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`15/15` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 4 — Subphase 4.3] — 2026-12-08
### Added
- Created Blender `4.5.10 LTS` PBR material generator & baker `tools/blender/build_pbr_material_library.py` producing 6 editable seamless procedural shader `.blend` sources (`art-source/materials/mat_{boreal_soil,granite_rock,arid_sandstone,alpine_snow,cast_concrete,brushed_gunmetal}.blend`), Cycles shader-ball previews, QA reports, and 18 `512x512` tileable PNG maps (`_albedo.png`, `_orm.png`, `_normal.png`) under `assets/textures/materials/`.
- Registered all 18 PBR texture maps in `assets/PROVENANCE.json` (`33/33` registered assets) & `tools/validate_repo.py`; upgraded `tests/asset/test_asset_pipeline.py` to verify PNG headers and headless Godot `.png` `.import` metadata generation.
- Implemented `PbrMaterialLibrary` (`game/world/pbr_material_library.gd`, `game/data/materials/pbr_library.json`) with calibrated ORM channel routing (`R=AO, G=Roughness, B=Metallic`), `StandardMaterial3D` caching, and static pixel-calibration validators.
- Upgraded `game/world/shaders/terrain_biome_splat.gdshader` and `TerrainChunkBuilder` (`game/world/terrain_chunk_builder.gd`) to bind all 9 biome layer textures (`ground`/`rock`/`peak` × `albedo`/`orm`/`normal`) automatically per biome.
- Added `tests/unit/test_pbr_material_library.gd` and `tests/integration/test_pbr_terrain_and_materials.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=125 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- `python tests/asset/test_asset_pipeline.py`: `ASSET PIPELINE TEST PASSED: 33 registered asset(s), 15 glTF 2.0 .glb and 18 PNG PBR texture(s) verified with Godot 4.7.2-stable import.`
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 4 — Subphase 4.4] — 2026-12-08
### Added
- Created data-driven weather presets `game/data/weather/weather_states.json` (`clear_day`, `overcast_mist`, `heavy_rain`, `alpine_blizzard`, `desert_haze`) and `AtmosphereController` (`game/world/atmosphere_controller.gd`) synchronizing `24 h` solar/lunar arcs (horizon-safe shadow pitch), Kelvin sky/fog grading, pooled `CPUParticles3D` rain/snow precipitation, `BallisticsSolver` air-density shifts, `WindField3D` gusts, `visibility_factor`, `acoustic_masking_factor`, and `solar_glint_multiplier`.
- Extended `EventBus` (`game/core/event_bus.gd`) with `weather_changed` and `time_of_day_changed` signals and integrated `AtmosphereController` into `BorealOutpostLevel` (`game/world/boreal_outpost_level.gd`, `ServiceRegistry`, `warmup_materials`).
- Added `tests/unit/test_atmosphere_and_weather.gd` and `tests/integration/test_dynamic_weather_and_lighting.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=131 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`33/33` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 4 — Subphase 4.5] — 2026-12-08
### Added
- Created Blender `4.5.10 LTS` builders `tools/blender/build_grass_clump_asset.py` (`prop_grass_clump_v1`, `54` LOD0 tris, `PASS`) and `tools/blender/build_wildlife_crow_asset.py` (`prop_wildlife_crow_v1`, `96` LOD0 tris, `PASS`; detached wing gaps resolved after Visual QA render review); registered in `assets/PROVENANCE.json` (`35/35` assets) & `tools/validate_repo.py` and synced via `scripts/sync_assets_to_game.py`.
- Implemented `FoliageField` (`game/world/foliage_field.gd`) & `game/world/shaders/foliage_wind_sway.gdshader` rendering terrain-grounded `MultiMeshInstance3D` grass clumps deflected dynamically by `WindField3D` velocity and radial actor trample compression.
- Implemented `ForensicTraceManager` (`game/world/forensic_trace_manager.gd`) pooling footprints (4x decay in `heavy_rain`/`alpine_blizzard`), brass casings, and projectile impact scars in `PoolManager` with spatial `query_traces_near()` queries for Stage 5 AI.
- Implemented `WildlifeFlockController` (`game/world/wildlife_flock_controller.gd`) spawning boreal raven flocks that launch into ascending spiral flight on nearby unsuppressed gunshots (`<= 135 m`) or sprint noise.
- Extended `EventBus` (`wildlife_alarm_triggered`, `forensic_trace_recorded`), wired all three subsystems into `BorealOutpostLevel`, and added `tests/unit/test_forensic_traces_and_wildlife.gd` + `tests/integration/test_vegetation_and_persistent_details.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=137 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 4 — Subphase 4.6] — 2026-12-08
### Added
- Implemented `WorldLodAndStreamingController` (`game/world/world_lod_and_streaming.gd`) driving distance `LOD0`/`LOD1`/`LOD2` switching across `.glb` environment/prop assets, hysteresis sector streaming (`load_radius_m < unload_radius_m`), single-draw batched HLOD proxies, and `QualityAdapter` tier scaling (`1.35x` Ultra down to `0.45x` Mobile-Battery).
- Extended `FoliageField` (`visibility_range_end` tier culling) and `AtmosphereController` (precipitation count & `Mobile-Battery` shadow toggles), and integrated `WorldLodAndStreamingController` into `BorealOutpostLevel`.
- Extended `AppRoot` (`game/core/app_root.gd`) with `--benchmark-stage4` targeting live `BorealOutpostLevel`, added `tests/unit/test_world_streaming_and_hlod.gd` & `tests/gameplay/test_stage4_e2e.gd` (registered in `TestHarness`), and added `scripts/validate_stage4.ps1` (registered in `tools/validate_repo.py`).
- Updated `docs/PERFORMANCE.md` (§1.8 Stage 4 Intel Arc `130T` telemetry) and `docs/RISKS.md` (`RISK-004` partially mitigated).
### Validated
- `scripts/validate_stage4.ps1` passed all 6 Stage 4 QA gates (`exit 0`): `Passed=142 Failed=0` (zero warnings, zero errors, zero ObjectDB/RID leaks), `test_asset_pipeline.py` (`35/35` registered assets), `validate_repo.py`, and `audit_security_licenses.py`.
- Intel Arc `130T` GPU benchmarks (`tests/performance/stage4_benchmark_*.json`): uncapped `--no-vsync` `Forward+` achieved **`474.7 FPS`** (`2.11 ms` avg, `3.03 ms` p99, `80.2 MB` peak RAM, `186` draw calls) on `Medium` tier; VSync `Forward+` (`31.5 FPS`, `84.3 MB` peak RAM); `Forward Mobile` (`31.8 FPS`, `53` draw calls, `77.3 MB` peak RAM); standalone `ZeroLine.exe` (`31.9 FPS`, `192` draw calls).
- Verified 5-platform exports (`dist/stage4/{windows,linux,macos,android,ios}`) + `SHA256SUMS.txt` + `build-metadata.json`.

## [Stage 5 — Subphase 5.1] — 2026-12-08
### Added
- Implemented `TacticalNavManager` (`game/ai/tactical_nav_manager.gd`) baking synchronized `NavigationMesh` colliders via `NavigationServer3D` (`cell_size = 0.25 m`, `cell_height = 0.25 m`, `agent_radius = 0.25 m`) for seamless outdoor-to-bunker doorway navigation and `NavigationObstacle3D` dynamic steering avoidance.
- Implemented `TacticalCoverGraph` (`game/ai/tactical_cover_graph.gd`) providing threat-relative shelter evaluation, `PhysicsServer3D` crouch-eye occlusion checks, flank invalidation, and exclusive NPC reservation locks.
- Integrated `TacticalNavManager` and `TacticalCoverGraph` into `BorealOutpostLevel` (`game/world/boreal_outpost_level.gd`, `ServiceRegistry`), and added `tests/unit/test_tactical_cover_graph.gd` + `tests/integration/test_navigation_and_cover_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=148 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 5 — Subphase 5.2] — 2026-12-08
### Added
- Implemented `StealthCamouflageEvaluator` (`game/ai/stealth_camouflage_evaluator.gd`), `VisionPerceptionSensor` (`game/ai/vision_perception_sensor.gd`), and `AcousticPerceptionSensor` (`game/ai/acoustic_perception_sensor.gd`) delivering continuous camo/stance/weather/foliage visibility, physics-raycast vision cones with transparent glass penetration & glint detection, `343 m/s` supersonic-crack vs. muzzle-report arrival separation, storm acoustic masking, wildlife alarms, and progressive repeat-shot triangulation (`42° -> 26° -> 10°`).
- Extended `EventBus` (`ai_perception_event`) and added `tests/unit/test_perception_models.gd` + `tests/integration/test_multi_modal_perception_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=154 Failed=0` (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 5 — Subphase 5.3] — 2026-12-08
### Added
- Implemented `AiMemoryBlackboard` (`game/ai/ai_memory_blackboard.gd`), 7-state `AiCognitiveStateMachine` (`game/ai/ai_cognitive_state_machine.gd` handling `Unaware` through `Suppressed` and `Retreating` with dwell hysteresis), and runnable `TacticalNpcAgent` (`game/ai/tactical_npc_agent.gd`) integrating `CharacterVisualRig`, multi-modal perception, navmesh movement, cover reservations, and lethal cover release.
- Hardened `TacticalNavManager` (`game/ai/tactical_nav_manager.gd`) post-bake `NavigationRegion3D` assignment & `ensure_map_synced()` across `process_frame` + `physics_frame` for deterministic `NavigationServer3D` synchronization.
- Extended `EventBus` (`ai_state_changed`) and added `tests/unit/test_cognitive_fsm_and_memory.gd` + `tests/integration/test_npc_investigation_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=159 Failed=0` across consecutive runs (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 5 — Subphase 5.4] — 2026-12-08
### Added
- Implemented `SquadCoordinator` (`game/ai/squad_coordinator.gd`) with `PATROL`, `RADIO_OPERATOR`, and `COUNTER_SNIPER` roles, `28 m` vocal vs. `220 m` radio relay disrupted upon `RADIO_OPERATOR` elimination, split `OVERWATCH`/`SUPPRESS` + lateral `FLANK` role assignments, casualty check-in alerts, and tactical smoke deployment.
- Implemented `CounterSniperController` (`game/ai/counter_sniper_controller.gd`) calculating gravity drop and wind-lead compensated launch vectors and firing live `ProjectileManager` rounds against suspected sniper positions.
- Extended `VisionPerceptionSensor` (`game/ai/vision_perception_sensor.gd`) with `smoke_volumes` LOS occlusion (`smoke_occluded`), wired squad goals & counter-sniper execution into `TacticalNpcAgent` (`game/ai/tactical_npc_agent.gd`), and added `squad_order_issued` + `smoke_screen_deployed` signals to `EventBus` (`game/core/event_bus.gd`).
- Added `tests/unit/test_squad_tactics_and_counter_sniper.gd` and `tests/integration/test_squad_coordination_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=164 Failed=0` across consecutive runs (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 5 — Subphase 5.5] — 2026-12-08
### Added
- Implemented `ForensicDiscoverySensor` (`game/ai/forensic_discovery_sensor.gd`) scanning deduplicated footprints (with trail direction extrapolation), brass casings, bullet scars, and LOS-checked downed squadmates within weather-scaled visibility radii.
- Extended `AiMemoryBlackboard` (`game/ai/ai_memory_blackboard.gd`) and `AiCognitiveStateMachine` (`game/ai/ai_cognitive_state_machine.gd`) with morale shocks, leadership-boosted stabilization, and `RETREATING` rally hysteresis (`<= 0.22` retreat, `>= 0.48` rally).
- Connected `SquadCoordinator` (`game/ai/squad_coordinator.gd`) & `TacticalNpcAgent` (`game/ai/tactical_npc_agent.gd`) to `EventBus` wildlife alarms (`wildlife_alarm_triggered`), weather/time living-world patrol schedules (`day_patrol`, `shelter_storm`, `night_watch`), forensic squad relays, and smoke-screened rally retreat routes (`ai_forensic_discovered`, `ai_morale_changed`, `world_schedule_shifted`).
- Added `tests/unit/test_forensic_discovery_and_morale.gd` and `tests/integration/test_living_world_reactions_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=171 Failed=0` across consecutive runs (`exit 0`, zero warnings, zero errors, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 5 — Subphase 5.6] — 2026-12-08 (Stage 5 NPC AI & World Simulation Complete)
### Added
- Implemented `AiLodScheduler` (`game/ai/ai_lod_scheduler.gd`) providing staggered distance-tiered updates (`Close <=55m` `1x`, `Mid 55–125m` `4x`, `Far >125m` `15x`) with delta conservation, quality-tier radius scaling, and `COMBAT`/`SUPPRESSED` promotion.
- Added `--benchmark-stage5` mode in `AppRoot` (`game/core/app_root.gd`), automated `scripts/validate_stage5.ps1`, unit tests (`tests/unit/test_ai_lod_scheduler.gd`), and full-stack Stage 5 E2E validation (`tests/gameplay/test_stage5_e2e.gd`, registered in `TestHarness`).
- Updated `docs/PERFORMANCE.md` (Section `1.9` Stage 5.6 telemetry) and `docs/RISKS.md` (`RISK-004`, `RISK-008`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=177 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage5` across 12 live AI NPCs): `Forward+` `--no-vsync` achieved **`446.0 FPS`** (`2.24 ms` avg, `3.33 ms` p99, `0.837 ms` avg AI step, `8,727` ticks saved by AI LOD, `91.5 MB` peak RAM); `Forward Mobile` held **`143` draw calls** & `83.5 MB` peak RAM; standalone `ZeroLine.exe` (`32.2 FPS` VSync, `1.264 ms` AI step) and 5-platform `dist/stage5/` exports + `SHA256SUMS.txt` passed cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 6 — Subphase 6.1] — 2026-12-08
### Added
- Implemented `ObjectiveSpec` (`game/gameplay/objective_spec.gd`), `MissionSpec` (`game/gameplay/mission_spec.gd`), strict JSON loader `MissionDatabase` (`game/gameplay/mission_database.gd`), and `MissionManager` (`game/gameplay/mission_manager.gd`) supporting primary/secondary/bonus objective graphs, `EXFIL_READY` dependency unlocking without optional-fail soft-locks, Ghost vs. Combat grading, and regional consequence flags.
- Authored `game/data/missions/op_frostline_relay.json` integrated with `BorealOutpostLevel` (`ObjectiveRadarDish_HitZone`, `OutpostCommsInteractable`, HVT eliminations, and West Ridge exfiltration).
- Added `ai_eliminated` & `mission_*` signals to `EventBus` (`game/core/event_bus.gd`) + `TacticalNpcAgent` elimination emission, plus `tests/unit/test_mission_framework.gd` & `tests/integration/test_mission_outcomes_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=181 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 6 — Subphase 6.2] — 2026-12-08
### Added
- Implemented `BriefingSpec` (`game/narrative/briefing_spec.gd`), priority-queued `DialogueController` (`game/narrative/dialogue_controller.gd`), and `ReconPlanner` (`game/narrative/recon_planner.gd`) with `WeaponDatabase` loadout validation, Ghost vs. Subsonic blizzard advisories, POI pinning, regional intel resolution, and live `MissionManager`/`AtmosphereController`/`PlayerController` binding.
- Authored `game/data/narrative/op_frostline_relay_briefing.json` and `game/data/narrative/meridian_comms.json`, extended `EventBus` (`briefing_loaded`, `dialogue_line_started`, `dialogue_line_finished`, `recon_plan_confirmed`), and added `tests/unit/test_narrative_and_recon_planning.gd` + `tests/integration/test_briefing_dialogue_recon_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=185 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 6 — Subphase 6.3] — 2026-12-08
### Added
- Implemented `CampaignArcSpec` (`game/gameplay/campaign_arc_spec.gd`), deterministic `ContractGenerator` (`game/gameplay/contract_generator.gd` for HVT Elimination, Hardware Sabotage & Ghost Recon contracts with persistence flag modulation), and `SurvivalOpsModifier` (`game/gameplay/survival_ops_modifier.gd` capping scarce ammo reserves and amplifying AI alertness in `MissionManager`).
- Authored `game/data/campaigns/campaign_meridian_arc.json`, `game/data/missions/{op_glass_watchtower,op_iron_blizzard}.json`, and matching briefings under `game/data/narrative/`.
- Added `tests/unit/test_campaign_contracts_and_survival.gd` and `tests/integration/test_campaign_and_survival_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=190 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 6 — Subphase 6.4] — 2026-12-08
### Added
- Authored `game/data/progression/unlock_catalog.json` (`schema_version: 1`) and implemented `ProgressionManager` (`game/gameplay/progression_manager.gd`), `RegionalPersistence` (`game/gameplay/regional_persistence.gd`), and `CampaignSaveController` (`game/gameplay/campaign_save_controller.gd`) enforcing equipment unlock gates in `ReconPlanner` plus atomic SHA-256 profile/checkpoint saves and `.bak` corruption fallback via `StorageAdapter`.
- Extended `EventBus` (`progression_updated`, `regional_state_updated`) and added `tests/unit/test_progression_and_save_recovery.gd` + `tests/integration/test_campaign_progression_persistence_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=194 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 6 — Subphase 6.5] — 2026-12-08 (Stage 6 Missions & Campaign Complete)
### Added
- Implemented `tests/gameplay/test_stage6_e2e.gd` (full multi-chapter campaign + `.dat` corruption/`.bak` recovery + Chapter II regional intel + survival contract E2E suite, registered in `TestHarness`), `--benchmark-stage6` in `AppRoot` (`game/core/app_root.gd`), and `scripts/validate_stage6.ps1`.
- Fixed typed `smoke_vols` fallback in `TacticalNpcAgent` (`game/ai/tactical_npc_agent.gd`) when running standalone agents without a `SquadCoordinator`.
- Recorded Stage 6.5 Intel Arc `130T` profiling telemetry in `docs/PERFORMANCE.md` (Section `1.10`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=196 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage6`): `Forward+` `--no-vsync` achieved **`543.4 FPS`** (`1.84 ms` avg, `1.85 ms` p99, `0.298 ms` avg AI step across 12 NPCs, `mission_completed=true`, `save_verified=true`, `92.2 MB` peak RAM); `Forward Mobile` held **`139` draw calls** & `84.1 MB` peak RAM; standalone `ZeroLine.exe` (`32.2 FPS` VSync, `0.587 ms` AI step) and 5-platform `dist/stage6/` exports + `SHA256SUMS.txt` passed cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 7 — Subphase 7.1] — 2026-12-08
### Added
- Implemented `CameraRigShot` (`game/cinematics/camera_rig_shot.gd`), `CinematicCameraRig` (`game/cinematics/cinematic_camera_rig.gd`), and `CinematicSequencer` (`game/cinematics/cinematic_sequencer.gd`) supporting `DOLLY_TRACK`, `ORBIT_ANCHOR`, `LOOK_AT_TARGET`, and `HANDHELD_OVERWATCH` tracks, rule-of-thirds composition offsets, physics sightline guards, tier-gated bokeh DOF, transition envelopes (`CUT`/`CROSSFADE`/`DIP_TO_BLACK`), and safe `PlayerCameraRig` hand-back on completion or skip.
- Authored `game/data/cinematics/{intro_frostline_insertion,exfil_meridian_extract}.json`, extended `EventBus` (`cinematic_started`, `cinematic_shot_changed`, `cinematic_finished`), and added `tests/unit/test_cinematic_sequencer_and_rigs.gd` + `tests/integration/test_cinematic_rigs_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=200 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 7 — Subphase 7.2] — 2026-12-08
### Added
- Implemented `BulletFollowCamera` (`game/cinematics/bullet_follow_camera.gd`) with GDD `OFF`/`CRITICAL_ONLY`/`CINEMATIC` qualification policies using `BallisticsSolver` RK4 look-ahead rays through pass-through glass, 3-phase flight/terminal/linger framing tracking live `ProjectileManager` rounds, `PhysicsServer3D` obstacle avoidance, and safe `Engine.time_scale` slow-motion restoration.
- Extended `EventBus` (`bullet_cam_started`, `bullet_cam_impact`, `bullet_cam_finished`) and added `tests/unit/test_bullet_follow_and_time_dilation.gd` + `tests/integration/test_bullet_cam_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=204 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 7 — Subphase 7.3] — 2026-12-08
### Added
- Implemented `CutsceneDirector` (`game/cinematics/cutscene_director.gd`) synchronizing `CinematicSequencer` shot timelines with timed `ImpactVfxManager` bursts (`signal_flare_ember`, `radar_sabotage_arc`, `dust_shockwave` via `spawn_cinematic_vfx()`), `AtmosphereController` weather/lighting keyframes, `CharacterVisualRig` actor poses, and safe skip/atmosphere restoration.
- Extended `CameraRigShot` (`game/cinematics/camera_rig_shot.gd`), authored `game/data/cinematics/cutscene_radar_sabotage.json`, added `cutscene_vfx_triggered` to `EventBus` (`game/core/event_bus.gd`), and added `tests/unit/test_cutscene_director_and_vfx.gd` + `tests/integration/test_cutscene_vfx_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=208 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).

## [Stage 7 — Subphase 7.4] — 2026-12-08
### Added
- Extended `ProceduralAudioBank` (`game/audio/procedural_audio_bank.gd`) with looping PCM ambience & music stems and implemented `SpatialAudioBusManager` (`game/audio/spatial_audio_bus_manager.gd`), `EnvironmentalAmbienceController` (`game/audio/environmental_ambience_controller.gd`), and hysteresis-protected `AdaptiveMusicDirector` (`game/audio/adaptive_music_director.gd`).
- Extended `EventBus` (`audio_environment_changed`, `music_state_changed`) and added `tests/unit/test_spatial_audio_and_adaptive_music.gd` + `tests/integration/test_spatial_audio_and_acoustics_sim.gd` (registered in `TestHarness`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=212 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot`, `python tests/asset/test_asset_pipeline.py` (`35/35` assets), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 7 — Subphase 7.5] — 2026-12-08 (Stage 7 Cinematics, Audio & Polish Complete)
### Added
- Coupled `BulletFollowCamera` (`game/cinematics/bullet_follow_camera.gd`) slow-motion time dilation directly to `SpatialAudioBusManager.apply_time_dilation_audio()` for synchronized bullet-cam Master LPF damping & guaranteed `1.0x / 18.5 kHz` restoration.
- Implemented `tests/gameplay/test_stage7_e2e.gd` (full end-to-end intro sequence + RK4 AP glass penetration + `BulletFollowCamera` slow-mo DSP + `cutscene_radar_sabotage` VFX + 3D spatial boom + `AdaptiveMusicDirector` state sweep, registered in `TestHarness`), `--benchmark-stage7` in `AppRoot` (`game/core/app_root.gd`), and `scripts/validate_stage7.ps1`.
- Hardened `EnvironmentalAmbienceController` (`game/audio/environmental_ambience_controller.gd`) & `AdaptiveMusicDirector` (`game/audio/adaptive_music_director.gd`) stream stop/null teardown and headless `AudioServer` `Dummy` guard (`DisplayServer.get_name() != "headless"`) matching `AcousticBallisticsController`.
- Recorded Stage 7.5 Intel Arc `130T` profiling telemetry in `docs/PERFORMANCE.md` (Section `1.11`, version `0.7.0`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=213 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage7`): `Forward+` `--no-vsync` achieved **`502.1 FPS`** (`1.99 ms` avg, `2.38 ms` p95, `2.78 ms` p99, `92.7 MB` peak RAM, `322` draw calls, `cutscene_vfx_fired: 3`, `spatial_audio_cues: 3`, `dialogue_cues_played: 1`); `Forward Mobile` held **`107` draw calls** & `84.6 MB` peak RAM; standalone `ZeroLine.exe` (`31.8 FPS` VSync, `325` draw calls) and 5-platform `dist/stage7/` exports + `SHA256SUMS.txt` passed cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 8 — Subphase 8.1] — 2026-12-08
### Added
- Authored `game/data/ui/tactical_theme_tokens.json` (`schema_version: 1`) and `UiDesignTokens` (`game/ui/ui_design_tokens.gd`) providing runtime Godot `Theme` construction (`StyleBoxFlat`), Standard/High-Contrast/Colorblind palettes (`>= 7.0:1` WCAG text contrast), `12–32 sp` typography, `4–24 px` spacing, `>= 48x48 px` touch targets, and multi-device action glyph lookup (`kb_mouse`, `xbox`, `playstation`, `switch`, `touch`).
- Implemented `UIBreakpointManager` (`game/ui/ui_breakpoint_manager.gd`), `ResponsiveSafeContainer` (`game/ui/responsive_safe_container.gd`), and `TacticalActionChip` (`game/ui/tactical_action_chip.gd`) handling Desktop, Ultrawide (`>= 2.05:1` pillar-boxing), Tablet, and Mobile Phone notch/home-bar safe-area insets.
- Extended `EventBus` (`ui_layout_changed`, `ui_theme_changed`), upgraded `TouchControlsOverlay` & `AppRoot` live resize/`ServiceRegistry` wiring, hardened `TestHarness` coroutine abort checking, and added `tests/unit/test_ui_design_system.gd` + `tests/integration/test_responsive_ui_layouts.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=219 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`game/ui/*` and `tactical_theme_tokens.json` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 8 — Subphase 8.2] — 2026-12-08
### Added
- Implemented `BallisticDopeCard` (`game/ui/ballistic_dope_card.gd`) querying `BallisticsSolver.simulate_to_distance()` + `solve_zero_pitch_rad()` across `100–1000 m` for loaded cartridge drop (`cm`/`MIL`), crosswind holds (`MIL`/`MOA`), velocity, flight time, transonic boundary flags, and compact mobile stride.
- Implemented `TacticalHudController` (`game/ui/tactical_hud_controller.gd`) inside `ResponsiveSafeContainer` and `MainMenuAndPauseController` (`game/ui/main_menu_controller.gd`) delivering functional Pause (`ESC`), DOPE (`K`), Quality Tier, VSync toggle (`RISK-002`), Palette switch, Master audio volume, ADS Gyro aim, and Touch HUD scale/opacity controls.
- Extended `InputAdapter` (`game/platform/contracts/input_adapter.gd`) & `TouchControlsOverlay` (`game/ui/touch_controls_overlay.gd`) with persistent `touch_opacity`, `touch_scale`, `touch_aim_sensitivity`, `touch_edge_padding_px`, and custom button offsets via `InputProfileManager`, integrated into `AppRoot` (`game/core/app_root.gd`) & `ServiceRegistry`, and added `tests/unit/test_dope_and_menu_logic.gd` + `tests/integration/test_hud_menus_and_touch_ergonomics.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=224 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`ballistic_dope_card.gd`, `tactical_hud_controller.gd`, `main_menu_controller.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 8 — Subphase 8.3] — 2026-12-08
### Added
- Implemented `LoadoutCustomizationPanel` (`game/ui/loadout_customization_panel.gd`) with `ProgressionManager` unlock-gate enforcement, caliber compatibility verification, `SurvivalOpsModifier` reserve cap preview, and live `BallisticsSolver` 600 m RK4 DOPE summary readout.
- Implemented `MissionPlanningOverlay` (`game/ui/mission_planning_overlay.gd`) combining `MissionDatabase`, `BriefingSpec`, `RegionalPersistence` consequence intel, interactive insertion window cycling, Recon POI pinboard toggles, stealth/storm `ReconPlanner` advisories, and `CONFIRM & DEPLOY` live deployment onto `MissionManager`, `BorealOutpostLevel`, and `PlayerController`.
- Integrated `MissionPlanningOverlay` (`KEY_L` & `ServiceRegistry`) into `MainMenuAndPauseController` (`game/ui/main_menu_controller.gd`) & `AppRoot` (`game/core/app_root.gd`), fixed `ReconPlanner.evaluate_readiness()` empty `Array[String]` fallback (`game/narrative/recon_planner.gd`), and added `tests/unit/test_loadout_and_planning_ui.gd` + `tests/integration/test_armory_and_mission_planning_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=229 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`loadout_customization_panel.gd`, `mission_planning_overlay.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 8 — Subphase 8.4] — 2026-12-08
### Added
- Implemented `AccessibilityProfile` (`game/ui/accessibility_profile.gd`) and interactive `AccessibilityPanel` (`game/ui/accessibility_panel.gd`) supporting Standard/High-Contrast/Colorblind presets, UI scaling (`0.80x–1.50x`), subtitle sizing/speaker tags/opacity, reduced camera shake, Hold-vs-Toggle motor settings, conflict-free key remapping (`InputProfileManager`), and opt-in `TACTICAL_ASSIST` / `STORY_FOCUS` sway & breath stabilization (`SIMULATION` preserved at `1.0x`).
- Integrated accessibility hooks cleanly across `ScopeOverlay` (`game/ui/scope_overlay.gd`), `TacticalHudController` (`game/ui/tactical_hud_controller.gd`), `PlayerController` (`game/characters/player_controller.gd`), `MainMenuAndPauseController` (`game/ui/main_menu_controller.gd`), and `AppRoot` (`game/core/app_root.gd`).
- Mitigated `RISK-007` in `docs/RISKS.md` and added `tests/unit/test_accessibility_suite.gd` + `tests/integration/test_accessibility_controls_and_remapping_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=234 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`accessibility_panel.gd`, `accessibility_profile.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 8 — Subphase 8.5] — 2026-12-08 (Stage 8 UI/UX & Innovation Complete)
### Added
- Implemented `ShotTelemetryRecorder` (`game/ui/shot_telemetry_recorder.gd`) recording live `EventBus` shot launches, `BallisticsSolver` RK4 trajectory breadcrumbs, wind drift, kinetic energy, terminal material/hit-zone damage, interactive debrief stepping (`KEY_U`), and JSON replay export.
- Implemented `PhotoModeController` (`game/ui/photo_mode_controller.gd`) featuring a `<= 28 m` tether-bounded freecam with `PhysicsServer3D` anti-clipping, `20–85°` FOV, `±20°` roll, aperture DOF, rule-of-thirds overlay, HUD suppression, and safe `PlayerCameraRig` restoration (`KEY_P`).
- Wired telemetry debrief & photo mode into `MainMenuAndPauseController` (`game/ui/main_menu_controller.gd`) & `AppRoot` (`game/core/app_root.gd`, `--benchmark-stage8`), added `tests/unit/test_telemetry_and_photo_mode.gd`, `tests/gameplay/test_stage8_e2e.gd`, and `scripts/validate_stage8.ps1`, and recorded Intel Arc `130T` telemetry in `docs/PERFORMANCE.md` (`Section 1.12`, v`0.8.0`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=237 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage8`): `Forward+` `--no-vsync` achieved **`519.1 FPS`** (`1.93 ms` avg, `2.60 ms` p95, `4.43 ms` p99, `96.8 MB` peak RAM, `321` draw calls, `telemetry_shots_recorded: 1`, `photo_mode_verified: true`); `Forward Mobile` held **`116` draw calls** & `88.7 MB` peak RAM; standalone `ZeroLine.exe` (`32.3 FPS` VSync, `322` draw calls) and 5-platform `dist/stage8/` exports + `SHA256SUMS.txt` passed cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 9 — Subphase 9.1] — 2026-12-08
### Added
- Authored `game/data/world/meridian_sectors.json` (`schema_version: 1`) and `OpenWorldSectorSpec` (`game/world/open_world_sector_spec.gd`) defining contiguous/linked tactical sectors, biome/weather defaults, Forward Operating Base (`FOB`) coordinates, and opportunistic contract archetypes.
- Implemented `OpenWorldDirector` (`game/world/open_world_director.gd`) & `FreeRoamOpsOverlay` (`game/ui/free_roam_ops_overlay.gd`) driving bounded `WorldLodAndStreamingController` streaming, live `AtmosphereController` weather transitions, `ContractGenerator` sector dispatches onto `MissionManager`, combat-locked FOB Fast-Travel, and `+3.5 h` FOB Rest/Ammo Resupply (`WeaponController.replenish_all_ammo()`).
- Extended `EventBus` (`sector_changed`, `freeroam_contract_accepted`), wired `KEY_M` + Pause Menu + `ServiceRegistry` (`open_world_director`) into `AppRoot` (`game/core/app_root.gd`) & `MainMenuAndPauseController` (`game/ui/main_menu_controller.gd`), and added `tests/unit/test_open_world_sectors.gd` + `tests/integration/test_freeroam_sector_ops_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=240 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`free_roam_ops_overlay.gd`, `open_world_director.gd`, `open_world_sector_spec.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 9 — Subphase 9.2] — 2026-12-08
### Added
- Authored `game/data/challenges/proving_ground_drills.json` (`schema_version: 1`) and `ChallengeSpec` (`game/gameplay/challenge_spec.gd`) defining `drill_cold_bore_300m`, `drill_distance_ladder` (`100–500 m`), and `drill_submoa_grouping`.
- Implemented `RangeChallengeDirector` (`game/gameplay/range_challenge_director.gd`) & `RangeChallengePanel` (`game/ui/range_challenge_panel.gd`, `KEY_B`) driving sequential target tracking, angular extreme-spread MOA calculation, Gold/Silver/Bronze medal evaluation, par timer & max ammo failure checks, and SHA-256 `StorageAdapter` personal-best persistence.
- Extended `EventBus` (`challenge_updated`), wired `range_challenges` cleanly into `MainMenuAndPauseController` & `AppRoot` (`ServiceRegistry` & `_process`), and added `tests/unit/test_range_challenges.gd` + `tests/integration/test_firing_range_drills_sim.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=244 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`challenge_spec.gd`, `range_challenge_director.gd`, `range_challenge_panel.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 9 — Subphase 9.3] — 2026-12-08
### Added
- Implemented strictly sandboxed declarative JSON validator `ModScenarioValidator` (`game/gameplay/mod_scenario_validator.gd`), `ScenarioEditorController` (`game/gameplay/scenario_editor_controller.gd`), and `ScenarioEditorPanel` (`game/ui/scenario_editor_panel.gd`, `KEY_F10`) alongside official creator sample `game/data/mods/sample_night_overwatch.json`, CLI validator `tools/validate_mod_scenario.py`, and `docs/MODDING_SDK.md` (`DOC-SDK-001`).
- Extended `EventBus` (`mod_scenario_launched`), wired `scenario_editor` into `MainMenuAndPauseController` & `AppRoot` (`KEY_F10` & `ServiceRegistry`), and added `tests/unit/test_scenario_editor_and_sdk.gd` + `tests/integration/test_mod_scenario_playtest_sim.gd`.
### Validated
- `python tools/validate_mod_scenario.py`: verified negative rejection (`exit 1` on script injection) and valid pass on `game/data/mods/sample_night_overwatch.json` (`exit 0`).
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=247 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Windowed Intel Arc `130T` GPU `-- --smoke-boot`, standalone `ZeroLine.exe -- --smoke-boot` (`mod_scenario_validator.gd`, `scenario_editor_controller.gd`, `scenario_editor_panel.gd` verified packed), `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 9 — Subphase 9.4] — 2026-12-08 (Stage 9 Expansion Complete)
### Added
- Recorded `ADR-008` in `docs/DECISIONS.md` locking Offline-Safe Asynchronous Challenge Ghost Packets & Wingman Spotter Telemetry for v1.0 while deferring live P2P/ENet Co-Op post-1.0.
- Implemented `AsyncGhostChallengeSync` (`game/gameplay/async_ghost_challenge_sync.gd` with canonical SHA-256 integrity checks, tamper/plausibility rejection, and rival leaderboard comparison) and `SpotterCoopRelay` (`game/gameplay/spotter_coop_relay.gd` emitting RK4 range/elevation/wind MIL hints via `EventBus.spotter_callout_received`).
- Wired `AsyncGhostChallengeSync` & `SpotterCoopRelay` into `RangeChallengePanel` (`game/ui/range_challenge_panel.gd`) & `AppRoot` (`game/core/app_root.gd`, `--benchmark-stage9`), added `tests/unit/test_async_ghost_and_spotter.gd`, `tests/gameplay/test_stage9_e2e.gd`, and `scripts/validate_stage9.ps1`, and recorded Intel Arc `130T` telemetry in `docs/PERFORMANCE.md` (`Section 1.13`, v`0.9.0`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=250 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage9`): `Forward+` `--no-vsync` achieved **`482.5 FPS`** (`2.07 ms` avg, `2.78 ms` p95, `3.92 ms` p99, `97.6 MB` peak RAM, `175` draw calls, `async_ghost_verified: true`, `spotter_callouts: 1`); `Forward Mobile` held **`61` draw calls** & `89.5 MB` peak RAM; standalone `ZeroLine.exe` (`32.3 FPS` VSync, `181` draw calls) and 5-platform `dist/stage9/` exports + `SHA256SUMS.txt` passed cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_mod_scenario.py`, `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` all passed (`exit 0`).


## [Stage 10 — Subphase 10.1] — 2026-12-08
### Added
- Created `ThermalAndPowerGovernor` (`game/platform/contracts/thermal_power_governor.gd` with `ThermalState {NOMINAL, MODERATE, SERIOUS, CRITICAL}`, FPS cap throttling `0/60/45/30`, thermal/mobile tier ceilings, and `EventBus.memory_pressure_warning` emission) and wired it into `PlatformAdapterBase` (`game/platform/contracts/platform_adapter_base.gd`) and `AppRoot` (`game/core/app_root.gd`).
- Enhanced `QualityAdapter` (`game/platform/contracts/quality_adapter.gd` with `is_mobile_platform`, `auto_upscale_ceiling`, `thermal_min_tier_idx`, `SHADOW_QUALITY_HARD` on `Low`/`Mobile-Battery`, and upscale clamping), added `PoolManager.trim_half_all()` (`game/core/pool_manager.gd`), and extended `PerfTelemetry` (`game/core/perf_telemetry.gd` with `get_p99_frame_ms()`, `video_mem_mb`, and `object_count`).
- Added `--benchmark-stage10` 12-agent AI LOD stress benchmark mode in `AppRoot` (`game/core/app_root.gd`), unit/integration suites (`tests/unit/test_thermal_and_perf_budgets.gd`, `tests/integration/test_memory_and_budget_compliance_sim.gd`) registered in `TestHarness`, and updated `docs/PERFORMANCE.md` (`Section 1.14`, v`0.10.0`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=254 Failed=0` across consecutive runs (`exit 0`, zero script errors, zero warnings, zero ObjectDB/RID leaks).
- Intel Arc `130T` GPU (`--benchmark-stage10`): `Forward+` `--no-vsync` achieved **`450.1 FPS`** (`2.22 ms` avg, `2.78 ms` p95, `3.33 ms` p99, `98.3 MB` peak RAM, `114.2 MB` VRAM, `0.333 ms` avg AI step across 12 agents); `Forward Mobile` held **`146` draw calls** (`78.4 MB` VRAM, `89.6 MB` peak RAM); standalone `ZeroLine.exe` (`32.1 FPS` VSync, `109.5 MB` VRAM, `380` draw calls) ran cleanly.
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` passed (`exit 0`).


## [Stage 10 — Subphase 10.2] — 2026-12-08
### Added / Fixed
- Extended `PlatformAdapterBase` (`game/platform/contracts/platform_adapter_base.gd`) and all five OS adapters (`windows`, `linux`, `macos`, `android`, `ios`) with `graphics_api`, `preferred_orientation`, `requires_safe_area`, `supports_mouse_capture`, `validate_profile()`, and enriched `--smoke-boot` hardware/API telemetry in `AppRoot` (`game/core/app_root.gd`).
- Fixed asymmetric landscape right-notch safe-area clamping in `TouchControlsOverlay` (`game/ui/touch_controls_overlay.gd`), added `--tests-root=` standalone binary test execution to `TestHarness` (`game/core/test_harness.gd`), and explicit `window/handheld/orientation=0` + `import_s3tc_bptc=true` in `game/project.godot`.
- Added `tests/unit/test_five_platform_parity.gd`, `tests/integration/test_platform_adaptation_sim.gd`, `scripts/validate_stage10_2.ps1`, and `docs/PLATFORM_VALIDATION.md` (`DOC-PLT-001`), updated `.github/workflows/build-multiplatform.yml` to run standalone `--smoke-boot` and `-- --run-tests --tests-root="$PWD"` on CI Windows/Linux runners, and updated `docs/RISKS.md` (`RISK-001`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=264 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks).
- Windows `x86_64` real device (`Intel Arc 130T`, `ZeroLine.exe`): passed headless + `Forward+` + `Forward Mobile` GUI `Vulkan 1.4.325` `--smoke-boot` and standalone `-- --run-tests --tests-root=h:/sniper` (`Passed=264 Failed=0`).
- Linux `x86_64` real ELF (`ZeroLine.x86_64` inside `debian:bookworm-slim` on WSL2): `ldd` clean, `-- --smoke-boot` verified (`os=Linux, platform=linux, api=vulkan`), and standalone `-- --run-tests --tests-root=/workspace` passed **`Passed=264 Failed=0`**.
- Packaged all 5 `dist/stage10_2/{windows,linux,macos,android,ios}` artifacts with `SHA256SUMS.txt` & `build-metadata.json` (`unsigned-validation`; `macOS`, `Android`, `iOS`, and Linux GPU GUI explicitly flagged as external hardware/CI pending in `docs/PLATFORM_VALIDATION.md`).
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and `python tools/audit_security_licenses.py` passed (`exit 0`).


## [Stage 10 — Subphase 10.3] — 2026-12-08
### Added / Fixed
- Hardened `StorageAdapter` (`game/platform/contracts/storage_adapter.gd`) with stale `.tmp` cleanup, corrupt `.dat` `.bak` fallback + auto-healing, `MAX_SAVE_BYTES` (`512 KB`) envelope limit, and slot traversal guards; added `clean_shutdown` session sentinel & `NOTIFICATION_CRASH` save flush in `AppRoot` (`game/core/app_root.gd`).
- Expanded `tools/audit_security_licenses.py` with static runtime GDScript security scanning (`OS.execute`, object deserialization, external `http://`) and tracked secret/keystore checks across `game/`.
- Added unit (`tests/unit/test_security_and_accessibility_audit.gd`) and 500-step stability soak (`tests/integration/test_crash_recovery_and_soak_sim.gd`) suites in `TestHarness`, authored `docs/SECURITY_ACCESSIBILITY_AUDIT.md` (`DOC-AUD-001`), and updated `docs/SECURITY.md` (`v0.10.3`) & `docs/RISKS.md` (`RISK-007`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=273 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks) + windowed Intel Arc `130T` GPU `--smoke-boot` (`exit 0`).
- WCAG 2.1 AA contrast verified programmatically across all 5 palettes (`text_primary` `16.57`–`20.16:1`, `text_muted` `8.35`–`15.47:1`, `border_focus` `6.71`–`13.42:1`, `accent_danger` `4.75`–`8.16:1`).
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, and expanded `python tools/audit_security_licenses.py` passed (`exit 0`).


## [Stage 10 — Subphase 10.4] — 2026-12-08
### Added
- Enriched all `35` asset records in `assets/PROVENANCE.json` with deterministic `asset_sha256` checksums and `size_bytes`, and extended `tests/asset/test_asset_pipeline.py` to verify SHA-256 digests and 1:1 `assets/` <-> `game/assets/` sync parity.
- Created `tools/audit_provenance_and_deps.py` enforcing SHA-256 provenance integrity, zero unregistered binaries, zero unvetted `game/addons/`, pinned GitHub Actions versions, and App Store–compatible licensing; integrated into `.github/workflows/ci.yml` and `.github/workflows/build-multiplatform.yml`.
- Authored `THIRD_PARTY_NOTICES.md` and `docs/PROVENANCE_AND_LICENSES.md` (`DOC-LIC-001`), and closed/mitigated `RISK-009` in `docs/RISKS.md`.
### Validated
- `python tools/audit_provenance_and_deps.py`: passed cleanly (`35` assets SHA-256 verified, `0` unregistered files, `0` third-party addons).
- `python tests/asset/test_asset_pipeline.py` (`35/35`), `python tools/validate_repo.py`, `python tools/audit_security_licenses.py`, and Godot `4.7.2-stable` `-- --run-tests` (`Passed=273 Failed=0`) all exited `0`.


## [Stage 10 — Subphase 10.5] — 2026-12-08 (Zero Line v1.0.0 Release Complete)
### Added
- Created unified 7-gate `scripts/release_pipeline.ps1` and cryptographic manifest verifier `tools/verify_release_manifest.py` (`SHA256SUMS.txt`, `build-metadata.json`, `release-manifest.json`, bundled `LICENSE` + `THIRD_PARTY_NOTICES.md`, zero-secret enforcement).
- Updated `.github/workflows/build-multiplatform.yml` with `v*` tag support, per-platform notice bundling, and `verify_release_manifest.py` validation across all 5 targets (`windows`, `linux`, `macos`, `android`, `ios`).
- Authored `docs/SIGNING_AND_RELEASE.md` (`DOC-REL-001`) and `docs/FINAL_ACCEPTANCE.md` (`DOC-ACC-001`); updated `README.md`, `docs/USER_GUIDE.md` (`v1.0.0`), and `docs/RISKS.md` (`RISK-005`).
### Validated
- Full 7-stage `scripts/release_pipeline.ps1` (`exit 0`): `Passed=273 Failed=0` twice consecutively in headless Godot editor, inside compiled Windows standalone `ZeroLine.exe` (plus `Intel Arc 130T` `Forward+` & `Forward Mobile` GPU smoke), and inside compiled Linux `ZeroLine.x86_64` on WSL2 `debian:bookworm-slim`.
- `tools/verify_release_manifest.py dist/release-v1.0.0`: cryptographically verified all `5` standalone bundles (`unsigned-validation`, zero secrets), alongside `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py` (`35/35`), `test_asset_pipeline.py` (`35/35`), and `validate_mod_scenario.py`.


## [Stage 11 — Subphase 11.1] — 2026-12-08 (Enhancement Baseline & Governance)
### Added
- Added `--capture-visual-baseline`, `--baseline-scene`, and `--baseline-tag` GPU screenshot/telemetry capture mode in `game/core/app_root.gd` and captured real Intel Arc `130T` Vulkan `Forward+` & `Forward Mobile` before-state baselines under `tests/visual_baseline/before_v1_0_0/`.
- Created machine-readable `SUBPHASE_TRACKER.json` (8-state enum `NOT_STARTED..COMPLETED`, 21 enhancement subphases across Stages 11–18, logged visual defects `DEFECT-001`–`DEFECT-006`), extended `SUBPHASE_TRACKER.md`, created `tools/validate_enhancement_tracker.py` (gated in `.github/workflows/ci.yml`), authored `docs/ENHANCEMENT_MASTER_PLAN.md` (`DOC-ENH-001`), and registered `tests/unit/test_visual_baseline_and_tracker.gd` in `TestHarness`.
### Validated
- `python tools/validate_enhancement_tracker.py`, `python tools/validate_repo.py`, `python tools/audit_security_licenses.py`, `python tools/audit_provenance_and_deps.py`, and `python tests/asset/test_asset_pipeline.py` passed (`exit 0`).
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=275 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks).


## [Stage 12 — Subphase 12.1] — 2026-12-08 (Expanded PBR Material Library)
### Added
- Extended `tools/blender/build_pbr_material_library.py` (`Blender 4.5.10 LTS`) to author editable `.blend` shader balls, Cycles previews, `PASS` calibration reports, and `1024x1024` seamless Albedo/ORM/Normal PNGs (`30` new textures) across `10` new families: `mat_conifer_bark`, `mat_foliage_needles`, `mat_weathered_asphalt`, `mat_aged_timber`, `mat_weathered_plaster`, `mat_tactical_fabric`, `mat_human_skin`, `mat_wet_mud`, `mat_forest_moss`, and `mat_coated_optic_glass`.
- Registered all `30` new PNGs (`65` total assets) in `assets/PROVENANCE.json` (`asset_sha256` & `size_bytes`), updated `game/data/materials/pbr_library.json` (`porosity`, `subsurface_scale`), implemented `PbrMaterialLibrary.apply_weather_wetness()` in `game/world/pbr_material_library.gd`, and expanded `tests/unit/test_pbr_material_library.gd`.
### Validated
- Visually inspected all `10` Blender shader-ball previews (`fixed mat_tactical_fabric` ripstop weave `18 -> 48` before acceptance).
- `python tests/asset/test_asset_pipeline.py` (`65/65`: `17 .glb`, `48 PNGs`), `python tools/audit_provenance_and_deps.py` (`53,495,934` bytes SHA-256 verified), `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` passed (`exit 0`).
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=276 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks).


## [Stage 12 — Subphase 12.2] — 2026-12-08 (Physical Sky, Volumetrics & HUD Fix)
### Added / Fixed
- Created `game/world/shaders/sky_volumetric_clouds.gdshader` (Rayleigh/Mie scattering, wind-animated FBM cumulus/cirrus clouds, night stars, horizon mist) and `InteriorExposureZone` (`game/world/interior_exposure_zone.gd`) with `ReflectionProbe` and smooth interior/exterior exposure blending.
- Upgraded `AtmosphereController` (`game/world/atmosphere_controller.gd`), `BorealOutpostLevel` (`game/world/boreal_outpost_level.gd`), and `ProvingGroundLevel` (`game/world/proving_ground.gd`) with volumetric sky uniforms, tier-gated `Forward+` volumetric fog & SSAO, aerial perspective, and automatic rain/snow-melt coupling into `PbrMaterialLibrary.apply_weather_wetness()`.
- Closed `DEFECT-001` (clipped/overlapping top-left HUD) by adding a responsive `HBoxContainer` header cluster in `TacticalHudController` (`game/ui/tactical_hud_controller.gd`) and `SIZE_EXPAND_FILL` sizing on `hud_box` in `AppRoot` (`game/core/app_root.gd`), plus regression checks in `test_atmosphere_and_weather.gd` & `test_hud_menus_and_touch_ergonomics.gd`.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=277 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks).
- Captured and visually inspected 4 Intel Arc `130T` Vulkan screenshots (`tests/visual_baseline/subphase_12_2/`): confirmed sunlit clouds, Rayleigh sky, and crisp non-overlapping HUD (`33–59` draw calls on `Forward Mobile`, `89–170` on `Forward+`, zero mobile SSAO warnings).
- `validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, and `test_asset_pipeline.py` passed cleanly.


## [Stage 12 — Subphase 12.3] — 2026-12-08 (Stage 12 Water & Lighting Complete)
### Added
- Created `game/world/shaders/realistic_water.gdshader` and `WaterBodyController` (`game/world/water_body_controller.gd`) supporting procedural lakes, river spline ribbons, wind/atmosphere reflection sync, `use_depth_effects` mobile scaling, and layer-2 `ballistic_material = "water"` surfaces.
- Added `TerrainChunkBuilder.add_water_basin()` (`game/world/terrain_chunk_builder.gd`), integrated `AlpineTarn` at `(-15.0, -24.0)` in `BorealOutpostLevel` (`game/world/boreal_outpost_level.gd`), wired `"water": "water_splash"` in `ImpactVfxManager` (`game/vfx/impact_vfx_manager.gd`), and registered `tests/unit/test_water_and_lighting.gd` in `TestHarness`.
### Validated
- Visually inspected `tests/visual_baseline/subphase_12_3/` Intel Arc `130T` Vulkan screenshots (`Forward+` `171` draw calls, `Forward Mobile` `60` draw calls) after refining depth absorption & Fresnel contrast.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=280 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings/ObjectDB leaks).
- `validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, and `test_asset_pipeline.py` passed (`exit 0`).



## [Stage 13 — Subphase 13.1] — 2026-12-08 (Multi-Kilometer World Partitioning & Horizon Vista Ring)
### Added
- Created `HorizonVistaRing` (`game/world/horizon_vista_ring.gd`) generating continuous multi-kilometer stratified distant mountain massifs (`inner_radius_m`, `outer_radius_m`, `max_ridge_height_m`, `snowline_m`, vertex-colored elevation bands, `configure_for_biome()`) encircling both `BorealOutpostLevel` (`BorealHorizonVista`, `game/world/boreal_outpost_level.gd`) and `ProvingGroundLevel` (`RangeHorizonVista`, `game/world/proving_ground.gd`), closing `DEFECT-003`.
- Extended `PlayerCameraRig` (`game/cinematics/player_camera_rig.gd`, `camera.far = 7500.0`, `near = 0.06`) for multi-kilometer horizon visibility and extended `TerrainChunkBuilder` (`game/world/terrain_chunk_builder.gd`) with `world_offset_xz` + `enable_collider` to stitch `8` surrounding `256 m` perimeter chunks seamlessly around `BorealOutpostLevel`.
- Added 3 ecological biome specs (`temperate_forest.json`, `coastal_wetland.json`, `mountain_pass.json` -> `6` total biomes) in `game/data/biomes/` mapped to `game/data/materials/pbr_library.json` (`mat_forest_moss`, `mat_wet_mud`, `mat_granite_rock`, `mat_boreal_soil`, `mat_alpine_snow`) and registered `tests/unit/test_world_partition_and_horizons.gd` in `TestHarness` (`game/core/test_harness.gd`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=283 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings).
- Captured & visually inspected Intel Arc `130T` Vulkan screenshots under `tests/visual_baseline/subphase_13_1/` (`BorealOutpost` `187` draw calls `forward_plus` / `69` draw calls `mobile` tag; `ProvingGround` `80` / `34` draw calls), plus tracker, repo, security, provenance, and asset checks (`exit 0`).



## [Stage 13 — Subphase 13.2] — 2026-12-08 (Blender-Sculpted Cliffs, Outcrops, Walkable Caves & Scree)
### Added / Updated
- Built and overhauled 4 sculpted geological `.blend`/`.glb` kits in Blender `4.5.10 LTS` using Voronoi fracture cleavage, tilted metamorphic strata, baked `COLOR_0` cavity AO, `EdgeSplit` ridge sharpening, Smart UVs, and `Decimate` `LOD0` (`3,680–5,100` tris) → `LOD1` → `LOD2` → `LOD3` + convex `_COL` chains: [`build_boulder_cluster_asset.py`](file:///h:/sniper/tools/blender/build_boulder_cluster_asset.py), [`build_cliff_modular_asset.py`](file:///h:/sniper/tools/blender/build_cliff_modular_asset.py), [`build_cave_overhang_asset.py`](file:///h:/sniper/tools/blender/build_cave_overhang_asset.py) (enforced >= `2.35 m` walkable cave chamber with 4-part non-blocking `_COL`), and [`build_riverbank_scree_asset.py`](file:///h:/sniper/tools/blender/build_riverbank_scree_asset.py).
- Added full `LOD3` support across [`validate_asset.py`](file:///h:/sniper/tools/blender/validate_asset.py), [`render_preview.py`](file:///h:/sniper/tools/blender/render_preview.py), [`glb_collider_helper.gd`](file:///h:/sniper/game/world/glb_collider_helper.gd) (`apply_pbr_material_map()`), and [`world_lod_and_streaming.gd`](file:///h:/sniper/game/world/world_lod_and_streaming.gd); guarded `PbrMaterialLibrary` (`game/world/pbr_material_library.gd`) subsurface scattering behind `forward_plus` to eliminate `Forward Mobile` warnings.
- Integrated `6` sculpted cliffs, `7` granite boulder outcrops, `OverwatchRockCave` (+ `InteriorExposureZone` `"boreal_rock_cave"`), and `4` `RiverbankScree` shoreline clusters around `AlpineTarn` in [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd); registered [`test_sculpted_geology_and_cave.gd`](file:///h:/sniper/tests/unit/test_sculpted_geology_and_cave.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected all 4 Cycles studio previews + `validate_asset.py` `PASS` reports (`art-source/environments/previews/`); `assets/PROVENANCE.json` (`67` assets / `55,099,122` bytes), `test_asset_pipeline.py` (`67/67`), `audit_provenance_and_deps.py`, `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` passed (`exit 0`).
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=331 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected (`BorealOutpost` `221` draw calls `forward_plus` / `78` draw calls `mobile` tag, zero mobile SSS warnings).



## [Stage 13 — Subphase 13.3] — 2026-12-08 (Stage 13 Macro Terrain, Geology & World Streaming Complete)
### Added / Updated
- Upgraded [`terrain_biome_splat.gdshader`](file:///h:/sniper/game/world/shaders/terrain_biome_splat.gdshader) with $C^2$-continuous 3-vertex simplex rotated UV anti-tiling (`textureGrad`), dual-scale macro color/roughness variation (`60 m` / `160 m`), steep-slope triplanar cliff wall projection (`slope > 38 deg`), `water_level_y` damp shoreline darkening, and weather-driven `wetness_01` / `snow_cover_01` uniforms.
- Upgraded [`world_lod_and_streaming.gd`](file:///h:/sniper/game/world/world_lod_and_streaming.gd) with bounded async chunk activation (`register_async_chunk`, `max_async_activations_per_step`, hysteresis deduplication) and biome-tinted AABB-fitted HLOD impostor clusters (`vertex_color_use_as_albedo`), and registered all 8 `256 m` perimeter chunks + terrain shaders in [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) & [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd).
- Added `--baseline-fov=` magnified visual capture flag in [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) and registered [`test_terrain_anti_tiling_and_streaming.gd`](file:///h:/sniper/tests/unit/test_terrain_anti_tiling_and_streaming.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Visually inspected Intel Arc `130T` Vulkan captures at `1x` (`221` draw calls `forward_plus` / `78` draw calls `mobile` tag) and `16x` optic zoom (`4.5 deg` FOV, `74` draw calls) in `tests/visual_baseline/subphase_13_3/`, confirming elimination of a center grid seam spotted on first `16x` capture.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=345 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings), plus `validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, and `tests/asset/test_asset_pipeline.py` (`exit 0`).



## [Stage 14 — Subphase 14.1] — 2026-12-08 (Realistic Blender Tree Species, Fallen Logs & Wind Canopy Shader)
### Added / Updated
- Authored [`build_foliage_cards.py`](file:///h:/sniper/tools/blender/build_foliage_cards.py) generating `512x512` alpha-tested botanical sprites (`mat_pine_needle_card_albedo.png`, `mat_birch_leaf_card_albedo.png`) and lenticel birch bark (`mat_birch_bark_albedo.png`) with editable `art-source/materials/mat_foliage_cards_v1.blend`.
- Overhauled [`build_pine_tree_asset.py`](file:///h:/sniper/tools/blender/build_pine_tree_asset.py) (`LOD0=3,469` tris replacing `DEFECT-002` cone pines with flared buttress roots, curved bark trunk, 7 bough whorls, and layered alpha-tested needle fans -> `LOD1–LOD3` + `PineTrunk_COL`) and authored [`build_birch_tree_asset.py`](file:///h:/sniper/tools/blender/build_birch_tree_asset.py) (`LOD0=1,350` tris forked silver birch) & [`build_fallen_log_asset.py`](file:///h:/sniper/tools/blender/build_fallen_log_asset.py) (`LOD0=1,009` tris mossy windfall timber).
- Upgraded [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader) with `is_tree_mode` wind lean, branch/leaf flutter, `ALPHA_SCISSOR_THRESHOLD`, and sunlit `BACKLIGHT` translucency, and extended [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) (`populate_forest_groves()` clustered `MultiMeshInstance3D` batches + trunk/log colliders) across [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) and [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd); registered [`test_forest_species_and_wind.gd`](file:///h:/sniper/tests/unit/test_forest_species_and_wind.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected Blender Cycles previews & `validate_asset.py` `PASS` reports; verified `72/72` registered assets (`56,838,514` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`; resolved chalky pine bark fallback & shoreline margin caught on initial Vulkan screenshot pass.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=381 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures verified (`BorealOutpost` `241` draw calls `forward_plus` / `82` draw calls `mobile` tag; `ProvingGround` `113` / `39` draw calls).



## [Stage 14 — Subphase 14.2] — 2026-12-08 (Realistic Grasses, Ferns, Bushes, Wildflowers & Ground Scatter)
### Added / Updated
- Overhauled [`build_grass_clump_asset.py`](file:///h:/sniper/tools/blender/build_grass_clump_asset.py) (`prop_grass_clump_v1`: `26` tiered arched blades with cavity AO `Col`, `LOD0=234` tris -> `LOD1-2` + `_COL`) and authored [`build_undergrowth_kit.py`](file:///h:/sniper/tools/blender/build_undergrowth_kit.py) generating `prop_fern_cluster_v1` (`LOD0=220` tris pinnate woodland rosettes), `prop_alpine_bush_v1` (`LOD0=563` tris multi-stem shrubs using `mat_birch_leaf_card_albedo.png` alpha foliage cards & heather blossoms), and `prop_ground_debris_v1` (`LOD0=363` tris granite pebbles, pine cone, twigs & 5-petal yellow buttercup tufts); closed `DEFECT-002`.
- Upgraded [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader) (`INSTANCE_CUSTOM.rgb` per-instance meadow variation, cavity AO modulation, dynamic wind deflection, and backlit translucency), [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) (`populate_undergrowth()`, slope-normal filtering, tree/shoreline shade clustering, `grass_positions`/`bush_positions`/`fern_positions` caching), and [`stealth_camouflage_evaluator.gd`](file:///h:/sniper/game/ai/stealth_camouflage_evaluator.gd) (`measure_foliage_concealment()` bush/fern stealth evaluation).
- Wired `populate_undergrowth()` into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) (`960` grass clumps, `90` ferns, `42` bushes, `110` ground debris, zero underwater overlap) and [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd) perimeter (`|X| >= 21 m`), and registered [`test_undergrowth_and_stealth.gd`](file:///h:/sniper/tests/unit/test_undergrowth_and_stealth.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected Blender `4.5.10 LTS` Cycles studio previews (`art-source/props/previews/`) and `validate_asset.py` `PASS` reports; registered `75/75` assets (`56,420,334` bytes SHA-256 verified) across `assets/PROVENANCE.json` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=423 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures verified under `tests/visual_baseline/subphase_14_2/` (`BorealOutpost` `259` draw calls `forward_plus` / `85` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `127` / `41` draw calls) after clustering meadow grass patches and calibrating debris/buttercup albedo.



## [Stage 14 — Subphase 14.3] — 2026-12-08 (Stage 14 Vegetation, Undergrowth & Wildlife Complete)
### Added / Updated
- Created [`build_wildlife_deer_asset.py`](file:///h:/sniper/tools/blender/build_wildlife_deer_asset.py) (`chr_wildlife_deer_v1.glb`: 22-bone quadruped skeleton, recessed shoulder/haunch socket skinning, antlers, `LOD0=1,988` tris -> `LOD1-2` + `_COL`, and 5 NLA animation clips `Alert_Stare`, `Idle_Graze`, `Walk_Forage`, `Trot_Alert`, `Flee_Gallop`), overhauled [`build_wildlife_crow_asset.py`](file:///h:/sniper/tools/blender/build_wildlife_crow_asset.py) (`prop_wildlife_crow_v1.glb`: sculpted raven with 7-bone wing/tail rig & `Idle_Perch`/`Fly_Flap`/`Glide_Soar` clips), and created [`build_wildlife_ambient_kit.py`](file:///h:/sniper/tools/blender/build_wildlife_ambient_kit.py) (`prop_wildlife_insect_v1.glb` & `prop_wildlife_trout_v1.glb`).
- Upgraded [`wildlife_flock_controller.gd`](file:///h:/sniper/game/world/wildlife_flock_controller.gd) for multi-LOD hiding & articulated wing `AnimationPlayer` playback, and implemented `WildlifeEcosystemController` ([`wildlife_ecosystem_controller.gd`](file:///h:/sniper/game/world/wildlife_ecosystem_controller.gd)) integrated into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) (`2` stags, `2` crow flocks, `12` GPU-instanced meadow butterflies, `6` `AlpineTarn` schooling trout, blizzard timber sheltering, prone-aware human detection, and gunshot stampede alarms onto `EventBus`); registered [`test_wildlife_ecosystem_sim.gd`](file:///h:/sniper/tests/integration/test_wildlife_ecosystem_sim.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected all 4 Blender `4.5.10 LTS` Cycles previews & `validate_asset.py` `PASS` reports; verified `78/78` assets (`56,834,122` bytes SHA-256) in `assets/PROVENANCE.json` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=454 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures verified under `tests/visual_baseline/subphase_14_3/` (`BorealOutpost` `302` draw calls `forward_plus` / `89` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `127` / `41` draw calls).



## [Stage 15 — Subphase 15.1] — 2026-12-08 (Culturally Coherent Regional Architecture & Walkable Interiors)
### Added / Updated
- Overhauled [`build_field_outpost_asset.py`](file:///h:/sniper/tools/blender/build_field_outpost_asset.py) (`env_field_outpost_v1.glb` Nordic timber/concrete station with stone plinth, clerestory sloped corrugated roof, downspouts, mullioned sniper windows, locker & comms console) and [`build_watchtower_asset.py`](file:///h:/sniper/tools/blender/build_watchtower_asset.py) (`env_watchtower_v1.glb` timber & steel sniper watchtower with concrete footings, weather-baffle boards & corrugated canopy roof aligned to `2.40 m` ladder deck), closing the architectural half of `DEFECT-004`.
- Created [`build_regional_house_asset.py`](file:///h:/sniper/tools/blender/build_regional_house_asset.py) producing walkable `env_nordic_cabin_v1.glb` (triangular gables, slate saddle roof, stone chimney, veranda porch & furnished stove/table interior) and `env_industrial_substation_v1.glb` (weathered plaster bay, conduits, louvers & ribbed ceramic bushings), each with `LOD0–LOD2` & non-blocking multi-part `_COL` proxies.
- Integrated `NordicRangerCabin` (`CABIN_PAD_XZ` + `InteriorExposureZone` `"boreal_ranger_cabin"`), `RadarPowerSubstation` (`SUBSTATION_PAD_XZ`), and `1024x1024` PBR architectural material bindings across [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) & [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd); coupled [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd) interior exposure blends (`>= 0.45`) cleanly with `EnvironmentalAmbienceController` indoor acoustics, and registered [`test_regional_architecture_and_interiors.gd`](file:///h:/sniper/tests/integration/test_regional_architecture_and_interiors.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected all 4 Blender `4.5.10 LTS` Cycles previews (`art-source/environments/previews/`) & `validate_asset.py` `PASS` reports; verified `80/80` assets (`57,079,498` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=486 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures verified under `tests/visual_baseline/subphase_15_1/` (`BorealOutpost` `322` draw calls `forward_plus` / `91` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `131` / `41` draw calls).



## [Stage 15 — Subphase 15.2] — 2026-12-09 (Asphalt Highways, Mountain Dirt Tracks, Bridges, Power Lines, Signs & Drainage)
### Added / Updated
- Created [`build_infrastructure_kit.py`](file:///h:/sniper/tools/blender/build_infrastructure_kit.py) generating 4 Blender `4.5.10 LTS` infrastructure kits with multi-LOD chains and `_COL` physics hulls: `env_concrete_bridge_v1.glb` (`LOD0=300` tris concrete span, wing abutments & galvanized steel guardrails), `prop_utility_pole_v1.glb` (`LOD0=336` tris timber pole, crossarm, steel diagonal struts & ceramic pin insulators), `prop_road_sign_v1.glb` (`LOD0=76` tris warning/route signpost), and `prop_culvert_drain_v1.glb` (`LOD0=360` tris concrete headwall & corrugated pipe).
- Implemented `RoadNetworkBuilder` ([`road_network_builder.gd`](file:///h:/sniper/game/world/road_network_builder.gd)) building smooth Catmull-Rom terrain-conforming asphalt highways and dirt tracks (front-facing `+Y` winding, generated normals, smooth bridge approach ramping, dashed centerline vertex accents, trimesh `StaticBody3D` collision, `build_foliage_exclude_pads()`, and sagging 3-phase catenary power cable mesh).
- Integrated `MountainSupplyHighway`, `CabinDirtTrack`, `OutpostApronTrack`, `ValleySupplyBridge`, 6 utility poles strung to `RadarPowerSubstation`, 2 regional road signs, and 2 storm culvert drains into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), plus foliage exclusion coupling and [`test_road_network_and_infrastructure.gd`](file:///h:/sniper/tests/unit/test_road_network_and_infrastructure.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected Blender `4.5.10 LTS` Cycles studio previews & `validate_asset.py` `PASS` reports; verified `84/84` assets (`57,222,114` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=513 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected and verified under `tests/visual_baseline/subphase_15_2/` (`BorealOutpost` `371` draw calls `forward_plus` / `104` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `131` / `41` draw calls).



## [Stage 15 — Subphase 15.3] — 2026-12-09 (Blender Vehicles, Storytelling Props & Zero-Primitive Runtime Audit — Stage 15 Complete)
### Added / Updated
- Created [`build_utility_truck_asset.py`](file:///h:/sniper/tools/blender/build_utility_truck_asset.py) (`prop_utility_truck_v1.glb`: 4x4 tactical/civilian off-road utility pickup with open tubular bullbar, grille slats, cab interior, mirrors, cargo bed rollbar & 4 independent axle-centered wheels for Stage 17 traffic, `LOD0=4,808` tris -> `LOD1=1,580` -> `LOD2=1,036` + `_COL`) and [`build_storytelling_props_kit.py`](file:///h:/sniper/tools/blender/build_storytelling_props_kit.py) (`prop_supply_crates_v1.glb`, `prop_fuel_drum_v1.glb`, `prop_sandbag_wall_v1.glb`, `prop_ammo_case_v1.glb`); upgraded [`build_concrete_barrier_prop.py`](file:///h:/sniper/tools/blender/build_concrete_barrier_prop.py) & [`build_range_bench_prop.py`](file:///h:/sniper/tools/blender/build_range_bench_prop.py) with drainage slots, rebar lifting eyes, slatted wood planks & twin bolster rest.
- Implemented `ProceduralMeshLibrary` ([`procedural_mesh_library.gd`](file:///h:/sniper/game/core/procedural_mesh_library.gd)) eliminating `DEFECT-006` (`0` remaining `BoxMesh`, `CylinderMesh`, `PlaneMesh`, `QuadMesh`, `SphereMesh` instantiations across all runtime scripts in `game/`, replacing primitives across [`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd), [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd), [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd), [`shader_prewarmer.gd`](file:///h:/sniper/game/core/shader_prewarmer.gd), [`projectile_manager.gd`](file:///h:/sniper/game/ballistics/projectile_manager.gd), [`squad_coordinator.gd`](file:///h:/sniper/game/ai/squad_coordinator.gd), and [`impact_vfx_manager.gd`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd)).
- Integrated `OutpostSupplyTruck`, `SubstationUtilityTruck`, `RangeUtilityTruck`, and storytelling prop clusters across [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) & [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), and registered [`test_vehicles_props_and_zero_primitives.gd`](file:///h:/sniper/tests/unit/test_vehicles_props_and_zero_primitives.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Inspected all 7 Blender `4.5.10 LTS` Cycles previews (`art-source/props/previews/`) & `validate_asset.py` `PASS` reports; verified `89/89` assets (`57,978,618` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=538 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_15_3/` (`BorealOutpost` `475` draw calls `forward_plus` / `121` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `175` / `47` draw calls).



## [Stage 16 — Subphase 16.1] — 2026-12-09 (High-Detail Anatomical Characters, Faces, Eyes, Hair & NPC Variation)
### Added / Updated
- Created [`build_humanoid_anatomy_kit.py`](file:///h:/sniper/tools/blender/build_humanoid_anatomy_kit.py) providing sculpted anatomical torso/muscle lofting, 5-digit articulated hands, cuff-tucked boots, sculpted human faces (`44x28` head, recessed eye orbits, upper eyelids, 3D sclera/iris/pupil eyeballs, brows, nose, vermilion lips, ears, hair/beanie), and rigid facial socket ROM skinning protection preserving ARKit shape keys (`Basis`, `eyeBlinkLeft`, `eyeBlinkRight`, `jawOpen`).
- Overhauled [`build_operator_sniper_character.py`](file:///h:/sniper/tools/blender/build_operator_sniper_character.py) (`chr_operator_sniper_v1.glb`, `LOD0=9,020` tris -> `LOD1–LOD3` + `_COL`) and [`build_enemy_rifleman_character.py`](file:///h:/sniper/tools/blender/build_enemy_rifleman_character.py) (`chr_enemy_rifleman_v1.glb`, `LOD0=8,508` tris -> `LOD1–LOD3` + `_COL`), and authored [`build_civilian_variant_character.py`](file:///h:/sniper/tools/blender/build_civilian_variant_character.py) (`chr_civilian_worker_v1.glb`, `LOD0=8,308` tris -> `LOD1–LOD3` + `_COL`), resolving the character half of `DEFECT-005`.
- Extended `CharacterVisualRig` ([`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd)) with `apply_appearance_variation()` binding `mat_human_skin` / `mat_tactical_fabric` `1024x1024` PBR texture maps + skin/hair/garment tinting across all LODs; deployed `OutpostFieldSpecialist` & `CabinRangerTechnician` NPCs alongside tinted `PatrolEnemyRifleman` in [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), and extended [`test_production_character_models.gd`](file:///h:/sniper/tests/integration/test_production_character_models.gd).
### Validated
- Inspected all 9 Blender `4.5.10 LTS` Cycles renders (`art-source/characters/previews/`: turntable, crouch ROM & front face close-ups), `validate_asset.py --require-humanoid-rig` `PASS`, and `validate_rig_rom.py` `PASS` (`0` invalid vertices); verified `90/90` assets (`60,362,414` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=540 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_16_1/` (`BorealOutpost` `572` draw calls `forward_plus` / `128` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `175` / `47` draw calls).



## [Stage 16 — Subphase 16.2] — 2026-12-09 (Hero Weapons & Multi-Coated Optical Lenses)
### Added / Updated
- Overhauled [`build_mr762_talon_weapon.py`](file:///h:/sniper/tools/blender/build_mr762_talon_weapon.py) (`wpn_mr762_talon_v1.glb`, `LOD0=9,036` tris: 8-flute precision barrel, M-LOK handguard, 22-slot Picatinny rail, knurled suppressor, knurled FFP optic turrets, throw lever & telescopic bipod) and [`build_p9c_kestrel_weapon.py`](file:///h:/sniper/tools/blender/build_p9c_kestrel_weapon.py) (`wpn_p9c_kestrel_v1.glb`, `LOD0=3,332` tris: milled slide serrations, 3-dot tritium sights, stippled finger-groove frame & knurled suppressor).
- Created [`build_s90_whisper_weapon.py`](file:///h:/sniper/tools/blender/build_s90_whisper_weapon.py) (`wpn_s90_whisper_v1.glb`, `LOD0=5,844` tris: integrally suppressed shrouded barrel + thermal wrap, folding chassis stock, 1-8x24 LPVO & bipod) wired into [`weapon_viewmodel_rig.gd`](file:///h:/sniper/game/weapons/weapon_viewmodel_rig.gd) and [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd).
- Created [`optic_coated_glass.gdshader`](file:///h:/sniper/game/world/shaders/optic_coated_glass.gdshader) and upgraded [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) with dark multi-coated Fresnel AR lens optics (resolving the `DEFECT-005` cyan scope lens issue), and extended [`test_weapon_viewmodel_rig.gd`](file:///h:/sniper/tests/integration/test_weapon_viewmodel_rig.gd).
### Validated
- Inspected all 3 Blender `4.5.10 LTS` Cycles studio renders & `validate_asset.py` `PASS` reports; verified `91/91` assets (`61,232,678` bytes SHA-256) via `audit_provenance_and_deps.py` & `test_asset_pipeline.py`.
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=541 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan first-person captures visually verified under `tests/visual_baseline/subphase_16_2/` (`BorealOutpost` `591` draw calls `forward_plus` / `128` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `185` / `47` draw calls).


## [Stage 16 — Subphase 16.3] — 2026-12-09 (Stage 16 Complete — Full-Body Slope IK, Motion Warping, Breathing & Facial Expressions)
### Added / Updated
- Upgraded [`full_body_ik_solver.gd`](file:///h:/sniper/game/characters/full_body_ik_solver.gd) with two-bone law-of-cosines hip/knee flexion and ankle pitch/roll slope adaptation, prone terrain conformity raycast pitching (`_solve_prone_terrain_conformity`), and left-hand weapon forend grip IK (`solve_left_hand_forend_ik`).
- Upgraded [`locomotion_anim_controller.gd`](file:///h:/sniper/game/characters/locomotion_anim_controller.gd) with velocity-matched stride scaling (`current_stride_time_scale`), sprint-turn banking (`turn_lean_deg`), and heart-rate-driven breathing oscillation (`_apply_breathing_and_lean`) with breath-hold stabilization.
- Upgraded [`character_damage_reactor.gd`](file:///h:/sniper/game/characters/character_damage_reactor.gd), [`motion_warper.gd`](file:///h:/sniper/game/characters/motion_warper.gd), and [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd) with ADS focus squint, recoil tension, clamped eye-look bones, and smoothed stance/cover-brace transitions; extended [`test_ik_and_motion_warping.gd`](file:///h:/sniper/tests/integration/test_ik_and_motion_warping.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=543 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_16_3/` (`BorealOutpost` `591` draw calls `forward_plus` / `128` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `185` / `47` draw calls).


## [Stage 17 — Subphase 17.1] — 2026-12-09 (Daily Human Schedules, Occupations, Civilian Reactions & Ambient Traffic)
### Added / Updated
- Created [`daily_schedule_director.gd`](file:///h:/sniper/game/ai/daily_schedule_director.gd) implementing non-synchronized `phase_offset_hours` daily routines (`guard`, `radio_tech`, `mechanic`, `woodcutter`, `scout`), storm sheltering (`shelter_under_roof`), and civilian gunfire panic/shelter transitions with elevated `heart_rate_bpm` and crouching.
- Created [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd) driving `prop_utility_truck_v1` vehicles along [`road_network_builder.gd`](file:///h:/sniper/game/world/road_network_builder.gd) polylines with linear wheel rotation, curvature steering, automated night/fog headlights, pedestrian/convoy obstacle braking, and tactical ambush stop-and-dismount (`ALERTED_SEARCHING`) vs civilian evasion.
- Wired `DailyScheduleDirector` and `RoadTrafficController` into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) (`HighwayPatrolConvoyTruck`, `OutpostFieldSpecialist`, `CabinRangerTechnician`), registered [`test_living_schedules_and_traffic_sim.gd`](file:///h:/sniper/tests/integration/test_living_schedules_and_traffic_sim.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=548 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_17_1/` (`BorealOutpost` `601` draw calls `forward_plus` / `133` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `185` / `47` draw calls).


## [Stage 17 — Subphase 17.2] — 2026-12-09 (Persistent Snow/Mud Footprints, Tire Tracks, Foliage Trample & Impact Debris)
### Added / Updated
- Upgraded [`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd) with procedural PBR decal textures (boot lug sole, dual herringbone tire tread, radial crater scar), surface-matched `snow`/`mud`/`soil` footprint decals + `record_footstep_phase` alternation, `record_tire_track` behind [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd), and surface-specific impact scars under bounded pools.
- Upgraded [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader) and [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) with multi-actor trample + smooth recovery trails (`u_actor_trample_pos`, `u_actor_trample_radius`, `u_secondary_trample_pos`, `u_trail_trample_pos`) wired to `PlayerController` stance and patrolling NPCs in [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd).
- Upgraded [`impact_vfx_manager.gd`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd) with companion `masonry_chips`/`wood_chips` bursts, `snow_puff` preset, wind-drifting dust/plume hang-time, and pooled brass casing ejection arcs wired to [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd); registered [`test_reactive_world_details_sim.gd`](file:///h:/sniper/tests/integration/test_reactive_world_details_sim.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=552 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_17_2/` (`BorealOutpost` `602` draw calls `forward_plus` / `134` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `185` / `47` draw calls).


## [Stage 17 — Subphase 17.3] — 2026-12-09 (Stage 17 Complete — Bullet-Cam DOF/Shake, Establishing Pan & Location Spatial Audio)
### Added / Updated
- Upgraded [`bullet_follow_camera.gd`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd) with spring-damped flight tracking, dynamic `CameraAttributesPractical` near+far DOF rack focus (`current_dof_focus_m`), muzzle-blast/shockwave trauma shake (`last_shake_offset`), and guaranteed DOF/camera ownership cleanup.
- Created [`establishing_boreal_valley.json`](file:///h:/sniper/game/data/cinematics/establishing_boreal_valley.json) and upgraded [`cutscene_director.gd`](file:///h:/sniper/game/cinematics/cutscene_director.gd) with `start_establishing_shot()`, progressive `2.39:1` letterboxing (`letterbox_bar_ratio`), and seamless handoff back to `PlayerCameraRig`.
- Added 5 procedural acoustic streams (`amb_forest_pines`, `amb_river_flow`, `amb_ridge_howl`, `amb_roof_rain`, `bird_songbird`) in [`procedural_audio_bank.gd`](file:///h:/sniper/game/audio/procedural_audio_bank.gd) and upgraded [`environmental_ambience_controller.gd`](file:///h:/sniper/game/audio/environmental_ambience_controller.gd) & [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd) with location-aware `update_listener_zone` blending; registered [`test_cinematic_and_spatial_audio_polish_sim.gd`](file:///h:/sniper/tests/integration/test_cinematic_and_spatial_audio_polish_sim.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=555 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan captures visually inspected under `tests/visual_baseline/subphase_17_3/` (`BorealOutpost` `602` draw calls `forward_plus` / `134` draw calls `mobile` tag `<= 250` cap; `ProvingGround` `185` / `47` draw calls).


## [Stage 18 — Subphase 18.1] — 2026-12-09 (Macro-to-Minute Visual QA & Intel Arc 130T / Forward Mobile Profiling)
### Added / Updated
- Added `--baseline-view=` inspection presets (`vista`, `character`, `interior`, `water`, `closeup_rifle`) to [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) and captured the 9-shot `after_v2_0_0/` Vulkan baseline under [`tests/visual_baseline/after_v2_0_0/`](file:///h:/sniper/tests/visual_baseline/after_v2_0_0/baseline_metrics.json).
- Fixed a visual QA defect in [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd) where Godot's glTF importer stripped `_COL` suffixes from character collider meshes (`_hide_col_meshes` now hides `StaticBody3D`-bearing meshes and tracks `lod3_mesh`), confirming `DEFECT-001`–`DEFECT-006` resolved side-by-side against `before_v1_0_0/`.
- Executed full 12-agent `--benchmark-stage10` profiling on Intel Arc `130T` and recorded v2.0.0 telemetry in [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md): `Forward+` uncapped `106.8 FPS` (`9.37 ms` avg, `16.67 ms` p99, `152.5 MB` peak RAM, `0.621 ms` AI step) and `Forward Mobile` `212` stress / `134` gameplay / `47` range draw calls (`<= 250` cap) at `126.1 MB` peak RAM.
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=555 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings) after final edits.


## [Stage 18 — Subphase 18.2] — 2026-12-09 (v2.0.0 Five-Platform Export, Security/Provenance Audits & Final Release Acceptance)
### Added / Updated
- Updated [`release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1) with `-ReleaseVersion` (`2.0.0` default targeting `dist/release-v2.0.0/`) and enhancement tracker gating; updated [`test_vehicles_props_and_zero_primitives.gd`](file:///h:/sniper/tests/unit/test_vehicles_props_and_zero_primitives.gd) `--tests-root` resolution for compiled standalone `.pck` execution.
- Executed complete 7-step release pipeline generating signed-ready unsigned-validation artifacts (`windows/x86_64`, `linux/x86_64`, `macos/universal`, `android/arm64-v8a`, `ios/arm64`) bundled with [`LICENSE`](file:///h:/sniper/LICENSE), [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), `SHA256SUMS.txt`, `build-metadata.json`, and `release-manifest.json`.
- Published final release evidence in [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md) (`v2.0.0`) and [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md) (`§4`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=555 Failed=0` twice consecutively (`exit 0`); standalone Windows `ZeroLine.exe` (`Forward+` + `Forward Mobile` GPU smoke & `555/555` tests) and standalone Linux `ZeroLine.x86_64` ELF inside `debian:bookworm-slim` WSL2 (`555/555` tests) passed (`exit 0`).
- Cryptographic manifest verifier ([`verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py)) & all 5 Python governance/security/provenance/asset audits passed (`exit 0`, `91/91` SHA-256 assets / `61,232,678` bytes, `721` text files / `0` secrets).


## [Stage 19 — Subphase 19.1] — 2026-12-09 (P0 Mouse Capture, Camera Reset, Binoculars + Rangefinder, Scroll Zoom & Weapon/Ammo HUD)
### Added / Updated
- Implemented deterministic `Input.MOUSE_MODE_CAPTURED` / `MOUSE_MODE_VISIBLE` arbitration, window focus loss/refocus click recapture, and modal gameplay lock across [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) and [`input_adapter.gd`](file:///h:/sniper/game/platform/contracts/input_adapter.gd) (`set_gameplay_input_locked`), eliminating menu mouse bleed (`DEFECT-007`).
- Added `camera_reset` (`KEY_HOME` / `JOY_BUTTON_RIGHT_STICK`), `select_slot_1..3` (`KEY_1..3`), and mouse-wheel zoom (`MOUSE_BUTTON_WHEEL_UP`/`DOWN`) routing in [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd), [`input_adapter.gd`](file:///h:/sniper/game/platform/contracts/input_adapter.gd), and [`player_camera_rig.gd`](file:///h:/sniper/game/cinematics/player_camera_rig.gd) (`reset_camera()`).
- Created [`binoculars_overlay.gd`](file:///h:/sniper/game/ui/binoculars_overlay.gd) (`KEY_B`, dual-aperture optical SDF mask shader, `6x–12x` scroll zoom, laser rangefinder distance/MIL drop readout, `LMB`/`F` target spot tagging) integrated with [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd) and [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd); rebound `RangeChallengePanel` ([`range_challenge_panel.gd`](file:///h:/sniper/game/ui/range_challenge_panel.gd)) cleanly to `KEY_F7` (`DEFECT-008`).
- Upgraded [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) with complete `Weapon [Ammo] — FireMode | Gear`, `MAG: chamber+mag/cap RES REM FIRED STATE`, centered bottom Equipment Hotbar, and dynamic hipfire crosshair hidden in ADS/Binoculars/Modals; fixed `CanvasLayer` `PRESET_FULL_RECT` sizing across [`responsive_safe_container.gd`](file:///h:/sniper/game/ui/responsive_safe_container.gd), [`scope_overlay.gd`](file:///h:/sniper/game/ui/scope_overlay.gd), and [`binoculars_overlay.gd`](file:///h:/sniper/game/ui/binoculars_overlay.gd) (`DEFECT-009`).
- Added [`test_camera_binoculars_and_hud.gd`](file:///h:/sniper/tests/unit/test_camera_binoculars_and_hud.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=560 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan `--smoke-boot` + 3 visual QA captures under `tests/visual_baseline/subphase_19_1/` (`hipfire_hud`, `binoculars_hud` ranging `SteelTarget_300m` at `299.5 m`, `scoped_hud`) passed inspection.
- `validate_enhancement_tracker.py` (`33` subphases Stages `11–24`), `validate_repo.py`, and `audit_security_licenses.py` (`723` text files, `0` secrets) all exited `0`.


## [Stage 19 — Subphase 19.2] — 2026-12-09 (Stage 19 Complete — Hit/Miss Feedback, 3-Slot Switching & Target Reactions)
### Added / Updated
- Equipped full 3-slot live loadout (`["mr762_talon", "p9c_kestrel", "s90_whisper"]`) in [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd) and added detachable suppressor toggling (`KEY_Y` via [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd)) in [`weapon_controller.gd`](file:///h:/sniper/game/weapons/weapon_controller.gd) (locking integral `s90_whisper` suppression, scaling noise/recoil on unsuppressed fire).
- Enriched [`projectile_manager.gd`](file:///h:/sniper/game/ballistics/projectile_manager.gd) with target-hit classification, point scoring, `EventBus.projectile_missed` max-flight alerts ([`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd)), and extended [`hit_zone_target.gd`](file:///h:/sniper/game/gameplay/hit_zone_target.gd) with `eliminated` signaling.
- Added `hit_confirm_tick` & `hit_confirm_crit` waveforms in [`procedural_audio_bank.gd`](file:///h:/sniper/game/audio/procedural_audio_bank.gd) and instant 2D hit-confirm dispatch in [`acoustic_ballistics_controller.gd`](file:///h:/sniper/game/audio/acoustic_ballistics_controller.gd).
- Upgraded [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd) with steel target hinge-knockdown animation, impact spotlight pulse, and live Range Scoreboard (`EventBus.range_stats_updated`), and upgraded [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) with animated color-coded hitmarkers (`CRITICAL`/`VITAL`/`DEFLECT`/`HIT`), bottom shot-telemetry banner, and live scoreboard line (`DEFECT-009` closed).
- Added [`test_combat_feedback_and_switching.gd`](file:///h:/sniper/tests/integration/test_combat_feedback_and_switching.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=564 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan `--smoke-boot` + visual capture [`proving_ground_hit_feedback.png`](file:///h:/sniper/tests/visual_baseline/subphase_19_2/proving_ground_hit_feedback.png) (`193` draw calls) verified cleanly.
- `validate_enhancement_tracker.py` (`33` subphases Stages `11–24`), `validate_repo.py`, and `audit_security_licenses.py` (`724` text files, `0` secrets) all exited `0`.


## [Stage 20 — Subphase 20.1] — 2026-12-09 (Main Menu Launch, Live Scene/Mission Switcher, Planning & Debrief Loop)
### Added / Updated
- Created [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd) (`SceneDirector`) managing live level unload/load transitions (`proving_ground` <-> `boreal_outpost`), player spawn reset, world/navigation/planning/challenge service rebinding, and `EventBus.level_changed` dispatch ([`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd)); hardened [`service_registry.gd`](file:///h:/sniper/game/core/service_registry.gd) against freed instances during transitions.
- Upgraded [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd) with a responsive 2-column Main/Pause Command Menu (`Deploy: Op Frostline Relay`, `Deploy: Proving Ground Range`, `Return to Main Menu`, `Exit Zero Line`) booting automatically on interactive launch in [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) (preserving `--skip-main-menu` & CLI test/benchmark flags).
- Added operation cycling (`cycle_operation()`) and full loadout/weather return telemetry to [`mission_planning_overlay.gd`](file:///h:/sniper/game/ui/mission_planning_overlay.gd) and [`recon_planner.gd`](file:///h:/sniper/game/narrative/recon_planner.gd) wired directly into cross-level deployment.
- Created [`mission_debrief_overlay.gd`](file:///h:/sniper/game/ui/mission_debrief_overlay.gd) (`MissionDebriefOverlay`), added live `WestRidgeExfilBeacon` activation to [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), added left-side `ObjectivesTrackerPanel` (`update_mission_tracker`) to [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), and wired `MissionManager.step_mission()` into `AppRoot._process` (`DEFECT-010` closed).
- Added [`test_live_campaign_flow.gd`](file:///h:/sniper/tests/integration/test_live_campaign_flow.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=568 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings); Intel Arc `130T` Vulkan `--smoke-boot` + 3 visual QA captures under `tests/visual_baseline/subphase_20_1/` (`proving_ground_main_menu.png`, `boreal_outpost_live_op.png`, `boreal_outpost_debrief.png`) inspected cleanly.
- `validate_enhancement_tracker.py` (`33` subphases Stages `11–24`), `validate_repo.py`, and `audit_security_licenses.py` (`730` text files, `0` secrets) all exited `0`.


## [Stage 20 — Subphase 20.2] — 2026-12-09 (Stage 20 Complete — Live Enemy Garrison, Counter-Sniper AI & Stealth/Compass HUD)
### Added / Updated
- Wired live squad garrison spawning (`setup_live_garrison`), acoustic gunshot relays, radar disruption (`_on_radar_disrupted`), and `AiLodScheduler` simulation stepping into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) and [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd).
- Connected live `COMBAT` squad threat broadcasts and `CounterSniperController` return-fire engagement in [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd).
- Added player `PlayerHitZone` armor/health/KIA pipeline (`apply_damage`, `reset_vitals_and_health`, `EventBus.player_damaged`/`player_killed`) in [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd), [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd) (`fail_mission`), and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), plus `TacticalNpcAgent` ID resolution in binocular spotting.
- Built top compass bar with tagged enemy blips, color-coded stealth awareness readout (`ai_awareness_summary`), `HP` vitals readout, and damage vignette in [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) (`DEFECT-011` garrison/HUD closed).
- Added [`test_live_ai_combat_loop.gd`](file:///h:/sniper/tests/integration/test_live_ai_combat_loop.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=572 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings; AI LOD step `0.28 ms <= 1.5 ms`).
- Intel Arc `130T` Vulkan `--smoke-boot` + `Forward+`/`Forward Mobile` (`136` draw calls `<= 250` cap) visual QA under [`tests/visual_baseline/subphase_20_2/`](file:///h:/sniper/tests/visual_baseline/subphase_20_2/boreal_outpost_live_garrison_fp.png) verified cleanly; `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` (`732` text files, `0` secrets) all exited `0`.


## [Stage 21 — Subphase 21.1] — 2026-12-09 (Live XP, Ranks, Achievements, Unlocks, Persistent Save/Load & Mission Debrief)
### Added / Updated
- Extended [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd) with `achievement_unlocked(ach_id, title, description)` and upgraded [`progression_manager.gd`](file:///h:/sniper/game/gameplay/progression_manager.gd) with operator rank titles (`RANK_TITLES`), 12 verifiable tactical achievements (`ACHIEVEMENTS`), live shot/drill XP ingestion (`record_live_shot_hit`, `record_drill_result`), career best telemetry (`career_hits`, `range_best_score`, `longest_hit_m`, `best_times_s`), and backward-compatible `to_dict()`/`from_dict()` serialization.
- Wired `ProgressionManager`, `RegionalPersistence`, and crash-safe SHA-256 `.tmp/.dat/.bak` [`campaign_save_controller.gd`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd) into [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) boot, `ServiceRegistry`, live shot/drill/mission signals, pause/exit autosave, and `MissionPlanningOverlay`.
- Added fading top-right achievement/rank-up toast notifications to [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), live career summary bar to [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd), and XP/Rank/Achievement/Unlock breakdown + dark UI theming to [`mission_debrief_overlay.gd`](file:///h:/sniper/game/ui/mission_debrief_overlay.gd).
- Added [`test_live_progression_persistence.gd`](file:///h:/sniper/tests/integration/test_live_progression_persistence.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=576 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings).
- Intel Arc `130T` Vulkan `Forward+` `--smoke-boot` and inspected visual captures [`proving_ground_main_menu.png`](file:///h:/sniper/tests/visual_baseline/subphase_21_1/proving_ground_main_menu.png) (`233` draw calls) and [`boreal_outpost_debrief.png`](file:///h:/sniper/tests/visual_baseline/subphase_21_1/boreal_outpost_debrief.png) (`580` draw calls); `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` all exited `0`.


## [Stage 21 — Subphase 21.2] — 2026-12-09 (Stage 21 Complete — Armory Workbench, Difficulty Tiers & Tactical Contracts)
### Added / Updated
- Upgraded [`loadout_customization_panel.gd`](file:///h:/sniper/game/ui/loadout_customization_panel.gd) with Muzzle (`suppressor`/`muzzle_brake`/`bare_muzzle`), Underbarrel Bipod toggle, live comparison stat bars, and `apply_to_player()`, and created standalone [`loadout_customization_overlay.gd`](file:///h:/sniper/game/ui/loadout_customization_overlay.gd) (`LoadoutCustomizationOverlay`, `KEY_F8`) integrated into [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd) and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) with save persistence.
- Extended [`weapon_controller.gd`](file:///h:/sniper/game/weapons/weapon_controller.gd) (`apply_armory_configuration`, muzzle brake recoil `0.72x` / acoustic `2.40x`, `bipod_attached` bracing gate), [`weapon_viewmodel_rig.gd`](file:///h:/sniper/game/weapons/weapon_viewmodel_rig.gd) (dynamic `iron_sights` optic mesh & bipod mesh visibility), and [`acoustic_perception_sensor.gd`](file:///h:/sniper/game/ai/acoustic_perception_sensor.gd) / [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd) (live suppressor/brake gunshot range & AI acuity scaling).
- Created [`difficulty_profile.gd`](file:///h:/sniper/game/gameplay/difficulty_profile.gd) (`Marksman`, `Veteran`, `Zero Line Realism`), updated [`mission_spec.gd`](file:///h:/sniper/game/gameplay/mission_spec.gd), [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd), [`progression_manager.gd`](file:///h:/sniper/game/gameplay/progression_manager.gd), [`recon_planner.gd`](file:///h:/sniper/game/narrative/recon_planner.gd), [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd), [`mission_planning_overlay.gd`](file:///h:/sniper/game/ui/mission_planning_overlay.gd), [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), and [`mission_debrief_overlay.gd`](file:///h:/sniper/game/ui/mission_debrief_overlay.gd) with difficulty multipliers, Realism HUD gating, mission timers, and branching regional heat QRF patrol spawns.
- Authored 3 Tactical Contract ops and briefings ([`contract_ghost_overwatch.json`](file:///h:/sniper/game/data/missions/contract_ghost_overwatch.json), [`contract_high_wind_longshot.json`](file:///h:/sniper/game/data/missions/contract_high_wind_longshot.json), [`contract_timed_elimination.json`](file:///h:/sniper/game/data/missions/contract_timed_elimination.json)) and added [`test_armory_and_contracts.gd`](file:///h:/sniper/tests/integration/test_armory_and_contracts.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=580 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings).
- Intel Arc `130T` Vulkan `Forward+` `--smoke-boot` and inspected visual captures [`proving_ground_armory.png`](file:///h:/sniper/tests/visual_baseline/subphase_21_2/proving_ground_armory.png) (`212` draw calls) and [`proving_ground_main_menu.png`](file:///h:/sniper/tests/visual_baseline/subphase_21_2/proving_ground_main_menu.png) (`235` draw calls); `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` all exited `0`.


## [Stage 22 — Subphase 22.1] — 2026-12-09 (Photorealistic Alpine Horizons, Contoured Proving Ground & Wind Flags)
### Added / Updated
- Created [`horizon_mountain.gdshader`](file:///h:/sniper/game/world/shaders/horizon_mountain.gdshader) (`shader_type spatial`) blending FBM granite rock strata, forest-skirt foothills, slope-gated snowlines, sun-directional rim light, and exponential aerial perspective depth fog.
- Overhauled [`horizon_vista_ring.gd`](file:///h:/sniper/game/world/horizon_vista_ring.gd) (`HorizonVistaRing`) to a `256 x 24` indexed smooth-normal multi-ridge massif (`SurfaceTool.generate_normals()`) with `sync_atmosphere()` integration across [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd), [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), and [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd).
- Overhauled [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd) (`ProvingGroundLevel`) with `54 x 116` contoured valley terrain shaded via PBR `terrain_biome_splat.gdshader` + trimesh physics (`sample_range_height_at`), 5 range distance boards (`100 M–500 M`), 4 live `WindField3D`-reactive range flags, and slope-perched perimeter forest/grass scatter via [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) (`custom_height_sampler`).
- Added [`test_horizon_and_range_realism.gd`](file:///h:/sniper/tests/unit/test_horizon_and_range_realism.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=583 Failed=0` twice consecutively (`exit 0`, zero script errors/warnings).
- Intel Arc `130T` Vulkan `Forward+` (`239` draw calls) and `Forward Mobile` (`81` draw calls `<= 250` cap) captures visually verified under [`tests/visual_baseline/subphase_22_1/`](file:///h:/sniper/tests/visual_baseline/subphase_22_1/proving_ground_forward_plus.png); `--smoke-boot`, `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` all exited `0`.


## [Stage 22 — Subphase 22.2] — 2026-12-09 (Stage 22 Complete — Arid Highland Canyon / Op Glass Watchtower & Live World Audio)
### Added / Updated
- Created [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd) (`AridCanyonLevel`) and [`arid_canyon.tscn`](file:///h:/sniper/game/scenes/arid_canyon.tscn) with stitched south/north `arid_canyon` sandstone chunks (`sample_canyon_height_at` chunk-local mapping + recessed canyon corridor basin), arid `HorizonVistaRing`, `CanyonDraw_120m` + `RedMesaShear_280m` crosswind corridors, `env_field_outpost_v1.glb` compound, `RangeFloodlightSwitch`, batched `SandstoneBouldersMultiMesh`, soaring canyon raptors, live `TacticalNpcAgent` garrison, `TacticalNavManager` + `AridCoverGraph`, and `SouthCanyonExfilBeacon`.
- Updated [`op_glass_watchtower.json`](file:///h:/sniper/game/data/missions/op_glass_watchtower.json) (`scene_path: "res://scenes/arid_canyon.tscn"`, `biome_id: "arid_canyon"`), [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd) (biome-agnostic `level_ref: Node`), [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd) (`arid_canyon` routing & garrison setup), [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd) (`Deploy: Op Glass Watchtower (Arid)`), and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) (wiring live `EnvironmentalAmbienceController` biome zones and `AdaptiveMusicDirector` stems across all 3 levels).
- Added [`test_multi_biome_and_dynamic_world.gd`](file:///h:/sniper/tests/integration/test_multi_biome_and_dynamic_world.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=586 Failed=0` twice consecutively (`exit 0`, zero script errors or ObjectDB/resource leaks).
- Intel Arc `130T` Vulkan `Forward+` (`160` draw calls) and `Forward Mobile` (`49` draw calls `<= 250` cap) captures visually verified under [`tests/visual_baseline/subphase_22_2/`](file:///h:/sniper/tests/visual_baseline/subphase_22_2/arid_canyon_forward_plus.png); `--smoke-boot`, `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` all exited `0`.


## [Stage 23 — Subphase 23.1] — 2026-12-09 (Blender 3D Binoculars & Arid Biome Assets, Live Bullet-Cam & Cutscenes)
### Added / Updated
- Generated 4 production Blender `4.5.10 LTS` assets in [`tools/blender/`](file:///h:/sniper/tools/blender/build_tactical_binoculars_asset.py) (`prop_tactical_binoculars_v1`, `prop_wind_flag_v1`, `env_arid_watchtower_v1`, `env_sandstone_cliff_v1`), passed `validate_asset.py` & Cycles Visual QA, synced to `game/assets/`, and registered SHA-256 digests in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`95/95`).
- Integrated `prop_wind_flag_v1.glb` (`FlagPivot` + `WindFlag_Pennant_LOD0` reactive yaw/droop) and `prop_tactical_binoculars_v1.glb` into [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), and integrated `env_arid_watchtower_v1.glb` + batched `SandstoneCliffsMultiMesh` into [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd).
- Wired live `BulletFollowCamera` qualification/slow-motion tracking (`F6` policy toggle, `Space`/`Esc` skip, real-delta stepping, guaranteed `Engine.time_scale = 1.0` & camera restoration) and `CutsceneDirector` establishing sweeps ([`establishing_arid_canyon.json`](file:///h:/sniper/game/data/cinematics/establishing_arid_canyon.json) + `establishing_boreal_valley.json`) into [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd), and [`cutscene_director.gd`](file:///h:/sniper/game/cinematics/cutscene_director.gd).
- Added [`test_live_cinematics_and_assets.gd`](file:///h:/sniper/tests/integration/test_live_cinematics_and_assets.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=590 Failed=0` twice consecutively (`exit 0`, zero script errors or leaks).
- Python asset pipeline (`tests/asset/test_asset_pipeline.py`): `95/95` assets verified with Godot `4.7.2-stable` import.
- Intel Arc `130T` Vulkan `Forward+` (`242` / `164` draw calls) and `Forward Mobile` (`83` / `52` draw calls `<= 250` cap) captures visually verified under [`tests/visual_baseline/subphase_23_1/`](file:///h:/sniper/tests/visual_baseline/subphase_23_1/arid_canyon_forward_plus.png); `--smoke-boot`, `validate_enhancement_tracker.py`, `validate_repo.py`, and `audit_security_licenses.py` all exited `0`.


## [Stage 23 — Subphase 23.2] — 2026-12-09 (Stage 23 Complete — Settings, Keybind Remapping & Guided Tutorial)
### Added / Updated
- Created [`settings_controls_overlay.gd`](file:///h:/sniper/game/ui/settings_controls_overlay.gd) (`SettingsControlsOverlay`, `F5`) with interactive conflict-safe keybind capture (`InputProfileManager`), live Look/ADS/Gamepad sensitivities, Invert-Y, Gyro ADS, Base FOV (`60–95 deg`), `SpatialAudioBusManager` bus volumes, Quality Tier, VSync, `BulletFollowCamera` policy, and Accessibility options persisted in `input_profile` and `user_settings`.
- Created [`sniper_tutorial_controller.gd`](file:///h:/sniper/game/missions/sniper_tutorial_controller.gd) (`SniperTutorialController`) implementing the 6-stage Guided Sniper Tutorial in `ProvingGroundLevel` with dynamic `InputMap` keybind prompts and progression XP reward.
- Wired `SettingsControlsOverlay`, `SniperTutorialController`, and shared `SpatialAudioBusManager` across [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd) and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), updated [`USER_GUIDE.md`](file:///h:/sniper/docs/USER_GUIDE.md) (`v3.0.0`), and added [`test_settings_remapping_and_tutorial.gd`](file:///h:/sniper/tests/integration/test_settings_remapping_and_tutorial.gd) in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=594 Failed=0` twice consecutively (`exit 0`, zero script errors or leaks).
- Intel Arc `130T` Vulkan `Forward+` UI captures verified under [`tests/visual_baseline/subphase_23_2/`](file:///h:/sniper/tests/visual_baseline/subphase_23_2/proving_ground_settings_overlay.png); `--smoke-boot`, `validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `tests/asset/test_asset_pipeline.py` all exited `0`.


## [Stage 24 — Subphase 24.1] — 2026-12-09 (Sustained 60s 3-Biome Profiling, v3.0.0 E2E Suite & Visual QA)
### Added / Updated
- Created [`test_v3_complete_game_e2e.gd`](file:///h:/sniper/tests/gameplay/test_v3_complete_game_e2e.gd) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd), exercising the full `v3.0.0` player journey across `ProvingGroundLevel`, `BorealOutpostLevel` (`op_frostline_relay`), and `AridCanyonLevel` (`op_glass_watchtower`).
- Added `--benchmark-stage24` / `--benchmark-duration` continuous 3-biome profiling loop to [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) and fixed the `NavigationServer3D.map_get_iteration_id(map_rid) == 0` early-query warning in [`tactical_nav_manager.gd`](file:///h:/sniper/game/ai/tactical_nav_manager.gd#L93-L100).
- Captured 12 Vulkan `Forward+` & `Forward Mobile` Visual QA screenshots under [`tests/visual_baseline/after_v3_0_0/`](file:///h:/sniper/tests/visual_baseline/after_v3_0_0/boreal_outpost_vista.png) and updated [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md) (`v3.0.0`).
### Validated
- Godot `4.7.2-stable` headless tests (`-- --run-tests`): `Passed=600 Failed=0` twice consecutively (`exit 0`, zero script errors or leaks).
- Sustained 60s 3-biome Intel Arc `130T` soak (`--benchmark-stage24`): `103.5 FPS` avg (`9.66 ms` avg, `12.50 ms` p95, `13.64 ms` p99, `High` tier) in `Forward+` (`--no-vsync`), and `66` (`ProvingGround`) / `223` (`BorealOutpost`) / `74` (`AridCanyon`) draw calls (`<= 250`) in `Forward Mobile`.
- All 4 Python governance, security, license, and `95/95` asset audits exited `0`.


## [Stage 24 — Subphase 24.2] — 2026-12-09 (Program F Complete — v3.0.0 Five-Platform Release & Final Acceptance)
### Added / Updated
- Parameterized [`release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1) (`-ReleaseVersion 3.0.0`, `-ExpectedTestCount 600`) and generated cryptographically signed/verified five-platform artifacts under `dist/release-v3.0.0/` (`windows`, `linux`, `macos`, `android`, `ios`) with `SHA256SUMS.txt`, `build-metadata.json`, `LICENSE`, [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), and `release-manifest.json`.
- Published `v3.0.0` [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md), [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md), [`RELEASE_NOTES.md`](file:///h:/sniper/docs/RELEASE_NOTES.md), and synchronized final `33/33` completion telemetry across [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md).
### Validated
- Standalone [`ZeroLine.exe`](file:///h:/sniper/dist/release-v3.0.0/windows/ZeroLine.exe) (`Windows` `Forward+` & `Forward Mobile` `--smoke-boot` + `--headless --run-tests` -> `Passed=600 Failed=0`, `exit 0`).
- Standalone `ZeroLine.x86_64` ELF inside `podman` `debian:bookworm-slim` WSL2 (`--headless --run-tests` -> `Passed=600 Failed=0`, `exit 0`).
- All 6 Python checks (`validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, `test_asset_pipeline.py`, `verify_release_manifest.py`) exited `0`.


## [Stage 25 — Subphase 25.1] — 2026-12-09 (Photorealistic 1024x1024 PBR Bark, Foliage, Coastal & Terrain Maps)
### Added / Updated
- Authored deterministic Blender `4.5.10 LTS` PBR map baker [`build_pbr_photoreal_maps.py`](file:///h:/sniper/tools/blender/build_pbr_photoreal_maps.py) producing `1024x1024` Cycles shader-ball previews, `.blend` sources, and seamless Albedo/ORM/Normal PNGs for `mat_birch_bark`, `mat_coastal_basalt`, and `mat_dock_timber`, plus `1024x1024` upgraded albedo and OpenGL `+Y` Sobel relief normal maps for conifer needles (`mat_pine_needle_card_normal.png`) and birch leaves (`mat_birch_leaf_card_normal.png`).
- Enhanced [`terrain_biome_splat.gdshader`](file:///h:/sniper/game/world/shaders/terrain_biome_splat.gdshader) (`2.4x` micro-normal detail + height-biased ORM splat blending), [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader) (`tex_foliage_normal` + dynamic leaf roughness), [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) (canopy/undergrowth normal maps & full `mat_birch_bark` trunk PBR material), and [`pbr_library.json`](file:///h:/sniper/game/data/materials/pbr_library.json) (`19` materials + `coastal_harbor` biome layer).
- Registered `106` assets in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) and added unit tests in [`test_photoreal_pbr_maps.gd`](file:///h:/sniper/tests/unit/test_photoreal_pbr_maps.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py`: `106` registered assets (`44` `.glb`, `62` PNG PBR textures), `exit 0`.
- `godot --headless --path game -- --run-tests`: `Passed=604 Failed=0` (`exit 0`, zero warnings/leaks).
- Vulkan `Forward+` & `Forward Mobile` captures under `tests/visual_baseline/subphase_25_1/`: `ProvingGround` (`242` / `83` draws), `BorealOutpost` (`556` / `137` draws), `AridCanyon` (`164` / `52` draws), staying within `<= 250` draw calls on `Forward Mobile`.


## [Stage 25 — Subphase 25.2] — 2026-12-09 (Deeper Tactical Gear: Ghillie Concealment, Thermal/NVG Optics, Kestrel & Field Gadgets)
### Added / Updated
- Created [`tactical_gear_controller.gd`](file:///h:/sniper/game/weapons/tactical_gear_controller.gd) and [`tactical_gear_catalog.json`](file:///h:/sniper/game/data/gear/tactical_gear_catalog.json) defining 5 biome-weighted Ghillie suits (`boreal_ghillie`, `arid_multicam`, `winter_white`, `coastal_reeds_ghillie`, `default_tactical`), clip-on optic modes (`STANDARD`, `NVG-G3`, `THERMAL-WH`), Kestrel 5700 atmospheric meter telemetry, and deployable Acoustic Decoy / Laser Tripwire gadgets.
- Added `coastal_reeds_ghillie` (Rank 2 + Ghost gate) and default gear entries in [`unlock_catalog.json`](file:///h:/sniper/game/data/progression/unlock_catalog.json).
- Upgraded [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) and [`scope_overlay.gd`](file:///h:/sniper/game/ui/scope_overlay.gd) with AN/PVS-30 Gen-3 phosphor green NVG & FLIR White-Hot thermography passes plus 3D unprojected IR heat signatures inside the magnified optic FOV (`toggle_optic_mode` / `KEY_J`).
- Integrated dynamic Ghillie biome camouflage & acoustic decoy/tripwire perception across [`stealth_camouflage_evaluator.gd`](file:///h:/sniper/game/ai/stealth_camouflage_evaluator.gd), [`vision_perception_sensor.gd`](file:///h:/sniper/game/ai/vision_perception_sensor.gd), [`acoustic_perception_sensor.gd`](file:///h:/sniper/game/ai/acoustic_perception_sensor.gd), [`ai_memory_blackboard.gd`](file:///h:/sniper/game/ai/ai_memory_blackboard.gd), and [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd).
- Wired [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd), [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd) (`J`, `H`, `4`, `5`), [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), [`ballistic_dope_card.gd`](file:///h:/sniper/game/ui/ballistic_dope_card.gd), compact 2-column [`loadout_customization_panel.gd`](file:///h:/sniper/game/ui/loadout_customization_panel.gd), [`loadout_customization_overlay.gd`](file:///h:/sniper/game/ui/loadout_customization_overlay.gd), [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), and [`test_tactical_gear_and_thermal.gd`](file:///h:/sniper/tests/integration/test_tactical_gear_and_thermal.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=609 Failed=0` (`exit 0`, zero warnings/leaks).
- All 5 Python audits (`validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, `test_asset_pipeline.py`) exited `0`.
- Vulkan `Forward+` & `Forward Mobile` captures under `tests/visual_baseline/subphase_25_2/`: `boreal_outpost_thermal_forward_plus.png` (`430` draws), `proving_ground_thermal_mobile.png` (`66` draws `<= 250`), `proving_ground_armory_forward_plus.png` (`265` draws, clean 2-column layout).


## [Stage 25 — Subphase 25.3] — 2026-12-09 (Real-Time Co-Op Spotter Networking over ENetMultiplayerPeer)
### Added / Updated
- Implemented [`spotter_coop_session.gd`](file:///h:/sniper/game/gameplay/spotter_coop_session.gd) over Godot `ENetMultiplayerPeer` and isolated `SceneMultiplayer` subtrees supporting Host (`listen`) and Client (`127.0.0.1` / LAN IP) peer handshakes, callsign exchange, `target_pin`, `dope_callout`, and `assist_claim` reliable packet replication.
- Extended [`spotter_coop_relay.gd`](file:///h:/sniper/game/gameplay/spotter_coop_relay.gd) (`broadcast_target_pin`, `check_spotter_assist`) and [`progression_manager.gd`](file:///h:/sniper/game/gameplay/progression_manager.gd) (`spotter_assists` XP recording and profile serialization).
- Integrated cyan `SPOTTER_PIN` compass blips & `CO-OP` status pill in [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), Host/Join LAN controls in [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd), live spotting/kill-assist routing in [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), and two-peer loopback tests in [`test_coop_spotter_networking.gd`](file:///h:/sniper/tests/integration/test_coop_spotter_networking.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=611 Failed=0` (`exit 0`, zero warnings/leaks).
- All 5 Python audits (`validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, `test_asset_pipeline.py`) exited `0`.
- Vulkan `--smoke-boot` & [`proving_ground_main_menu_coop.png`](file:///h:/sniper/tests/visual_baseline/subphase_25_3/proving_ground_main_menu_coop.png) verified on `Intel(R) Arc(TM) 130T GPU (8GB)`.


## [Stage 25 — Subphase 25.4] — 2026-12-09 (Program G Complete — Coastal Fjord Harbor Biome & v3.1.0 QA)
### Added / Updated
- Authored Blender `4.5.10 LTS` maritime kit [`build_coastal_harbor_kit.py`](file:///h:/sniper/tools/blender/build_coastal_harbor_kit.py) generating `.blend` sources, Cycles QA previews, `_qa.json` (`PASS`), and LOD0–LOD2+`_COL` glTF `.glb` exports for `env_coastal_pier_v1`, `env_harbor_lighthouse_v1`, and `prop_shipping_container_v1` (`109` SHA-256 verified assets in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json)).
- Built third playable campaign biome [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) & [`coastal_harbor.tscn`](file:///h:/sniper/game/scenes/coastal_harbor.tscn) (`coastal_harbor.json`, [`op_cold_tide.json`](file:///h:/sniper/game/data/missions/op_cold_tide.json), [`op_cold_tide_briefing.json`](file:///h:/sniper/game/data/narrative/op_cold_tide_briefing.json), [`establishing_coastal_harbor.json`](file:///h:/sniper/game/data/cinematics/establishing_coastal_harbor.json)) featuring contoured fjord inlet water (`WaterBodyController`), sea-gale `WindField3D` corridors, destructible `CoastalRadarHitZone` & `FuelDepotHitZone` sabotage targets, coastal seabird flocks, and `TacticalNpcAgent` harbor garrison.
- Integrated `coastal_harbor` / `op_cold_tide` across [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd), [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd), [`horizon_vista_ring.gd`](file:///h:/sniper/game/world/horizon_vista_ring.gd), [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), and [`test_coastal_harbor_campaign.gd`](file:///h:/sniper/tests/integration/test_coastal_harbor_campaign.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=613 Failed=0` (`exit 0`, zero warnings/leaks).
- All 5 Python governance, security, license, provenance (`109` assets), and asset pipeline (`47` `.glb`, `62` `.png`) audits exited `0`.
- Vulkan GPU Visual QA (`Intel(R) Arc(TM) 130T GPU (8GB)`): [`coastal_harbor_vista_forward_plus.png`](file:///h:/sniper/tests/visual_baseline/subphase_25_4/coastal_harbor_vista_forward_plus.png) (`147` draws) & [`coastal_harbor_vista_mobile.png`](file:///h:/sniper/tests/visual_baseline/subphase_25_4/coastal_harbor_vista_mobile.png) (`50 <= 250` draws) + `--smoke-boot` verified.


## [Stage 26 — Subphase P26.1] — 2026-12-21 (v3.2+ Master Enhancement Plan & Gameplay/Mission Gap Audit)
### Added / Updated
- Authored [`MASTER_ENHANCEMENT_PLAN.md`](file:///h:/sniper/MASTER_ENHANCEMENT_PLAN.md) establishing the approved `v3.2+` Stages `26`–`35` (`66`-subphase) roadmap, dependency map, calibrated time/token budgets, and production-readiness gates over the preserved `v3.1.0` (`1fb8d62`) baseline.
- Published code-level audit [`docs/GAMEPLAY_MISSION_AUDIT_V3_2.md`](file:///h:/sniper/docs/GAMEPLAY_MISSION_AUDIT_V3_2.md) documenting verified `v3.1.0` gameplay/mission strengths and exact interface contracts for `P26.2`–`P26.8` (multi-phase/branching missions, unwired `CampaignSaveController` checkpoints, `VantagePointSystem`, missing Chapter III `SubarcticFortressLevel` & unlinked Chapter IV `op_cold_tide`, and `ReconDroneController` / `IntelligenceDatabase`).
- Registered Stages `26`–`35` (`P26.1`–`P35.2`) in [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md) with `P26.1` marked `COMPLETED` (`Awaiting User Approval`) and `P26.2` marked `PLANNED`.
- Appended `P26.1` completion and variance record to [`TODO.md`](file:///h:/sniper/TODO.md) (actual `~21 min` eng / `~15 min` elapsed vs `55 min` / `45 min` budget; `~16.5k` est. tokens vs `20k` / `28k` cap).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=613 Failed=0` (`exit 0`, zero regressions).
- `python tools/validate_enhancement_tracker.py`: `103` enhancement subphases (`Stages 11-35`), valid 8-state enum, DAG clean, synced with `SUBPHASE_TRACKER.md`.
- `python tools/validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.2] — 2026-12-21 (Advanced Multi-Phase & Branching Mission Architecture)
### Added / Updated
- Extended [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd) with `mission_phase_changed`, `mission_branch_activated`, `mission_checkpoint_reached`, `recon_target_surveilled`, and `intel_extracted` signals.
- Extended [`objective_spec.gd`](file:///h:/sniper/game/gameplay/objective_spec.gd) with `RECON_SURVEIL`, `HOLD_VANTAGE`, and `EXTRACT_INTEL` objective kinds plus optional `phase_id`, `branch_id`, and `hold_duration_s` fields.
- Extended [`mission_spec.gd`](file:///h:/sniper/game/gameplay/mission_spec.gd) to support `schema_version` `1` & `2` with validated `phases`, `branches`, `vantage_points`, and `checkpoints` arrays while preserving 100% compatibility with all `v3.1.0` missions.
- Upgraded [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd) with `CANCELLED` objective status, multi-phase progression & weather/auto-checkpoint phase hooks, conditional branch activation (`on_combat_alert`, `on_objective_completed`, `on_objective_failed`, `on_phase_entered`) with superseded objective cancellation, timed `HOLD_VANTAGE` evaluation, and spatial/objective checkpoint emission.
- Added [`test_advanced_mission_architecture.gd`](file:///h:/sniper/tests/integration/test_advanced_mission_architecture.gd) (`25` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=638 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.3] — 2026-12-21 (Multi-Stage Campaign Orchestration & Consequence Carry-Over)
### Added / Updated
- Extended [`campaign_arc_spec.gd`](file:///h:/sniper/game/gameplay/campaign_arc_spec.gd) with `schema_version` `1`/`2` support, `from_dict()`, `consequence_rules`, multi-prerequisite chapter unlocks (`required_all_previous`, `required_flags`, `forbidden_flags`), `get_chapter()`, and `get_next_recommended_mission()`.
- Added [`campaign_director.gd`](file:///h:/sniper/game/gameplay/campaign_director.gd) orchestrating chapter unlocks, cross-mission operational modifiers (`garrison_alert_multiplier`, `patrol_reinforcement_delta`, `xp_bonus_multiplier`, `advisories`) from `RegionalPersistence` flags/heat, gated `MissionManager` launches, outcome history, and `to_dict()`/`from_dict()` persistence.
- Added `campaign_progress_updated` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_campaign_orchestration.gd`](file:///h:/sniper/tests/integration/test_campaign_orchestration.gd) (`20` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=658 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.4] — 2026-12-21 (Dynamic Vantage Points, Nest Heat & Tactical Repositioning)
### Added / Updated
- Implemented [`vantage_point_system.gd`](file:///h:/sniper/game/gameplay/vantage_point_system.gd) with `MissionSpec.vantage_points` loading, occupancy tracking, stance/movement-scaled concealment, sway damping, wind-shelter modifiers, loud vs. suppressed/subsonic `nest_heat` accumulation, compromised-nest alternate-vantage recommendation, cooldown recovery, and `to_dict()`/`from_dict()` serialization.
- Added `vantage_state_changed` and `vantage_compromised` signals to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd) and backward-compatible `vantage_stealth_multiplier` parameter to [`stealth_camouflage_evaluator.gd`](file:///h:/sniper/game/ai/stealth_camouflage_evaluator.gd).
- Added [`test_vantage_points_and_repositioning.gd`](file:///h:/sniper/tests/integration/test_vantage_points_and_repositioning.gd) (`15` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=673 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.5] — 2026-12-21 (Branching Missions, Adaptive Scenarios & Consequences)
### Added / Updated
- Implemented [`adaptive_scenario_director.gd`](file:///h:/sniper/game/gameplay/adaptive_scenario_director.gd) with 4 escalation tiers (`COVERT`, `GUARDED`, `HUNTING`, `LOCKDOWN`), regional heat carryover from `CampaignDirector`, compromised-nest `SquadCoordinator` flanking sweeps, combat-branch lockdown + smoke responses, covert precision streak consequences (`ghost_precision_ops`), and `to_dict()`/`from_dict()` serialization.
- Added `scenario_adaptation_triggered` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd).
- Added [`test_branching_adaptive_scenarios.gd`](file:///h:/sniper/tests/integration/test_branching_adaptive_scenarios.gd) (`13` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=686 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.6] — 2026-12-21 (Mission Failure, Atomic Checkpoints, Recovery & Replay)
### Added / Updated
- Added `export_checkpoint_state()` and `restore_from_checkpoint()` to [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd) and backward-compatible `extra_state` / `mission_snapshot` persistence to [`campaign_save_controller.gd`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd).
- Implemented [`mission_recovery_controller.gd`](file:///h:/sniper/game/gameplay/mission_recovery_controller.gd) wiring `EventBus.mission_checkpoint_reached` auto-saves, `retry_from_checkpoint()` full Mission/Vantage/Adaptive/Player restoration after KIA/timeout, `.bak` corruption recovery, and clean `restart_mission()` operation replay.
- Added `mission_checkpoint_restored` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_mission_checkpoints_and_recovery.gd`](file:///h:/sniper/tests/integration/test_mission_checkpoints_and_recovery.gd) (`17` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=703 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.7] — 2026-12-21 (Dedicated Chapter III Subarctic Fortress & Chapter IV Campaign Linkage)
### Added / Updated
- Built dedicated Chapter III biome level [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd) & [`subarctic_fortress.tscn`](file:///h:/sniper/game/scenes/subarctic_fortress.tscn) using `subarctic_snow` terrain, low-snowline [`horizon_vista_ring.gd`](file:///h:/sniper/game/world/horizon_vista_ring.gd) (`snowline_m = 95.0`), `alpine_blizzard` storm atmosphere, twin arctic gale `WindField3D` corridors, fortified outpost + interactive `RadarControlConsole`, overwatch watchtower, `VantagePointSystem` snow-ridge nests, and live `TacticalNpcAgent` garrison.
- Updated [`op_iron_blizzard.json`](file:///h:/sniper/game/data/missions/op_iron_blizzard.json) to target `subarctic_snow` & `res://scenes/subarctic_fortress.tscn` and linked **`op_cold_tide`** as **Chapter IV — Cold Tide** in [`campaign_meridian_arc.json`](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json) (all 4 campaign chapters now have dedicated playable biomes).
- Wired `subarctic_fortress` / `op_iron_blizzard` across [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd), [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd), and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd).
- Added [`test_subarctic_fortress_campaign.gd`](file:///h:/sniper/tests/integration/test_subarctic_fortress_campaign.gd) (`18` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=721 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 26 — Subphase P26.8] — 2026-12-21 (Stage 26 Complete — Reconnaissance Drone & Intelligence Database)
### Added / Updated
- Implemented [`recon_drone_controller.gd`](file:///h:/sniper/game/gameplay/recon_drone_controller.gd) — tactical micro-UAV with `180 m` tether range, `75 m` ceiling, `18 m` silent altitude threshold, battery drain/auto-recall/recharge, `DAYLIGHT`/`THERMAL` optic scan ranges, and live target tagging emitting `EventBus.recon_target_surveilled` & `EventBus.target_spotted`.
- Implemented [`intelligence_database.gd`](file:///h:/sniper/game/narrative/intelligence_database.gd) storing discovered target dossiers, elimination confirmations, extracted intel artifacts (`EventBus.intel_extracted`), mission history summaries, and `to_dict()`/`from_dict()` persistence.
- Added `recon_drone_state_changed` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_recon_drone_and_intel_db.gd`](file:///h:/sniper/tests/integration/test_recon_drone_and_intel_db.gd) (`14` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=735 Failed=0` (`exit 0`, zero warnings/leaks; **+122 tests across Stage 26**).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.1] — 2026-12-21 (Player Profile & Progression Schema v2 Architecture)
### Added / Updated
- Implemented [`player_profile.gd`](file:///h:/sniper/game/gameplay/player_profile.gd) (`profile_schema_version: 2`) unifying callsign, career XP/rank, skill points/perks, requisition credits/owned equipment, earned medals, career statistics, `intel_state`, and `campaign_state` with `sync_from_progression()`, `migrate_from_v1()`, `validate()`, `to_dict()`, and `from_dict()`.
- Upgraded [`campaign_save_controller.gd`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd) to serialize `profile_v2` alongside backward-compatible v1 keys, automatically migrate legacy `v3.1.0` saves (`migrated_from_v1: true`), and preserve SHA-256 atomic `.bak` recovery.
- Added [`test_player_profile_architecture.gd`](file:///h:/sniper/tests/integration/test_player_profile_architecture.gd) (`13` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=748 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.2] — 2026-12-21 (10-Rank Ladder, Tiered Commendation Medals, Rewards & Achievements)
### Added / Updated
- Extended [`progression_manager.gd`](file:///h:/sniper/game/gameplay/progression_manager.gd) with a 10-rank operator ladder (preserving Ranks `1`–`6` titles and adding Ranks `7`–`10` up to `Apex Zero Line Commander`), 5 tiered commendation medals (`medal_ghost`, `medal_longshot`, `medal_headhunter`, `medal_spotter`, `medal_campaign_ace`) across `BRONZE`/`SILVER`/`GOLD`/`PLATINUM` with deduplicated tier upgrades and credit payouts, rank-up skill-point (`+1`/rank) & requisition credit (`+150`/rank) rewards, and 4 new achievements (`16` total).
- Added `medal_awarded` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), updated [`player_profile.gd`](file:///h:/sniper/game/gameplay/player_profile.gd) to sync medals/skill points/credits, authored [`test_xp_ranks_medals_and_rewards.gd`](file:///h:/sniper/tests/integration/test_xp_ranks_medals_and_rewards.gd) (`14` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=762 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.3] — 2026-12-21 (Data-Driven Perks, Skills & Tactical Abilities)
### Added / Updated
- Authored [`perks_catalog.json`](file:///h:/sniper/game/data/progression/perks_catalog.json) (`schema_version: 1`) with `9` tiered perks across **Marksman**, **Fieldcraft**, and **Engineering** branches.
- Implemented [`skill_perk_controller.gd`](file:///h:/sniper/game/gameplay/skill_perk_controller.gd) enforcing rank, skill-point, prerequisite, and duplicate gates on `PlayerProfile`, computing realistically clamped tactical modifiers (`breath_hold_multiplier`, `ads_sway_multiplier`, `reload_speed_multiplier`, `footstep_noise_multiplier`, `stealth_visibility_multiplier`, `vantage_heat_decay_multiplier`, `medkit_speed_multiplier`, `bleed_rate_multiplier`, `drone_battery_multiplier`, `drone_range_bonus_m`, `extra_gadget_charges`), and supporting `respec_all()` refunds.
- Added `perk_unlocked` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_perks_and_skills.gd`](file:///h:/sniper/tests/integration/test_perks_and_skills.gd) (`16` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=778 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.4] — 2026-12-21 (Equipment Economy, Customization & Unlocks)
### Added / Updated
- Authored [`equipment_economy.json`](file:///h:/sniper/game/data/progression/equipment_economy.json) (`schema_version: 1`) pricing `9` weapons, optics, specialty rounds, tactical gear, and medical consumables (`field_medkit`, `hemostatic_bandage`) plus `6` protected starter items.
- Implemented [`equipment_economy_controller.gd`](file:///h:/sniper/game/gameplay/equipment_economy_controller.gd) handling requisition credit purchases, consumable inventory stocking, sellback refunds (blocking starter items), `ProgressionManager` unlock sync, and ownership-validated loadout slot customization.
- Added `equipment_purchased` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_equipment_economy_and_customization.gd`](file:///h:/sniper/tests/integration/test_equipment_economy_and_customization.gd) (`14` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=792 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.5] — 2026-12-21 (Health, Localized Injuries, Mission Lives & Field Recovery)
### Added / Updated
- Implemented [`player_survival_system.gd`](file:///h:/sniper/game/gameplay/player_survival_system.gd) modeling localized hit-zone trauma (`HEAD`, `TORSO`, `ARM`, `LEG`), movement speed & ADS sway penalties, arterial bleeding scaled by `SkillPerkController.bleed_rate_multiplier`, timed `bandage` & `medkit` treatment scaled by `medkit_speed_multiplier`, difficulty-scaled mission lives (`3`/`2`/`1`) with tactical revive vs. final KIA, and `to_dict()`/`from_dict()` checkpoint serialization.
- Added `player_injury_updated` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_health_injuries_and_lives.gd`](file:///h:/sniper/tests/integration/test_health_injuries_and_lives.gd) (`16` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=808 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 27 — Subphase P27.6] — 2026-12-21 (Stage 27 Complete — Career Statistics & Persistent Progression)
### Added / Updated
- Implemented [`career_statistics_tracker.gd`](file:///h:/sniper/game/gameplay/career_statistics_tracker.gd) recording live shot, survival treatment, and mission telemetry onto `PlayerProfile.career_stats` and computing clamped career KPI dossiers (`accuracy_pct`, `headshot_ratio_pct`, `ghost_rate_pct`, `survival_rate_pct`, `longest_kill_m`, `injuries_treated`, medals/perks/equipment totals).
- Added Stage 27 end-to-end persistence suite [`test_career_stats_and_persistence.gd`](file:///h:/sniper/tests/integration/test_career_stats_and_persistence.gd) (`11` new checks) exercising `ProgressionManager` + `PlayerProfile` + `SkillPerkController` + `EquipmentEconomyController` + `PlayerSurvivalSystem` + `CareerStatisticsTracker` + `CampaignSaveController` SHA-256 atomic round-trip, registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=819 Failed=0` (`exit 0`, zero warnings/leaks; **+84 tests across Stage 27**, **+206 across Stages 26–27**).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.1] — 2026-12-21 (Human AI & Tactical Combat Architecture Audit)
### Added / Updated
- Published [`docs/AI_ARCHITECTURE_AUDIT_V3_2.md`](file:///h:/sniper/docs/AI_ARCHITECTURE_AUDIT_V3_2.md) auditing all `14` scripts in `game/ai/` and character IK/animation/damage modules, documenting preserved working systems and defining exact contracts for `P28.2`–`P28.7` (Behavior Trees, Drone/Tripwire Perception, Cover-Scored Squad Flanking, Adaptive Counter-Sniper Relocation/Flares/Thermal Cloak, `PhysicalBone3D` Ragdolls, and AI LOD).
### Validated
- Baseline runtime untouched (`Passed=819 Failed=0`).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.2] — 2026-12-21 (Modular Behavior Trees & Tactical Decision-Making)
### Added / Updated
- Implemented [`ai_behavior_tree.gd`](file:///h:/sniper/game/ai/ai_behavior_tree.gd) with deterministic `BTNode`, `BTSelector`, `BTSequence`, `BTCondition`, `BTAction`, `BTInverter`, `BTCooldown`, and `BTUtilitySelector` nodes.
- Implemented [`tactical_decision_tree_factory.gd`](file:///h:/sniper/game/ai/tactical_decision_tree_factory.gd) generating role-specific tactical behavior trees (`PATROL_RIFLEMAN`, `RADIO_OPERATOR`, `COUNTER_SNIPER`) prioritizing Retreat -> Seek Cover -> Role Combat (including utility-scored flanking and cooldown-gated radio calls) -> Investigation -> Patrol.
- Wired live Behavior Tree evaluation (`behavior_tree`, `bt_context`, `current_bt_intent`) into [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd), authored [`test_ai_behavior_trees.gd`](file:///h:/sniper/tests/integration/test_ai_behavior_trees.gd) (`12` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=831 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.3] — 2026-12-21 (Drone/Tripwire Perception & Adaptive Patrol Investigation)
### Added / Updated
- Extended [`acoustic_perception_sensor.gd`](file:///h:/sniper/game/ai/acoustic_perception_sensor.gd) (`queue_drone_noise()`) and [`ai_memory_blackboard.gd`](file:///h:/sniper/game/ai/ai_memory_blackboard.gd) (`drone_noise` stimulus) so low-altitude hovering UAVs elevate guard suspicion without omnisciently revealing the sniper, while high-altitude drones stay silent.
- Extended [`vision_perception_sensor.gd`](file:///h:/sniper/game/ai/vision_perception_sensor.gd) with `evaluate_gadget_beam_detection()` modeling FOV- and weather-attenuated optical laser tripwire spotting.
- Implemented [`tactical_patrol_investigator.gd`](file:///h:/sniper/game/ai/tactical_patrol_investigator.gd) generating adaptive 4-point search diamonds sized to clue specificity (tight for tripwires/bodies/traces, broad for acoustic cones) with dwell-based sector clearance.
- Added [`test_ai_perception_and_investigation.gd`](file:///h:/sniper/tests/integration/test_ai_perception_and_investigation.gd) (`10` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=841 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.4] — 2026-12-21 (Cover-Scored Flanking, Bounding Overwatch & Smoke Pushes)
### Added / Updated
- Added `find_flank_cover()` to [`tactical_cover_graph.gd`](file:///h:/sniper/game/ai/tactical_cover_graph.gd) scoring threat-shielded cover nodes laterally offset along assigned left/right flank vectors.
- Extended [`squad_coordinator.gd`](file:///h:/sniper/game/ai/squad_coordinator.gd) with `coordinate_bounding_overwatch()` and `rotate_bounding_roles()` pairing base-of-fire suppressors with non-overlapping cover-reserved flankers and deploying tactical smoke screens when exposed advance lanes lack cover.
- Added [`test_squad_cover_flanking_and_overwatch.gd`](file:///h:/sniper/tests/integration/test_squad_cover_flanking_and_overwatch.gd) (`7` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=848 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.5] — 2026-12-21 (Counter-Sniper Intelligence & Adaptive Tactics)
### Added / Updated
- Upgraded [`counter_sniper_controller.gd`](file:///h:/sniper/game/ai/counter_sniper_controller.gd) with multi-shot acoustic nest triangulation (`record_hostile_shot()` narrowing bearing cone & resetting on sniper reposition `> 15 m`), post-shot & suppression-triggered relocation (`evaluate_relocation()`), anti-NVG illumination flare deployment (`deploy_illumination_flare()` with `18 s` cooldown), and `thermal_baffled_cloak` IR attenuation (`0.28x`).
- Added `counter_sniper_flare_deployed` signal to [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), authored [`test_counter_sniper_adaptive_tactics.gd`](file:///h:/sniper/tests/integration/test_counter_sniper_adaptive_tactics.gd) (`11` new checks), and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=859 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.6] — 2026-12-21 (PhysicalBone3D Ragdolls, Impulse Transfer & Cover-Snap Motion Warping)
### Added / Updated
- Implemented [`ragdoll_physics_controller.gd`](file:///h:/sniper/game/characters/ragdoll_physics_controller.gd) creating lean 8-bone `PhysicalBoneSimulator3D` + `PhysicalBone3D` rigs over canonical 27-bone `Skeleton3D` characters, transferring clamped hit-zone ballistic impulses, auto-settling physics after `settle_timeout_s` (`3.2 s`), and cleaning up cleanly with zero leaked physics RIDs.
- Bridged `RagdollPhysicsController` into [`character_damage_reactor.gd`](file:///h:/sniper/game/characters/character_damage_reactor.gd) lethal hits (preserving procedural collapse fallback) and added directional cover-snap alignment (`begin_cover_snap_warp()` / `step_cover_snap_warp()`) to [`motion_warper.gd`](file:///h:/sniper/game/characters/motion_warper.gd).
- Added [`test_ragdolls_ik_and_motion_warping.gd`](file:///h:/sniper/tests/integration/test_ragdolls_ik_and_motion_warping.gd) (`9` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=868 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 28 — Subphase P28.7] — 2026-12-21 (Stage 28 Complete — Navigation, AI LOD & 16-Agent BT Optimization)
### Added / Updated
- Extended [`ai_lod_scheduler.gd`](file:///h:/sniper/game/ai/ai_lod_scheduler.gd) with `get_lod_telemetry()` (`agent_count`, `ticks_executed`, `ticks_skipped`, `skip_ratio_pct`, `avg_step_ms`, `max_step_ms`, `close/mid/far` counts) and per-tick distant-agent round-robin capping (`<= 4` far agents/frame).
- Added `clear_dynamic_obstacles()` lifecycle cleanup to [`tactical_nav_manager.gd`](file:///h:/sniper/game/ai/tactical_nav_manager.gd).
- Added 16-agent BT/LOD stress & dynamic obstacle suite [`test_ai_lod_and_nav_optimization.gd`](file:///h:/sniper/tests/integration/test_ai_lod_and_nav_optimization.gd) (`8` new checks) registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=876 Failed=0` (`exit 0`, zero warnings/leaks; **+57 tests across Stage 28**, **+263 across Stages 26–28**).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.1] — 2026-12-21 (Multi-Biome Wildlife Species Architecture)
### Added / Updated
- Authored [`wildlife_species.json`](file:///h:/sniper/game/data/world/wildlife_species.json) (`schema_version: 1`) cataloging `13` biome-specific species across `boreal_alpine`, `arid_canyon`, `subarctic_snow`, and `coastal_harbor` with trophic roles, locomotion speeds, herd/flock sizes, sensory radii, storm shelter flags, and predator-prey graphs.
- Implemented [`wildlife_species_registry.gd`](file:///h:/sniper/game/world/wildlife_species_registry.gd) with strict schema/trophic validation, biome & role filtering, and `is_predator_of()` queries.
- Added [`test_wildlife_species_registry.gd`](file:///h:/sniper/tests/integration/test_wildlife_species_registry.gd) (`11` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=887 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.2] — 2026-12-21 (Realistic Multi-Class Wildlife Locomotion & Animation)
### Added / Updated
- Implemented [`wildlife_locomotion_controller.gd`](file:///h:/sniper/game/world/wildlife_locomotion_controller.gd) supporting `QUADRUPED` (`IDLE`/`WALK`/`TROT`/`GALLOP`, animation speed scaling, terrain-normal basis alignment), `FLYING` (turn-rate aerodynamic banking, climb `FLAP` vs. level `SOAR`, altitude clamping), and `SWIMMING` (tail undulation, strict subsurface depth clamping, `DART` evasion).
- Added [`test_wildlife_locomotion.gd`](file:///h:/sniper/tests/integration/test_wildlife_locomotion.gd) (`8` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=895 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.3] — 2026-12-21 (Wildlife Feeding, Drinking, Resting & Fleeing)
### Added / Updated
- Implemented [`wildlife_needs_controller.gd`](file:///h:/sniper/game/world/wildlife_needs_controller.gd) simulating utility-driven hunger, thirst, fatigue, storm sheltering (`shelters_in_storm`), and fear override (`FEEDING`, `DRINKING`, `RESTING`, `SHELTERING`, `FLEEING`).
- Added [`test_wildlife_needs_and_fleeing.gd`](file:///h:/sniper/tests/integration/test_wildlife_needs_and_fleeing.gd) (`7` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=902 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.4] — 2026-12-21 (Flocking, Herd Migration & Predator-Prey Dynamics)
### Added / Updated
- Implemented [`ecosystem_behavior_simulator.gd`](file:///h:/sniper/game/world/ecosystem_behavior_simulator.gd) providing 3D boids separation/alignment/cohesion/tether flocking, time-of-day & storm herd migration corridors, and trophic predator-prey `STALK`/`CHASE` evaluation coupled to `WildlifeNeedsController`.
- Added [`test_ecosystem_flocking_and_predator_prey.gd`](file:///h:/sniper/tests/integration/test_ecosystem_flocking_and_predator_prey.gd) (`9` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=911 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.5] — 2026-12-21 (Human, Wildlife & Environmental Interactions)
### Added / Updated
- Implemented [`wildlife_interaction_coupler.gd`](file:///h:/sniper/game/world/wildlife_interaction_coupler.gd) modeling windborne human scent detection (downwind extension vs. upwind attenuation), blizzard/rain masking, and wildlife flush alarm propagation into `EventBus.wildlife_alarm_triggered` and enemy `AcousticPerceptionSensor`s.
- Added [`test_human_wildlife_interactions.gd`](file:///h:/sniper/tests/integration/test_human_wildlife_interactions.gd) (`6` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=917 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.6] — 2026-12-21 (Ecosystem Simulation Optimization — Stage 29 Complete)
### Added / Updated
- Implemented [`ecosystem_lod_scheduler.gd`](file:///h:/sniper/game/world/ecosystem_lod_scheduler.gd) providing distance-tiered wildlife simulation LOD (`NEAR 1x`, `MID 4x`, `FAR 12x`, `CULLED`), quality-tier radius & density scaling (`Ultra` through `Mobile-Battery`), per-tick distant-entity round-robin capping, and step CPU telemetry.
- Added [`test_ecosystem_lod_optimization.gd`](file:///h:/sniper/tests/integration/test_ecosystem_lod_optimization.gd) (`5` new checks including 48-entity stress validation) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=922 Failed=0` (`+46` tests across Stage 29, `exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 30 — Subphase P30.1] — 2026-12-21 (Asset & Visual Consistency Audit)
### Added / Updated
- Published [`ASSET_VISUAL_AUDIT_V3_2.md`](file:///h:/sniper/docs/ASSET_VISUAL_AUDIT_V3_2.md) auditing all `109` SHA-256 assets (`47` `.glb`, `62` `.png`), cataloguing `AUD-30-01`–`AUD-30-08`, and specifying Blender `4.5.10 LTS` contracts for `P30.2`–`P30.7`.
- Resolved `AUD-30-01`: removed unused dead constant `BOULDER_SCENE_PATH` (`prop_mossy_boulder_v1.glb`) in [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) and fixed broken `SAND_BOULDER_SCENE_PATH` in [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd) to load registered `env_boulder_cluster_v1.glb`.
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=922 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 29 — Subphase P29.6] — 2026-12-21 (Ecosystem Simulation Optimization — Stage 29 Complete)
### Added / Updated
- Implemented [`ecosystem_lod_scheduler.gd`](file:///h:/sniper/game/world/ecosystem_lod_scheduler.gd) providing distance-tiered wildlife simulation LOD (`NEAR 1x`, `MID 4x`, `FAR 12x`, `CULLED`), quality-tier radius & density scaling (`Ultra` through `Mobile-Battery`), per-tick distant-entity round-robin capping, and step CPU telemetry.
- Added [`test_ecosystem_lod_optimization.gd`](file:///h:/sniper/tests/integration/test_ecosystem_lod_optimization.gd) (`5` new checks including 48-entity stress validation) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=922 Failed=0` (`+46` tests across Stage 29, `exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 30 — Subphase P30.1] — 2026-12-21 (Asset & Visual Consistency Audit)
### Added / Updated
- Published [`ASSET_VISUAL_AUDIT_V3_2.md`](file:///h:/sniper/docs/ASSET_VISUAL_AUDIT_V3_2.md) auditing all `109` SHA-256 assets (`47` `.glb`, `62` `.png`), cataloguing `AUD-30-01`–`AUD-30-08`, and specifying Blender `4.5.10 LTS` contracts for `P30.2`–`P30.7`.
- Resolved `AUD-30-01`: removed unused dead constant `BOULDER_SCENE_PATH` (`prop_mossy_boulder_v1.glb`) in [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) and fixed broken `SAND_BOULDER_SCENE_PATH` in [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd) to load registered `env_boulder_cluster_v1.glb`.
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=922 Failed=0` (`exit 0`, zero warnings/leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 30 — Subphase P30.2] — 2026-12-21 (Anatomically Realistic Human Characters — Counter-Sniper Specialist)
### Added / Updated
- Authored Blender `4.5.10 LTS` builder [`build_counter_sniper_character.py`](file:///h:/sniper/tools/blender/build_counter_sniper_character.py) generating `art-source/characters/chr_counter_sniper_v1.blend` and `assets/characters/chr_counter_sniper_v1.glb` (`LOD0=8,284` tris, `LOD0`–`LOD3` + `_COL`, 27-bone `SkeletonProfileHumanoid` rig, ARKit blendshapes, thermal-baffled sniper hood, scrim cape, rolled shooting mat, forearm DOPE sleeve).
- Registered `chr_counter_sniper_v1` SHA-256 in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`110/110` verified assets) and synced to `game/assets/`.
- Wired `CHARACTER_PATHS["counter_sniper"]` and `Cloak` PBR fabric variation into [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd), automatic `COUNTER_SNIPER` visual rig assignment in [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd), and added `chr_counter_sniper_v1.glb` validation to [`test_production_character_models.gd`](file:///h:/sniper/tests/integration/test_production_character_models.gd).
### Validated
- Blender `validate_asset.py --require-humanoid-rig --max-lod0-tris 12500` (`PASS`), `validate_rig_rom.py` (`PASS`, `0` invalid vertices across `T_POSE`, `CROUCH_AIM`, `PRONE_AIM`, `VAULT_STRIDE`), and Cycles preview visually inspected.
- `python tests/asset/test_asset_pipeline.py` (`110/110` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=923 Failed=0`, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 30 — Subphase P30.3] — 2026-12-21 (Biome Uniforms, Maritime Fuel Tank, Recon Drone & Field Gadgets)
### Added / Updated
- Authored Blender `4.5.10 LTS` builder [`build_tactical_equipment_kit.py`](file:///h:/sniper/tools/blender/build_tactical_equipment_kit.py) generating `prop_maritime_fuel_tank_v1.glb` (`LOD0=1,724` tris), `prop_recon_drone_v1.glb`, and `prop_field_gadget_kit_v1.glb` (`LOD0`–`LOD2` + `_COL`, Cycles previews inspected, `validate_asset.py` PASS) and registered all 3 in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`113/113` assets).
- Resolved `AUD-30-02` & `AUD-30-04`: replaced the `PierFuelDepot` scaled crate proxy in [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) with `prop_maritime_fuel_tank_v1.glb`, and added `BIOME_UNIFORM_PRESETS` + `apply_biome_uniform()` to [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd).
- Added [`test_biome_equipment_and_uniforms.gd`](file:///h:/sniper/tests/integration/test_biome_equipment_and_uniforms.gd) (`5` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py` (`113/113` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=928 Failed=0`, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 30 — Subphase P30.4] — 2026-12-21 (Sub-Arctic Command Bunker & Lighthouse Interior Gallery)
### Added / Updated
- Authored Blender `4.5.10 LTS` builder [`build_subarctic_bunker_asset.py`](file:///h:/sniper/tools/blender/build_subarctic_bunker_asset.py) generating `art-source/environments/env_subarctic_bunker_v1.blend` and `assets/environments/env_subarctic_bunker_v1.glb` (`LOD0=1,916` tris, `7`-part non-blocking walkable `_COL`, sniper embrasures, snow roof cap, interior comms console & locker; Cycles preview visually inspected) and registered in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`114/114` assets).
- Resolved `AUD-30-05`: deployed `env_subarctic_bunker_v1.glb` + `SubarcticBunkerInteriorZone` (`InteriorExposureZone`) into [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd) and `HarborLighthouseGalleryZone` into [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd).
- Added [`test_bunker_and_lighthouse_interiors.gd`](file:///h:/sniper/tests/integration/test_bunker_and_lighthouse_interiors.gd) (`4` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py` (`114/114` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=932 Failed=0`, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 30 — Subphase P30.5] — 2026-12-21 (Biome Terrain, Vegetation & Environmental Scatter Assets)
### Added / Updated
- Authored Blender `4.5.10 LTS` builder [`build_biome_scatter_kit.py`](file:///h:/sniper/tools/blender/build_biome_scatter_kit.py) generating `prop_coastal_basalt_boulder_v1.glb` (`LOD0=644` tris), `prop_arid_scrub_v1.glb` (`LOD0=900` tris), and `prop_snowdrift_berm_v1.glb` (`LOD0=608` tris, `0` errors / `0` warnings, Cycles previews visually inspected; fixed `prop_arid_scrub_v1` stem tilt, decimate degenerate-mesh warning, and snow albedo luminance).
- Registered all 3 SHA-256 checksums in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`117/117` verified assets) and synced to `game/assets/`.
- Resolved `AUD-30-06`: added batched 1-draw-call `MultiMeshInstance3D` biome scatter into [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) (`22` coastal basalt boulders), [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd) (`42` arid scrub clusters), and [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd) (`18` sastrugi snowdrift berms).
- Added [`test_biome_environmental_assets.gd`](file:///h:/sniper/tests/integration/test_biome_environmental_assets.gd) (`6` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py` (`117/117` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=938 Failed=0`, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 30 — Subphase P30.6] — 2026-12-21 (Expanded Character, Wildlife & Vehicle Animations)
### Added / Updated
- Expanded Blender `4.5.10 LTS` builder [`build_humanoid_locomotion_anims.py`](file:///h:/sniper/tools/blender/build_humanoid_locomotion_anims.py) from `8` to `13` cyclic NLA tracks (`Cover_Lean_L`, `Cover_Lean_R`, `Gadget_Deploy`, `Sniper_Brace`, `Injury_Limp_Walk`), re-validated (`27` bones, `0` errors), exported `chr_humanoid_anims_v1.glb` (`314,784` B), and updated SHA-256 in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json).
- Resolved `AUD-30-07`: wired 5 new state-machine nodes & `set_tactical_action()`/`clear_tactical_action()` in [`locomotion_anim_controller.gd`](file:///h:/sniper/game/characters/locomotion_anim_controller.gd), added `sync_animation_player()` in [`wildlife_locomotion_controller.gd`](file:///h:/sniper/game/world/wildlife_locomotion_controller.gd), and added braking/cornering suspension pitch/roll dive in [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd).
- Added [`test_expanded_animations.gd`](file:///h:/sniper/tests/integration/test_expanded_animations.gd) (`4` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py` (`117/117` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=942 Failed=0`, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 30 — Subphase P30.7] — 2026-12-21 (Cross-Biome PBR Materials & Authenticity — Stage 30 Complete)
### Added / Updated
- Authored Blender `4.5.10 LTS` baker [`build_stage30_pbr_maps.py`](file:///h:/sniper/tools/blender/build_stage30_pbr_maps.py) producing `3` new seamless `1024×1024` Cycles PBR texture families (`mat_wet_basalt`, `mat_frost_concrete`, `mat_desert_fabric` → `9` PNG maps + `.blend` + visually inspected shader-ball previews) and registered all `9` SHA-256 entries in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) (`126/126` verified assets).
- Resolved `AUD-30-08`: added all 3 families to [`pbr_library.json`](file:///h:/sniper/game/data/materials/pbr_library.json), bound `mat_wet_basalt` in [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd), `mat_frost_concrete` in [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd), and `mat_desert_fabric` in [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd) for `arid_canyon` uniforms.
- Added [`test_stage30_pbr_authenticity.gd`](file:///h:/sniper/tests/integration/test_stage30_pbr_authenticity.gd) (`5` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `python tests/asset/test_asset_pipeline.py` (`126/126` assets), `godot --headless --import --path game` + `--run-tests` (`Passed=947 Failed=0`, `+25` across Stage 30, `exit 0`, zero leaks), and all 4 Python governance audits passed.


## [Stage 31 — Subphase P31.1] — 2026-12-21 (CPU/GPU Profiling & 1% / 0.1% Low FPS Baselines)
### Added / Updated
- Extended [`perf_telemetry.gd`](file:///h:/sniper/game/core/perf_telemetry.gd) and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) with `compute_low_fps_from_ms()`, `get_one_percent_low_fps()`, and `get_point_one_percent_low_fps()`.
- Captured real Intel Arc `130T` Vulkan multi-biome baselines in `tests/performance/stage31_1_forward_plus.json` & `stage31_1_mobile.json` and documented §1.17 + `PERF-31-01..03` targets in [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md).
- Added unit verification for `1%`/`0.1%` low FPS math and empty-buffer safety in [`test_thermal_and_perf_budgets.gd`](file:///h:/sniper/tests/unit/test_thermal_and_perf_budgets.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=948 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.2] — 2026-12-21 (Hierarchical LOD & Visibility Management)
### Added / Updated
- Extended [`world_lod_and_streaming.gd`](file:///h:/sniper/game/world/world_lod_and_streaming.gd) with `register_visibility_node()`, `apply_visibility_ranges()` (auto-called on `apply_quality_tier()`), and `get_visibility_telemetry()` using `GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF`.
- Wired scatter/foliage visibility-range culling across [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd), [`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd), and [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd).
- Added [`test_hlod_visibility_optimization.gd`](file:///h:/sniper/tests/integration/test_hlod_visibility_optimization.gd) (`5` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=953 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.3] — 2026-12-21 (Occlusion Culling & Draw-Call Optimization)
### Added / Updated
- Enabled `rendering/occlusion_culling/use_occlusion_culling=true` in [`project.godot`](file:///h:/sniper/game/project.godot) and created [`occlusion_culler_builder.gd`](file:///h:/sniper/game/world/occlusion_culler_builder.gd) generating conservative `BoxOccluder3D` proxies around solid structures, bunkers, cliffs, and containers across [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`subarctic_fortress_level.gd`](file:///h:/sniper/game/world/subarctic_fortress_level.gd), and [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd).
- Switched `BorealOutpostLevel` directional shadows to `SHADOW_PARALLEL_2_SPLITS` (`190 m`) and disabled shadow casting on low scree & `arid_scrub_mm` scatter.
- Added [`test_occlusion_culling.gd`](file:///h:/sniper/tests/integration/test_occlusion_culling.gd) (`4` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- Real **Intel Arc `130T` `Forward+`** benchmark (`tests/performance/stage31_3_forward_plus.json`): **`BorealOutpostLevel` draw calls `856` → `634` (`-222` / `-25.9%`, `PERF-31-01` resolved)**, `AridCanyonLevel` `310` → `306`.
- `godot --headless --path game -- --run-tests`: `Passed=957 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 31 — Subphase P31.4] — 2026-12-21 (Texture Streaming & Memory Management)
### Added / Updated
- Upgraded [`pbr_material_library.gd`](file:///h:/sniper/game/world/pbr_material_library.gd) with texture caching (`_texture_cache`), tier-scaled `apply_quality_tier()` filtering, `evict_unused_materials()`, `clear_cache()`, and `get_cache_stats()`.
- Released procedural decal textures & materials in [`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd) `_cleanup_owned_nodes()` and cleared active level PBR caches in [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd) `_exit_tree()` (partial mitigation for `PERF-31-02`; full Vulkan soak confirmation tracked in `P33.5`).
- Added [`test_texture_memory_management.gd`](file:///h:/sniper/tests/integration/test_texture_memory_management.gd) (`5` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=962 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.5] — 2026-12-21 (Tier-Aware Lighting, Shadows & GI Gating)
### Added / Updated
- Added `apply_lighting_tier()` and `get_lighting_tier_snapshot()` in [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd) scaling `directional_shadow_mode` (`4-split` `ULTRA`/`HIGH`, `2-split` `MEDIUM`, `ORTHOGONAL` `LOW`/`MOBILE_BATTERY`), `directional_shadow_max_distance` (`320/260/190/110/0 m`), renderer-safe SSAO/volumetric fog/SDFGI gating, and live propagation into `PbrMaterialLibrary.apply_quality_tier()`.
- Added [`test_lighting_and_shadow_tiers.gd`](file:///h:/sniper/tests/integration/test_lighting_and_shadow_tiers.gd) (`4` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=966 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.6] — 2026-12-21 (Shader, Scope, NVG & Thermal Optimization)
### Added / Updated
- Extended [`shader_prewarmer.gd`](file:///h:/sniper/game/core/shader_prewarmer.gd) with `CORE_SHADER_PATHS` (all 7 `.gdshader` files) and `prewarm_core_shaders()`.
- Added `enable_grain` ALU bypass uniform in [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) and `apply_quality_tier()` in [`scope_overlay.gd`](file:///h:/sniper/game/ui/scope_overlay.gd) scaling PiP `SubViewport` resolution (`512/384/256/0/0`) and disabling NVG/thermal trig grain/scanlines on `LOW`/`MOBILE_BATTERY`.
- Added [`test_shader_and_scope_optimization.gd`](file:///h:/sniper/tests/integration/test_shader_and_scope_optimization.gd) (`2` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=968 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.7] — 2026-12-21 (Object Pooling & Simulation Scheduling)
### Added / Updated
- Implemented [`simulation_scheduler.gd`](file:///h:/sniper/game/core/simulation_scheduler.gd) (`CRITICAL`/`STANDARD`/`LOW` priority tiers, accumulated delta conservation, round-robin budget capping, and `get_scheduler_telemetry()`).
- Extended [`pool_manager.gd`](file:///h:/sniper/game/core/pool_manager.gd) with hit/miss/release counters and `get_pool_stats()`.
- Added [`test_simulation_scheduler_and_pooling.gd`](file:///h:/sniper/tests/integration/test_simulation_scheduler_and_pooling.gd) (`2` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=970 Failed=0` (`exit 0`, zero leaks).
- `python tools/validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, and `audit_provenance_and_deps.py`: all exited `0`.


## [Stage 31 — Subphase P31.8] — 2026-12-21 (Adaptive Hardware-Quality Profiles — Stage 31 Complete)
### Added / Updated
- Added `QualityAdapter.get_profile_summary(tier)` in [`quality_adapter.gd`](file:///h:/sniper/game/platform/contracts/quality_adapter.gd) unifying `render_scale`, `lod_scale`, `shadow_distance_m`, `anisotropic_enabled`, `pip_resolution`, `scope_grain_enabled`, and `target_fps` across all 5 tiers.
- Resolved `PERF-31-03` and captured uncapped **Intel Arc `130T`** Stage 31 final telemetry (`tests/performance/stage31_8_{forward_plus,mobile}_novsync.json`, [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md) §1.18): **`Forward+` `127.0 avg FPS`** (`17.4` 1% low) and **`Forward Mobile` `178.4 avg FPS`** (`28.0` 1% low).
- Added [`test_adaptive_quality_profiles.gd`](file:///h:/sniper/tests/integration/test_adaptive_quality_profiles.gd) (`3` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=973 Failed=0` (`+26` across Stage 31, `exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.1] — 2026-12-21 (Gameplay UI/UX Audit)
### Added / Updated
- Published [`UX_UI_AUDIT_V3_2.md`](file:///h:/sniper/docs/UX_UI_AUDIT_V3_2.md) auditing all `22` `game/ui/*.gd` scripts (`5,528` LOC), identifying 6 prioritized gaps (`UX-32-01`–`UX-32-06`), and defining contracts for `P32.2`–`P32.7`.
### Validated
- Runtime untouched (`Passed=973 Failed=0` baseline preserved).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.2] — 2026-12-21 (Weapon Handling & Trauma HUD Feedback)
### Added / Updated
- Implemented [`weapon_handling_feedback.gd`](file:///h:/sniper/game/weapons/weapon_handling_feedback.gd) (damped recoil recovery, stance/suppressor scaling, arm-injury & breath-hold sway, and distinct `HEADSHOT`/`KILL`/`ARMOR_DEFLECT`/`HIT` confirmations).
- Resolved `UX-32-01`: wired `EventBus.player_injury_updated` into [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) bottom-left trauma/bleeding/lives readout.
- Added [`test_weapon_handling_and_hud_feedback.gd`](file:///h:/sniper/tests/integration/test_weapon_handling_and_hud_feedback.gd) (`5` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=978 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.3] — 2026-12-21 (Spatial Audio & Environmental Acoustics)
### Added / Updated
- Implemented [`spatial_acoustics_controller.gd`](file:///h:/sniper/game/audio/spatial_acoustics_controller.gd) modeling biome-specific slapback echoes (`boreal_alpine`, `arid_canyon`, `subarctic_snow`, `coastal_harbor`), interior enclosure reverb presets (bunker/cabin/lighthouse/cave), distance air-absorption LPF rolloff, solid-cover occlusion attenuation, and signed horizontal azimuth (`UX-32-02` resolved).
- Added [`test_spatial_acoustics.gd`](file:///h:/sniper/tests/integration/test_spatial_acoustics.gd) (`4` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=982 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.4] — 2026-12-21 (Cinematics, Transitions & Chapter III Establishing Sweep)
### Added / Updated
- Implemented [`transition_cinematic_controller.gd`](file:///h:/sniper/game/cinematics/transition_cinematic_controller.gd) (`FADE_IN`/`HOLD`/`FADE_OUT` envelopes, operation title/subtitle cards, reduced-motion bypass) and authored [`establishing_subarctic_fortress.json`](file:///h:/sniper/game/data/cinematics/establishing_subarctic_fortress.json) (`UX-32-03` resolved).
- Added [`test_cinematics_and_transitions.gd`](file:///h:/sniper/tests/integration/test_cinematics_and_transitions.gd) (`3` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game` + `--run-tests`: `Passed=985 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.5] — 2026-12-21 (Mission Briefings & Debriefings v3.2)
### Added / Updated
- Upgraded [`mission_planning_overlay.gd`](file:///h:/sniper/game/ui/mission_planning_overlay.gd) with `set_tactical_intel_summary()` and automatic phase/branch/vantage count rendering.
- Upgraded [`mission_debrief_overlay.gd`](file:///h:/sniper/game/ui/mission_debrief_overlay.gd) with `set_career_and_medals_summary()` rendering earned medals, credits, accuracy, and longest-shot KPIs (`UX-32-04` resolved).
- Added [`test_briefings_and_debriefings_v32.gd`](file:///h:/sniper/tests/integration/test_briefings_and_debriefings_v32.gd) (`2` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=987 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.6] — 2026-12-21 (Accessibility v3.2 & WCAG Verification)
### Added / Updated
- Extended [`accessibility_profile.gd`](file:///h:/sniper/game/ui/accessibility_profile.gd) (`schema_version: 2`) with clamped `ui_text_scale` (`0.85–1.35×`) and `reduced_motion` persistence.
- Added `get_scaled_font_size(role, scale_mult, is_touch)` to [`ui_design_tokens.gd`](file:///h:/sniper/game/ui/ui_design_tokens.gd) (`UX-32-05` resolved).
- Added [`test_accessibility_v32.gd`](file:///h:/sniper/tests/integration/test_accessibility_v32.gd) (`4` new checks verifying serialization, clamping, scaling, and `>= 4.5:1` WCAG 2.1 AA contrast across all 5 palettes) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=991 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 32 — Subphase P32.7] — 2026-12-21 (Immersion Polish & Stage 32 Closeout)
### Added / Updated
- Upgraded [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) (`UX-32-06` resolved):
  - Added recon drone HUD readout (`update_drone_hud_status`, `get_drone_hud_text`, `is_drone_hud_visible`) wired to `EventBus.recon_drone_state_changed` and `EventBus.recon_target_surveilled` with low-battery warning colors (`<= 35%` amber, `<= 15%` red) and cutscene hiding.
  - Added diegetic breath-hold stamina/heartbeat pulse ring (`update_breath_hold_pulse`, `get_breath_hold_state`, `set_reduced_motion`) synced to `PlayerController.is_holding_breath` and `AccessibilityProfile.reduced_motion`.
  - Added stealth status icon clarity (`○ UNDETECTED`, `? SUSPICIOUS`, `! ALERT SEARCHING`, `▲ COMBAT`).
- Added [`test_immersion_polish_v32.gd`](file:///h:/sniper/tests/integration/test_immersion_polish_v32.gd) (`15` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1006 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.
- **Stage 32 Complete (`7/7` subphases; `UX-32-01`–`UX-32-06` resolved).**


## [Stage 35 — Subphase P35.1] — 2026-12-21 (Co-Op Spotter v2)
### Added / Updated
- Extended [`spotter_coop_session.gd`](file:///h:/sniper/game/gameplay/spotter_coop_session.gd):
  - Replicated 3D spotter avatar/stance (`send_avatar_state`, `spawn_or_update_remote_avatar`) instantiating real Blender `chr_operator_sniper_v1.glb` via `CharacterVisualRig` with biome uniforms and crouch/prone posture offsets.
  - Deterministic weather/wind seed sync (`send_weather_sync`, `apply_weather_sync_to`, auto-sent to joining peers by host) aligning `AtmosphereController` and `WindField3D` gust phase.
  - Typed tactical pings (`send_tactical_ping`: `ENEMY`, `WIND_CALL`, `COVER`, `EXFIL`).
  - Hardened `_on_peer_packet` with `MAX_PACKET_BYTES` (`8192`), finite/bounded Vector3 checks, string-length capping, enum validation, sequence ordering, and `rejected_packet_count` telemetry.
- Added [`ping_wheel_overlay.gd`](file:///h:/sniper/game/ui/ping_wheel_overlay.gd) (desktop mouse/hotkeys `1–4`/`Esc` + touch drag/tap, `reduced_motion` safe) and wired `toggle_ping_wheel()` / cutscene hiding into [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd).
- Added [`test_coop_spotter_v2.gd`](file:///h:/sniper/tests/integration/test_coop_spotter_v2.gd) (`6` new checks on ENet loopback) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game && --run-tests`: `Passed=1012 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 35 — Subphase P35.2] — 2026-12-21 (Mission Variations, Modifiers & Content SDK v2)
### Added / Updated
- Implemented [`mission_variation_generator.gd`](file:///h:/sniper/game/gameplay/mission_variation_generator.gd) (deterministic seed-based variation generator without mutating base `MissionSpec`, biome weather pools, bounded patrol jitter, 5 replay modifiers with deduplicated reward multipliers & caps).
- Upgraded [`mod_scenario_validator.gd`](file:///h:/sniper/game/gameplay/mod_scenario_validator.gd) to schema v2 (all 5 campaign scenes & biomes, `replay_modifiers` allowlist, `validate_content_pack()` for `mission`/`weapon`/`biome` manifests, strict security/bounds rejection).
- Published [`CONTENT_SDK_V2.md`](file:///h:/sniper/docs/CONTENT_SDK_V2.md).
- Added [`test_mission_variations_and_sdk_v2.gd`](file:///h:/sniper/tests/integration/test_mission_variations_and_sdk_v2.gd) (`15` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
### Validated
- `godot --headless --import --path game && --run-tests`: `Passed=1027 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.
- **Stage 35 Complete (`2/2` subphases).**


## [Stage 33 — Subphase P33.1] — 2026-12-21 (Functional & Regression Testing Audit)
### Added / Updated
- Audited all `167` test suites (`0` orphans in `test_harness.gd`) and `100` critical subsystem scripts (`gameplay`, `ballistics`, `weapons`, `ai`, `ui`, `audio`, `cinematics`), closing the final `2` unreferenced classes (`ObjectiveSpec`, `AttachmentSpec`) to reach `100/100 (100.0%)` static reference coverage.
- Added [`test_stage33_functional_regression.gd`](file:///h:/sniper/tests/integration/test_stage33_functional_regression.gd) (`13` new checks covering `ObjectiveSpec`, `AttachmentSpec`, and cross-system Stage 26–35 gameplay flow) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
- Published [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) documenting suite inventory, verification commands, and open items (`NAV-33-01`, `PERF-31-02`, external hardware gates).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1040 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.2] — 2026-12-21 (Ballistics, Collision & Physics Validation)
### Added / Updated
- Added [`test_stage33_ballistics_and_physics_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_ballistics_and_physics_validation.gd) (`24` new quantitative checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
- Recorded verified RK4 trajectory curve, step convergence, air density, wind corridor, terminal ballistics, hitbox multiplier, and ragdoll impulse clamping results in [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) (`169` suites, `0` orphans).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1064 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.3] — 2026-12-21 (AI, Animation & Navigation Validation)
### Added / Updated
- Tuned [`tactical_nav_manager.gd`](file:///h:/sniper/game/ai/tactical_nav_manager.gd) (`cell_size=0.35`, `agent_radius=0.35`, `region_min_size=4.0`, `edge_max_error=1.6`) and added `navigation/3d/merge_rasterizer_cell_scale=0.5` in [`project.godot`](file:///h:/sniper/game/project.godot) — reduced `NAV-33-01` edge warnings from `4 → 2` (un-suppressed) with zero `agent_radius` precision warnings and intact `1.4 m` doorway pathing.
- Added [`test_stage33_ai_anim_nav_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_ai_anim_nav_validation.gd) (`7` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
- Updated [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) (`170` suites, `0` orphans).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1071 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.4] — 2026-12-21 (Gameplay, Progression & Persistence Validation)
### Added / Updated
- Added [`test_stage33_progression_and_persistence_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_progression_and_persistence_validation.gd) (`16` new checks covering SHA-256 `.bak` corruption recovery, future `save_version` rejection, economy invariants, survival trauma/bleed/lives roundtrips, and checkpoint recovery) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
- Updated [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) (`171` suites, `0` orphans).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1087 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.5] — 2026-12-21 (Memory Leaks & Multi-Biome Soak Stability)
### Added / Updated
- Fixed dangling `level_ref`/`pbr_library` references in [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd), [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), and [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd).
- Executed `3×` 4-biome (`12`-switch) Vulkan soak on Intel Arc `130T` (`Forward+` & `Forward Mobile`), proving `0.0 MB` VRAM delta, `0` ObjectDB delta, and `0` orphan node delta; characterized `PERF-31-02` as a constant one-time `7`-RID Godot `4.7.2`/Vulkan exit warning (zero per-switch leak).
- Updated [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md) and [`TESTING.md`](file:///h:/sniper/docs/TESTING.md).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1087 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.6] — 2026-12-21 (Final Hardware & Performance Validation)
### Added / Updated
- Captured uncapped Intel Arc `130T` Vulkan benchmarks into [`stage33_6_forward_plus_novsync.json`](file:///h:/sniper/tests/performance/stage33_6_forward_plus_novsync.json) (`113.8 avg FPS`, `18.3` 1% low, `15.05 ms` p99) and [`stage33_6_mobile_novsync.json`](file:///h:/sniper/tests/performance/stage33_6_mobile_novsync.json) (`181.2 avg FPS`, `32.1` 1% low, `10.09 ms` p99).
- Documented comparison against `P31.8` baselines and unavailable external physical devices in [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md) §1.19.
### Validated
- Both Vulkan benchmarks exited `0`; all 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.7] — 2026-12-21 (Security, Multiplayer Fuzz & Edge-Case Testing)
### Added / Updated
- Added [`test_stage33_security_and_edge_cases.gd`](file:///h:/sniper/tests/integration/test_stage33_security_and_edge_cases.gd) (`13` new checks) and registered it in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
- Hardened [`storage_adapter.gd`](file:///h:/sniper/game/platform/contracts/storage_adapter.gd#L22-L24) (`SEC-33-01`) to strip `..` and slashes with empty-name fallback.
- Updated [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) (`172` suites, `0` orphans).
### Validated
- `godot --headless --path game -- --run-tests`: `Passed=1100 Failed=0` (`exit 0`, zero leaks).
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.8] — 2026-12-21 (Final Acceptance, Defect Closure & Stage 33 Sign-Off)
### Added / Updated
- Reconciled all Stage 26–35 defects (`0` open `P0`/`P1`) and finalized [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) §8 QA sign-off ledger (`172` suites, `1,100/1,100` passing, `100/100` critical refs, verified Intel Arc `130T` telemetry, explicit external hardware caveats).
- Updated [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md) unlocking Stage 34 (`P34.1` → `PLANNED`).
### Validated
- All 4 Python governance audits exited `0`.
- **Stage 33 Complete (`8/8` subphases).**


## [Stage 34 — Subphase P34.1] — 2026-12-21 (Build Pipeline Audit)
### Added / Updated
- Published [`BUILD_PIPELINE_AUDIT_V3_2.md`](file:///h:/sniper/docs/BUILD_PIPELINE_AUDIT_V3_2.md) confirming `35/35` local Godot `4.7.2.stable` templates, `5/5` presets, and `import_etc2_astc`/`import_s3tc_bptc` enabled, while cataloguing `REL-34-01` (macOS nested ZIP), `REL-34-02` (tag-push guard bug), `REL-34-03` (`release_pipeline.ps1` defaults), and `REL-34-04` (empty git remote / absent local Android SDK).
### Validated
- All 4 Python governance audits exited `0`.


## [Stage 33 — Subphase P33.8] — 2026-12-21 (Final Acceptance, Defect Closure & Stage 33 Sign-Off)
### Added / Updated
- Reconciled all Stage 26–35 defects (`0` open `P0`/`P1`) and finalized [`TESTING.md`](file:///h:/sniper/docs/TESTING.md) §8 QA sign-off ledger (`172` suites, `1,100/1,100` passing, `100/100` critical refs, verified Intel Arc `130T` telemetry, explicit external hardware caveats).
- Updated [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md) unlocking Stage 34 (`P34.1` → `PLANNED`).
### Validated
- All 4 Python governance audits exited `0`.
- **Stage 33 Complete (`8/8` subphases).**


## [Stage 34 — Subphase P34.1] — 2026-12-21 (Build Pipeline Audit)
### Added / Updated
- Published [`BUILD_PIPELINE_AUDIT_V3_2.md`](file:///h:/sniper/docs/BUILD_PIPELINE_AUDIT_V3_2.md) confirming `35/35` local Godot `4.7.2.stable` templates, `5/5` presets, and `import_etc2_astc`/`import_s3tc_bptc` enabled, while cataloguing `REL-34-01` (macOS nested ZIP), `REL-34-02` (tag-push guard bug), `REL-34-03` (`release_pipeline.ps1` defaults), and `REL-34-04` (empty git remote / absent local Android SDK).
### Validated
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.2] — 2026-12-21 (Windows & Linux Standalone Validation)
### Added / Updated
- Exported standalone release builds: `dist/release-v3.2.0/windows/ZeroLine.exe` (`109,127,680` B) + `ZeroLine.pck` (`70,902,804` B) and `dist/release-v3.2.0/linux/ZeroLine.x86_64` (`73,519,416` B, ELF64) + `ZeroLine.pck` (`70,902,804` B).
- Bundled `LICENSE` & `THIRD_PARTY_NOTICES.md`, generated `SHA256SUMS.txt` & `build-metadata.json`, and verified both bundles via `tools/verify_release_manifest.py`.
### Validated
- Windows `ZeroLine.exe`: `Forward+` & `Forward Mobile` GPU `--smoke-boot` (`exit 0`) + standalone `--run-tests` (`exit 0`).
- Linux `ZeroLine.x86_64` (Podman `debian:bookworm-slim`): **`Passed=1100 Failed=0`** (`exit 0`, zero leaks). *(Bare-metal Linux GUI remains an external gate.)*
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.3] — 2026-12-21 (macOS Universal Export & Bundle Validation)
### Added / Updated
- Exported `dist/release-v3.2.0/macos/ZeroLine-macOS-universal.zip` (`129,722,359` B), bundled `LICENSE` & `THIRD_PARTY_NOTICES.md`, generated `SHA256SUMS.txt` & `build-metadata.json`, and verified via `tools/verify_release_manifest.py` (`unsigned-validation`).
### Validated
- Verified internal `Zero Line.app` bundle (`6` ZIP entries): `Info.plist` (`1,768` B), `MacOS/Zero Line` (`170,132,160` B), `Resources/Zero Line.pck` (`70,902,804` B). *(Apple Silicon/Metal runtime & notarization remain external macOS gates; CI nested-ZIP fix `REL-34-01` queued for `P34.6`.)*
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.4] — 2026-12-21 (Android ARM64 Pack Validation)
### Added / Updated
- Exported `dist/release-v3.2.0/android/ZeroLine-arm64.pck` (`70,902,804` B — exact byte match with Win/Linux/macOS), bundled `LICENSE` & `THIRD_PARTY_NOTICES.md`, generated `SHA256SUMS.txt` & `build-metadata.json`, and verified via `tools/verify_release_manifest.py` (`unsigned-validation`).
### Validated
- Confirmed `arm64-v8a=true`, `com.zeroline.game`, and `import_etc2_astc=true`. *(OpenJDK 17/Android SDK APK compile, physical handset QA & keystore signing remain external gates.)*
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.5] — 2026-12-21 (iOS ARM64 Pack Validation)
### Added / Updated
- Exported `dist/release-v3.2.0/ios/ZeroLine-ios.pck` (`70,902,852` B), bundled `LICENSE` & `THIRD_PARTY_NOTICES.md`, generated `SHA256SUMS.txt` & `build-metadata.json`, and verified via `tools/verify_release_manifest.py` (`unsigned-validation`).
### Validated
- Confirmed `arm64=true`, `com.zeroline.game`, `import_etc2_astc=true`, and `ResponsiveSafeContainer` safe-area margins. *(macOS Xcode archive/IPA, Apple signing & physical iOS device QA remain external gates.)*
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.6] — 2026-12-21 (GitHub Actions Fixes & Independent Artifacts)
### Added / Updated
- Updated [`.github/workflows/build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml):
  - **`REL-34-01` resolved:** `build-macos` exports to `$RUNNER_TEMP`, unpacks `Zero Line.app` via `ditto -x -k` directly into `dist/macos/`, and removes the temporary `.zip` before `upload-artifact@v4` (**zero nested ZIP**).
  - **`REL-34-02` resolved:** All 5 build jobs now trigger on both `v*` tag pushes and selective `workflow_dispatch` (`github.event_name == 'push' || inputs.target == 'all' || inputs.target == '<target>'`) with safe `project_path='game'` defaults.
### Validated
- `yaml.safe_load` passed (`precheck` + 5 independent platform jobs); `scripts/package_artifact.py` verified safe for unpacked `.app` trees.
- All 4 Python governance audits exited `0`.


## [Stage 34 — Subphase P34.7 & v3.2.0 Program Closeout] — 2026-12-21
### Added / Updated
- Resolved `REL-34-03` in [`scripts/release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1#L3-L4) (`$ReleaseVersion = "3.2.0"`, `$ExpectedTestCount = 1100`).
- Generated and cryptographically verified master `dist/release-v3.2.0/release-manifest.json` across all `5` standalone bundles (`windows`, `linux`, `macos`, `android`, `ios` — `unsigned-validation`).
- Published [`RELEASE_READINESS.md`](file:///h:/sniper/docs/RELEASE_READINESS.md) documenting complete `v3.2.0` verification, performance, defect closure, and external store-signing/hardware gates.
### Validated
- `python tools/verify_release_manifest.py dist/release-v3.2.0`: **`5 bundle(s) SHA-256 verified`**.
- All 4 Python governance audits exited `0`.
- **Stage 34 Complete (`7/7` subphases). Zero Line v3.2+ Master Enhancement Program Complete (`66/66` subphases).**
- **Final User Approval Recorded:** `P34.7` marked `Approved`. All `103/103` enhancement subphases (`66/66` v3.2+) closed cleanly.


## [Post-v3.2.0 CI Fix — GitHub Actions App Artifacts] — 2026-12-21
### Fixed in [`.github/workflows/build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml)
- Fixed empty `inputs.configuration` artifact name bug on `v*` tag pushes (`inputs.configuration || 'release'`), changed `workflow_dispatch` default to `release`, and added `validate_enhancement_tracker.py` to `precheck`.
- Hardened Windows verification with `Start-Process -Wait -PassThru` for reliable GUI-subsystem exit codes and added `set -euo pipefail` + non-empty binary checks across Linux, macOS, Android, and iOS.
- Added macOS unpacked `Zero Line.app` headless `--smoke-boot` check (non-nested artifact, zero inner ZIP).
- Added Android `editor_settings-4.7.tres` configuration (`JAVA_HOME`, `ANDROID_HOME`, ephemeral `keytool` debug keystore) so `--export-debug "Android"` actually produces an installable `ZeroLine-arm64.apk`.
- Replaced iOS `.pck`-only placeholder step with real Godot Xcode project export (`export_project_only=true` on ephemeral CI copy) + `xcodebuild -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO` producing an unsigned runnable `ZeroLine.app` simulator bundle.
### Validated
- `yaml.safe_load` + embedded Python syntax check passed (`precheck` + 5 independent platform jobs).
- All 4 Python governance audits exited `0` (`952` tracked text files scanned, `0` secrets).
