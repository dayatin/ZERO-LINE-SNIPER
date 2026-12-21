# ZERO LINE — Performance Budgets, Profiling & Optimization Plan

- **Document ID:** `DOC-PRF-001`
- **Version:** `3.0.0`
- **Last Updated:** 2026-12-09
- **Traceability:** `REQ-PRF-001`–`005`, `ADR-004`, `ADR-006`, `ADR-007`

---

## 1. Verified Workstation Baseline (Stage 0, Subphase 0.2)

- **Host:** Windows 11 Home (Build 26300), Intel Core Ultra 5 225H (14 cores), 16 GB RAM, Intel Arc 130T integrated GPU (8 GB, Vulkan 1.4.325).
- **Godot `4.7.2-stable` Unoptimized POC Baseline (`poc/godot4-sniper-slice/`):**
  - `Forward+` Editor: `30.5 FPS` (`32.84 ms` avg, `38.96 ms` p95, `141.03 ms` p99 first-frame shader compile, `60.2 MB` peak RAM).
  - `Forward Mobile` Editor: `31.9 FPS` (`31.30 ms` avg, `38.78 ms` p95, `132.96 ms` p99, `52.6 MB` peak RAM).
  - Standalone Release EXE (`Forward+`): `32.0 FPS` (`31.24 ms` avg, `31.91 ms` p95, `135.29 ms` p99).
- **Key Takeaway:** Integrated GPU performance requires explicit optimization from Stage 1 onward (shader pre-warming, shadow cascade budgets, FXAA/TAA vs. 4x MSAA, dynamic resolution scaling, and FOV-zoom optic shaders on Medium/Low tiers) to reliably hit 60 FPS on Intel Arc 130T.

---

## 1.5 Stage 1.6 Playable Proving Ground Telemetry (Intel Arc 130T)

Measured inside `game/scenes/proving_ground.tscn` with all 4 production Blender `.glb` assets, `ShaderPrewarmer`, `PlayerController`, shadows, and target `SpotLight3D`s active:

| Run Mode | Backend | Final Tier (Hysteresis) | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage1_benchmark_forward_plus.json`) | Vulkan 1.4.325 (`Forward+`) | `Low` (`0.78` scale) | 32.3 | 30.97 | 30.56 | **57.90** | 54.7 | 80 |
| Editor (`stage1_benchmark_mobile.json`) | Vulkan 1.4.325 (`Forward Mobile`) | `Low` (`0.78` scale) | 31.8 | 31.42 | 30.56 | 133.82 | 51.7 | 45 |
| Standalone Release EXE (`stage1_benchmark_standalone.json`) | Vulkan 1.4.325 (`Forward+`) | `Low` (`0.78` scale) | 32.5 | 30.79 | 30.95 | **60.81** | N/A (release) | 80 |

### Profiling Observations (Stage 1.6)
1. **Shader Pre-Warming Impact:** `Forward+` p99 first-frame spike dropped from `141.03 ms` (Stage 0.2) to **`57.90 ms`** (`60.81 ms` standalone) — a **57–59% spike reduction**.
2. **Adaptive Hysteresis Verified:** `QualityAdapter` automatically stepped down `Medium -> Low` (`0.90 -> 0.78` scale) after 3 seconds of sustained `>16.6 ms` p95 frame time.
3. **VSync Half-Refresh Lock (`~30.8 ms` / `32 FPS`):** Default `vsync_mode=1` (`Enabled`) snaps any frame slightly above `16.67 ms` down to 30 Hz half-refresh (`~31 ms`). Stage 2+ should expose Adaptive/Mailbox/Off VSync options and benchmark uncapped frame times on Intel Arc 130T to push `Medium` tier cleanly under `16.6 ms` (`60 FPS`).

---

## 1.6 Stage 2.7 Full Sniper Gameplay Stack Telemetry (Intel Arc 130T)

Measured inside `game/scenes/proving_ground.tscn` with all 6 production Blender `.glb` assets (environments/props + `wpn_mr762_talon_v1.glb` + `wpn_p9c_kestrel_v1.glb`), `WeaponViewmodelRig`, `ScopeOverlay` magnified optic shader, RK4 `ProjectileManager`, `WindField3D`, `TerminalBallistics`, `ImpactVfxManager`, and `AcousticBallisticsController` actively firing both weapons and scoring a 300 m target hit during the 5.0 s pass (`shots_fired_total=2`, `impacts_recorded=1`, `vfx_spawned=3`, `audio_dispatched=5`):

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage2_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.8 | 31.48 | 31.71 | 134.57 | 60.6 | 108 |
| Editor (`stage2_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **647.8** | **1.54** | **1.67** | **2.41** | **61.0** | 108 |
| Editor (`stage2_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 31.6 | 31.68 | 31.24 | 135.89 | 59.5 | **45** |
| Standalone Release EXE (`stage2_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.2 | 31.08 | 30.95 | **83.33** | N/A (release) | 108 |

### Profiling Observations (Stage 2.7)
1. **True Intel Arc 130T Compute Headroom Proved:** With `--no-vsync`, Stage 2 renders full sniper gameplay at **`647.8 FPS`** (**`1.54 ms` avg**, **`2.41 ms` p99**) on `Medium` tier (`0.90` scale) with zero hysteresis downscaling — over **10x headroom** under the 60 FPS (`16.6 ms`) integrated-GPU budget.
2. **Negligible Simulation & Memory Footprint:** Adding `WeaponViewmodelRig` `.glb` assets, `ScopeOverlay` shader, 6-DOF RK4 ballistics, `ImpactVfxManager` bursts, and 16-voice `ProceduralAudioBank` added only **`+5.9 MB` peak RAM** (`54.7 -> 60.6 MB`, `< 2%` of 3.5 GB budget) and **`+28` draw calls** (`80 -> 108`, `< 14%` of 800-call budget).
3. **GDExtension Threshold Check (`ARCHITECTURE.md` / `PERFORMANCE.md` §3.5):** Sustained Stage 2 CPU+GPU total frame time is `1.54 ms` (`< 2.5 ms` GDExtension threshold); GDScript 6-DOF RK4 + pooled raycasts require zero C++ offload in Stage 2.

---

## 1.7 Stage 3.6 Characters, Locomotion Animation, IK & Hit/Death Telemetry (Intel Arc 130T)

Measured inside `game/scenes/proving_ground.tscn` with all 10 production Blender `.glb` assets, 3rd-person `chr_operator_sniper_v1.glb` + live `chr_enemy_rifleman_v1.glb` patrolling with 27-bone `SkeletonProfileHumanoid`, ARKit facial blendshapes, `AnimationTree` `BlendSpace1D` states, two-bone Foot IK raycasts, `BoneAttachment3D` weapons, chest hit-flinch, and lethal headshot skeletal collapse active:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage3_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.4 | 30.91 | 30.74 | 57.35 | 62.8 | 139 |
| Editor (`stage3_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **667.1** | **1.50** | **1.52** | **1.52** | **62.8** | 137 |
| Editor (`stage3_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.4 | 30.88 | 30.95 | **39.08** | 54.9 | **46** |
| Standalone Release EXE (`stage3_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.2 | 31.04 | 30.60 | **68.27** | N/A (release) | 137 |

### Profiling Observations (Stage 3.6)
1. **Sustained Uncapped Efficiency:** With `--no-vsync`, live skeletal characters (`Skeleton3D` + `AnimationTree` + Foot IK + morph targets + hitzones) run at **`667.1 FPS`** (`1.50 ms` avg, `1.52 ms` p99) — still far under the `2.5 ms` GDExtension threshold (`+29` draw calls over Stage 2, only **`+2.2 MB` peak RAM** `60.6 -> 62.8 MB`).
2. **Mobile Renderer Peak Spike Cut:** `Forward Mobile` held `p99 = 39.08 ms` and `46` draw calls (`54.9 MB` peak RAM), well within the `<= 250` mobile draw-call and `1.8 GB` RAM budgets.

---

## 1.8 Stage 4.6 Living World, PBR Terrain, Weather & Streaming Telemetry (Intel Arc 130T)

Measured inside `game/scenes/boreal_outpost.tscn` (`256m x 256m` ORM PBR terrain splat shader, 5 production Blender `.glb` environment/prop kits + `prop_grass_clump_v1.glb` MultiMesh x 240 clumps + `prop_wildlife_crow_v1.glb` flocks, dynamic `alpine_blizzard` snow/wind weather & dusk lighting transition, window-glass shatter + radar hit, forensic traces, patrolling `chr_enemy_rifleman_v1.glb`, and live `WorldLodAndStreamingController` LOD/HLOD streaming):

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage4_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.5 | 31.72 | 31.03 | 133.33 | 84.3 | 192 |
| Editor (`stage4_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **474.7** | **2.11** | **2.78** | **3.03** | **80.2** | 186 |
| Editor (`stage4_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 31.8 | 31.46 | 30.95 | 130.73 | 77.3 | **53** |
| Standalone Release EXE (`stage4_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.9 | 31.36 | 30.57 | 133.33 | N/A (release) | 192 |

### Profiling Observations (Stage 4.6)
1. **Substantial iGPU Headroom with Full Living-World Stack:** Even with ORM PBR textures, `240` wind-swaying MultiMesh grass clumps, snow precipitation particles, dusk lighting, and multi-LOD environment props, `--no-vsync` sustains **`474.7 FPS`** (**`2.11 ms` avg**, `3.03 ms` p99) — ~**8x faster** than the `16.6 ms` (`60 FPS`) target on Intel Arc 130T `Medium` tier, keeping `avg_frame_ms < 2.5 ms` without requiring C++ GDExtension offload.
2. **Mobile Draw-Call & Memory Discipline:** Single-draw `MultiMeshInstance3D` instancing, ORM texture channel packing (`-66%` bandwidth), `WorldLodAndStreamingController` `LOD0/LOD1/LOD2` switching (`38–46` transitions per pass), and batched HLOD proxies kept `Forward Mobile` at **`53` draw calls** (`<= 250` cap) and **`77.3 MB` peak RAM** (`56.7 MB` static).

---

## 1.9 Stage 5.6 Multi-Squad AI Simulation & AI LOD Telemetry (Intel Arc 130T)

Measured inside live [`BorealOutpostLevel`](file:///h:/sniper/game/world/boreal_outpost_level.gd) (`256m x 256m` ORM terrain, `240` grass clumps, volumetric smoke deployment, `alpine_blizzard` weather transition, forensic trace spawning) with **12 multi-role tactical AI NPCs** (`SquadCoordinator` + `AiLodScheduler` spanning Close `<=55m`, Mid `55–125m`, Far `>125m`):

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | AI Step Avg / Max (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage5_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.1 | 31.18 | 30.63 | 91.95 | `1.678` / `4.461` | 91.5 | 426 |
| Editor (`stage5_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **446.0** | **2.24** | **3.03** | **3.33** | **`0.837`** / `3.050` | **91.5** | 428 |
| Editor (`stage5_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.2 | 31.04 | 30.67 | 66.67 | `1.339` / `3.131` | **83.5** | **143** |
| Standalone Release EXE (`stage5_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.2 | 31.04 | 30.72 | 83.33 | `1.264` / `3.678` | N/A (release) | 432 |

### Profiling Observations (Stage 5.6)
1. **Sub-Millisecond AI Budget Under `--no-vsync`:** With 12 active tactical agents (perception, cover evaluation, forensic scanning, squad radio & smoke), `AiLodScheduler` skipped **`8,727`** of **`26,772`** candidate updates (`~32.6%` tick reduction) and held AI simulation CPU time at **`0.837 ms` avg** cleanly inside **`2.24 ms` total frame time** (**`446.0 FPS`** on Intel Arc 130T `Medium` tier) — well below the `2.5 ms` GDExtension threshold (`zero C++ offload needed`).
2. **Mobile Draw-Call Discipline with 12 Rigged Characters:** `Forward Mobile` rendered the full terrain, outpost, `240` foliage clumps, and **12 live 27-bone rigged NPCs + weapons** in **`143` draw calls** (`<= 250` mobile budget) and **`83.5 MB` peak RAM**.

---

## 1.10 Stage 6.5 Full Campaign, Dialogue, Progression & Persistence Telemetry (Intel Arc 130T)

Measured inside live [`BorealOutpostLevel`](file:///h:/sniper/game/world/boreal_outpost_level.gd) running `op_frostline_relay` through [`MissionManager`](file:///h:/sniper/game/gameplay/mission_manager.gd), [`DialogueController`](file:///h:/sniper/game/narrative/dialogue_controller.gd), [`CampaignSaveController`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd) SHA-256 atomic profile save/load, and 12 active AI NPCs (`AiLodScheduler`):

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | AI Step Avg / Max (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage6_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.0 | 31.24 | 30.95 | 88.21 | `0.631` / `1.443` | 92.2 | 373 |
| Editor (`stage6_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **543.4** | **1.84** | **1.85** | **1.85** | **`0.298`** / `0.791` | **92.2** | 373 |
| Editor (`stage6_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.4 | 30.91 | 30.56 | 46.26 | `0.576` / `1.203` | **84.1** | **139** |
| Standalone Release EXE (`stage6_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.2 | 31.09 | 30.56 | 74.76 | `0.587` / `1.577` | N/A (release) | 373 |

### Profiling Observations (Stage 6.5)
1. **Zero Campaign/Save Overhead on Frame Pacing:** With live objective dependency resolution, handler radio dialogue queueing, and SHA-256 atomic save/load active alongside 12 rigged AI NPCs, `--no-vsync` achieved **`543.4 FPS`** (**`1.84 ms` avg**, `1.85 ms` p99, `0.298 ms` avg AI step) on Intel Arc `130T`.
2. **Mobile Margin Preserved:** `Forward Mobile` held **`139` draw calls** (`<= 250` mobile limit) and **`84.1 MB` peak RAM** while completing mission objectives and atomic SHA-256 persistence cleanly.

---

### 1.11 Verified Stage 7 Cinematics, VFX & Spatial Audio Telemetry (Subphase 7.5 — 2026-12-08)

Captured via `scripts/validate_stage7.ps1` (`--benchmark-stage7`) running live `BorealOutpostLevel` + `CutsceneDirector` (`cutscene_radar_sabotage` synchronized bursts & atmosphere keyframes) + `BulletFollowCamera` (`BusManager` DSP coupling) + `EnvironmentalAmbienceController` (spatialized `AudioServer` buses & `SFX`/`Ambience`/`Music` stems) + `AdaptiveMusicDirector` on **Intel Arc 130T**:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Warmup (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage7_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.8 | 31.46 | 30.95 | 117.74 | 35.50 | 92.7 | 325 |
| Editor (`stage7_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **502.1** | **1.99** | **2.38** | **2.78** | **35.82** | **92.7** | 322 |
| Editor (`stage7_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 31.9 | 31.37 | 30.56 | 123.32 | 48.73 | **84.6** | **107** |
| Standalone Release EXE (`stage7_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.8 | 31.44 | 30.95 | 120.73 | 37.32 | N/A (release) | 325 |

### Profiling Observations (Stage 7.5)
1. **Zero Stutter on Cutscene VFX & Spatial Audio Synchronization:** With live synchronized `cutscene_radar_sabotage` bursts (`cutscene_vfx_fired: 3`, `vfx_spawned: 3`, `dialogue_cues_played: 1`, `spatial_audio_cues: 3`), `--no-vsync` achieved **`502.1 FPS`** (**`1.99 ms` avg**, `2.38 ms` p95, `2.78 ms` p99, `92.7 MB` peak RAM) on Intel Arc `130T`.
2. **Mobile Render & Memory Budget:** `Forward Mobile` held **`107` draw calls** (`<= 250` mobile limit) and **`84.6 MB` peak RAM** while executing the full cutscene, pooled VFX, and spatial audio benchmark cleanly.

---

### 1.12 Verified Stage 8 UI/UX, Accessibility, Telemetry & Photo Mode Telemetry (Subphase 8.5 — 2026-12-08)

Captured via `scripts/validate_stage8.ps1` (`--benchmark-stage8`) exercising full `UiDesignTokens` + `UIBreakpointManager` + `TacticalHudController` + `BallisticDopeCard` + `MissionPlanningOverlay` + `AccessibilityPanel` (high-contrast palette switch) + `ShotTelemetryRecorder` + `PhotoModeController` over live `BorealOutpostLevel` on **Intel Arc 130T**:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Warmup (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage8_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.9 | 31.34 | 30.95 | 116.67 | 41.10 | 96.8 | 322 |
| Editor (`stage8_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **519.1** | **1.93** | **2.60** | **4.43** | **35.95** | **96.8** | 321 |
| Editor (`stage8_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.5 | 30.78 | 31.01 | 81.31 | 169.55 | **88.7** | **116** |
| Standalone Release EXE (`stage8_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.3 | 30.99 | 30.56 | 58.34 | 37.67 | N/A (release) | 322 |

### Profiling Observations (Stage 8.5)
1. **Zero UI/DOPE/Telemetry Frame Hitch:** With live responsive containers, RK4 DOPE table, high-contrast theme switch, live `7.62 AP` projectile debrief (`telemetry_shots_recorded: 1`), and bounded Photo Mode (`photo_mode_verified: true`), `--no-vsync` achieved **`519.1 FPS`** (**`1.93 ms` avg**, `2.60 ms` p95, `4.43 ms` p99, `96.8 MB` peak RAM) on Intel Arc `130T`.
2. **Mobile Render & Memory Budget:** `Forward Mobile` held **`116` draw calls** (`<= 250` mobile limit) and **`88.7 MB` peak RAM** across the full Stage 8 UX workflow cleanly.

---

### 1.13 Verified Stage 9 Expansion, Modding SDK & Async Ghost Telemetry (Subphase 9.4 — 2026-12-08)

Captured via `scripts/validate_stage9.ps1` (`--benchmark-stage9`) running live `OpenWorldDirector` sector crossing (`sector_boreal_outpost -> sector_arid_overlook`) + FOB resupply + `ScenarioEditorPanel` sandboxed mod playtest + `SpotterCoopRelay` ballistic callouts + SHA-256 `AsyncGhostChallengeSync` export/verification over `BorealOutpostLevel` on **Intel Arc 130T**:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Warmup (ms) | Peak RAM (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage9_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.1 | 31.13 | 30.92 | 69.32 | 38.98 | 97.6 | 181 |
| Editor (`stage9_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **482.5** | **2.07** | **2.78** | **3.92** | **36.92** | **97.6** | 175 |
| Editor (`stage9_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.4 | 30.89 | 30.95 | 37.37 | 59.14 | **89.5** | **61** |
| Standalone Release EXE (`stage9_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.3 | 30.99 | 30.56 | 53.47 | 34.81 | N/A (release) | 181 |

### Profiling Observations (Stage 9.4)
1. **Sector Streaming & Async Telemetry Margin:** Crossing into `sector_arid_overlook` (`open_world_sector: "sector_arid_overlook"`, `lod_switches: 53`), executing live Spotter MIL wind calls (`spotter_callouts: 1`), and SHA-256 Ghost Sync verification (`async_ghost_verified: true`) achieved **`482.5 FPS`** (**`2.07 ms` avg**, `2.78 ms` p95, `3.92 ms` p99, `97.6 MB` peak RAM) uncapped on Intel Arc `130T`.
2. **Mobile Streaming Culling Efficiency:** `Forward Mobile` dropped draw calls cleanly down to **`61` draw calls** (`<= 250` mobile limit) and **`89.5 MB` peak RAM** when streaming into adjacent free-roam sectors cleanly.

---

### 1.14 Verified Stage 10 Performance, Memory, Thermal & Battery Optimization Telemetry (Subphase 10.1 — 2026-12-08)

Captured via `--benchmark-stage10` stress loop (`BorealOutpostLevel` + `240` foliage clumps + `12` LOD-stepped AI agents + `OpenWorldDirector` crossing `sector_boreal_outpost -> sector_arid_overlook` + RK4 DOPE telemetry + live projectile shot + `ThermalAndPowerGovernor` + `PerfTelemetry` VRAM & ObjectDB tracking) on **Intel Arc 130T**:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Warmup (ms) | Peak RAM (MB) | Video Mem (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`stage10_benchmark_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.8 | 31.40 | 30.94 | 139.82 | 37.88 | 97.7 | 109.5 | 380 |
| Editor (`stage10_benchmark_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **450.1** | **2.22** | **2.78** | **3.33** | **38.63** | **98.3** | **114.2** | 380 |
| Editor (`stage10_benchmark_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 32.3 | 30.94 | 30.56 | 66.67 | 53.36 | **89.6** | **78.4** | **146** |
| Standalone Release EXE (`stage10_benchmark_standalone.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 32.1 | 31.11 | 30.56 | 77.78 | 36.28 | N/A (release) | 109.5 | 380 |

### Profiling Observations (Stage 10.1)
1. **12-Agent AI LOD Stress Headroom:** Under 12 concurrent AI agents (`ai_ticks_executed: 9717`, `ai_ticks_skipped: 17295` for ~64% LOD skip efficiency), `ai_step_ms_avg` held **`0.333 ms`** (`1.001 ms` max), keeping uncapped performance at **`450.1 FPS`** (`2.22 ms` avg, `2.78 ms` p95, `3.33 ms` p99, `98.3 MB` peak RAM, `114.2 MB` VRAM) on Intel Arc `130T`.
2. **Mobile Draw-Call & VRAM Optimization:** `Forward Mobile` held **`146` draw calls** (`<= 250` mobile limit), **`78.4 MB` VRAM**, and **`89.6 MB` peak RAM** across the full 12-agent stress & sector-crossing workload, supported by `ThermalAndPowerGovernor` FPS/tier clamping, `SHADOW_QUALITY_HARD` on `Low`/`Mobile-Battery`, and `PoolManager.trim_half_all()` on memory pressure.

---

### 1.15 Verified v2.0.0 Macro-to-Minute Visual QA & Intel Arc 130T Profiling (Subphase 18.1 — 2026-12-09)

Captured after all Stages 11–17 visual/asset/world/AI/cinematic enhancements (`960` grass clumps, `90` ferns, `42` alpine bushes, `110` forest debris, `28` multi-tiered pines, `20` birches, `6` logs, `40` `.glb` assets, `51` PBR maps, dynamic water, utility corridor + highway + bridge + patrol traffic + hero anatomical characters & weapons + `12` LOD AI agents) via `--benchmark-stage10` and `tests/visual_baseline/after_v2_0_0/` on **Intel(R) Arc(TM) 130T GPU (8GB)**:

| Run Mode | Backend / VSync | Final Tier | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Warmup (ms) | Peak RAM (MB) | Video Mem (MB) | Draw Calls |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Editor (`bench_v2_forward_plus.json`) | `Forward+` / VSync Enabled | `Low` (`0.78`) | 31.2 | 32.02 | 31.98 | 130.19 | 38.96 | 151.1 | 804.6 | 913 |
| Editor (`bench_v2_uncapped.json`) | `Forward+` / `--no-vsync` | `Medium` (`0.90`) | **106.8** | **9.37** | **9.52** | **16.67** | **40.77** | **152.5** | **822.6** | 921 |
| Editor (`bench_v2_mobile.json`) | `Forward Mobile` / VSync Enabled | `Low` (`0.78`) | 31.1 | 32.14 | 31.19 | 135.39 | 53.06 | **126.1** | **485.2** | **212** |
| Scene Capture (`after_v2_0_0/boreal_outpost_mobile.png`) | `Forward Mobile` (Gameplay) | `Medium` (`1.00`) | 24.9 | N/A | N/A | N/A | 52.40 | 117.4 | 490.4 | **134** |
| Scene Capture (`after_v2_0_0/proving_ground_mobile.png`) | `Forward Mobile` (Gameplay) | `Medium` (`1.00`) | 27.9 | N/A | N/A | N/A | 48.38 | 98.2 | 162.7 | **47** |

### Profiling & Visual QA Observations (Subphase 18.1)
1. **Desktop `60 FPS` Integrated GPU Target Cleared (`106.8 FPS`):** Even under full `12`-agent AI LOD stress (`ai_step_ms_avg: 0.621 ms`), `960` animated grass blades, reflective tarn water, and full Blender environmental kits, uncapped `Forward+` (`Medium` tier) sustained **`106.8 FPS`** (`9.37 ms` avg, `9.52 ms` p95, `16.67 ms` p99 <= `22.0 ms`, `152.5 MB` peak RAM <= `3,500 MB`).
2. **Mobile Draw-Call & Memory Parity Cleared (`134–212 <= 250`):** `Forward Mobile` held **`134` draw calls** in standard `BorealOutpost` gameplay (**`47`** in `ProvingGround`) and **`212` draw calls** under full 12-agent combat stress (`<= 250` mobile limit) at **`126.1 MB` peak RAM** (`<= 1,800 MB` budget).
3. **Side-by-Side Before/After Visual QA Fix (`DEFECT-001`..`DEFECT-006` Closed):** Visual inspection across all 9 `tests/visual_baseline/after_v2_0_0/` views vs `before_v1_0_0/` caught and resolved one final hidden defect where Godot's glTF importer stripped `_COL` suffixes from character collider cubes (`CivilianWorker_COL` -> `CivilianWorker` with `StaticBody3D` child) in `character_visual_rig.gd`; adding `has_auto_col` detection and `lod3_mesh` tracking exposed clean sculpted human faces, knit wear, articulated hands, and clothing across all 3 character assets.

---

### 1.16 Verified v3.0.0 Sustained 3-Biome 60s Profiling & Visual QA (Subphase 24.1 — 2026-12-09)

Measured on **Intel Core Ultra 5 225H + Intel(R) Arc(TM) 130T GPU (8GB)** (`Windows 11`, Vulkan `1.4.325`) running a continuous **60-second multi-biome soak (`--benchmark-stage24`)** transitioning live across `ProvingGroundLevel` (`0–20 s`) -> `BorealOutpostLevel` + `alpine_blizzard` (`20–40 s`) -> `AridCanyonLevel` (`40–60 s`), alongside 12 `after_v3_0_0` scene captures:

| Run Mode | Duration / Frames | Final Tier (Hysteresis) | Avg FPS | Avg Frame (ms) | p95 Frame (ms) | p99 Frame (ms) | Peak RAM (MB) | Final Static RAM (MB) | Video Mem (MB) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sustained 60s Soak (`Forward+` / `--no-vsync`) | `60.00 s` / `6,212` | **`High`** (`1.00`) | **103.5** | **9.66** | **12.50** | **13.64** | 192.4 | **164.4** | 803.1 |
| Sustained 60s Soak (`Forward Mobile` / VSync) | `60.01 s` / `1,960` | `Mobile-Battery` (`0.68`) | 32.7 | 30.62 | 30.56 | 30.95 | 161.6 | **137.7** | **407.8** |

#### Per-Biome Telemetry Snapshots (`after_v3_0_0` & `stage24_scenes`)

| Level / Capture | Renderer | FPS (Soak / Capture) | Draw Calls | Primitives | Static RAM (MB) | Video Mem (MB) | Mobile Budget (`<= 250`) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `ProvingGroundLevel` (60s Soak `@19.5s`) | `Forward+` (`--no-vsync`) | `90.0` | `242` | `195,545` | `145.1` | `313.4` | N/A |
| `ProvingGroundLevel` (`proving_ground_mobile.png`) | `Forward Mobile` | `66` (soak) / `25.4` (cap) | **`66`–`83`** | `195,547` | `123.1` | `184.9` | PASS (`<= 250`) |
| `BorealOutpostLevel` (60s Soak `@39.5s`, Blizzard) | `Forward+` (`--no-vsync`) | `81.0` | `838` | `504,092` | `179.9` | `893.7` | N/A |
| `BorealOutpostLevel` (`boreal_outpost_mobile.png`) | `Forward Mobile` | `32.0` (soak) / `25.6` (cap) | **`137`–`223`** | `504,092` | `135.7` | `498.1` | PASS (`<= 250`) |
| `AridCanyonLevel` (60s Soak `@60.0s`) | `Forward+` (`--no-vsync`) | `121.0` | `297` | `159,208` | `164.3` | `803.1` | N/A |
| `AridCanyonLevel` (`arid_canyon_mobile.png`) | `Forward Mobile` | `33.0` (soak) / `28.7` (cap) | **`52`–`74`** | `159,210` | `117.7` | `117.9` | PASS (`<= 250`) |

### Profiling & Regression Observations (Subphase 24.1)
1. **Desktop `High` Tier 60+ FPS Margin Confirmed Over 60 Seconds:** Quality hysteresis promoted cleanly to **`High` (`render_scale = 1.0`)**, sustaining **`103.5 FPS` (`9.66 ms` avg, `12.50 ms` p95, `13.64 ms` p99 <= `20.0 ms`)** across all 3 biomes (`ProvingGround`, `BorealOutpost` blizzard, and `AridCanyon`).
2. **Zero Memory Leak Across Live Biome Switches:** Static RAM peaked at `179.9 MB` inside heavy `BorealOutpostLevel` foliage/water/weather and dropped cleanly back to **`164.3 MB`** upon transitioning into `AridCanyonLevel` (`peak_ram_mb = 192.4 MB <= 3,500 MB`).
3. **Mobile Draw-Call Compliance Across All 3 Playable Worlds:** `Forward Mobile` held **`66–83`** draw calls in `ProvingGround`, **`137–223`** in `BorealOutpost`, and **`52–74`** in `AridCanyon` (`100% <= 250` mobile limit).
4. **Harmless Startup Warning Resolved:** Added `NavigationServer3D.map_get_iteration_id(map_rid) == 0` guard inside [`tactical_nav_manager.gd`](file:///h:/sniper/game/ai/tactical_nav_manager.gd#L93-L100) caught by the 60s scene-switch soak log.

### 1.17 Stage 31.1 Baseline Profiling with 1% / 0.1% Low FPS (Subphase P31.1 — 2026-12-21)

Measured on **Intel Core Ultra 5 225H + Intel(R) Arc(TM) 130T GPU (8GB)** (`Windows 11`, Godot `4.7.2-stable`, `126` SHA-256 assets) using upgraded `PerfTelemetry` (`compute_low_fps_from_ms()`) across an 18-second live 3-biome transition soak (`tests/performance/stage31_1_{forward_plus,mobile}.json`):

| Renderer | Duration / Frames | Avg FPS | **1% Low FPS** | **0.1% Low FPS** | Avg / p95 / p99 (ms) | Peak RAM (MB) | Boreal VRAM (MB) | Boreal Draws | Arid Draws | Proving Draws |
| --- | --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| `Forward+` (`Medium`, `0.90x`) | `18.01 s` / `1,050` | `58.3` | **`12.7`** | **`6.9`** | `17.15 / 16.90 / 18.99` | `194.3` | **`860.4`** | **`856`** *(> 800 cap)* | `310` | `242` |
| `Forward Mobile` (`Medium`, `0.90x`) | `18.02 s` / `1,052` | `58.4` | **`15.4`** | **`7.0`** | `17.12 / 16.67 / 20.00` | `168.7` | `535.3` | **`175`** *(<= 250)* | `78` | `83` |

**Actionable Stage 31 Optimization Targets Identified:**
1. **`P31.2`–`P31.3` (Draw Calls):** `BorealOutpostLevel` `Forward+` hit **`856` draw calls** (`+56` over the `<= 800` Medium budget). Target `<= 700` via HLOD & `OccluderInstance3D` occlusion culling.
2. **`P31.4` / `P33.5` (VRAM & Leak Hygiene):** Peak `BorealOutpost` VRAM reached `860.4 MB` (`Forward+`); exit log flagged `WARNING: 7 RIDs of type "Texture" were leaked` after multi-biome transitions.
3. **`P31.8` (VSync & Frame Pacing):** Steady-state FPS clamped at `60.0` despite `--no-vsync` CLI flag; `1%`/`0.1%` lows (`12.7`/`6.9` FPS) expose synchronous biome-load spikes to mitigate via async/pooled transitions and explicit `DisplayServer.window_set_vsync_mode`.

#### P31.3 Occlusion Culling & Draw-Call Verification (`tests/performance/stage31_3_forward_plus.json`)
After enabling `rendering/occlusion_culling/use_occlusion_culling=true`, deploying `OcclusionCullerBuilder` (`BoxOccluder3D` proxies across `BorealOutpostLevel`, `SubarcticFortressLevel`, and `CoastalHarborLevel`), switching `BorealOutpost` directional shadows to `SHADOW_PARALLEL_2_SPLITS` (`190 m`), and disabling shadow casting on low scree/scrub scatter:
- **`BorealOutpostLevel` (`Forward+`):** **`856` → `634` draw calls** (**`-222` draws / `-25.9%`**, beating both `<= 800` Medium budget and `<= 700` stretch target — **`PERF-31-01` RESOLVED**).
- **`AridCanyonLevel` (`Forward+`):** `310` → **`306` draw calls** (`-4`).
- **`ProvingGroundLevel` (`Forward+`):** `242` draw calls.
- **`shader_warmup_ms`:** `56.26 ms` → **`39.20 ms`**.

### 1.18 Stage 31 Final Uncapped Profiling & Adaptive Quality Profiles (Subphase P31.8 — 2026-12-21)

Verified with `-- --benchmark-stage24 --no-vsync --benchmark-duration=18` on **Intel Core Ultra 5 225H + Intel(R) Arc(TM) 130T GPU (8GB)** (`Windows 11`, Godot `4.7.2-stable`, `126` assets; **`PERF-31-03` RESOLVED** — `--no-vsync` must follow `--` to reach `OS.get_cmdline_user_args()`):

| Renderer | Promoted Tier | Avg FPS | **1% Low** | **0.1% Low** | Avg / p95 / p99 (ms) | Peak RAM (MB) | Final VRAM (MB) | Proving (FPS/Draws) | Arid (FPS/Draws) | Boreal (FPS/Draws) |
| --- | --- | ---: | ---: | ---: | --- | ---: | ---: | --- | --- | --- |
| **`Forward+`** (`-- --no-vsync`) | `High` (`1.0x`) | **`127.0`** | **`17.4`** | **`6.9`** | `7.87 / 11.11 / 16.67` | `195.9` | `813.5` | `127 / 202` | **`215 / 79`** | `6* / 845` *(4-split on `High`; `634` on `Medium`)* |
| **`Forward Mobile`** (`-- --no-vsync`) | `High` (`1.0x`) | **`178.4`** | **`28.0`** | **`7.0`** | `5.61 / 6.94 / 11.11` | `170.5` | `446.4` | **`209 / 82`** | **`210 / 82`** | **`148 / 309`** *(1.0x; `175` on `Medium`)* |

*\*Sampled at `at_s=11.5s` right on synchronous scene-switch spike into `BorealOutpostLevel` (explaining `6.9–7.0` FPS `0.1%` low). Steady-state `Medium` (`2-split`, `190 m`) holds `634` `Forward+` draws (`stage31_3_forward_plus.json`) and `175` `Forward Mobile` draws (`stage31_1_mobile.json`).*

**`PERF-31-02` Root-Cause & `P33.5` 3× 4-Biome Soak Evidence (`12` Live Switches, Intel Arc `130T`):**

| Renderer | Cycle 0 | Cycle 1 | Cycle 2 | Delta (`0 → 2`) | Exit Texture RIDs |
| --- | --- | --- | --- | --- | --- |
| **Vulkan `Forward+`** | `824.9 MB` VRAM, `171.7 MB` RAM, `4,628` objs, `110` orphans | `824.9 MB`, `171.9 MB`, `4,628`, `110` | `824.9 MB`, `171.9 MB`, `4,628`, `110` | **`0.0 MB` VRAM, `+0.2 MB` RAM, `0` objs, `0` orphans** | `7` *(constant, not per-switch)* |
| **Vulkan `Forward Mobile`** | `500.2 MB` VRAM, `149.3 MB` RAM, `4,627` objs, `110` orphans | `500.2 MB`, `151.3 MB`, `4,627`, `110` | `500.2 MB`, `151.4 MB`, `4,627`, `110` | **`0.0 MB` VRAM, `+2.1 MB` RAM, `0` objs, `0` orphans** | `7` *(constant, not per-switch)* |

- Bisect isolated the `7` constant exit Texture RIDs to a **one-time Godot `4.7.2`/Vulkan rendering-server cache** populated only when `BorealOutpostLevel` renders for `>= 2` frames while `main.tscn` (`AppRoot`) is alive (`0` on standalone scenes, `0` on `AridCanyonOnly`, `0` on `Stage1`, `0` growth across `12` switches). Dangling `level_ref` / `pbr_library` references were fixed in `scene_director.gd`, `app_root.gd`, and `boreal_outpost_level.gd`.

### 1.19 `P33.6` Final Intel Arc `130T` Uncapped Hardware Validation (`2026-12-21`)
Captured via `-- --benchmark-stage24 --no-vsync --benchmark-duration=18` into `tests/performance/stage33_6_{forward_plus,mobile}_novsync.json`:

| Metric | Target Budget | `P31.8` `Forward+` | **`P33.6` `Forward+`** | `P31.8` `Mobile` | **`P33.6` `Mobile`** |
| --- | --- | ---: | ---: | ---: | ---: |
| **Avg FPS** | `>= 60` iGPU / `>= 30` Mobile | `127.0` | **`113.8`** | `178.4` | **`181.2`** |
| **1% Low / 0.1% Low FPS** | — | `17.4 / 6.9` | **`18.3 / 7.0`** | `28.0 / 7.0` | **`32.1 / 7.7`** |
| **Avg / p95 / p99 Frame ms** | `<= 16.6` avg / `<= 22.0` p99 | `7.87 / 11.11 / 16.67` | **`8.79 / 10.61 / 15.05`** | `5.61 / 6.94 / 11.11` | **`5.52 / 6.94 / 10.09`** |
| **Shader Warmup** | — | `35.85 ms` | **`33.19 ms`** | `45.48 ms` | **`46.46 ms`** |
| **Peak RAM / Peak VRAM** | `<= 3,584 MB` RAM | `195.9 / 935.7 MB` | **`199.8 / 935.8 MB`** | `170.5 / 535.0 MB` | **`175.8 / 535.4 MB`** |
| **Per-Scene Snapshot FPS** | — | `PG 127 / BO 6* / AC 215` | **`PG 142 / BO 115 / AC 119`** | `PG 209 / BO 148 / AC 210` | **`PG 208 / BO 147 / AC 206`** |

- **`p99` frame times improved on both renderers** (`16.67 → 15.05 ms` on `Forward+`, `11.11 → 10.09 ms` on `Forward Mobile`). All verified local budgets pass on **Windows 11 / Intel Core Ultra 5 225H / Intel Arc `130T`**.
- **Unverified external physical hardware (Stage 34 / release gates):** bare-metal Linux GPU desktop, macOS Apple Silicon/Metal, physical Android handset, and physical iOS device remain unavailable on this workstation.

---

## 2. Measurable Target Budgets by Platform & Tier

| Target Class | Quality Tier | Target FPS | Avg Frame Budget | p99 Frame Budget | Peak RAM Budget | Max Draw Calls |
| --- | --- | --- | --- | --- | --- | --- |
| **High-End Desktop** | `Ultra` / `High` | `60–120 FPS` | `<= 16.6 ms` (`8.3 ms` @ 120) | `<= 20.0 ms` | `<= 6.0 GB` | `<= 1,800` / `1,200` |
| **Integrated GPU Desktop (Intel Arc 130T)** | `Medium` (Balanced) | **60 FPS** | `<= 16.6 ms` | `<= 22.0 ms` | `<= 3.5 GB` | `<= 800` |
| **High-End Mobile (Android/iOS)** | `Low` | `45–60 FPS` | `<= 22.2 ms` | `<= 28.0 ms` | `<= 2.5 GB` | `<= 450` |
| **Mid-Tier Mobile / Battery** | `Mobile-Battery` | `30–45 FPS` | `<= 33.3 ms` | `<= 40.0 ms` | `<= 1.8 GB` | `<= 250` |

*All targets are measurable engineering goals validated via automated telemetry, never unverified marketing promises.*

---

## 3. Core Optimization Systems

1. **Shader Pre-Warming:** Compile all PBR, foliage, scope, weather, and VFX shaders on mission load screens to eliminate the `~135 ms` p99 cold-compile stutter seen in 0.2.
2. **Hysteresis Dynamic Resolution (`IQualityAdapter`):** Step down 3D render scale after `> 3 s` of p95 budget overrun; step up only after `> 10 s` of headroom.
3. **Asset & World Budgets:** Mandatory `LOD0`–`LOD3` meshes, HLODs, frustum + occlusion culling, ORM channel packing, `S3TC/BPTC` (desktop) and `ETC2/ASTC` (macOS/Android/iOS) VRAM compression, and async background sector streaming.
4. **Simulation & AI LOD:** Distance-tiered AI perception/animation tick rates (`60 Hz` close, `15 Hz` mid, `4 Hz` far), pooled projectiles/casings/decals/VFX, and distance-culled audio voices.
5. **Profiling-Gated C++ GDExtension:** Offload hot loops to C++ only when profiler traces show `> 2.5 ms/frame` sustained CPU cost after algorithmic optimization.
