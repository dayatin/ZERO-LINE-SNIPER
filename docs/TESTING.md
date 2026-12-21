# Zero Line — Testing & Verification Ledger (`P33.1`)

**Last Updated:** 2026-12-21  
**Engine:** Godot `4.7.2-stable` (headless + Vulkan `Forward+` / `Forward Mobile` on Windows 11, Intel Core Ultra 5 225H, Intel Arc `130T`)  
**Scope:** Automated unit, integration, and end-to-end gameplay regression suites registered in [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd), plus Python governance & asset pipeline audits.

---

## 1. Suite Inventory & Critical Module Coverage

| Category | Registered Test Files | Orphans |
| --- | ---: | ---: |
| `tests/unit/` | `52` | `0` |
| `tests/integration/` | `110` *(incl. Stage 33 suites)* | `0` |
| `tests/gameplay/` | `10` | `0` |
| **Total** | **`172`** | **`0`** |

- **Critical subsystem static class-reference coverage** (`gameplay`, `ballistics`, `weapons`, `ai`, `ui`, `audio`, `cinematics` — `100` scripts): **`100 / 100` (`100.0%`)** referenced directly across automated test suites after closing `ObjectiveSpec` and `AttachmentSpec` in `P33.1`.
  - *(Note: Static class-reference coverage confirms every critical module has direct test assertions; it is not a line-by-line runtime branch profiler.)*

## 2. Verification Entrypoints

| Check | Command | Status |
| --- | --- | --- |
| Full headless Godot suite | `Godot_v4.7.2-stable_win64_console.exe --headless --path game -- --run-tests` | `Passed=1100 Failed=0` (`exit 0`, zero leaks) |
| Enhancement tracker DAG & sync | `python tools/validate_enhancement_tracker.py` | `exit 0` (`103` subphases) |
| Repo layout & Git hygiene | `python tools/validate_repo.py` | `exit 0` |
| Secrets, licenses & GDScript security | `python tools/audit_security_licenses.py` | `exit 0` (`0` secrets) |
| Asset provenance SHA-256 | `python tools/audit_provenance_and_deps.py` | `exit 0` (`126` assets, `94,310,462` B) |

## 3. Ballistics, Collision & Physics Validation (`P33.2`)
Validated in [`test_stage33_ballistics_and_physics_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_ballistics_and_physics_validation.gd) (`24` assertions, 0 failures):
- **7.62×51mm Match RK4 profile** (`860 m/s`, `G7 BC 0.245`, `4.0 m/s` crosswind): `100 m` → `0.07 m` drop / `809.2 m/s`; `500 m` → `2.05 m` / `634.4 m/s`; `1000 m` → `10.38 m` / `467.7 m/s`; `1500 m` → `30.25 m` / `345.8 m/s`. Zero `NaN`/`INF`, strictly monotonic drop/decay/flight time.
- **Step-size convergence (`1000 m`, `dt=0.002` vs `0.005`):** `< 0.08 m` drop delta.
- **Air density & Coriolis/spin drift:** High altitude / warm / humid densities verified lower than sea-level / cold / dry; right- vs. left-hand twist mirrors polarity cleanly.
- **Wind corridors & terminal ballistics:** Smooth edge falloff verified; `0°`/`90°` grazing extremes and speed-proportional RHA penetration decay verified; `HEAD > ARMOR_PEN > LIMB` ordering and `10 mm` armor defeat threshold verified.
- **Ragdoll safety:** Extreme `500 N·s` impulse clamped cleanly to `28.0 N·s` (`MAX_BALLISTIC_IMPULSE`); auto-settles after `settle_timeout_s`.

## 4. AI, Animation & Navigation Validation (`P33.3`)
Validated in [`test_stage33_ai_anim_nav_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_ai_anim_nav_validation.gd) (`7` assertions, 0 failures):
- **Behavior trees:** Verified `PATROL_RIFLEMAN` transitions (`idle -> investigate -> combat -> retreat` on morale break) and `COUNTER_SNIPER` overwatch intent.
- **Counter-sniper counterplay:** 3-shot acoustic clustering tightens cone below lock threshold (`<= 10°`); nest relocation triggers after `2` shots.
- **Wildlife Ecosystem LOD:** `EcosystemLodScheduler.compute_tier()` cleanly classifies `ACTIVE`, `MID`, `FAR`, `DORMANT`.
- **Humanoid animations:** `chr_humanoid_anims_v1.glb` loads with `>= 13` NLA clips.
- **`NAV-33-01` partial reduction (`4 → 2` non-fatal warnings):** Tuned `TacticalNavManager` (`cell_size=0.35`, `agent_radius=0.35` voxel-aligned, `region_min_size=4.0`, `edge_max_error=1.6`) and set `navigation/3d/merge_rasterizer_cell_scale=0.5` in `game/project.godot` without breaking `1.4 m` bunker doorway infiltration (`agent_radius=0.50` was tested and rejected because it blocked doorways). Remaining `2` non-fatal edge warnings arise from overlapping static colliders and remain un-suppressed for transparency.

## 5. Gameplay, Progression & Persistence Validation (`P33.4`)
Validated in [`test_stage33_progression_and_persistence_validation.gd`](file:///h:/sniper/tests/integration/test_stage33_progression_and_persistence_validation.gd) (`16` assertions, 0 failures):
- **Atomic save/load & SHA-256 `.bak` recovery:** Corrupting primary `.dat` with truncated garbage cleanly rolls back to `.bak` (`recovered_from_backup=true`) preserving XP and `requisition_credits`.
- **Save schema safety:** Unsupported future `save_version` (`999`) rejected cleanly without crashing.
- **Economy invariants:** Insufficient credits blocked (no negative balance), valid purchase deducts exact credits, duplicate owned non-consumables blocked.
- **Trauma, bleed & lives:** `REALISM=1` life, `MARKSMAN=3` lives, localized `ARM` hit triggers bleed, bandage stops bleed after `BANDAGE_BASE_DURATION_S`, `to_dict()`/`from_dict()` roundtrip exact.
- **Checkpoint recovery:** `MissionRecoveryController` captures mid-mission checkpoint, recovers cleanly from `fail_mission("player_kia")` back to `ACTIVE`. Temp test slots cleaned up after run.

## 6. Memory Leaks & Long-Duration Stability (`P33.5`)
- **Fixed dangling level references:** `SceneDirector.unload_active_level()`, `SceneDirector.switch_level()`, `AppRoot._exit_tree()`, and `BorealOutpostLevel._exit_tree()` now deterministically clear `pbr_library` caches plus `freeroam_overlay`, `scenario_ed`, `planning_overlay`, and `open_world_dir` references.
- **3× 4-biome (`12`-switch) Vulkan soak on Intel Arc `130T`:**
  - `Forward+`: **`824.9 MB` VRAM flat (`0.0 MB` delta)**, `171.7 → 171.9 MB` RAM, `4,628` objs flat, `110` orphans flat.
  - `Forward Mobile`: **`500.2 MB` VRAM flat (`0.0 MB` delta)**, `149.3 → 151.4 MB` RAM, `4,627` objs flat, `110` orphans flat.
- **`PERF-31-02` diagnosis:** Confirmed as a **constant one-time `7`-RID Vulkan exit warning** triggered when `BorealOutpostLevel` renders `>= 2` frames inside `AppRoot` (`0` per-switch growth across `12` biome switches, `0` on standalone scenes, `0` on headless `--run-tests`). Documented transparently rather than suppressed.

## 7. Security, Multiplayer Fuzz & Edge-Case Validation (`P33.7`)
Validated in [`test_stage33_security_and_edge_cases.gd`](file:///h:/sniper/tests/integration/test_stage33_security_and_edge_cases.gd) (`13` assertions, 0 failures):
- **`SpotterCoopSession` packet fuzzing:** `12/12` malformed packets rejected (empty, oversized `> 8192 B`, non-dict, empty/unknown `type`, `INF`/`NAN`/huge coords, malformed nested dicts); `assist_claim` XP clamped strictly to `[0, 1000]`; `callsign` truncated to `64` chars; stale/replayed avatar `seq` dropped.
- **`ModScenarioValidator` sandboxing:** Oversized payload, malformed JSON, `../../etc/passwd` traversal, `.gd`/`.pck`/`.exe`/`os.execute`/`fileaccess` injection tokens, out-of-bounds squad coords, and future `schema_version` (`99`) all rejected.
- **`StorageAdapter` hardening:** Fuzz test caught `..` remaining inside sanitized filenames (`.._.._escape_test.dat`); fixed in [`storage_adapter.gd`](file:///h:/sniper/game/platform/contracts/storage_adapter.gd#L22-L24) by stripping `..` and slashes with empty-name fallback.
- **Boundary edges:** `MissionVariationGenerator.generate_variation(null, 1)` returns `{ok: false}`; negative reward inputs clamp cleanly to `0`.

## 8. Final Acceptance, Defect Closure & Stage 33 QA Sign-Off (`P33.8`)

**Open `P0` / `P1` Defects:** **`0`** — Stage 33 clears **Stage 34 — Release Engineering & Distribution**.

| Defect ID | Category | Disposition | Verified Evidence |
| --- | --- | --- | --- |
| `AUD-30-01`, `02`, `04`–`08` | Visual / Assets | **RESOLVED** (`P30.1`–`P30.7`) | `126/126` SHA-256 assets (`94,310,462` B), 13 NLA clips, 3 PBR families |
| `PERF-31-01` | Draw Calls | **RESOLVED** (`P31.3`) | `BorealOutpost` `Forward+` `856 → 634` (`-25.9%`) |
| `PERF-31-02` | Texture RIDs | **CHARACTERIZED** (`P33.5`) | `0.0 MB` VRAM / `0` ObjectDB / `0` orphan growth across `12` switches; constant `7`-RID Vulkan exit warning |
| `PERF-31-03` | CLI Uncapped Bench | **RESOLVED** (`P31.8`) | `-- --no-vsync` verified: `113.8` `Forward+` / `181.2` `Mobile` avg FPS (`P33.6`) |
| `UX-32-01`–`06` | UX / Audio / A11y | **RESOLVED** (`P32.2`–`P32.7`) | Trauma HUD, acoustics, cinematics, briefings, `ui_text_scale` + WCAG `>=4.5:1`, drone/breath HUD |
| `NAV-33-01` | NavMesh Warnings | **MITIGATED** (`P33.3`) | `4 → 2` non-fatal overlapping-collider warnings; `0` precision warnings; `1.4 m` doorways pass |
| `SEC-33-01` | Save Path Hardening | **RESOLVED** (`P33.7`) | `StorageAdapter._slot_paths()` strips `..` and slashes; `12/12` fuzzed ENet packets rejected |

### Verified Local Sign-Off Baseline
- **Automated suite:** `172` suites (`0` orphans) — **`Passed=1100 Failed=0`** (`exit 0`, zero leaks).
- **Critical script static reference coverage:** **`100/100` (`100.0%`)**.
- **Hardware benchmark (Intel Arc `130T`, uncapped `18 s`):** `Forward+` `113.8 avg FPS` (`15.05 ms` p99); `Forward Mobile` `181.2 avg FPS` (`10.09 ms` p99).
- **Residual external release gates (Stage 34):** Bare-metal Linux GPU desktop, macOS Apple Silicon/Metal, physical Android handset, physical iOS device, and signing/provisioning credentials.
