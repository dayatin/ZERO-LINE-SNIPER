# ZERO LINE (`v3.2.0`) — Comprehensive Project Walkthrough

- **Document ID:** `DOC-WLK-001`
- **Version:** `3.2.0` (Stages `0`–`35`, Programs A–H)
- **Last Updated:** `2026-12-21`
- **Engine:** `Godot 4.7.2-stable (official)` (`Forward+` Desktop & `Forward Mobile` Vulkan/Metal renderers)
- **3D Authoring Toolchain:** `Blender 4.5.10 LTS` (`bpy` procedural builders + Cycles bakes/previews + glTF 2.0 `.glb` export)
- **Target Platforms:** `Windows (x86_64)`, `Linux (x86_64)`, `macOS (Universal)`, `Android (arm64-v8a)`, `iOS (arm64)`
- **Baseline Workstation:** `Windows 11`, `16 GB RAM`, `Intel Core Ultra 5 225H`, `Intel(R) Arc(TM) 130T GPU (8GB)`
- **Repository Baseline Commit (pre-`v3.2.0`):** `1fb8d62` on `main`
- **Current Delivery Snapshot:** **`165 / 165`** planned subphases **Completed & Approved** (`62` in Stages `0`–`10` + `103` enhancement subphases in Stages `11`–`35`, incl. all `66 / 66` v3.2+ subphases), **`168`** runtime `.gd` scripts, **`7`** `.tscn` scenes, **`1,100 / 1,100`** automated Godot tests passing (`172` suites, `0` orphans, `100 / 100` critical class refs) across headless editor, Windows standalone `.exe`, and Linux Podman `x86_64` ELF, **`126 / 126`** SHA-256 verified production assets (`55` `.glb` + `71` `.png`, `94,310,462` bytes), and five-platform release bundles verified in [`dist/release-v3.2.0/`](file:///h:/sniper/dist/release-v3.2.0/release-manifest.json).

---

## 1. Executive Status Matrix (Implemented vs. In-Progress vs. Pending)

| Category | Current State | Verified Count / Evidence | Key References |
| --- | --- | --- | --- |
| **Core & Foundation (Stages `0`–`10`, `v1.0.0`)** | **Implemented** | `62 / 62` subphases `Completed` | [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md) |
| **Visual & Living-World Overhaul (Stages `11`–`18`, `v2.0.0`)** | **Implemented** | `21 / 21` subphases `COMPLETED` (`555/555` tests) | [`ENHANCEMENT_MASTER_PLAN.md`](file:///h:/sniper/docs/ENHANCEMENT_MASTER_PLAN.md) |
| **Complete Sniper Game Program (Stages `19`–`24`, `v3.0.0`)** | **Implemented** | `12 / 12` subphases `COMPLETED` (`600/600` tests) | [`ENHANCEMENT_PROGRAM_V3.md`](file:///h:/sniper/docs/ENHANCEMENT_PROGRAM_V3.md), [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md) |
| **Next-Gen `v3.1.0` Expansion (Stage `25`: `25.1`–`25.4`)** | **Implemented** | `4 / 4` subphases `COMPLETED` (`613/613` tests, `109` assets) | [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json), [`CHANGELOG.md`](file:///h:/sniper/CHANGELOG.md) |
| **In-Progress Subphases** | **None Active (`0`)** | Stage `25` closed cleanly @ `1fb8d62` | [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) |
| **Pending External Hardware & Distribution Gates** | **Pending External Hosts/Secrets** | Bare-metal Linux GPU, macOS/Android/iOS devices, GitHub remote activation & code signing certs | [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md), [`SIGNING_AND_RELEASE.md`](file:///h:/sniper/docs/SIGNING_AND_RELEASE.md) |

---

## 2. Repository Layout & Verified Codebase Inventory

Every file and directory count below reflects the current state of `h:\sniper`:

- **`game/` (`139` `.gd` scripts across `20` directories, `6` `.tscn` scenes, `7` `.gdshader` shaders, `49` data JSON files):**
  - [`game/core/`](file:///h:/sniper/game/core/app_root.gd) (`10` scripts): Bootstrapper [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd), [`event_bus.gd`](file:///h:/sniper/game/core/event_bus.gd), [`service_registry.gd`](file:///h:/sniper/game/core/service_registry.gd), [`scene_director.gd`](file:///h:/sniper/game/core/scene_director.gd), [`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd), pooling, telemetry, shader prewarmer, procedural `ArrayMesh` library, and [`test_harness.gd`](file:///h:/sniper/game/core/test_harness.gd).
  - [`game/ballistics/`](file:///h:/sniper/game/ballistics/ballistics_solver.gd) (`5` scripts): 6-DOF RK4 external solver, 3D gusting wind corridors, pooled swept-raycast projectiles, terminal material penetration/ricochet, and surface table.
  - [`game/weapons/`](file:///h:/sniper/game/weapons/weapon_controller.gd) (`9` scripts): Weapon/ammo/optic specs & database, optic zeroing/turret/glint controller, articulated 3D viewmodel rig, and [`tactical_gear_controller.gd`](file:///h:/sniper/game/weapons/tactical_gear_controller.gd) (`25.2`).
  - [`game/characters/`](file:///h:/sniper/game/characters/player_controller.gd) (`8` scripts): Grounded `PlayerController`, `27`-bone `HumanoidRigSpec`, `CharacterVisualRig`, `FullBodyIkSolver` (slope/prone/forend grip), `LocomotionAnimController`, `TraversalProbe`, `MotionWarper`, and `CharacterDamageReactor`.
  - [`game/ai/`](file:///h:/sniper/game/ai/tactical_npc_agent.gd) (`14` scripts): `VisionPerceptionSensor`, `AcousticPerceptionSensor` (`343 m/s` propagation), `ForensicDiscoverySensor`, `StealthCamouflageEvaluator`, `AiMemoryBlackboard`, 7-state `AiCognitiveStateMachine`, `CounterSniperController`, `SquadCoordinator`, `TacticalNavManager`, `TacticalCoverGraph`, `AiLodScheduler`, `DailyScheduleDirector`, and `RoadTrafficController`.
  - [`game/world/`](file:///h:/sniper/game/world/coastal_harbor_level.gd) (`21` scripts): `ProvingGroundLevel`, `BorealOutpostLevel`, `AridCanyonLevel`, [`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd) (`25.4`), `TerrainChunkBuilder`, `HorizonVistaRing`, `PbrMaterialLibrary`, `AtmosphereController`, `WaterBodyController`, `FoliageField`, `ForensicTraceManager`, `RoadNetworkBuilder`, `WildlifeFlockController`, `WildlifeEcosystemController`, `InteriorExposureZone`, `GlbColliderHelper`, and `WorldLodAndStreamingController`.
  - [`game/world/shaders/`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) (`7` `.gdshader` files): `terrain_biome_splat.gdshader` (`2.4x` micro-normal + height-biased ORM splatting), `foliage_wind_sway.gdshader` (multi-actor trample + normal map + wet leaf specularity), `scope_lens.gdshader` (Daylight + `NVG-G3` + `THERMAL-WH`), `optic_coated_glass.gdshader`, `horizon_mountain.gdshader`, `realistic_water.gdshader`, `sky_volumetric_clouds.gdshader`.
  - [`game/cinematics/`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd) (`6` scripts): `PlayerCameraRig`, `BulletFollowCamera`, `CutsceneDirector`, `CinematicSequencer`, `CinematicCameraRig`.
  - [`game/audio/`](file:///h:/sniper/game/audio/acoustic_ballistics_controller.gd) (`5` scripts) & [`game/vfx/`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd) (`1` script): Procedural 16-bit 44.1 kHz WAV synthesizer, speed-of-sound ballistic echoes, zone/weather ambience, adaptive music, spatial bus reverb/LPF, and pooled impact/brass VFX.
  - [`game/gameplay/`](file:///h:/sniper/game/gameplay/mission_manager.gd) (`21` scripts), [`game/missions/`](file:///h:/sniper/game/missions/sniper_tutorial_controller.gd) (`1` script), [`game/narrative/`](file:///h:/sniper/game/narrative/recon_planner.gd) (`3` scripts): Mission lifecycle, difficulty tiers, survival ops, regional persistence, crash-safe SHA-256 save + `.bak` recovery, `ProgressionManager`, `RangeChallengeDirector`, `ScenarioEditorController`, `ModScenarioValidator`, [`spotter_coop_relay.gd`](file:///h:/sniper/game/gameplay/spotter_coop_relay.gd), and [`spotter_coop_session.gd`](file:///h:/sniper/game/gameplay/spotter_coop_session.gd) (`25.3`).
  - [`game/ui/`](file:///h:/sniper/game/ui/tactical_hud_controller.gd) (`22` scripts): `TacticalHudController` (compass + enemy/spotter pins + stealth bar + DOPE + hotbar + toasts), `ScopeOverlay`, `BinocularsOverlay`, `BallisticDopeCard`, `MainMenuAndPauseController`, `LoadoutCustomizationOverlay` / `Panel`, `MissionPlanningOverlay`, `MissionDebriefOverlay`, `SettingsControlsOverlay`, `AccessibilityPanel`, `FreeRoamOpsOverlay`, `RangeChallengePanel`, `ScenarioEditorPanel`, `ShotTelemetryRecorder`, `PhotoModeController`, `TouchControlsOverlay`, and responsive token system.
  - [`game/platform/`](file:///h:/sniper/game/platform/platform_factory.gd) (`12` scripts): Contract interfaces + Windows, Linux, macOS, Android, and iOS adapters.
- **`assets/` & `art-source/` (`109` verified assets, `77,255,990` bytes):** `47` glTF 2.0 `.glb` models (weapons, `27`-bone anatomical humans, rigged deer/crow/trout/insects, boreal buildings, desert watchtower/cliffs, coastal pier/lighthouse/shipping containers, truck, trees, props) + `62` PBR `.png` texture maps, all checksummed in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json).
- **`tools/` & `scripts/`:** `42` headless Blender Python (`.py`) asset/texture builders & QA validators in [`tools/blender/`](file:///h:/sniper/tools/blender/build_coastal_harbor_kit.py), `6` Python repo/security/provenance/manifest auditors in [`tools/`](file:///h:/sniper/tools/validate_repo.py), and [`release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1).
- **`tests/` (`122` `.gd` test scripts):** `52` unit suites, `60` integration suites, `10` end-to-end gameplay suites, plus Vulkan visual baseline suites through [`subphase_25_4/`](file:///h:/sniper/tests/visual_baseline/subphase_25_4/coastal_harbor_vista_forward_plus.png).

---

## 3. Implemented Game Features & Playable Systems Walkthrough

### 3.1 Playable Worlds & Campaign Operations (`4` Live Levels)
1. **Proving Ground Range ([`proving_ground.gd`](file:///h:/sniper/game/world/proving_ground.gd), [`proving_ground.tscn`](file:///h:/sniper/game/scenes/proving_ground.tscn)):** Contoured valley range (`100 m`–`500 m` AR500 steel targets, live wind flags driven by `WindField3D`, climbable watchtower, shooting bench with rangefinder binoculars and interactive floodlight console, tactical truck/crates, 6-stage [`SniperTutorialController`](file:///h:/sniper/game/missions/sniper_tutorial_controller.gd), and timed medal drills from [`proving_ground_drills.json`](file:///h:/sniper/game/data/challenges/proving_ground_drills.json)).
2. **Boreal Outpost — *Operation Frostline Relay* ([`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd), [`boreal_outpost.tscn`](file:///h:/sniper/game/scenes/boreal_outpost.tscn), [`op_frostline_relay.json`](file:///h:/sniper/game/data/missions/op_frostline_relay.json)):** Alpine spruce/birch valley with mountain horizon rings, alpine tarn water body, walkable rock cave, enterable field outpost with breakable window glass & indoor reverb zone, asphalt highway + concrete bridge + patrol pickup traffic, civilian workers on phased daily schedules, deer/crow wildlife, and armored `ObjectiveRadarDish`.
3. **Arid Highland Canyon — *Operation Glass Watchtower* ([`arid_canyon_level.gd`](file:///h:/sniper/game/world/arid_canyon_level.gd), [`arid_canyon.tscn`](file:///h:/sniper/game/scenes/arid_canyon.tscn), [`op_glass_watchtower.json`](file:///h:/sniper/game/data/missions/op_glass_watchtower.json)):** 480 m sandstone canyon sightline with opposing canyon-draw and ridge-shear wind corridors, desert watchtower, sector floodlight grid blackout console, weathered outpost compound, soaring raptors, and `300 m` counter-sniper overwatch.
4. **Coastal Fjord Harbor — *Operation Cold Tide* ([`coastal_harbor_level.gd`](file:///h:/sniper/game/world/coastal_harbor_level.gd), [`coastal_harbor.tscn`](file:///h:/sniper/game/scenes/coastal_harbor.tscn), [`op_cold_tide.json`](file:///h:/sniper/game/data/missions/op_cold_tide.json)) — *New in `25.4`*:** North Atlantic overcast-mist fjord inlet featuring sculpted basalt terrain (`water_level_y = -0.45`), animated bay water, creosote timber pier (`env_coastal_pier_v1.glb`), rotating harbor lighthouse beacon (`env_harbor_lighthouse_v1.glb`), 20-ft corrugated shipping containers (`prop_shipping_container_v1.glb`), `HarborChannelGale_140m` + `LighthouseHeadlandShear_240m` sea-gale wind corridors, destructible `CoastalRadarHitZone` & `FuelDepotHitZone` sabotage objectives, coastal seabird flock, and `4`-agent garrison (`dock_patrol_1`, `pier_radio_op`, `harbor_commander`, `lighthouse_sniper`).

### 3.2 Weapons, 6-DOF Ballistics, Optics & Deeper Tactical Gear
- **Ballistics & Environment Coupling:** RK4 trajectory integration with altitude/temperature/humidity air density, G7 drag, spin drift, Coriolis toggle, spatially bounded 3D wind corridors, barrier thickness exit-ray penetration, grazing ricochets, and `HEAD (3.0x)` / `VITAL_TORSO (1.5x)` / `TORSO` / `LIMB` / `ARMOR_PLATE` RHA defeat checks.
- **Firearms & Optics:** Blender-authored **`MR-762 Talon`**, **`S90 Whisper`**, and **`P9C Kestrel`** paired with `7.62 Match`, `7.62 AP`, `7.62 Subsonic`, and `9mm Subsonic` rounds; FFP/SFP scopes (`4-16x50`, `1-8x24`, `6-24x56`, iron sights) with `100–1000 m` stepped zeroing, `0.1 MIL` / `0.25 MOA` windage clicks, parallax eye-box shadow, coated Fresnel lenses, and solar glint modeling; dual-lens tactical **Binoculars + Laser Rangefinder (`B` / `LMB`)** tagging enemy bearings onto the HUD compass.
- **Deeper Tactical Gear (`25.2`, [`tactical_gear_controller.gd`](file:///h:/sniper/game/weapons/tactical_gear_controller.gd), [`tactical_gear_catalog.json`](file:///h:/sniper/game/data/gear/tactical_gear_catalog.json)):**
  - **Clip-On Optic Vision Modes (`J` in ADS):** Cycles [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) between **`DAYLIGHT`**, **`NVG-G3`** (AN/PVS-30 phosphor green night vision with grain), and **`THERMAL-WH`** (UTC-xII FLIR White-Hot thermography + unprojected 3D IR target signatures in [`scope_overlay.gd`](file:///h:/sniper/game/ui/scope_overlay.gd)).
  - **Handheld Kestrel 5700 Weather Meter (`H`):** Samples live camera-relative wind clock bearing (`1`–`12` o'clock), crosswind/headwind (`m/s`), density altitude (`m`), and air density (`kg/m³`), injecting live atmospheric rows directly into [`ballistic_dope_card.gd`](file:///h:/sniper/game/ui/ballistic_dope_card.gd) and the top HUD bar.
  - **Biome-Matched Ghillie Suits:** `5` suits (`boreal_ghillie`, `arid_multicam`, `winter_white`, `default_tactical`, plus Rank-2 Ghost unlock `coastal_reeds_ghillie`) dynamically reducing `StealthCamouflageEvaluator` & `VisionPerceptionSensor` detection gain and thermal signature per biome.
  - **Deployable 3D Field Gadgets (`4` Deploy, `5` Swap):** **Acoustic Decoy Emitter** (pulses periodic decoy lures attracting patrols away from sniper nests) and **Optical Laser Tripwire** (arms in `0.8 s`, detects passing enemies, deals `85` HitZone damage, and alerts nearby guards).

### 3.3 Real-Time Co-Op Spotter Networking (`25.3`)
- **UDP `ENetMultiplayerPeer` + Isolated `SceneMultiplayer` ([`spotter_coop_session.gd`](file:///h:/sniper/game/gameplay/spotter_coop_session.gd), [`spotter_coop_relay.gd`](file:///h:/sniper/game/gameplay/spotter_coop_relay.gd)):**
  - Host LAN session (`UDP 24750+`) or Join loopback/LAN (`127.0.0.1`) directly from [`main_menu_controller.gd`](file:///h:/sniper/game/ui/main_menu_controller.gd).
  - Exchanges peer callsigns (`hello`), replicates binocular LRF 3D target pins (`target_pin`) rendered as cyan **`SPOTTER_PIN`** compass blips on the shooter HUD, streams RK4 wind/elevation holdover callouts (`dope_callout`), and awards **Spotter Assist XP (`+65 XP` / `+90 XP >= 300 m`)** via `assist_claim` packets persisted in [`progression_manager.gd`](file:///h:/sniper/game/gameplay/progression_manager.gd).

### 3.4 AI, Living World, Career Progression, UI/UX & Cinematics
- **Non-Omniscient Tactical AI & Living World:** `7`-state FSM (`UNAWARE` through `RETREATING`), `343 m/s` gunshot/crack arrival delay & repeat-shot triangulation, vocal vs. disruptable radio squad relays, smoke screens, forensic trace discovery (footprints/casings/downed allies), `daily_schedule_director.gd` routines, spline truck traffic, dynamic weather (`clear_day`, `overcast_mist`, `dense_fog`, `heavy_rain`, `alpine_blizzard`), persistent footprint/tire decals, multi-actor grass trampling, and wildlife alarms.
- **Career Progression & Customization:** Ranks (`Recruit` -> `Zero Line Operative`), `12` achievements, unlock catalog (`unlock_catalog.json`), `3` difficulty profiles (`Marksman`, `Veteran`, `Zero Line Realism` disabling HUD wind/blips), crash-safe SHA-256 atomic saves + `.bak` corruption recovery ([`campaign_save_controller.gd`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd)), compact 2-column Armory Workbench (`F8`), Recon Planning Board (`L`), S–F Mission Debrief, Free-Roam Sector Ops (`M`), Challenge Drills (`F7`), Scenario Editor (`F10`), Shot Telemetry Debrief (`U`), Photo Mode (`P`), Interactive Settings/Remapping (`F5`), and WCAG-verified colorblind/high-contrast palettes.
- **Cinematics & Spatial Audio:** Qualifying `BulletFollowCamera` (`F6` policy toggle, `Space`/`Esc` skip) with DOF rack focus, `CutsceneDirector` establishing sweeps (`establishing_boreal_valley`, `establishing_arid_canyon`, `establishing_coastal_harbor`), `2.39:1` letterbox overlay, and procedural 44.1 kHz spatial audio.

---

## 4. In-Progress Items & Active Workstreams

- **Development Subphases In Progress:** **`0` (`None`)**. Every planned subphase across Stages `0`–`25` (`99 / 99`) is marked `COMPLETED` in [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) and [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md).
- **Local Verification Artifacts Built on Disk:** Complete five-platform release bundles exist under [`dist/release-v1.0.0/`](file:///h:/sniper/dist/release-v1.0.0/release-manifest.json), [`dist/release-v2.0.0/`](file:///h:/sniper/dist/release-v2.0.0/release-manifest.json), [`dist/release-v3.0.0/`](file:///h:/sniper/dist/release-v3.0.0/release-manifest.json), and [`dist/release-v3.1.0/`](file:///h:/sniper/dist/release-v3.1.0/release-manifest.json).

---

## 5. Pending Items & External Distribution Gates

Per Governance Rules `4` & `7` (`AGENTS.md`) and [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md), compilation and container testing do not replace physical non-Windows hardware or commercial signing. The following **external** release gates remain pending:

| Pending Item | Current Status on Local Workstation | What Is Required to Close |
| --- | --- | --- |
| **1. Bare-Metal Linux Desktop GPU Runtime** | `ZeroLine.x86_64` ELF (`73.5 MB`) passed `613/613` headless tests inside `podman` `debian:bookworm-slim` WSL2 (`release-v3.1.0`). | Execute `--smoke-boot` and interactive play on a physical X11/Wayland Vulkan GPU Linux host (`ubuntu-latest` / desktop GPU runner). |
| **2. Physical macOS Apple Silicon / Intel Runtime** | `ZeroLine-macOS-universal.zip` (`117.1 MB`) exported & SHA-256 verified (`unsigned-validation`). | Run `./ZeroLine.app/Contents/MacOS/ZeroLine -- --smoke-boot` on physical Apple hardware (`macos-latest` CI + Metal GPU + Retina `2.0x` HiDPI verification). |
| **3. Physical Android ARM64 APK Build & Handset QA** | `ZeroLine-arm64.pck` (`58.1 MB`) packed & emulated `Forward Mobile` (`<= 250` draws) + `TouchControlsOverlay` verified. | Build full `.apk` on OpenJDK 17 + Android SDK, deploy via `adb`, and verify multi-touch/gyro/thermals on physical phones/tablets. |
| **4. Physical iOS ARM64 Xcode Archive & Device QA** | `ZeroLine-ios.pck` (`58.1 MB`) packed & Dynamic Island safe-area clamping verified in tests. | Export/archive `.xcodeproj` in Xcode on macOS, deploy to iPhone/iPad, and verify Metal Mobile draw budgets + audio lifecycle. |
| **5. GitHub Remote & CI/CD Activation** | `git remote -v` is currently empty; [`.github/workflows/ci.yml`](file:///h:/sniper/.github/workflows/ci.yml) and [`build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml) are authored and audited locally. | Add GitHub `origin` remote and push `main` to trigger automated multi-OS CI runners and `workflow_dispatch` matrix builds. |
| **6. Production Code Signing & Storefront Credentials** | All release artifacts carry `signing_status: "unsigned-validation"`; zero secrets/certs committed (`0` findings). | Supply Authenticode, Apple Developer ID/Notarization, Android Release Keystore, and iOS provisioning profiles via encrypted GitHub Secrets ([`SIGNING_AND_RELEASE.md`](file:///h:/sniper/docs/SIGNING_AND_RELEASE.md)). |

---

## 6. Completed Enhancement Summary & Future (`v3.2+`) Feature Roadmap

### 6.1 Delivered Enhancement Waves
- **Program E (`v2.0.0`, Stages `11`–`18`):** Fixed all `6` initial visual/gameplay baseline defects (`DEFECT-001`..`006`), authored `91` Blender/PBR assets (`27`-bone anatomical humans, `MR-762`/`S90`/`P9C`, coated optics, vehicles, modular interiors, roads/bridges, terrain splats, foliage cards, deer/crows/trout), dynamic weather/water, non-synchronized daily NPC schedules, spline traffic, footprint/tire decals, and spatial DSP audio.
- **Program F (`v3.0.0`, Stages `19`–`24`):** Transformed the tech slice into a full replayable sniper campaign: mouse capture & `Home` camera reset, LRF binoculars, complete weapon/ammo HUD, live switching, `SceneDirector` level streaming, live AI combat/counter-sniper loops, XP/ranks/12 achievements, Armory Workbench, `AridCanyonLevel` (`Op Glass Watchtower`), smooth FBM alpine horizons, Blender binoculars/wind flags/sandstone kit, `SettingsControlsOverlay` (`F5`) remapping, 6-stage tutorial, and 60s 3-biome Intel Arc `130T` soak (`103.5 FPS` `High` tier).
- **Program G (`v3.1.0`, Stage `25`):** Added `1024x1024` Cycles PBR bark/basalt/timber/foliage normal+ORM maps (`25.1`), Ghillie stealth + `NVG-G3`/`THERMAL-WH` scope shaders + Kestrel 5700 + Acoustic Decoy/Laser Tripwire gadgets (`25.2`), real-time `ENetMultiplayerPeer` Co-Op Spotter networking (`25.3`), and third playable biome `CoastalHarborLevel` (`Op Cold Tide`, `25.4`).

### 6.2 Recommended Future Enhancements (`v3.2+` Backlog Ideas)
The repository already contains data schemas or architectural seams ready for a future `v3.2+` wave (none yet scheduled in `SUBPHASE_TRACKER.json`):
1. **Dedicated Chapter III Scene (`op_iron_blizzard` in `subarctic_snow`):** [`op_iron_blizzard.json`](file:///h:/sniper/game/data/missions/op_iron_blizzard.json), [`op_iron_blizzard_briefing.json`](file:///h:/sniper/game/data/narrative/op_iron_blizzard_briefing.json), and [`subarctic_snow.json`](file:///h:/sniper/game/data/biomes/subarctic_snow.json) exist and are referenced as Chapter III in [`campaign_meridian_arc.json`](file:///h:/sniper/game/data/campaigns/campaign_meridian_arc.json), currently sharing fallback mountain scenes rather than a dedicated fourth `SubarcticFortressLevel` `.tscn`.
2. **Additional Author-Ready Biomes (`coastal_wetland`, `mountain_pass`, `temperate_forest`):** Biome specs already exist under `game/data/biomes/` and can power dedicated missions/sectors (`sector_coastal_harbor` expansion in [`meridian_sectors.json`](file:///h:/sniper/game/data/world/meridian_sectors.json) + `op_cold_tide` Chapter IV progression linking).
3. **Co-Op Spotter v2 (`SpotterCoopSession` Extensions):** Replicated remote spotter character transform/stance rendering in 3D, synced wind-smoke/weather seed replication, voice/quick-ping radial wheel, and optional NAT punchthrough / relay server beyond LAN/`127.0.0.1`.
4. **AI Thermal/Gadget Counterplay:** Enemy AI reacting to visible laser tripwire beams (`ALERTED_SEARCHING`), deploying flares against `NVG-G3`, or wearing thermal-baffled cloaks on `COUNTER_SNIPER` captains.
5. **Interactive Coastal Harbor Gameplay Additions:** Dedicated Blender `3D` pressurized fuel sphere/tank asset replacing the scaled supply crate proxy on `FuelDepotHitZone`, climbable `HarborLighthouse_NW` interior staircase (`ClimbableVolume` to the `242 m` sniper gallery), and animated coastal harbor patrol boat (`WaterBodyController` wake).
6. **Hardware CI Farm & Live Storefront Integrations:** Steamworks/App Store/Play Games Services achievement & cloud-save bridges gated behind platform adapters under `game/platform/`.

---

## 7. Controls, CLI Modes & Verified `v3.1.0` Performance Snapshot

### 7.1 Updated Controls ([`input_profile_manager.gd`](file:///h:/sniper/game/core/input_profile_manager.gd), [`app_root.gd`](file:///h:/sniper/game/core/app_root.gd))

| Input | Action |
| --- | --- |
| `W` / `A` / `S` / `D` | Move / Crawl / Ladder Climb (`W`/`S`) |
| `Mouse Move` / `Left Click` / `Right Click` | Aim / Fire / Aim Down Sights (`ADS`) |
| `Shift` | Sprint (hip) / Hold Breath (ADS) |
| `C` / `Ctrl` / `Space` / `Q` / `E` | Crouch / Prone / Jump, Vault, Mantle / Lean L & R |
| `Z` / `X` / `Scroll Wheel` | Optic & Binocular Magnification In / Out |
| `Page Up` / `Page Down` / `[` / `]` | Elevation Zero (`100–1000 m`) / Windage Clicks |
| **`J`** (`toggle_optic_mode` — `25.2`) | Cycle Clip-On Scope Mode: `DAYLIGHT` -> `NVG-G3` -> `THERMAL-WH` |
| **`H`** (`toggle_kestrel` — `25.2`) | Toggle Kestrel 5700 Ballistic Weather Meter (HUD + DOPE) |
| **`4`** / **`5`** (`25.2`) | Deploy Field Gadget / Swap (`Acoustic Decoy` <-> `Laser Tripwire`) |
| `R` / `Tab` / `1–3` / `T` / `G` / `Y` / `N` | Reload / Switch Slot / Ammo / Bipod / Suppressor / Reticle Illum |
| `F` / `B` / `V` / `Home` | Interact / Binoculars (`LMB` LRF Tag) / FP vs. TP / Reset Camera |
| `Escape` / `F5` / `F8` / `L` / `K` / `U` / `M` / `F7` / `F10` / `P` / `F9` | Pause & Co-Op Menu / Settings & Remapping / Armory / Recon / DOPE / Debrief / Free-Roam / Drills / Scenario Editor / Photo / Touch Preview |

### 7.2 Quick CLI Commands (`Windows PowerShell`)

```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"

# 1. Play locally (or run standalone .\dist\release-v3.1.0\windows\ZeroLine.exe)
& "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64.exe" --path game

# 2. Import assets & run full 613-check test suite
& $godot --headless --import --path game
& $godot --headless --path game -- --run-tests

# 3. Run all Python governance, security, provenance & release checks
python tools/validate_enhancement_tracker.py
python tools/validate_repo.py
python tools/audit_security_licenses.py
python tools/audit_provenance_and_deps.py
python tests/asset/test_asset_pipeline.py
python tools/verify_release_manifest.py dist/release-v3.1.0

# 4. Build & verify full 5-platform v3.1.0 release pipeline
powershell -ExecutionPolicy Bypass -File scripts/release_pipeline.ps1 -ReleaseVersion 3.1.0 -ExpectedTestCount 613
```

### 7.3 Latest Verified Telemetry (`v3.1.0`, Intel Arc `130T`)
- **Automated Verification (`release_pipeline.ps1 -ReleaseVersion 3.1.0 -ExpectedTestCount 613`):**
  - Headless Godot `4.7.2-stable` (`x2`), standalone `dist/release-v3.1.0/windows/ZeroLine.exe` (`109,127,680` B + `58,141,724` B `.pck`), and standalone `dist/release-v3.1.0/linux/ZeroLine.x86_64` ELF (`73,519,416` B) inside `podman` `debian:bookworm-slim` WSL2 all exited `0` with **`Passed=613 Failed=0`**.
  - All `5` platform directories (`windows`, `linux`, `macos`, `android`, `ios`) verified via [`verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py) (`109` provenance assets, `806` tracked text files scanned cleanly for secrets & licenses).
- **Stage 25 `Forward Mobile` Draw-Call Budget Compliance (`<= 250`):**
  - `ProvingGroundLevel` Thermal Scope (`subphase_25_2`): **`66`** draws.
  - `ProvingGround` / `BorealOutpost` / `AridCanyon` (`subphase_25_1`): **`83`** / **`137`** / **`52`** draws.
  - `CoastalHarborLevel` Vista (`subphase_25_4`): **`50`** draws (`Forward+`: **`147`** draws, `151,075` prims).

---

## 8. `v3.2.0` Master Enhancement & Production-Readiness Delta (`Stages 26–35`)

All **`66 / 66`** v3.2+ subphases (`103 / 103` total enhancement subphases across Stages `11`–`35`) are **`COMPLETED`** and **`APPROVED`**:

| Stage | Scope Delivered | Key Files / Evidence |
| --- | --- | --- |
| **Stage 26 (`26.1`–`26.8`)** | Advanced missions, multi-stage campaigns, dynamic vantage points, branching scenarios, checkpoints/recovery, Chapter III `SubarcticFortressLevel`, `ReconDroneController`, `IntelligenceDatabase` | `game/gameplay/mission_recovery_controller.gd`, `game/gameplay/recon_drone_controller.gd`, `game/world/subarctic_fortress_level.gd` |
| **Stage 27 (`27.1`–`27.6`)** | `PlayerProfile` v2, XP/ranks/medals/achievements, `SkillPerkController`, `EquipmentEconomyController`, `PlayerSurvivalSystem` (trauma/bleed/lives), `CareerStatisticsTracker` | `game/gameplay/player_profile.gd`, `game/gameplay/player_survival_system.gd`, `game/gameplay/equipment_economy_controller.gd` |
| **Stage 28 (`28.1`–`28.7`)** | `AiBehaviorTree` + `TacticalDecisionTreeFactory`, perception/investigation, cover/flanking/overwatch, counter-sniper counterplay, `RagdollPhysicsController`, AI LOD | `game/ai/tactical_decision_tree_factory.gd`, `game/characters/ragdoll_physics_controller.gd` |
| **Stage 29 (`29.1`–`29.6`)** | Biome-specific wildlife registry, locomotion, needs/fleeing, flocking/predator-prey, human-wildlife interactions, `EcosystemLodScheduler` | `game/world/ecosystem_lod_scheduler.gd` |
| **Stage 30 (`30.1`–`30.7`)** | Asset audit (`AUD-30-*` resolved), Blender counter-sniper character, maritime fuel tank / drone / gadgets, subarctic bunker + lighthouse interior zones, biome scatter `MultiMeshInstance3D`, `13`-clip `chr_humanoid_anims_v1.glb`, `3` new `1024×1024` PBR texture families (`126` total verified assets) | [`ASSET_VISUAL_AUDIT_V3_2.md`](file:///h:/sniper/docs/ASSET_VISUAL_AUDIT_V3_2.md), `assets/PROVENANCE.json` |
| **Stage 31 (`31.1`–`31.8`)** | `1%`/`0.1%` low FPS telemetry, HLOD `visibility_range`, `OcclusionCullerBuilder` (`BorealOutpost` `856 → 634` draws), PBR cache eviction, shadow/GI tiers, `ShaderPrewarmer` + scope ALU bypass, `SimulationScheduler`, uncapped `-- --no-vsync` baselines | [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md) |
| **Stage 32 (`32.1`–`32.7`)** | UX audit (`UX-32-01`–`06` resolved), `WeaponHandlingFeedback` + trauma HUD, `SpatialAcousticsController`, `TransitionCinematicController`, v3.2 briefings/debriefings, `ui_text_scale` + `reduced_motion` + WCAG `>= 4.5:1`, drone HUD & breath-hold pulse ring + stealth icons | [`UX_UI_AUDIT_V3_2.md`](file:///h:/sniper/docs/UX_UI_AUDIT_V3_2.md), `game/ui/tactical_hud_controller.gd` |
| **Stage 35 (`35.1`–`35.2`)** | **Co-Op Spotter v2** (replicated Blender avatar rig + stance, deterministic weather/wind seed sync, `PingWheelOverlay`, hardened packet validation) + **Mission Variations, Replay Modifiers & Content SDK v2** | `game/gameplay/spotter_coop_session.gd`, `game/ui/ping_wheel_overlay.gd`, `game/gameplay/mission_variation_generator.gd`, [`CONTENT_SDK_V2.md`](file:///h:/sniper/docs/CONTENT_SDK_V2.md) |
| **Stage 33 (`33.1`–`33.8`)** | **`1,100 / 1,100`** passing tests (`172` suites, `0` orphans, `100/100` critical refs), RK4 `100–1500 m` convergence, `NAV-33-01` (`4 → 2` non-fatal warnings), SHA-256 `.bak` rollback, `3×` 4-biome Vulkan soak (`0.0 MB` VRAM delta), `PERF-31-02` characterized (constant `7`-RID Vulkan exit warning), `SEC-33-01` traversal fix, `0` open `P0`/`P1` defects | [`TESTING.md`](file:///h:/sniper/docs/TESTING.md), `tests/performance/stage33_6_{forward_plus,mobile}_novsync.json` |
| **Stage 34 (`34.1`–`34.7`)** | Build audit (`REL-34-01`–`03` resolved), `dist/release-v3.2.0/` 5-platform bundles SHA-256 verified (`Windows` GPU + tests, `Linux` Podman **`1,100/1,100`**), CI macOS non-nested `.app` + tag-push fix, `release_pipeline.ps1` `3.2.0`/`1100` defaults | [`BUILD_PIPELINE_AUDIT_V3_2.md`](file:///h:/sniper/docs/BUILD_PIPELINE_AUDIT_V3_2.md), [`RELEASE_READINESS.md`](file:///h:/sniper/docs/RELEASE_READINESS.md), `dist/release-v3.2.0/release-manifest.json` |

### `v3.2.0` Quick Verification Telemetry (Intel Arc `130T`, `--no-vsync`)
- **`Forward+`:** **`113.8 avg FPS`** (`18.3` 1% low, `7.0` 0.1% low, `15.05 ms` p99, `199.8 MB` peak RAM, `935.8 MB` peak VRAM).
- **`Forward Mobile`:** **`181.2 avg FPS`** (`32.1` 1% low, `7.7` 0.1% low, `10.09 ms` p99, `175.8 MB` peak RAM, `535.4 MB` peak VRAM).
- **Standalone Releases:** `ZeroLine.exe` (`109.1 MB`), `ZeroLine.x86_64` (`73.5 MB`, Podman `1,100/1,100`), `ZeroLine-macOS-universal.zip` (`129.7 MB`), `ZeroLine-arm64.pck` (`70.9 MB`), `ZeroLine-ios.pck` (`70.9 MB`) — all `unsigned-validation`, external signing/hardware gates documented in [`RELEASE_READINESS.md`](file:///h:/sniper/docs/RELEASE_READINESS.md).
