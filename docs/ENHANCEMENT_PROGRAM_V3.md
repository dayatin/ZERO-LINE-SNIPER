# ZERO LINE — Complete Game Enhancement Program (`Program F`, Stages 19–24)

- **Document ID:** `DOC-ENH-002`
- **Version:** `3.0.0-plan`
- **Date:** `2026-12-09`
- **Baseline Preserved:** `v2.0.0` (`main` @ `e2dcad5`, Stages `0–18`, `555/555` automated tests passing, `91/91` SHA-256 Blender assets, 5-platform verified release `dist/release-v2.0.0/`)
- **Target Release:** `v3.0.0` — Complete, Playable, Immersive Tactical Sniper Experience across Windows, Linux, macOS, Android, and iOS
- **Governance:** Single-Subphase Execution & Hard Approval Gate (`AGENTS.md` Rule #2). Every subphase is tracked in `SUBPHASE_TRACKER.json` and `SUBPHASE_TRACKER.md`.

---

## 1. Live Playtest Audit & Baseline Production-Readiness Scorecard (`v2.0.0`)

Following live playtesting of `dist/release-v2.0.0/windows/ZeroLine.exe` and code/visual audit of `game/`, the following measurable baseline readiness scores were established:

| Domain | `v2.0.0` Score | Verified Evidence & Root-Cause Gap | Target (`v3.0.0`) |
| --- | :---: | --- | :---: |
| **Core Simulation & Engine Architecture** | `86 / 100` | Solid 6-DOF RK4 ballistics, 5-platform adapters, `555/555` tests; key live systems only wired in CLI benchmark methods. | `96 / 100` |
| **Live Controls, Camera & Optics** | `34 / 100` | `Input.MOUSE_MODE_CAPTURED` never called; menu mouse bleeds into camera pitch (sky-lock drift); no `camera_reset`; `KEY_B` binoculars unimplemented and hijacked by challenge panel; no scroll zoom. | `95 / 100` |
| **Weapon Handling, HUD & Combat Feedback** | `42 / 100` | HUD shows only `AMMO: 1+4 / 30 | READY`; missing mag capacity, shots fired, total remaining, fire mode, secondary/equipment strip, hipfire crosshair, hit/miss markers, damage/score popups, and live target reactions. | `95 / 100` |
| **Campaign, Missions, AI & Progression Loop** | `38 / 100` | `AppRoot` boots directly into static `ProvingGroundLevel`; `MainMenu` starts hidden; `MissionPlanningOverlay` has `level_ref = null`; `TacticalNpcAgent`/`SquadCoordinator`/`BulletFollowCamera` not wired into live play. | `94 / 100` |
| **World Scale, Horizons & Visual Realism** | `58 / 100` | `HorizonVistaRing` renders flat-shaded white polygonal triangles; `ProvingGroundLevel` is a flat brown dirt apron with sparse trees; only 1 combat biome level (`BorealOutpost`) playable. | `92 / 100` |
| **UI/UX, Settings, Remapping & Tutorial** | `44 / 100` | No interactive keybind remapping UI, sensitivity/FOV/audio sliders, or guided sniper onboarding tutorial. | `94 / 100` |
| **Performance, Automated QA & 5-Platform Packaging** | `82 / 100` | `106.8 FPS` uncapped `Forward+` on Intel Arc `130T`, `152.5 MB` RAM, 5-platform verified; needs live-loop E2E regression tests & sustained soak profiling. | `96 / 100` |
| **Overall Live-Game Readiness** | **`52 / 100`** | **Strong backend foundation, incomplete live-play integration & visual polish.** | **`95 / 100`** |

### Verified Audit Defect Register (`DEFECT-007` – `DEFECT-014`)
- **`DEFECT-007` (P0 — Camera/Input):** `Input.MOUSE_MODE_CAPTURED` never invoked in `game/`; mouse motion bleeds into `PlayerCameraRig` while overlays are open; no `camera_reset` action. Target: **`19.1`**.
- **`DEFECT-008` (P0 — Binoculars/Input Conflict):** `InputProfileManager` binds `KEY_B` to `"binoculars"`, which zero scripts read, while `app_root.gd` binds `KEY_B` to `_challenge_panel.toggle_panel()`. Target: **`19.1`**.
- **`DEFECT-009` (P0 — HUD & Combat Feedback):** HUD omits magazine capacity, rounds fired, remaining reserve+loaded total, firing mode, secondary/equipment strip, hipfire crosshair, hit/miss markers, and shot telemetry. Target: **`19.1` / `19.2`**.
- **`DEFECT-010` (P0 — Trapped in Proving Ground):** `AppRoot` only instantiates `BorealOutpostLevel` under CLI benchmark flags; `MainMenuAndPauseController` starts hidden; `MissionPlanningOverlay.confirm_deployment()` cannot switch levels. Target: **`20.1`**.
- **`DEFECT-011` (P0 — Disconnected Live AI/Audio/Cinematics):** `TacticalNpcAgent`, `SquadCoordinator`, `AiLodScheduler`, `EnvironmentalAmbienceController`, `AdaptiveMusicDirector`, and `BulletFollowCamera` only run inside benchmark harness methods. Target: **`20.2` / `22.2` / `23.1`**.
- **`DEFECT-012` (P1 — Faceted Low-Poly Horizons & Barren Range):** `HorizonVistaRing` uses flat-shaded vertex-colored triangles without smooth normals or rock/snow PBR shader; `ProvingGroundLevel` lacks rich ground clutter, range markers, and wind flags. Target: **`22.1`**.
- **`DEFECT-013` (P1 — Missing Remapping UI & Tutorial):** No interactive keybind remapping, sensitivity/FOV/audio settings UI, or playable onboarding tutorial. Target: **`23.2`**.
- **`DEFECT-014` (P2 — Single Playable Combat Biome):** Only `BorealOutpostLevel` exists as a playable combat level despite 6 biome configs and 3 operations in `game/data/`. Target: **`22.2`**.

---

## 2. Complete Technical Roadmap (`Stages 19–24`, `12` Subphases)

```
Program F (v2.0.0 -> v3.0.0)
 ├── Stage 19: P0 Core Gameplay, Camera, Optics, Binoculars & Tactical HUD (19.1, 19.2)
 ├── Stage 20: Live Campaign Architecture, Mission Flow & Integrated Enemy AI (20.1, 20.2)
 ├── Stage 21: Persistent Progression, Armory Customization & Replayability (21.1, 21.2)
 ├── Stage 22: Visual Realism, Horizon/Range Overhaul & Multi-Biome Worlds (22.1, 22.2)
 ├── Stage 23: Blender 3D Gear Assets, Live Cinematics, UX & Tutorial (23.1, 23.2)
 └── Stage 24: Sustained Profiling, E2E Regression QA & v3.0.0 5-Platform Release (24.1, 24.2)
```

---

### Stage 19 — P0 Core Gameplay, Camera, Optics, Binoculars & Tactical HUD

#### Phase 19A — Subphase `19.1`: Mouse Capture, Camera Reset, Binoculars + Laser Rangefinder, Scroll Zoom & Complete Weapon/Ammo HUD
- **Objective:** Fix all P0 camera/mouse/binoculars/HUD defects so aiming, zooming, spotting, and reading tactical weapon telemetry feel rock-solid and intuitive on desktop, gamepad, and touch.
- **Dependencies:** `18.2`
- **Assigned Agents:** `gameplay-controls-engineer`, `weapons-ballistics-engineer`, `ui-ux-accessibility-engineer`, `qa-performance-engineer`
- **Tasks:**
  1. Implement deterministic `Input.MOUSE_MODE_CAPTURED` / `MOUSE_MODE_VISIBLE` arbitration in `AppRoot` (`_sync_mouse_capture_mode()`), gating mouse-look strictly when no UI modal (`MainMenu`, `Pause`, `MissionPlanning`, `DOPE`, `Accessibility`, `Challenge`) is open, and restoring capture on resume or canvas click.
  2. Add `camera_reset` action (`R` / `Home` / gamepad R3) in `InputProfileManager`, `InputAdapter`, and `PlayerCameraRig.reset_camera()` to cleanly re-level pitch, clear lean/sway drift, and stabilize view.
  3. Implement functional **Binoculars & Laser Rangefinder (`KEY_B`)**: `BinocularsOverlay` (`game/ui/binoculars_overlay.gd`) with dual-lens optical mask, `6x`/`8x`/`10x`/`12x` variable zoom, physics raycast rangefinder (`m`), elevation/azimuth bearing, wind readout, and target spotting/tagging (`E` / `LMB` while in binoculars). Rebind `ChallengePanel` from `KEY_B` to `F7`.
  4. Wire mouse-wheel up/down (`BUTTON_WHEEL_UP`/`DOWN`) and gamepad bumpers to smoothly cycle magnification in both Scoped ADS and Binoculars modes.
  5. Upgrade `TacticalHudController` (`game/ui/tactical_hud_controller.gd`) & `WeaponController` to display: weapon name/model, cartridge, chamber + magazine / capacity (`1+4 / 5`), reserve ammo, total remaining (`35`), rounds fired (`FIRED: N`), firing mode (`BOLT` / `SEMI`), weapon/equipment hotbar (`[1] MR-762`, `[2] S90`, `[3] P9C`, `[B] BINO`, `[Q] RANGE/DOPE`), and dynamic hipfire crosshair (hidden in ADS/Binoculars, expanding with movement/stance).
- **Affected Files:** `game/core/app_root.gd`, `game/core/input_profile_manager.gd`, `game/platform/contracts/input_adapter.gd`, `game/cinematics/player_camera_rig.gd`, `game/weapons/weapon_controller.gd`, `game/ui/binoculars_overlay.gd` (new), `game/ui/tactical_hud_controller.gd`, `game/core/event_bus.gd`, `tests/unit/test_camera_binoculars_and_hud.gd` (new), `game/core/test_harness.gd`.
- **Acceptance Criteria:**
  - `Input.MOUSE_MODE_CAPTURED` active in live play and `MOUSE_MODE_VISIBLE` whenever any overlay is open; zero camera pitch drift while overlays are open.
  - `camera_reset` restores pitch to `0.0 deg` and lean to `0.0` within 1 frame.
  - `KEY_B` toggles Binoculars cleanly (`F7` toggles Challenge Panel); rangefinder returns accurate distance (`<= 0.5 m` error on known `100m–500m` targets) and supports `6x–12x` scroll zoom.
  - HUD accurately reflects chamber/mag/capacity/reserve/fired/remaining/fire-mode across fire, bolt-cycle, tactical reload, empty reload, and weapon switch.
  - All automated tests pass `x2` consecutively (`Failed=0`), plus Vulkan capture verification of hipfire HUD, scoped ADS, and Binoculars overlay.
- **Effort Estimate:** Impl `1.20 h` | Assets `0.00 h` | Integration `0.50 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.40 h` / Elapsed `0.90 h`**
- **Token Estimate:** Best `28k` | Range `24k–38k` | Contingency `8k` | **Cap `46k`**
- **Risks:** `RISK-001` (input regression across KB+M/gamepad/touch), `RISK-002` (HUD overlap on 16:9 and mobile viewports).

---

#### Phase 19B — Subphase `19.2`: Hit/Miss Combat Feedback, Live Weapon/Equipment Switching, Inventory & Target Reactions
- **Objective:** Make every shot tactile and unmistakable with instant hit/miss feedback, ballistic impact telemetry, reactive steel/humanoid targets, and seamless live weapon/ammo/equipment switching.
- **Dependencies:** `19.1`
- **Assigned Agents:** `weapons-ballistics-engineer`, `gameplay-controls-engineer`, `audio-sound-designer`, `qa-performance-engineer`
- **Tasks:**
  1. Add crisp **Hitmarker & Shot Telemetry Feed** to `TacticalHudController`: center hitmarker flash (white = body/steel, gold = bullseye/vital, crimson = headshot, cyan = ricochet/armor deflect) with procedural hit-confirm tick/steel-ping audio; shot readout showing `HIT [ZONE] | 312m | 2,410 J | +150 PTS` or `MISS | 312m | WIND +0.4 MIL`.
  2. Wire live weapon slot switching (`1` = MR-762 Talon, `2` = S90 Whisper, `3` = P9C Kestrel, `Tab` = cycle previous), live ammunition type switching (`X` / inventory slot: `762_MATCH`, `762_AP`, `762_SUBSONIC`), and suppressor/bipod toggle (`U` / `G`) directly into `WeaponController`, `WeaponViewmodelRig`, and `TacticalHudController`.
  3. Upgrade `ProvingGroundLevel` steel targets with animated hinge-kick/knockdown impulse, steel spark VFX, acoustic delayed ping, auto-reset after 3s, and a live Range Scoreboard (`Hits / Shots / Accuracy % / Best Distance / Score`).
  4. Add `HitZoneTarget` damage-state reactions (stagger/down/eliminated events via `EventBus`) so combat targets respond physically and audibly.
- **Affected Files:** `game/ui/tactical_hud_controller.gd`, `game/weapons/weapon_controller.gd`, `game/world/proving_ground.gd`, `game/gameplay/hit_zone_target.gd`, `game/audio/procedural_audio_bank.gd`, `game/core/app_root.gd`, `tests/integration/test_combat_feedback_and_switching.gd` (new).
- **Acceptance Criteria:**
  - Firing at `100m–500m` targets triggers accurate hitmarker color, audio ping, hinge animation, and HUD shot telemetry within 1 physics frame of impact; misses emit miss distance/deflection feedback.
  - Switching between all 3 weapons updates 3D viewmodel, optic profile, ballistics, and HUD ammo/mode with zero null errors.
  - All automated tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.10 h` | Assets `0.00 h` | Integration `0.50 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.30 h` / Elapsed `0.85 h`**
- **Token Estimate:** Best `28k` | Range `24k–36k` | Contingency `8k` | **Cap `44k`**
- **Risks:** `RISK-001`, `RISK-004`.

---

### Stage 20 — Live Campaign Architecture, Mission Flow & Integrated Enemy AI

#### Phase 20A — Subphase `20.1`: Main Menu Launch Flow, Live Level/Mission Switcher, Briefings, Recon & Extraction Loop
- **Objective:** Transform *Zero Line* from a fixed proving-ground boot into a full interactive game with Main Menu, Campaign Operations, Recon Planning, live level streaming/switching, objective tracking, extraction, and mission debrief.
- **Dependencies:** `19.2`
- **Assigned Agents:** `chief-orchestrator`, `ui-ux-accessibility-engineer`, `gameplay-controls-engineer`, `qa-performance-engineer`
- **Tasks:**
  1. Launch live interactive sessions into `MainMenuAndPauseController` (while keeping `--smoke-boot`, `--run-tests`, and `--benchmark-*` CLI modes unaffected): **Continue / Campaign Operations**, **Proving Ground Range**, **Armory & Loadout**, **Settings & Controls**, **Exit**.
  2. Implement `SceneDirector` (`game/core/scene_director.gd`) in `AppRoot` to cleanly unload the active level, free physics/audio/NPC state without leaks, and mount `ProvingGroundLevel` or `BorealOutpostLevel` (and extensible registry for future levels) with proper player spawn, wind, weather, and atmosphere initialization.
  3. Wire `MissionPlanningOverlay` directly to `MissionManager` and `SceneDirector` so selecting an operation (`op_frostline_relay`, `op_iron_blizzard`, `op_glass_watchtower`), infiltration point, time-of-day, and loadout deploys cleanly into the playable 3D mission.
  4. Wire live **Objective Tracker HUD**, physical **Extraction Zone** trigger, and **Mission Debrief Overlay** (Mission Accomplished / Compromised / KIA, `S/A/B/C/D` rating, time, accuracy, longest lethal shot, stealth ghost bonus, XP earned, Replay / Next Operation / Main Menu buttons).
- **Affected Files:** `game/core/scene_director.gd` (new), `game/core/app_root.gd`, `game/ui/main_menu_controller.gd`, `game/ui/mission_planning_overlay.gd`, `game/ui/mission_debrief_overlay.gd` (new), `game/ui/tactical_hud_controller.gd`, `game/missions/mission_manager.gd`, `tests/integration/test_live_campaign_flow.gd` (new).
- **Acceptance Criteria:**
  - Booting live game displays Main Menu with mouse visible; selecting Proving Ground or Operation Frostline Relay loads the 3D world cleanly with zero orphan nodes or leaks.
  - Completing primary objectives and reaching extraction opens Mission Debrief with real computed metrics and returns cleanly to Main Menu or Next Operation.
  - All CLI test/benchmark flags remain 100% backward-compatible; all tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.30 h` | Assets `0.00 h` | Integration `0.60 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.60 h` / Elapsed `1.00 h`**
- **Token Estimate:** Best `30k` | Range `26k–40k` | Contingency `8k` | **Cap `48k`**
- **Risks:** `RISK-001`, `RISK-003` (node leak during level transitions).

---

#### Phase 20B — Subphase `20.2`: Live Tactical Enemy Garrison, Perception/Suspicion HUD, Squad Coordination & Counter-Sniper Combat
- **Objective:** Bring `BorealOutpostLevel` alive with a fully integrated enemy garrison that patrols, hears gunfire, investigates forensic traces, coordinates via radio, flanks, and engages the player — paired with clear stealth/compass/health HUD feedback.
- **Dependencies:** `20.1`
- **Assigned Agents:** `ai-simulation-engineer`, `gameplay-controls-engineer`, `ui-ux-accessibility-engineer`, `qa-performance-engineer`
- **Tasks:**
  1. Wire `TacticalNpcAgent`, `SquadCoordinator`, `AiLodScheduler`, `CoverGraph`, `AcousticPropagator`, and `ForensicTraceManager` into live `BorealOutpostLevel` (spawning patrol guards, relay technician, high-value officer, and overwatch counter-sniper with rigged `CharacterVisualRig` models and `HitZoneTarget` hitboxes).
  2. Connect player gunshots, muzzle suppression, footsteps, binocular spotting tags, and bullet impacts directly to AI perception & squad alert propagation.
  3. Implement **Tactical Compass & Stealth Awareness HUD**: top compass bar (`N / E / S / W` + bearing degrees + objective waypoint + binocular-tagged enemy icons), directional suspicion/detection arc (`UNAWARE` → `SUSPICIOUS` → `ALERTED` → `COMBAT`), and player health/bleed/damage-direction vignette + mission-fail/checkpoint retry on KIA.
  4. Enable enemy return fire with ballistic projectiles, suppression audio cracks, and realistic accuracy falloff by distance/stance/cover.
- **Affected Files:** `game/world/boreal_outpost_level.gd`, `game/ai/tactical_npc_agent.gd`, `game/ai/squad_coordinator.gd`, `game/characters/player_controller.gd`, `game/ui/tactical_hud_controller.gd`, `game/core/app_root.gd`, `tests/integration/test_live_ai_combat_loop.gd` (new).
- **Acceptance Criteria:**
  - Live `BorealOutpostLevel` spawns active patrolling enemies with `CharacterVisualRig` & hitzones; binocular tagging marks them on the compass; loud shots alert nearby squads while suppressed subsonic shots preserve stealth.
  - Eliminating the HVT / primary targets updates `MissionManager` objectives live; taking lethal enemy fire triggers KIA debrief and clean checkpoint restart.
  - AI frame budget stays `<= 1.5 ms` avg; all tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.30 h` | Assets `0.00 h` | Integration `0.60 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.60 h` / Elapsed `1.00 h`**
- **Token Estimate:** Best `30k` | Range `26k–40k` | Contingency `8k` | **Cap `48k`**
- **Risks:** `RISK-002` (AI CPU spike), `RISK-003` (stale NPC refs on level reload).

---

### Stage 21 — Persistent Progression, Armory Customization, Contracts & Replayability

#### Phase 21A — Subphase `21.1`: Live XP, Ranks, Achievements, Unlocks, Persistent Save/Load & Mission Debrief Economy
- **Objective:** Connect `ProgressionManager`, `SaveManager`, and achievement/leaderboard tracking into every live shot, challenge, and mission debrief so player progress persists reliably across sessions.
- **Dependencies:** `20.2`
- **Assigned Agents:** `gameplay-controls-engineer`, `ui-ux-accessibility-engineer`, `qa-performance-engineer`
- **Tasks:**
  1. Wire `ProgressionManager` & `SaveManager` into `AppRoot` boot/shutdown and live gameplay events (XP for long-range hits, headshots, ghost stealth kills, range challenges, and mission completion).
  2. Implement rank progression curve (`Recruit` → `Marksman` → `Sharpshooter` → `Recon Specialist` → `Zero Line Operative`), unlock gates for optics/ammo/weapons, and 12 verifiable achievements (`First Blood`, `500m Ghost`, `Cold Bore`, `Silent Valley`, `Steel Master`, etc.) with live HUD toast notifications.
  3. Persist profile stats, unlocked gear, completed operations, regional alert state, and personal-best mission/range leaderboards atomically to `user://saves/profile_v3.json` with backup/checksum recovery.
  4. Display XP bar, rank badge, unlocked rewards, and personal-best delta inside `MissionDebriefOverlay` and `MainMenu`.
- **Affected Files:** `game/progression/progression_manager.gd`, `game/core/save_manager.gd`, `game/ui/mission_debrief_overlay.gd`, `game/ui/main_menu_controller.gd`, `game/ui/tactical_hud_controller.gd`, `game/core/app_root.gd`, `tests/integration/test_live_progression_persistence.gd` (new).
- **Acceptance Criteria:**
  - Completing a mission or range challenge awards XP, unlocks eligible gear/achievements, persists to disk, and reloads identically on fresh boot.
  - Corrupted save file gracefully recovers from backup without crashing.
  - All tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.10 h` | Assets `0.00 h` | Integration `0.50 h` | QA/Tests `0.45 h` | Docs `0.20 h` → **Aggregate `2.25 h` / Elapsed `0.85 h`**
- **Token Estimate:** Best `26k` | Range `22k–36k` | Contingency `8k` | **Cap `44k`**
- **Risks:** `RISK-001` (save schema drift).

---

#### Phase 21B — Subphase `21.2`: Interactive Armory Customization, Loadout Workbench, Tactical Contracts & Branching Consequences
- **Objective:** Deliver a functional Armory customization UI and replayable Tactical Contracts / Difficulty Modes where every attachment, cartridge, and tactical choice tangibly changes gameplay.
- **Dependencies:** `21.1`
- **Assigned Agents:** `weapons-ballistics-engineer`, `ui-ux-accessibility-engineer`, `gameplay-controls-engineer`, `qa-performance-engineer`
- **Tasks:**
  1. Upgrade `LoadoutCustomizationOverlay` into a live **Armory Workbench** accessible from Main Menu and Mission Planning: select Primary Rifle (`MR-762 Talon`, `S90 Whisper`), Sidearm (`P9C Kestrel`), Optic (`4-16x FFP`, `1-8x LPVO`, `6-24x SFP`, `Iron Sights`), Muzzle (`Suppressor` / `Muzzle Brake`), Bipod, and Ammunition (`Match`, `AP`, `Subsonic`) with live stat comparison bars (Muzzle Velocity, Effective Range, Recoil, Acoustic Signature, Weight).
  2. Propagate selected Armory loadout directly into `WeaponController`, `OpticController`, and `WeaponViewmodelRig` upon deployment.
  3. Add **Difficulty Tiers** (`Marksman`, `Veteran`, `Zero Line Realism` — scaling wind complexity, enemy acuity, HUD assists, and XP multiplier) and **Tactical Contracts** (`Ghost Overwatch`, `High-Wind Long Shot`, `Timed Elimination`) with branching regional alert consequences (e.g., loud completion tightens patrol density on the next op).
- **Affected Files:** `game/ui/loadout_customization_overlay.gd`, `game/weapons/weapon_controller.gd`, `game/missions/mission_manager.gd`, `game/data/missions/*.json`, `game/core/app_root.gd`, `tests/integration/test_armory_and_contracts.gd` (new).
- **Acceptance Criteria:**
  - Changing optic, suppressor, or ammo in Armory measurably changes in-game zoom range, recoil, ballistic velocity, and enemy acoustic detection radius.
  - Difficulty tiers and contracts modify simulation parameters and debrief scoring accurately.
  - All tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.15 h` | Assets `0.00 h` | Integration `0.50 h` | QA/Tests `0.45 h` | Docs `0.20 h` → **Aggregate `2.30 h` / Elapsed `0.90 h`**
- **Token Estimate:** Best `26k` | Range `22k–36k` | Contingency `8k` | **Cap `44k`**
- **Risks:** `RISK-001`, `RISK-004`.

---

### Stage 22 — Visual Realism, Horizon & Proving Ground Overhaul, Multi-Biome Worlds

#### Phase 22A — Subphase `22.1`: Photorealistic Alpine Mountain Horizons, Terrain/Proving Ground Overhaul & Volumetric Depth
- **Objective:** Eliminate the faceted white polygonal mountain wall and flat brown dirt Proving Ground observed in `v2.0.0` live screenshots, delivering sweeping photorealistic vistas, natural alpine ridges, and a rich tactical firing range.
- **Dependencies:** `21.2`
- **Assigned Agents:** `environment-world-artist`, `graphics-rendering-engineer`, `technical-artist-pipeline`, `qa-performance-engineer`
- **Tasks:**
  1. Overhaul `HorizonVistaRing` (`game/world/horizon_vista_ring.gd`) with high-resolution multi-layer smooth-normal ridge meshes (`inner foothills + mid peaks + distant alpine massif`) and a custom spatial shader `game/world/shaders/horizon_mountain.gdshader` blending procedural triplanar granite crags, slope-dependent alpine snowline, lower conifer forest-line skirt, sun-directional rim shading, and distance aerial perspective fog (zero faceted flat-shaded triangles).
  2. Overhaul `ProvingGroundLevel` (`game/world/proving_ground.gd`) terrain and composition: contoured natural valley embankments, layered grass/fern/bush/rock foreground & midground scatter, distance-marker boards (`100m`, `200m`, `300m`, `400m`, `500m`), dynamic wind-reactive range flags/windsocks driven by `WindField3D`, sandbagged firing positions, and richer pine/birch framing along both ridges while keeping ballistic sightlines clear.
  3. Tune `AtmosphereController` sky scattering, cloud layers, and directional sun shadows for natural contrast across `Forward+` and `Forward Mobile`.
- **Affected Files:** `game/world/horizon_vista_ring.gd`, `game/world/shaders/horizon_mountain.gdshader` (new), `game/world/proving_ground.gd`, `game/world/atmosphere_controller.gd`, `tests/unit/test_horizon_and_range_realism.gd` (new).
- **Acceptance Criteria:**
  - Side-by-side Vulkan `Forward+` & `Forward Mobile` captures confirm smooth, layered alpine mountain horizons with rock/snow/forest stratification and zero faceted white triangles.
  - `ProvingGroundLevel` displays wind flags reacting to `WindField3D`, distance markers, and lush valley framing within `<= 250` `Forward Mobile` draw calls.
  - All tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.20 h` | Assets `0.30 h` | Integration `0.50 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.70 h` / Elapsed `1.00 h`**
- **Token Estimate:** Best `30k` | Range `26k–40k` | Contingency `8k` | **Cap `48k`**
- **Risks:** `RISK-002` (draw-call / shader cost on Intel Arc `130T` & Mobile).

---

#### Phase 22B — Subphase `22.2`: Second Playable Biome Operation (`Arid Highland Canyon` / `Op Glass Watchtower`) & Dynamic World Systems
- **Objective:** Expand *Zero Line* beyond a single boreal map by delivering a second complete playable biome level (`AridCanyonLevel` for `op_glass_watchtower`) and wiring dynamic weather, day/night cycles, and spatial/adaptive audio live across all playable levels.
- **Dependencies:** `22.1`
- **Assigned Agents:** `environment-world-artist`, `ai-simulation-engineer`, `audio-sound-designer`, `qa-performance-engineer`
- **Tasks:**
  1. Build `AridCanyonLevel` (`game/world/arid_canyon_level.gd`) registered in `SceneDirector`: sun-baked layered sandstone canyon terrain, elevated sniper ridge (`450m+` sightline), weathered outpost compound, canyon crosswind corridors (`WindField3D`), desert scrub/boulder cover, soaring thermal raptors, and a full `TacticalNpcAgent` garrison for `op_glass_watchtower`.
  2. Wire `AtmosphereController` continuous time-of-day & dynamic weather transitions (clear, morning mist, rain, alpine blizzard, canyon dust wind), `EnvironmentalAmbienceController` (biome-aware wind/forest/canyon/interior acoustics), and `AdaptiveMusicDirector` (stealth/suspicion/combat/exfil stems) live into `AppRoot` across all playable levels.
- **Affected Files:** `game/world/arid_canyon_level.gd` (new), `game/core/scene_director.gd`, `game/core/app_root.gd`, `game/world/atmosphere_controller.gd`, `game/audio/environmental_ambience_controller.gd`, `game/audio/adaptive_music_director.gd`, `tests/integration/test_multi_biome_and_dynamic_world.gd` (new).
- **Acceptance Criteria:**
  - Player can deploy into `ProvingGround`, `BorealOutpost` (`op_frostline_relay`), and `AridCanyon` (`op_glass_watchtower`) from Main Menu / Mission Planning with distinct terrain, horizons, weather, wind corridors, AI patrols, and live spatial/adaptive audio.
  - `Forward Mobile` draw calls stay `<= 250` on all 3 playable levels; all tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.30 h` | Assets `0.20 h` | Integration `0.60 h` | QA/Tests `0.50 h` | Docs `0.20 h` → **Aggregate `2.80 h` / Elapsed `1.05 h`**
- **Token Estimate:** Best `30k` | Range `26k–40k` | Contingency `8k` | **Cap `48k`**
- **Risks:** `RISK-002`, `RISK-004`.

---

### Stage 23 — 3D Assets (Binoculars/Gear), Cinematic Polish, UX & Accessibility

#### Phase 23A — Subphase `23.1`: Blender 3D Binoculars/Rangefinder & Biome Assets + Live Bullet-Cam & Cutscene Integration
- **Objective:** Produce editable Blender `4.5.10 LTS` 3D assets for tactical binoculars, range wind flags, and arid canyon structures via the 10-step pipeline, and wire `BulletFollowCamera` and `CutsceneDirector` live into combat and mission intros.
- **Dependencies:** `22.2`
- **Assigned Agents:** `character-weapon-3d-artist`, `environment-world-artist`, `technical-artist-pipeline`, `cinematics-camera-engineer`
- **Tasks:**
  1. Author 4 new editable Blender `4.5.10 LTS` assets (`tools/blender/build_tactical_binoculars_asset.py`, `build_wind_flag_asset.py`, `build_arid_canyon_kit.py`): `prop_tactical_binoculars_v1.glb`, `prop_wind_flag_v1.glb`, `env_arid_watchtower_v1.glb`, `env_sandstone_cliff_v1.glb` with LODs, `_COL`, PBR materials, Cycles studio renders, `validate_asset.py` QA, `assets/PROVENANCE.json` SHA-256 registration, and Godot sync.
  2. Integrate `prop_wind_flag_v1.glb` into `ProvingGroundLevel` and `env_arid_watchtower_v1.glb` + `env_sandstone_cliff_v1.glb` into `AridCanyonLevel` (maintaining zero runtime primitive meshes).
  3. Wire `BulletFollowCamera` live into `AppRoot` / `ProjectileManager` (triggers cleanly on lethal long-range `>= 150m` or headshot shots when enabled, with slow-mo time dilation, rack-focus DOF, and guaranteed cleanup) and wire `CutsceneDirector` panoramic establishing shot on mission start (skippable via `Space`/`Esc`).
- **Affected Files:** `tools/blender/build_tactical_binoculars_asset.py` (new), `tools/blender/build_wind_flag_asset.py` (new), `tools/blender/build_arid_canyon_kit.py` (new), `assets/PROVENANCE.json`, `game/core/app_root.gd`, `game/cinematics/bullet_follow_camera.gd`, `game/cinematics/cutscene_director.gd`, `tests/integration/test_live_cinematics_and_assets.gd` (new).
- **Acceptance Criteria:**
  - All 4 new Blender assets pass `validate_asset.py`, Visual QA preview inspection, `audit_provenance_and_deps.py`, and `test_asset_pipeline.py` (`95/95` verified assets).
  - Live mission start plays skippable establishing shot; qualifying lethal shots trigger and cleanly exit `BulletFollowCamera` with `Engine.time_scale == 1.0` restored.
  - All tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `0.70 h` | Assets `1.20 h` | Integration `0.50 h` | QA/Tests `0.40 h` | Docs `0.20 h` → **Aggregate `3.00 h` / Elapsed `1.10 h`**
- **Token Estimate:** Best `32k` | Range `28k–42k` | Contingency `8k` | **Cap `50k`**
- **Risks:** `RISK-004` (Blender geometry/UV defects), `RISK-002` (DOF/time-scale restoration edge cases).

---

#### Phase 23B — Subphase `23.2`: Interactive Keybind Remapping UI, Sensitivity/FOV/Audio/Graphics Settings & Guided Sniper Tutorial
- **Objective:** Give players full control over every input, sensitivity, visual/audio/accessibility preference, and an interactive in-world Sniper Tutorial that teaches core mechanics smoothly.
- **Dependencies:** `23.1`
- **Assigned Agents:** `ui-ux-accessibility-engineer`, `gameplay-controls-engineer`, `documentation-agent`, `qa-performance-engineer`
- **Tasks:**
  1. Build interactive **Settings & Controls Panel** inside `MainMenuAndPauseController`: live keybind capture & conflict-safe remapping for all actions persisted via `InputProfileManager`, mouse/ADS/gamepad sensitivity + Y-invert sliders, FOV slider (`60–100 deg`), Master/SFX/Ambience/Music volume sliders, quality tier (`Low`/`Medium`/`High`/`Ultra`) + Bullet-Cam toggle, and colorblind/subtitle/HUD-scale controls.
  2. Implement playable **Guided Sniper Tutorial** (`game/missions/sniper_tutorial_controller.gd`) inside `ProvingGroundLevel` (accessible from Main Menu or `F1`): 6 interactive stages (Look & Camera Reset → Stance & Breath-Hold → Binoculars Spotting & Rangefinding → Scope Zoom & Zeroing → Wind Compensation & Precision Shot → Reload & Weapon Switch) with step completion checks and skip option.
  3. Update `docs/USER_GUIDE.md` with complete live controls, HUD legend, Armory, Campaign, and Settings reference.
- **Affected Files:** `game/ui/settings_controls_overlay.gd` (new), `game/ui/main_menu_controller.gd`, `game/missions/sniper_tutorial_controller.gd` (new), `game/core/input_profile_manager.gd`, `game/core/app_root.gd`, `docs/USER_GUIDE.md`, `tests/integration/test_settings_remapping_and_tutorial.gd` (new).
- **Acceptance Criteria:**
  - Remapping any key persists across restart and updates HUD prompts immediately; sensitivity/FOV/audio/quality sliders take live effect.
  - All 6 tutorial stages advance deterministically on real player actions and complete cleanly without soft-locks.
  - All tests pass `x2` consecutively (`Failed=0`).
- **Effort Estimate:** Impl `1.20 h` | Assets `0.00 h` | Integration `0.50 h` | QA/Tests `0.45 h` | Docs `0.25 h` → **Aggregate `2.40 h` / Elapsed `0.90 h`**
- **Token Estimate:** Best `28k` | Range `24k–38k` | Contingency `8k` | **Cap `46k`**
- **Risks:** `RISK-001` (remapping conflict locking pause/escape).

---

### Stage 24 — Performance Validation, Regression QA & `v3.0.0` Five-Platform Release

#### Phase 24A — Subphase `24.1`: Sustained Intel Arc `130T` Profiling, Automated E2E Gameplay Regression Suite & Macro-to-Minute Visual QA
- **Objective:** Prove sustained performance, visual realism, and `>90%` meaningful test coverage across all live gameplay, UI, AI, progression, and multi-biome systems with zero regressions.
- **Dependencies:** `23.2`
- **Assigned Agents:** `qa-performance-engineer`, `technical-artist-pipeline`, `graphics-rendering-engineer`
- **Tasks:**
  1. Add comprehensive end-to-end gameplay regression suite (`tests/gameplay/test_v3_complete_game_e2e.gd`) verifying Main Menu → Tutorial → Armory → Mission Planning → Boreal & Arid deployment → Binoculars spotting → Scoped ballistic kill + Bullet-Cam → Extraction → Debrief → Save/Reload persistence.
  2. Capture complete `tests/visual_baseline/after_v3_0_0/` Vulkan `Forward+` & `Forward Mobile` suite (Proving Ground horizon/range, Binoculars view, Scoped ADS, Boreal Outpost live garrison, Arid Canyon vista, Main Menu, Armory, Debrief) and inspect side-by-side against `v2.0.0` baseline screenshots.
  3. Execute sustained 60-second Intel Arc `130T` GPU/RAM/VRAM/frame-time/p99 benchmarks across `ProvingGround`, `BorealOutpost`, and `AridCanyon` (`Forward+` & `Forward Mobile`) and record telemetry in `docs/PERFORMANCE.md`.
- **Affected Files:** `tests/gameplay/test_v3_complete_game_e2e.gd` (new), `tests/visual_baseline/after_v3_0_0/`, `docs/PERFORMANCE.md`, `game/core/test_harness.gd`.
- **Acceptance Criteria:**
  - All automated tests (`650+`) pass `x2` consecutively (`Failed=0`, zero script errors/warnings).
  - Visual QA confirms all `DEFECT-007` through `DEFECT-014` are resolved with zero critical visual defects.
  - Sustained Intel Arc `130T` `Forward+` `>= 45 FPS` (`p99 <= 25 ms`), `Forward Mobile` draw calls `<= 250`, peak RAM `<= 350 MB`.
- **Effort Estimate:** Impl `0.70 h` | Assets `0.00 h` | Integration `0.40 h` | QA/Tests `0.90 h` | Docs `0.30 h` → **Aggregate `2.30 h` / Elapsed `0.90 h`**
- **Token Estimate:** Best `28k` | Range `24k–38k` | Contingency `8k` | **Cap `46k`**
- **Risks:** `RISK-002` (sustained thermal throttling or memory growth).

---

#### Phase 24B — Subphase `24.2`: Five-Platform `v3.0.0` Release Pipeline, Provenance/Security Audit & Final Production Acceptance
- **Objective:** Build, verify, and publish the complete `v3.0.0` five-platform release (`dist/release-v3.0.0/`) with passing standalone Windows & Linux execution, SHA-256 provenance, security/license audits, and final production acceptance sign-off.
- **Dependencies:** `24.1`
- **Assigned Agents:** `build-release-engineer`, `security-licensing-engineer`, `chief-orchestrator`, `documentation-agent`
- **Tasks:**
  1. Execute `scripts/release_pipeline.ps1 -ReleaseVersion 3.0.0` across Windows (`x86_64`), Linux (`x86_64`), macOS (`universal`), Android (`arm64-v8a`), and iOS (`arm64`) with `LICENSE`, `THIRD_PARTY_NOTICES.md`, `SHA256SUMS.txt`, `build-metadata.json`, and `release-manifest.json`.
  2. Run standalone Windows `ZeroLine.exe` (`Forward+` + `Forward Mobile` GPU smoke + full headless test suite) and standalone Linux `ZeroLine.x86_64` ELF inside `debian:bookworm-slim` WSL2.
  3. Pass all 5 Python audits (`validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, `test_asset_pipeline.py`).
  4. Publish `docs/FINAL_ACCEPTANCE.md` (`v3.0.0`), `docs/PLATFORM_VALIDATION.md`, `docs/RELEASE_NOTES.md`, and update `SUBPHASE_TRACKER.json`, `SUBPHASE_TRACKER.md`, `TODO.md`, and `CHANGELOG.md`.
- **Affected Files:** `scripts/release_pipeline.ps1`, `dist/release-v3.0.0/`, `docs/FINAL_ACCEPTANCE.md`, `docs/PLATFORM_VALIDATION.md`, `docs/RELEASE_NOTES.md`, `SUBPHASE_TRACKER.json`, `SUBPHASE_TRACKER.md`, `TODO.md`, `CHANGELOG.md`.
- **Acceptance Criteria:**
  - `release_pipeline.ps1 -ReleaseVersion 3.0.0` exits `0` with all 5 platform bundles verified by `verify_release_manifest.py`.
  - Standalone Windows EXE and Linux WSL2 ELF pass 100% of automated tests (`Failed=0`).
  - All 5 Python audits pass (`0` secrets, `100%` SHA-256 provenance verified) and final readiness score reaches `>= 92 / 100`.
- **Effort Estimate:** Impl `0.40 h` | Assets `0.00 h` | Integration `0.40 h` | QA/Tests `0.70 h` | Docs `0.40 h` → **Aggregate `1.90 h` / Elapsed `0.75 h`**
- **Token Estimate:** Best `26k` | Range `22k–34k` | Contingency `8k` | **Cap `42k`**
- **Risks:** `RISK-001`, `RISK-005` (signing status clarity across macOS/Android/iOS).

---

## 3. Program F Aggregate Effort & Token Budget Summary

| Stage | Subphases | Aggregate Effort | Elapsed Estimate | Token Best | Token Cap |
| --- | --- | :---: | :---: | :---: | :---: |
| **Stage 19** | `19.1`, `19.2` | `4.70 h` | `1.75 h` | `56k` | `90k` |
| **Stage 20** | `20.1`, `20.2` | `5.20 h` | `2.00 h` | `60k` | `96k` |
| **Stage 21** | `21.1`, `21.2` | `4.55 h` | `1.75 h` | `52k` | `88k` |
| **Stage 22** | `22.1`, `22.2` | `5.50 h` | `2.05 h` | `60k` | `96k` |
| **Stage 23** | `23.1`, `23.2` | `5.40 h` | `2.00 h` | `60k` | `96k` |
| **Stage 24** | `24.1`, `24.2` | `4.20 h` | `1.65 h` | `54k` | `88k` |
| **Total (`12` Subphases)** | **`19.1` – `24.2`** | **`29.55 h`** | **`11.20 h`** | **`342k`** | **`554k`** |

> **Budget Control Policy:** Warn at `80%` of any subphase's token or effort ceiling; pause immediately at `100%`, report remaining work + revised budget, and request explicit user approval before continuing.
