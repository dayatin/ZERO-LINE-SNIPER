# ZERO LINE (`v2.0.0`) — Comprehensive Project Walkthrough

- **Document ID:** `DOC-WLK-001`
- **Engine:** `Godot 4.7.2-stable (official)` (`Forward+` Desktop & `Forward Mobile` Vulkan/Metal renderers)
- **Target Platforms:** `Windows (x86_64)`, `Linux (x86_64)`, `macOS (Universal)`, `Android (arm64-v8a)`, `iOS (arm64)`
- **Baseline Workstation:** `Windows 11`, `16 GB RAM`, `Intel Core Ultra 5 225H`, `Intel(R) Arc(TM) 130T GPU (8GB)`
- **Current Release State:** Stages `0`–`18` (`21/21` enhancement subphases `11.1`–`18.2` **Completed & Approved**, `555/555` automated tests passing, `91/91` SHA-256 registered Blender `.glb`/`.png` assets, committed on `main` @ `d08f41d`)

---

## 1. What Zero Line Is

**Zero Line** is an original, realistic, cross-platform tactical sniper simulation built in Godot `4.7.2-stable` with a strict Blender-first editable 3D asset pipeline (`4.5.10 LTS`) and zero third-party runtime addons or placeholder primitive meshes. It couples 6-DOF RK4 external and terminal ballistics, physically modeled weather and day/night atmospheric effects, anatomical 27-bone skeletal characters, multi-modal AI perception and squad tactics, non-synchronized living-world NPC schedules and road traffic, a tactical UI/HUD + modding SDK, and deterministic five-platform packaging.

---

## 2. Repository Layout & Architecture Overview

| Directory | Responsibility | Key Entry Files |
| --- | --- | --- |
| [`game/core/`](file:///h:/sniper/game/core/app_root.gd) | Bootstrap, CLI modes, EventBus, ServiceRegistry, pooling, input, shader prewarming & test harness | [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), [`service_registry.gd`](file:///h:/sniper/game/core/service_registry.gd), [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd), [`procedural_mesh_library.gd`](file:///h:/sniper/game/core/procedural_mesh_library.gd), [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd) |
| [`game/ballistics/`](file:///h:/sniper/game/ballistics/ballistics_solver.gd) | RK4 flight solver, 3D gusting wind corridors, pooled supersonic/subsonic projectiles & terminal penetration/ricochet | [`ballistics_solver.gd`](file:///h:/sniper/game/ballistics/ballistics_solver.gd), [`projectile_manager.gd`](file:///h:/sniper/game/ballistics/projectile_manager.gd), [`terminal_ballistics.gd`](file:///h:/sniper/game/ballistics/terminal_ballistics.gd), [`wind_field_3d.gd`](file:///h:/sniper/game/ballistics/wind_field_3d.gd), [`surface_material_table.gd`](file:///h:/sniper/game/ballistics/surface_material_table.gd) |
| [`game/weapons/`](file:///h:/sniper/game/weapons/weapon_controller.gd) | Data-driven weapon/ammo/optic specs, zeroing, MIL windage turrets, viewmodel rig & coated optics | [`weapon_controller.gd`](file:///h:/sniper/game/weapons/weapon_controller.gd), [`optic_controller.gd`](file:///h:/sniper/game/weapons/optic_controller.gd), [`weapon_viewmodel_rig.gd`](file:///h:/sniper/game/weapons/weapon_viewmodel_rig.gd), [`weapon_database.gd`](file:///h:/sniper/game/weapons/weapon_database.gd) |
| [`game/characters/`](file:///h:/sniper/game/characters/player_controller.gd) | Player stances/traversal, 27-bone humanoid rig, slope/prone/forend IK, breathing, damage/facial expressions & motion warping | [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd), [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd), [`full_body_ik_solver.gd`](file:///h:/sniper/game/characters/full_body_ik_solver.gd), [`locomotion_anim_controller.gd`](file:///h:/sniper/game/characters/locomotion_anim_controller.gd), [`motion_warper.gd`](file:///h:/sniper/game/characters/motion_warper.gd), [`character_damage_reactor.gd`](file:///h:/sniper/game/characters/character_damage_reactor.gd) |
| [`game/ai/`](file:///h:/sniper/game/ai/tactical_npc_agent.gd) | Vision/acoustic/forensic perception, cognitive FSM, tactical cover/nav, squad radio & smoke, AI LOD, daily schedules & road traffic | [`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd), [`ai_cognitive_state_machine.gd`](file:///h:/sniper/game/ai/ai_cognitive_state_machine.gd), [`squad_coordinator.gd`](file:///h:/sniper/game/ai/squad_coordinator.gd), [`ai_lod_scheduler.gd`](file:///h:/sniper/game/ai/ai_lod_scheduler.gd), [`daily_schedule_director.gd`](file:///h:/sniper/game/ai/daily_schedule_director.gd), [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd) |
| [`game/world/`](file:///h:/sniper/game/world/boreal_outpost_level.gd) | Biomes, Proving Ground, Boreal Outpost, PBR library, dynamic sky/water, roads/bridges, foliage trampling, forensic decals & wildlife | [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), [`atmosphere_controller.gd`](file:///h:/sniper/game/world/atmosphere_controller.gd), [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd), [`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd), [`road_network_builder.gd`](file:///h:/sniper/game/world/road_network_builder.gd), [`water_body_controller.gd`](file:///h:/sniper/game/world/water_body_controller.gd) |
| [`game/cinematics/`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd) | Player camera rig, multi-axis cinematic rig, cutscene director, panoramic establishing tracks & bullet-follow camera with DOF/shake | [`player_camera_rig.gd`](file:///h:/sniper/game/cinematics/player_camera_rig.gd), [`bullet_follow_camera.gd`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd), [`cutscene_director.gd`](file:///h:/sniper/game/cinematics/cutscene_director.gd), [`cinematic_sequencer.gd`](file:///h:/sniper/game/cinematics/cinematic_sequencer.gd) |
| [`game/audio/`](file:///h:/sniper/game/audio/environmental_ambience_controller.gd) & [`game/vfx/`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd) | Procedural 44.1 kHz WAV synth, bus reverb/LPF transitions, speed-of-sound ballistic audio, zone ambience & pooled VFX/brass ejection | [`procedural_audio_bank.gd`](file:///h:/sniper/game/audio/procedural_audio_bank.gd), [`environmental_ambience_controller.gd`](file:///h:/sniper/game/audio/environmental_ambience_controller.gd), [`acoustic_ballistics_controller.gd`](file:///h:/sniper/game/audio/acoustic_ballistics_controller.gd), [`impact_vfx_manager.gd`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd) |
| [`game/gameplay/`](file:///h:/sniper/game/gameplay/mission_manager.gd) & [`game/ui/`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) | Mission/campaign progression, atomic SHA-256 saves, modding validator, async ghosts, DOPE card, scope PiP, WCAG palettes & touch controls | [`mission_manager.gd`](file:///h:/sniper/game/gameplay/mission_manager.gd), [`campaign_save_controller.gd`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd), [`tactical_hud_controller.gd`](file:///h:/sniper/game/ui/tactical_hud_controller.gd), [`scope_overlay.gd`](file:///h:/sniper/game/ui/scope_overlay.gd), [`ballistic_dope_card.gd`](file:///h:/sniper/game/ui/ballistic_dope_card.gd), [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd) |
| [`game/platform/`](file:///h:/sniper/game/platform/platform_factory.gd) | OS-isolated adapters behind shared contracts (Windows, Linux, macOS, Android, iOS) | [`platform_factory.gd`](file:///h:/sniper/game/platform/platform_factory.gd) |
| [`game/data/`](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json) | Data-driven JSON specs for weapons, ammo, optics, biomes, weather, missions, campaigns, cinematics & mods | [`surface_materials.json`](file:///h:/sniper/game/data/ballistics/surface_materials.json), [`weather_states.json`](file:///h:/sniper/game/data/weather/weather_states.json), [`campaign_meridian_arc.json`](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json) |
| [`tools/`](file:///h:/sniper/tools/validate_repo.py) & [`scripts/`](file:///h:/sniper/scripts/release_pipeline.ps1) | Blender `4.5.10 LTS` procedural asset builders (`32` scripts), Cycles QA, provenance/security/tracker validators & 5-platform release pipeline | [`build_humanoid_anatomy_kit.py`](file:///h:/sniper/tools/blender/build_humanoid_anatomy_kit.py), [`validate_asset.py`](file:///h:/sniper/tools/blender/validate_asset.py), [`validate_repo.py`](file:///h:/sniper/tools/validate_repo.py), [`release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1) |
| [`tests/`](file:///h:/sniper/tests/visual_baseline/after_v2_0_0/baseline_metrics.json) | Headless unit/integration/E2E suites (`555` checks), asset pipeline tests & Vulkan visual baselines | [`test_vehicles_props_and_zero_primitives.gd`](file:///h:/sniper/tests/unit/test_vehicles_props_and_zero_primitives.gd), [`test_living_schedules_and_traffic_sim.gd`](file:///h:/sniper/tests/integration/test_living_schedules_and_traffic_sim.gd), [`test_cinematic_and_spatial_audio_polish_sim.gd`](file:///h:/sniper/tests/integration/test_cinematic_and_spatial_audio_polish_sim.gd) |

See also [`ARCHITECTURE.md`](file:///h:/sniper/docs/ARCHITECTURE.md), [`CODEBASE_GUIDE.md`](file:///h:/sniper/docs/CODEBASE_GUIDE.md), and [`DECISIONS.md`](file:///h:/sniper/docs/DECISIONS.md).

---

## 3. Core Simulation & Gameplay Systems Walkthrough

### 3.1 Scenes & Playable Spaces
1. **Main Entry ([`main.tscn`](file:///h:/sniper/game/scenes/main.tscn) -> [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd)):** Bootstraps [`PlatformFactory`](file:///h:/sniper/game/platform/platform_factory.gd), detects recommended GPU quality tier (`Ultra` through `Mobile-Battery`), loads persistent input profiles and recovery metadata, instantiates the scene (`ProvingGroundLevel` by default, or `BorealOutpostLevel` for missions/benchmarks/baseline presets), pre-warms all PBR/terrain/foliage/scope shaders via [`ShaderPrewarmer`](file:///h:/sniper/game/core/shader_prewarmer.gd), and attaches the responsive HUD stack.
2. **Proving Ground ([`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd)):** A contoured multi-distance test range (`100 m`, `200 m`, `300 m`, `400 m` lanes) featuring the concrete firing pad, observation watchtower with climbable ladder [`ClimbableVolume`](file:///h:/sniper/game/world/climbable_volume.gd), reactive AR500 steel gong & structural silhouette targets, concrete barriers, range bench, utility truck, perimeter conifer/birch forest groves, and timed gold/silver/bronze firing drills ([`proving_ground_drills.json`](file:///h:/sniper/game/data/challenges/proving_ground_drills.json)).
3. **Boreal Outpost — Operation Frostline ([`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd)):** The primary vertical-slice alpine canyon and valley outpost showcasing a heightmapped `TerrainChunkBuilder` sector ringed by `3x3` streaming foothills ([`horizon_vista_ring.gd`](file:///h:/sniper/game/world/horizon_vista_ring.gd)), an alpine tarn with dynamic planar reflection/caustic water ([`water_body_controller.gd`](file:///h:/sniper/game/world/water_body_controller.gd)), a walkable cave overhang, Nordic ranger cabin with automatic indoor acoustic zone ([`interior_exposure_zone.gd`](file:///h:/sniper/game/world/interior_exposure_zone.gd)), radar power substation, valley asphalt highway + concrete bridge + catenary power lines ([`road_network_builder.gd`](file:///h:/sniper/game/world/road_network_builder.gd)), breakable outpost window glass (`HitZoneTarget` with pass-through calibration), moving patrol pickup traffic, civilian technicians, wildlife, and an armored `ObjectiveRadarDish` target (`8 mm` RHA).

### 3.2 Ballistics, Weapons & Coated Optics
- **External Ballistics ([`ballistics_solver.gd`](file:///h:/sniper/game/ballistics/ballistics_solver.gd), [`wind_field_3d.gd`](file:///h:/sniper/game/ballistics/wind_field_3d.gd)):** Integrates `step_rk4()` trajectories using air density scaled by live altitude, temperature, humidity, gravity, ballistic coefficient (`G1`/`G7`), supersonic/subsonic drag inflection, and spatially varying 3D ridge wind gusts.
- **Terminal Ballistics & Pools ([`terminal_ballistics.gd`](file:///h:/sniper/game/ballistics/terminal_ballistics.gd), [`projectile_manager.gd`](file:///h:/sniper/game/ballistics/projectile_manager.gd)):** Evaluates material penetration, energy loss, and shallow-angle ricochets using [`surface_materials.json`](file:///h:/sniper/game/data/ballistics/surface_materials.json) across `HitZoneTarget` zones (`HEAD`, `VITAL_TORSO`, `EXTREMITY`).
- **Weapons & Multi-Coated Lenses ([`weapon_viewmodel_rig.gd`](file:///h:/sniper/game/weapons/weapon_viewmodel_rig.gd), [`optic_coated_glass.gdshader`](file:///h:/sniper/game/world/shaders/optic_coated_glass.gdshader), [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader)):** Three hero Blender firearms — **`MR-762 Talon`** (`.308` bolt/precision marksman rifle, `LOD0=9,036` tris), **`S90 Whisper`** (integrally suppressed carbine, `LOD0=5,844` tris), and **`P9C Kestrel`** (`9x19` suppressed sidearm, `LOD0=3,332` tris) — with FFP/SFP reticle scaling, MIL elevation zeroing & windage clicks, adjustable scope illumination, bipod stability brace, and anti-reflective emerald/magenta Fresnel ocular lens shaders (resolving the `DEFECT-005` cyan scope disc artifact).

### 3.3 Character Anatomy, Full-Body IK & Procedural Animation
- **Blender `4.5.10 LTS` Anatomical Characters ([`build_humanoid_anatomy_kit.py`](file:///h:/sniper/tools/blender/build_humanoid_anatomy_kit.py), [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd)):** `chr_operator_sniper_v1` (`LOD0=9,020` tris), `chr_enemy_rifleman_v1` (`LOD0=8,508` tris), and `chr_civilian_worker_v1` (`LOD0=8,308` tris), each bound to a `27`-bone `SkeletonProfileHumanoid` rig with sculpted faces, sclera/iris/pupil eyes, lips, articulated 5-digit hands, `LOD0`–`LOD3`, ARKit shape keys, and `apply_appearance_variation()` skin/cloth PBR texture variation.
- **Slope/Prone/Forend IK & Locomotion ([`full_body_ik_solver.gd`](file:///h:/sniper/game/characters/full_body_ik_solver.gd), [`locomotion_anim_controller.gd`](file:///h:/sniper/game/characters/locomotion_anim_controller.gd), [`character_damage_reactor.gd`](file:///h:/sniper/game/characters/character_damage_reactor.gd), [`motion_warper.gd`](file:///h:/sniper/game/characters/motion_warper.gd)):** Two-bone law-of-cosines hip/knee flexion + ankle slope orientation (`<= 2 cm` ground error on `25°` inclines), dual-probe prone terrain pitching (`_solve_prone_terrain_conformity`), left-hand weapon forend grip IK (`solve_left_hand_forend_ik`), velocity-matched stride time scaling, sprint-turn banking (`turn_lean_deg`), `heart_rate_bpm`-driven chest breathing (`breath_hold` stabilization), ADS focus squint, clamped eye-look bones, and motion-warped obstacle vaults/mantles.

### 3.4 Living World AI, Schedules, Traffic & Wildlife
- **Multi-Modal Perception & Squads ([`tactical_npc_agent.gd`](file:///h:/sniper/game/ai/tactical_npc_agent.gd), [`squad_coordinator.gd`](file:///h:/sniper/game/ai/squad_coordinator.gd), [`ai_lod_scheduler.gd`](file:///h:/sniper/game/ai/ai_lod_scheduler.gd)):** Combines foliage-concealment & weather-attenuated vision, `343 m/s` delayed acoustic propagation, forensic clue discovery (footprints, brass casings, downed squadmates -> morale drop), counter-sniper shot triangulation, vocal (`28 m`) vs radio relay (`220 m`, disruptable) squad flanking, defensive smoke deployment, and `60 Hz / 15 Hz / 4 Hz` LOD scheduling (`0.621 ms` avg for `12` concurrent agents).
- **Non-Synchronized Human Schedules ([`daily_schedule_director.gd`](file:///h:/sniper/game/ai/daily_schedule_director.gd)):** Coordinates `guard`, `radio_tech`, `mechanic`, `woodcutter`, and `scout` routines across `AtmosphereController.time_of_day_hours` & weather states with randomized `phase_offset_hours` (`[-0.38, +0.38]` h) so NPCs never transition in unison; automatically shelters occupants during `heavy_rain`/`alpine_blizzard` and triggers civilian flee/crouch panic on `EventBus.weapon_fired`.
- **Spline Road Traffic ([`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd)):** Drives `prop_utility_truck_v1.glb` patrol and civilian pickups along `RoadNetworkBuilder` Catmull-Rom road polylines with linear displacement wheel spin (`Wheel_{FL,FR,RL,RR}_LOD0`), curvature front-wheel steering, automatic night/fog headlights, pedestrian/obstacle/convoy spacing braking, and ambush stop-and-dismount (`ALERTED_SEARCHING`) vs civilian evasion.
- **Ecology ([`wildlife_ecosystem_controller.gd`](file:///h:/sniper/game/world/wildlife_ecosystem_controller.gd), [`wildlife_flock_controller.gd`](file:///h:/sniper/game/world/wildlife_flock_controller.gd)):** Rigged grazing stags (`chr_wildlife_deer_v1`), startled crow flocks relaying audio alarms to enemy squads, swimming mountain trout, and ambient lakeside insects.

### 3.5 Reactive Micro-Details, Cinematics & Spatial Audio
- **Forensic Decals, Foliage Trampling & VFX ([`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd), [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader), [`impact_vfx_manager.gd`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd)):** Procedural boot-lug, herringbone tire-tread, and radial ballistic crater PBR `Decal` nodes paired with pooled `ArrayMesh`es (`snow`/`mud`/`soil` footprints, vehicle tire tracks, `concrete`/`wood`/`metal`/`snow` scars), multi-actor vertex grass/fern bending + recovery wake (`u_actor_trample_pos`, prone radius widening, `u_secondary_trample_pos`, `u_trail_trample_pos`), masonry/wood chip sub-bursts, `snow_puff` clouds, wind-drifted aerosol hang-time, and pooled brass casing ejection arcs.
- **Cinematics & Location Spatial Audio ([`bullet_follow_camera.gd`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd), [`cutscene_director.gd`](file:///h:/sniper/game/cinematics/cutscene_director.gd), [`environmental_ambience_controller.gd`](file:///h:/sniper/game/audio/environmental_ambience_controller.gd), [`procedural_audio_bank.gd`](file:///h:/sniper/game/audio/procedural_audio_bank.gd)):** Spring-damped bullet-follow cam with dynamic `CameraAttributesPractical` near+far rack focus, muzzle/shockwave camera shake, `establishing_boreal_valley.json` panoramic valley sweep with `2.39:1` letterboxing, and location-aware spatial ambience blending pine forest wind, riverside flow, high ridge howl, muffled indoor corrugated roof rain, and calm distant songbird calls.

---

## 4. Controls & Interactive Shortcuts

Verified in [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd#L10-L40) and [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd#L431-L457):

| Input | Action |
| --- | --- |
| `W` / `A` / `S` / `D` | Move / Crawl / Ladder Climb (`W`/`S`) |
| `Mouse Move` | Aim |
| `Left Mouse` / `Right Mouse` | Fire / Aim Down Sights (ADS & Scope Overlay) |
| `Shift` | Sprint (hip) / Hold Breath (ADS) |
| `C` / `Ctrl` / `Space` | Crouch / Prone / Jump, Vault, or Mantle |
| `Q` / `E` | Lean Left / Lean Right |
| `Z` / `X` | Optic Zoom In / Zoom Out |
| `Page Up` / `Page Down` | Elevation Zero Up / Down |
| `[` / `]` | Windage Clicks Left / Right |
| `R` / `Tab` / `T` / `G` / `N` | Reload / Switch Weapon / Cycle Ammo / Bipod / Reticle Illumination |
| `F` / `B` / `V` | Interact / Binoculars / Toggle First-Person vs Third-Person |
| `Escape` | Pause Menu & Live Settings (Quality Tier, VSync, Accessibility Palettes, Volume) |
| `K` / `L` / `U` / `P` | DOPE Card / Mission Planning Board / Shot Debrief / Photo Mode |
| `M` / `F9` / `F10` | Free-Roam Sector Ops / Touch HUD Preview / Mod Scenario Editor |

---

## 5. How to Run, Test, Benchmark, Profile & Export

Set `$godot` on Windows PowerShell:
```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
```

### 5.1 Launch Locally (Interactive)
- **Standalone Release Binary:** Run `.\dist\release-v2.0.0\windows\ZeroLine.exe` (`Forward+`) or pass `--rendering-method mobile` (`Forward Mobile`).
- **From Editor CLI:** `& $godot --path game`

### 5.2 Run Full Automated Test Suite (`555` Checks)
```powershell
& $godot --headless --import --path game
& $godot --headless --path game -- --run-tests
```

### 5.3 Capture Vulkan Visual Baselines & GPU Benchmarks
```powershell
# Single-scene baseline screenshot + metrics JSON
& $godot --path game -- --capture-visual-baseline=../tests/visual_baseline/custom_check --baseline-scene=boreal_outpost --baseline-view=vista --baseline-tag=vista_forward_plus

# Full 12-agent stress benchmark on Intel Arc 130T (Forward+ Uncapped vs Forward Mobile)
& $godot --path game -- --benchmark-stage10 --no-vsync --benchmark-out=../tests/visual_baseline/after_v2_0_0/bench_uncapped.json
& $godot --rendering-method mobile --path game -- --benchmark-stage10 --benchmark-out=../tests/visual_baseline/after_v2_0_0/bench_mobile.json
```

### 5.4 Run Governance, Security, Provenance & Asset Audits
```powershell
python tools/validate_enhancement_tracker.py
python tools/validate_repo.py
python tools/audit_security_licenses.py
python tools/audit_provenance_and_deps.py
python tests/asset/test_asset_pipeline.py
python tools/verify_release_manifest.py dist/release-v2.0.0
```

### 5.5 Execute Full Five-Platform Release Pipeline (`v2.0.0`)
```powershell
powershell -ExecutionPolicy Bypass -File scripts/release_pipeline.ps1 -ReleaseVersion 2.0.0
```
Outputs verified standalone bundles under [`dist/release-v2.0.0/`](file:///h:/sniper/dist/release-v2.0.0/release-manifest.json) for `windows`, `linux`, `macos`, `android`, and `ios`, executing real binary tests on Windows and headless Linux WSL2 (`debian:bookworm-slim`) alongside SHA-256 verification.

---

## 6. Verified Quality & Performance Snapshot (`v2.0.0`)

- **Test Coverage:** `Passed=555 Failed=0` across Godot `4.7.2-stable` headless editor (`x2`), standalone Windows `ZeroLine.exe`, and standalone Linux `ZeroLine.x86_64` ELF inside `debian:bookworm-slim` WSL2.
- **Intel Arc `130T` Profiling ([`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md#L194-L212)):** `106.8 FPS` uncapped `Forward+` (`9.37 ms` avg, `16.67 ms` p99, `152.5 MB` peak RAM, `0.621 ms` avg 12-agent AI step) and `47`–`212` `Forward Mobile` draw calls (`<= 250` mobile limit, `126.1 MB` peak RAM).
- **Asset Provenance & Security:** `91/91` SHA-256 verified assets (`40` `.glb` meshes + `51` PBR `.png` maps, `61,232,678` bytes), `0` runtime placeholder primitives, `721` tracked text files scanned (`0` secrets).
- **Final Release Sign-Off:** See [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md), [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md), and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md).
