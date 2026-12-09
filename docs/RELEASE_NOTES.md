# ZERO LINE — Release Notes

- **Document ID:** `DOC-REL-001`
- **Last Updated:** 2026-12-08

---

## Pre-Release — Stage 0 (Foundation Baseline)

### Stage 0.1–0.4 Highlights (2026-12-08)
- **Game Vision & Requirements (`0.1`):** Established original tactical sniper IP (*Zero Line*), 4 innovative world-simulation features, and 52 traceable `REQ-*` requirements across all 5 target platforms.
- **Engine Lock & Vertical-Slice POC (`0.2`):** Evaluated Godot 4 vs. O3DE vs. Bevy; installed Godot `4.7.2-stable` + 35 export templates; validated RK4 ballistics unit tests (`4/4 PASS`), real Vulkan Forward+/Mobile GPU benchmarks on Intel Arc 130T, and 5-platform export feasibility (`Windows`, `Linux`, `macOS universal`, `Android`, `iOS`); locked Godot `4.7.2-stable` (`ADR-006`).
- **Architecture, GDD & Art Bible (`0.3`):** Defined shared core vs. 5-platform adapter architecture (`ADR-007`), complete GDD with 10-biome matrix and original weapon roster, ACES/ORM/LOD0–LOD3 Art Bible, and locked open-source Tech Stack.
- **Repository & Documentation Foundation (`0.4`):** Initialized local Git repository (`main`), canonical directory structure, `assets/PROVENANCE.json`, automated `tools/validate_repo.py`, and full operational documentation (`CODEBASE_GUIDE`, `USER_GUIDE`, `TEST_STRATEGY`, `PERFORMANCE`, `SECURITY`, `RELEASE_NOTES`).

*No public playable release binaries yet. First playable vertical build is scheduled for Stage 1.*

---

## Stage 1 — Playable Foundation (In Progress)

### Subphase 1.1 — Engine Project Bootstrap & Platform Abstraction Layer (2026-12-08)
- Bootstrapped the production Godot `4.7.2-stable` project under `game/` with 5-platform export presets (`Windows`, `Linux`, `macOS`, `Android`, `iOS`).
- Implemented shared core services (`EventBus`, `ServiceRegistry`, `PoolManager`, `PerfTelemetry`, `ShaderPrewarmer`) and platform adapters (`QualityAdapter` with Intel Arc `Medium` baseline & hysteresis, `StorageAdapter` with SHA-256 atomic save & `.bak` corruption recovery, `LifecycleAdapter`, `HapticsAdapter`).
- Verified 16/16 automated unit & integration checks and standalone Windows `ZeroLine.exe --smoke-boot`.

### Subphase 1.2 — Multi-Platform Input & Control Mapping (2026-12-08)
- Added unified `InputAdapter` supporting KB+M, Gamepad (radial deadzone + curve + glyph auto-detection), Mobile/Tablet Touch + Pinch-to-Zoom, and optional ADS Gyroscope.
- Added runtime key/button remapping with atomic SHA-256 profile persistence (`InputProfileManager`) and Hold/Toggle accessibility modes for ADS, Crouch, Prone, and Hold Breath.
- Verified 25/25 automated unit & integration tests across Stage 1.1 and 1.2.

### Subphase 1.3 — Character Controller, Camera System & Core Locomotion (2026-12-08)
- Added physical `PlayerController` with Standing/Crouching/Prone stances, overhead clearance checks, sprint/crawl speeds, stamina, heart-rate sway, and acoustic noise coupling.
- Added `PlayerCameraRig` supporting grounded First-Person (`1.68 m / 1.10 m / 0.38 m` eye heights) and anti-clipped Tactical Third-Person traversal (`V`), automatically returning to First-Person when aiming down sights.
- Verified unit and real `PhysicsServer3D` integration suites (`exit 0`) and standalone Windows smoke boot.

### Subphase 1.4 — World Interaction, Leaning, Climbing & Vaulting (2026-12-08)
- Added collision-safe cover leaning (`Q/E`), physics-probed barrier vaulting & ledge mantling (`Space`), vertical `ClimbableVolume` climbing, and `2.6 m` `InteractionScanner` world prompts (`F` / Touch `USE`).
- Verified 40/40 automated unit & real `PhysicsServer3D` integration checks (`exit 0`, zero errors) and standalone Windows smoke boot.

### Subphase 1.5 — Initial Playable Proving Ground Level (2026-12-08)
- Added 3 new Visual-QA-approved Blender production assets (`env_watchtower_v1`, `prop_concrete_barrier_v1`, `prop_range_bench_v1`) alongside `prop_steel_target_v1` in `game/scenes/proving_ground.tscn`.
- Added climbable sniper watchtower, vaultable concrete cover barriers, shooting bench with interactive range floodlights, and staged `100–500 m` steel targets.
- Verified 4/4 `.glb` asset pipeline checks, 43/43 unit & integration tests, and standalone Windows smoke boot.

### Subphase 1.6 — Stage 1 Integrated QA, Profiling & Five-Platform Validation (2026-12-08)
- **Stage 1 Complete:** Passed 46/46 unit, physics integration, and gameplay E2E tests (`test_stage1_e2e.gd`), 4/4 Blender `.glb` asset checks, Intel Arc 130T `Forward+` / `Mobile` / standalone `ZeroLine.exe` GPU benchmarks (`57.9 ms` p99 vs `141 ms` in Stage 0.2, `54.7 MB` peak RAM), and 5-platform standalone export packaging (`SHA256SUMS.txt` + `build-metadata.json`).

---

## Stage 2 — Sniper Gameplay (In Progress)

### Subphase 2.1 — Modular Weapon Architecture & Handling Mechanics (2026-12-08)
- Added data-driven JSON schemas for `MR-762 Talon`, `S-90 Whisper`, `P-9C Kestrel`, and 4 ammunition types (`7.62 Match`, `7.62 AP`, `7.62 Subsonic`, `9mm Subsonic`).
- Implemented `WeaponController` with `+1` tactical vs. dry reloads, bolt cycling, weapon slot switching (`Tab`), ammo cycling (`T`), bipod/cover bracing stability (`G` / cover rest), recoil kick + recovery, and barrel wall obstruction checks.
- Verified 53/53 unit & `PhysicsServer3D` integration tests (`exit 0`) and standalone Windows smoke boot.

### Subphase 2.2 — Optics, Scopes (FFP/SFP), Zeroing & Aiming Systems (2026-12-08)
- Added data-driven FFP/SFP MIL/MOA optics (`Vortex-M 4-16x50`, `Strider 1-8x24`, `Meridian-LR 6-24x56`, `Backup Iron Sights`), turret zeroing (`100–1000 m`), `0.1 MIL` / `0.25 MOA` windage clicks, eye-box parallax, and scope glint calculation.
- Added `scope_lens.gdshader` + `ScopeOverlay` with hardware-scaled `FOV+Shader` and `PiP` scope modes.
- Verified 60/60 automated unit & integration tests (`exit 0`) and standalone Windows smoke boot.

### Subphase 2.3 — 6-DOF Ballistics, Wind Corridors & Projectile Physics (2026-12-08)
- Added numerical RK4 `BallisticsSolver` (gravity, altitude/humidity air density, G7 drag, Spin Drift, Coriolis, `< 2 cm` zeroing to `1000 m`), `WindField3D` micro-climate wind corridors, and pooled `ProjectileManager` with swept raycasts.
- Connected live rifle firing in `ProvingGroundLevel` with downrange hits on `100 m` / `300 m` AR500 steel targets.
- Verified 66/66 automated unit & integration tests (`exit 0`, zero leaks) and standalone Windows smoke boot.

### Subphase 2.4 — Terminal Ballistics, Material Penetration, Ricochet & Hit Zones (2026-12-08)
- Added `SurfaceMaterialTable` (9 calibrated surfaces), `TerminalBallistics` (barrier penetration & grazing ricochets), and `HitZoneTarget` (`HEAD`/`VITAL_TORSO`/`TORSO`/`LIMB`/`ARMOR_PLATE` with `7.62 AP` vs. `Subsonic` armor defeat).
- Verified 73/73 unit & `PhysicsServer3D` integration tests (`exit 0`) and standalone Windows smoke boot.

### Subphase 2.5 — Production Weapon Assets (Blender), Weapon Animation & Recoil (2026-12-08)
- Produced articulated Blender `4.5.10 LTS` hero weapon models for `MR-762 Talon` (`wpn_mr762_talon_v1.glb`) and `P-9C Kestrel` (`wpn_p9c_kestrel_v1.glb`) with editable `.blend` sources, Cycles QA studio previews, and full provenance registration (`6/6` assets).
- Implemented `WeaponViewmodelRig` with bolt lift/pull cycling, magazine drop/re-seat reload motion, bipod folding/deploying, pistol slide blowback/lockback, recoil kickback spring recovery, and barrel wall-obstruction retraction.
- Verified 78/78 automated unit & integration tests (`exit 0`), Intel Arc 130T `Vulkan Forward+` smoke boot, and standalone Windows export smoke boot.

### Subphase 2.6 — Impact VFX, Acoustic Ballistics & Procedural Audio (2026-12-08)
- Added pooled surface-aware ballistic impact & muzzle VFX (`metal_sparks`, `concrete_dust`, `wood_splinters`, `soil_plume`, `glass_shards`) via `ImpactVfxManager`.
- Added zero-dependency 16-bit 44.1 kHz PCM `ProceduralAudioBank` + `AcousticBallisticsController` modeling `343 m/s` propagation delay, supersonic crack vs. subsonic whiz separation, suppressed signatures, and delayed downrange target echoes (`impact_steel` gong at `distance / 343 s`).
- Verified 86/86 automated unit & integration tests (`exit 0`, zero leaks), Intel Arc 130T `Vulkan Forward+` smoke boot, and standalone Windows export smoke boot.

### Subphase 2.7 — Stage 2 End-to-End Sniper Gameplay QA & Profiling (2026-12-08)
- **Stage 2 Complete:** Passed `90/90` unit, `PhysicsServer3D` integration, and Stage 1/Stage 2 E2E sniper tests (`test_stage2_e2e.gd`), `6/6` Blender `.glb` asset checks, Intel Arc `130T` `Forward+` / `--no-vsync` (`647.8 FPS`, `1.54 ms` avg, `2.41 ms` p99, `61.0 MB` peak RAM) / `Mobile` / standalone `ZeroLine.exe` GPU benchmarks, and 5-platform standalone exports (`dist/stage2/` + `SHA256SUMS.txt` + `build-metadata.json`).

---

## Stage 3 — Characters & Animation (In Progress)

### Subphase 3.1 — Character Production Pipeline & Anatomical Spec (2026-12-08)
- Defined metric anatomical baseline (`1.80 m` stature / `1.68 m` eye height) and 27-bone `SkeletonProfileHumanoid` hierarchy + tactical mount sockets in `docs/CHARACTER_PIPELINE.md`.
- Upgraded Blender QA (`--require-humanoid-rig`) & glTF skin exporter, produced verified reference skeletal asset `chr_humanoid_ref_v1.glb` (`7/7` registered assets), and implemented runtime `HumanoidRigSpec` `Skeleton3D` validation (`92/92` tests passing).

### Subphase 3.2 — Production Character Models, Tactical Gear & PBR Materials (2026-12-08)
- Produced skinned `LOD0`–`LOD2` + `_COL` character `.glb` assets (`chr_operator_sniper_v1.glb` with ghillie shoulder mantle, plate carrier, NVG helmet, comms & thigh holster; `chr_enemy_rifleman_v1.glb` with wolf-gray parka, khaki trousers, patrol rucksack & ribbed steel helmet), bringing `assets/PROVENANCE.json` to `9/9` verified assets.
- Verified `94/94` automated tests (`exit 0`), Intel Arc `130T` GPU smoke boot, and standalone Windows export smoke boot.

### Subphase 3.3 — Skeletons, Rigging, Skin Weights & Deformation QA (2026-12-08)
- Added smooth multi-bone joint blending across articulation seams and headless Blender ROM QA (`validate_rig_rom.py`) proving zero polygon spikes/collapses across `T_POSE`, `CROUCH_AIM`, `PRONE_AIM`, and `VAULT_STRIDE`.
- Implemented runtime `CharacterVisualRig` with `BoneAttachment3D` rifle/pistol equipping, back sling mounts, bone-linked `HitZoneTarget` hitboxes, LOD switching, and 3rd-person toggle on `PlayerController` (`99/99` tests passing).

### Subphase 3.4 — Locomotion Animation Suite, State Machines & Motion Blending (2026-12-08)
- Produced 8 cyclic Blender `4.5.10 LTS` locomotion & stance NLA animations in `chr_humanoid_anims_v1.glb` (`10/10` verified assets) and built Godot `AnimationTree` (`AnimationNodeStateMachine` + `BlendSpace1D`) locomotion blending inside `LocomotionAnimController` & `CharacterVisualRig`.
- Verified `103/103` automated tests (`exit 0`, zero warnings/leaks), Intel Arc `130T` GPU smoke boot, and standalone Windows export smoke boot.

### Subphase 3.5 — Full-Body/Foot IK, Procedural Aiming & Motion Warping (2026-12-08)
- Added physics-backed two-bone Foot IK (step height detection, pelvis compensation, knee flexion & slope ankle alignment), distributed upper-body aim look-at solver, and smooth vault/climb `MotionWarper` inside `CharacterVisualRig` & `PlayerController` (`107/107` tests passing).

### Subphase 3.6 — Facial Animation, Hit/Death Reactions & Stage 3 Visual QA (2026-12-08)
- **Stage 3 Complete:** Added ARKit facial blendshapes (`eyeBlinkLeft`/`eyeBlinkRight`/`jawOpen`), directional hit-flinch & skeletal death collapse (`CharacterDamageReactor`) bound to skeletal `HitZoneTarget` colliders, Stage 3 E2E regression tests (`110/110` passing), Intel Arc `130T` GPU telemetry (**`667.1 FPS`**, `1.50 ms` avg, `1.52 ms` p99 uncapped on `Medium` tier), and 5-platform standalone verification exports (`dist/stage3/`).

---

## Stage 4 — World & Environment (In Progress)

### Subphase 4.1 — Terrain Pipeline & Modular Biome Kit Foundation (2026-12-08)
- Implemented data-driven biome heightmap & physics terrain pipeline (`TerrainBiomeSpec`, `terrain_biome_splat.gdshader`, `TerrainChunkBuilder` with `HeightMapShape3D` collision synced 1:1 with `sample_height_at` and Foot IK rays).
- Produced modular Blender `4.5.10 LTS` `env_boulder_cluster_v1.glb` and `env_cliff_modular_v1.glb` biome kit assets (`12/12` registered assets) and verified `117/117` tests passing.

### Subphase 4.2 — Production Environments (Core Biomes, Interiors & Props) (2026-12-08)
- Produced three Visual-QA-approved Blender `4.5.10 LTS` environment/prop kits (`env_field_outpost_v1` enterable tactical bunker, `env_radar_dish_v1` objective transceiver, `prop_pine_tree_v1` boreal conifer), bringing `assets/PROVENANCE.json` to `15/15` verified production assets.
- Built `BorealOutpostLevel` (`game/scenes/boreal_outpost.tscn`) assembling a `256m x 256m` Boreal Alpine valley with altitude/temperature ballistics, open bunker doorway navigation, shatterable glass window shooting lines onto the radar objective, and patrolling skeletal enemy riflemen (`120/120` tests passing).

### Subphase 4.3 — PBR Material Library (2026-12-08)
- Authored 6 ACES-calibrated seamless PBR materials in Blender `4.5.10 LTS` (`mat_boreal_soil`, `mat_granite_rock`, `mat_arid_sandstone`, `mat_alpine_snow`, `mat_cast_concrete`, `mat_brushed_gunmetal`) with ORM channel packing (`R=AO, G=Roughness, B=Metallic`) and OpenGL `+Y` normal maps (`33/33` registered assets).
- Implemented `PbrMaterialLibrary` and upgraded `terrain_biome_splat.gdshader` to blend world-tiled PBR Albedo, ORM, and tangent Normal maps across all biomes (`125/125` tests passing).

### Subphase 4.4 — Dynamic Weather, Day/Night Cycle & Atmospheric Lighting (2026-12-08)
- Implemented `AtmosphereController` with `24 h` Dawn/Day/Dusk/Night solar & lunar lighting curves, Kelvin ACES sky/fog grading, pooled `CPUParticles3D` rain and snow emitters across 5 weather presets (`clear_day`, `overcast_mist`, `heavy_rain`, `alpine_blizzard`, `desert_haze`), and live `BallisticsSolver` + `WindField3D` environmental coupling inside `BorealOutpostLevel` (`131/131` tests passing).

### Subphase 4.5 — Interactive Vegetation, Footprints, Wildlife & Persistent Details (2026-12-08)
- Added Blender `prop_grass_clump_v1.glb` & `prop_wildlife_crow_v1.glb` props (`35/35` assets), single-draw `MultiMeshInstance3D` `FoliageField` with real-time wind sway & actor trample crushing, pooled weather-decaying `ForensicTraceManager` (footprints, brass casings, impact scars), and acoustic-reactive `WildlifeFlockController` alarm flocks (`137/137` tests passing).

### Subphase 4.6 — World Streaming, HLODs, Adaptive Quality & Stage 4 Optimization (2026-12-08)
- **Stage 4 Complete:** Added `WorldLodAndStreamingController` (`LOD0`/`LOD1`/`LOD2` distance switching, hysteresis sector streaming, single-draw HLOD cluster batching) and tier-driven foliage/precipitation/shadow scaling inside `BorealOutpostLevel`. Passed `142/142` tests, `35/35` asset checks, Intel Arc `130T` `Forward+` uncapped (**`474.7 FPS`**, `2.11 ms` avg, `80.2 MB` peak RAM) and `Forward Mobile` (`53` draw calls) profiling, and 5-platform standalone exports (`dist/stage4/`).

---

## Stage 5 — NPC AI & World Simulation (In Progress)

### Subphase 5.1 — Navigation Mesh, Dynamic Obstacles & Tactical Cover Graphs (2026-12-08)
- Added `TacticalNavManager` (`NavigationServer3D` collider navmesh baking enabling open-doorway bunker navigation + `NavigationObstacle3D` dynamic avoidance) and `TacticalCoverGraph` (flank-aware shelter scoring, `PhysicsServer3D` occlusion verification, and squad reservation locking) inside `BorealOutpostLevel` (`148/148` tests passing).

### Subphase 5.2 — Multi-Modal Perception (Vision, Camouflage, Acoustics, Mirage/Glint) (2026-12-08)
- Added `StealthCamouflageEvaluator`, `VisionPerceptionSensor` (central/peripheral FOV + physics LOS + transparent glass + ADS optic glint spikes), and `AcousticPerceptionSensor` (`343 m/s` delay queues, supersonic crack vs. muzzle report separation, rain/blizzard masking, wildlife alarms, and repeat-shot sniper triangulation `42° -> 10°`; `154/154` tests passing).

### Subphase 5.3 — Cognitive State Machine, Suspicion, Investigation & Memory (2026-12-08)
- Added `AiMemoryBlackboard` (non-omniscient belief & confidence decay), 7-state `AiCognitiveStateMachine` (`Unaware` -> `Curious` -> `Investigating` -> `Alerted/Searching` -> `Combat` -> `Suppressed/Pinned` -> `Retreating`), and runnable `TacticalNpcAgent` driving navmesh investigation & cover-seeking inside `BorealOutpostLevel` (`159/159` tests passing).

### Subphase 5.4 — Patrols, Squad Coordination, Flanking & Counter-Sniper AI (2026-12-08)
- Added `SquadCoordinator` (`28 m` vocal vs. `220 m` radio relay severed by eliminating the `RADIO_OPERATOR`, split `OVERWATCH`/`SUPPRESS` + lateral `FLANK` tactics, casualty check-ins, and `deploy_smoke_screen` with `VisionPerceptionSensor` smoke occlusion) and `CounterSniperController` firing ballistic wind/gravity-compensated `ProjectileManager` rounds (`164/164` tests passing).

### Subphase 5.5 — Forensic Trace Discovery, Morale/Retreat & Living-World Reactions (2026-12-08)
- Added `ForensicDiscoverySensor` (detecting footprints with directional extrapolation, brass casings, impact scars, and downed squadmates), dynamic morale collapse/rally hysteresis (`RETREATING` with smoke-screened fallback toward outpost shelter), and live `EventBus` couplings to `WildlifeFlockController` alarms and `AtmosphereController` storm/night patrol schedules (`171/171` tests passing).

### Subphase 5.6 — AI LOD, Performance Profiling & Automated AI Validation (2026-12-08)
- **Stage 5 Complete:** Added `AiLodScheduler` (`60 / 15 / 4 Hz` staggered distance throttling), `--benchmark-stage5`, `tests/unit/test_ai_lod_scheduler.gd`, `tests/gameplay/test_stage5_e2e.gd`, and `scripts/validate_stage5.ps1`. Passed **`177/177`** tests cleanly, `35/35` asset checks, Intel Arc `130T` `Forward+` uncapped (**`446.0 FPS`**, `2.24 ms` avg, `0.837 ms` avg AI step across 12 NPCs), `Forward Mobile` (`143` draw calls), and 5-platform standalone exports (`dist/stage5/`).

---

## Stage 6 — Missions & Campaign (In Progress)

### Subphase 6.1 — Data-Driven Mission Framework, Objectives & Dynamic Outcomes (2026-12-08)
- Added `schema_version: 1` mission specs (`MissionSpec`, `ObjectiveSpec`, `MissionDatabase`), `MissionManager` (primary/secondary/bonus objective graphs, `EXFIL_READY` non-soft-lock progression, Ghost rating, regional consequence flags), and `op_frostline_relay.json` running inside live `BorealOutpostLevel` (`181/181` tests passing).

### Subphase 6.2 — Narrative Architecture, Briefings, Dialogue & Recon Planning (2026-12-08)
- Added `BriefingSpec` (insertion windows, recon POIs, regional persistence notes), priority-queued `DialogueController` hooked to `EventBus` radio events, and `ReconPlanner` applying validated weapon/ammo/optic loadouts & infiltration weather cleanly onto live missions (`185/185` tests passing).

### Subphase 6.3 — Campaign Missions, Tactical Contracts & Stealth/Survival Ops (2026-12-08)
- Added 3-chapter `CampaignArcSpec` (`op_frostline_relay` -> `op_glass_watchtower` -> `op_iron_blizzard` across `BorealOutpostLevel` & `ProvingGroundLevel`), deterministic `ContractGenerator`, and `SurvivalOpsModifier` enforcing scarce ammo caps & heightened hunter-killer sensitivity (`190/190` tests passing).

### Subphase 6.4 — Progression, Unlocks, Regional Persistence & Crash-Safe Save/Load (2026-12-08)
- Added `ProgressionManager` (`unlock_catalog.json` rank/XP/Ghost equipment unlocks enforced by `ReconPlanner`), `RegionalPersistence` (durable consequence flags & alert heat modulating downstream operations), and `CampaignSaveController` providing SHA-256 atomic profile/checkpoint saves and automatic `.bak` corruption recovery (`194/194` tests passing).

### Subphase 6.5 — Stage 6 Campaign & Persistence End-to-End Validation (2026-12-08)
- **Stage 6 Complete:** Added multi-chapter Stage 6 E2E workflow tests (`tests/gameplay/test_stage6_e2e.gd`), `--benchmark-stage6`, and `scripts/validate_stage6.ps1`. Passed **`196/196`** tests twice cleanly, `35/35` asset checks, Intel Arc `130T` `Forward+` uncapped (**`543.4 FPS`**, `1.84 ms` avg, `0.298 ms` avg AI step across 12 NPCs with live mission + save recovery), `Forward Mobile` (`139` draw calls), and 5-platform standalone exports (`dist/stage6/`).

---

## Stage 7 — Cinematics, Audio & Polish (In Progress)

### Subphase 7.1 — Cinematic Sequencer, Camera Rigs, Framing & Shot Transitions (2026-12-08)
- Added data-driven `CameraRigShot` (`DOLLY_TRACK`/`ORBIT_ANCHOR`/`LOOK_AT_TARGET`/`HANDHELD_OVERWATCH`), `CinematicCameraRig` (rule-of-thirds composition, physics anti-clip, tier-gated DOF), and `CinematicSequencer` (`CUT`/`CROSSFADE`/`DIP_TO_BLACK` transitions & safe `PlayerCameraRig` hand-back, `200/200` tests passing).

### Subphase 7.2 — Bullet-Follow Camera, Slow-Motion Time Dilation & Impact Framing (2026-12-08)
- Added `BulletFollowCamera` (`OFF`/`CRITICAL_ONLY`/`CINEMATIC` RK4 shot qualification through pass-through glass, 3-phase flight/terminal/linger framing tracking live `ProjectileManager` rounds, physics anti-clipping, and guaranteed `Engine.time_scale` + `PlayerCameraRig` restoration, `204/204` tests passing).

### Subphase 7.3 — Real-Time Cutscenes & Advanced Synchronized VFX (2026-12-08)
- Added `CutsceneDirector` synchronizing `CinematicSequencer` timelines, timed `ImpactVfxManager` burst presets (`signal_flare_ember`, `radar_sabotage_arc`, `dust_shockwave`), `AtmosphereController` lighting/weather keyframes, `CharacterVisualRig` actor poses, and clean skip restoration (`208/208` tests passing).

### Subphase 7.4 — Spatial 3D Audio, Environmental Acoustics & Adaptive Music (2026-12-08)
- Added `SpatialAudioBusManager` (named `AudioServer` buses with interior bunker vs. exterior alpine reverb, storm LPF, and slow-motion time-dilation filtering), `EnvironmentalAmbienceController`, and hysteresis-protected `AdaptiveMusicDirector` (`212/212` tests passing).


### Subphase 7.5 — Stage 7 Audio/Visual Synchronization & Cinematic Polish QA (2026-12-08)
- **Stage 7 Complete:** Coupled `BulletFollowCamera` time dilation with `SpatialAudioBusManager` DSP filtering, hardened `EnvironmentalAmbienceController` & `AdaptiveMusicDirector` teardown, and added Stage 7 E2E workflow tests (`tests/gameplay/test_stage7_e2e.gd`), `--benchmark-stage7`, and `scripts/validate_stage7.ps1`. Passed **`213/213`** tests consecutively cleanly (`exit 0`, zero leaks/warnings), `35/35` asset checks, Intel Arc `130T` `Forward+` uncapped (**`502.1 FPS`**, `1.99 ms` avg, `2.78 ms` p99, `92.7 MB` peak RAM), `Forward Mobile` (`107` draw calls), and 5-platform standalone exports (`dist/stage7/`).


---

## Stage 8 — UI/UX & Innovation (In Progress)

### Subphase 8.1 — Tactical UI Design System & Responsive Multi-Device Layouts (2026-12-08)
- Added `schema_version: 1` UI design tokens (`UiDesignTokens`, Standard/High-Contrast/Colorblind palettes, `>= 48 px` touch targets), `UIBreakpointManager` (`DESKTOP_STANDARD`, `DESKTOP_ULTRAWIDE`, `TABLET_TOUCH`, `MOBILE_COMPACT`), `ResponsiveSafeContainer`, `TacticalActionChip`, and live `AppRoot` / `TouchControlsOverlay` responsive integration (`219/219` tests passing).


### Subphase 8.2 — Menus, HUD, Ballistic DOPE Overlay & Mobile Touch/Gyro Ergonomics (2026-12-08)
- Implemented `BallisticDopeCard` (live RK4 `100–1000 m` drop/wind/transonic table), `TacticalHudController` (weapon/optic/wind/mission/vitals/dialogue strips hiding cleanly during cutscenes), `MainMenuAndPauseController` (functional `ESC` menu with VSync, Quality, Palette, Audio, and Gyro toggles), and persistent Touch HUD customization (`224/224` tests passing).


### Subphase 8.3 — Weapon/Equipment Customization, Inventory & Mission Planning UI (2026-12-08)
- Implemented `LoadoutCustomizationPanel` (progression unlock-gated weapons/optics/cartridges, survival reserve previews, RK4 ballistic stats) and `MissionPlanningOverlay` (insertion windows, POI pinboard, regional intel, and live deployment via `ReconPlanner`, `229/229` tests passing).


### Subphase 8.4 — Accessibility Suite (Colorblind, Remapping, Subtitles, Assists) (2026-12-08)
- Delivered `AccessibilityProfile` and `AccessibilityPanel` supporting colorblind-safe & high-contrast HUD/scope reticles, scalable subtitles, Hold-vs-Toggle input modes, key remapping, reduced camera shake, and opt-in sway/breath assist presets (`234/234` tests passing).


### Subphase 8.5 — Replay Telemetry, Photo Mode & Innovative Feature Polish (2026-12-08)
- **Stage 8 Complete:** Added `ShotTelemetryRecorder` (RK4 arc breadcrumbs, kinetic/impact debrief, JSON export), bounded `PhotoModeController` (`<= 28 m` tether, anti-clip freecam, FOV/Roll/DOF, rule-of-thirds grid, clean HUD & camera restore), Stage 8 E2E tests (`237/237` passing twice cleanly), Intel Arc `130T` `Forward+` uncapped (**`519.1 FPS`**, `1.93 ms` avg, `4.43 ms` p99, `96.8 MB` peak RAM), `Forward Mobile` (`116` draw calls), and 5-platform standalone exports (`dist/stage8/`).


---

## Stage 9 — Expansion (In Progress)

### Subphase 9.1 — Expandable Open-World Sector Architecture & Free-Roam Operations (2026-12-08)
- Added `schema_version: 1` `meridian_sectors.json`, `OpenWorldSectorSpec`, `OpenWorldDirector`, and `FreeRoamOpsOverlay` (`KEY_M`) delivering multi-sector XZ boundary detection, bounded HLOD streaming, weather transitions, opportunistic sector contracts, and combat-locked FOB Fast-Travel/Resupply (`240/240` tests passing).


### Subphase 9.2 — Firing Range, Ballistic Training & Competitive Challenges (2026-12-08)
- Delivered `proving_ground_drills.json`, `ChallengeSpec`, `RangeChallengeDirector`, and `RangeChallengePanel` (`KEY_B`) atop `ProvingGroundLevel`'s `100–500 m` AR500 steel targets with extreme-spread MOA group scoring, Gold/Silver/Bronze medals, and SHA-256 personal bests (`244/244` tests passing).


### Subphase 9.3 — Scenario Editor & Modding SDK / Validation Pipeline (2026-12-08)
- Delivered sandboxed `ModScenarioValidator`, `ScenarioEditorController`, `ScenarioEditorPanel` (`KEY_F10`), CLI validator `tools/validate_mod_scenario.py`, `sample_night_overwatch.json`, and `docs/MODDING_SDK.md` enabling creator scenario composition and live playtest launches (`247/247` tests passing).


### Subphase 9.4 — Optional Co-Op / Asynchronous Multiplayer Evaluation & Integration (2026-12-08)
- **Stage 9 Complete:** Authored `ADR-008` in `docs/DECISIONS.md` (`AsyncGhostChallengeSync` + `SpotterCoopRelay`), integrated SHA-256 tamper-checked challenge ghost exchange & wingman range/wind MIL callouts cleanly into `RangeChallengePanel`, passed Stage 9 E2E (`250/250` tests consecutively cleanly), Intel Arc `130T` `Forward+` uncapped (**`482.5 FPS`**, `2.07 ms` avg, `3.92 ms` p99, `97.6 MB` peak RAM), `Forward Mobile` (`61` draw calls), and 5-platform standalone exports (`dist/stage9/`).



### Subphase 10.1 — Full Performance, Memory, Thermal & Battery Optimization Pass (2026-12-08)
- Added `ThermalAndPowerGovernor`, `QualityAdapter` mobile/thermal render-scale & shadow optimizations (`SHADOW_QUALITY_HARD` on `Low`/`Mobile-Battery`), `PoolManager.trim_half_all()` memory-pressure trim, and `PerfTelemetry` `p99`/VRAM/ObjectDB instrumentation; verified `254/254` tests passing twice cleanly, **`450.1 FPS`** uncapped (`0.333 ms` avg 12-agent AI step) and **`146` draw calls** (`78.4 MB` VRAM) on `Forward Mobile` (`Intel Arc 130T`).



### Subphase 10.2 — Five-Platform Real-Device Validation (2026-12-08)
- Hardened five-platform adapter contracts (`windows`, `linux`, `macos`, `android`, `ios`), asymmetric notch clamping in `TouchControlsOverlay`, and standalone binary test execution (`--tests-root=`), verifying **`264/264`** passing tests inside headless Godot, compiled Windows `ZeroLine.exe` (`Intel Arc 130T` `Forward+`/`Forward Mobile`), and compiled Linux `ZeroLine.x86_64` (WSL2 `debian:bookworm-slim`), alongside `dist/stage10_2/` five-platform artifacts and `docs/PLATFORM_VALIDATION.md` cleanly recording pending external macOS/Android/iOS hardware passes.



### Subphase 10.3 — Stability, Crash Recovery, Security & Accessibility Audit (2026-12-08)
- Hardened `StorageAdapter` stale `.tmp` recovery, `.bak` primary healing, `512 KB` envelope bounds, and `AppRoot` unclean-shutdown / `NOTIFICATION_CRASH` flushing; expanded `audit_security_licenses.py` runtime GDScript safety checks, verified WCAG 2.1 AA contrast (`4.75:1`–`20.16:1`) across all 5 palettes, and passed `273/273` Godot tests + `500`-step stability soak cleanly (`DOC-AUD-001`).



### Subphase 10.4 — Complete Asset Provenance, Dependency & License Audit (2026-12-08)
- Added cryptographic `asset_sha256` & `size_bytes` digests across all `35` registered assets (`17` `.glb`, `18` `.png`) in `assets/PROVENANCE.json`, gated CI on `tools/audit_provenance_and_deps.py` + `game/assets/` sync parity, published `THIRD_PARTY_NOTICES.md` & `docs/PROVENANCE_AND_LICENSES.md` (`DOC-LIC-001`), and mitigated `RISK-009`.



### Subphase 10.5 — Packaging, Code Signing, Release Pipeline & Final Acceptance (Zero Line v1.0.0 — 2026-12-08)
- **Stage 10 & v1.0.0 Roadmap Complete:** Delivered reproducible `scripts/release_pipeline.ps1`, cryptographic `tools/verify_release_manifest.py`, notice-bundled 5-platform artifacts (`dist/release-v1.0.0/`), zero-secret CI signing architecture (`docs/SIGNING_AND_RELEASE.md`), and [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md) (`273/273` tests passing across Godot CLI, standalone Windows `ZeroLine.exe` on Intel Arc `130T`, and standalone Linux `ZeroLine.x86_64` on WSL2; `35/35` assets SHA-256 verified).



### Subphase 12.1 — Expanded High-Resolution PBR Material Library & Surface Weathering (2026-12-08)
- Baked and registered `10` new `1024x1024` Blender `4.5.10 LTS` PBR material families (`30` PNG textures -> `65` total verified assets, `53.5 MB` SHA-256 verified) with dynamic rain wetness (`PbrMaterialLibrary.apply_weather_wetness()`) and subsurface scattering hooks (`276/276` tests passing).



### Subphase 12.2 — Physical Sun/Sky, Volumetric Clouds, Aerial Fog, GI Transitions & HUD Fix (2026-12-08)
- Added Rayleigh/Mie `sky_volumetric_clouds.gdshader`, `InteriorExposureZone` proximity light/reflection probes, automatic weather-to-`PbrMaterialLibrary` wetness coupling, and permanently fixed top-left HUD clipping (`DEFECT-001`); visually inspected Intel Arc `130T` `Forward+` & `Forward Mobile` frames and passed `277/277` tests cleanly.



### Subphase 12.3 — Rivers, Lakes, Wet Shorelines & Dynamic Water Shader System (2026-12-08)
- **Stage 12 Complete:** Delivered `realistic_water.gdshader` (Beer-Lambert depth fade, wind-driven wave normals, Schlick Fresnel reflections, shoreline foam), `WaterBodyController`, carved `BorealOutpostLevel` alpine tarn (`(-15, -24)`), and `ImpactVfxManager` `"water_splash"` feedback (`280/280` tests passing, `60` mobile draw calls).




### Subphase 13.1 — Multi-Kilometer World Partitioning, Watersheds, Distant Horizons & Biomes (2026-12-08)
- Added multi-kilometer `HorizonVistaRing` snow-capped mountain massifs around `BorealOutpostLevel` and `ProvingGroundLevel`, raised `PlayerCameraRig.camera.far` to `7,500 m`, stitched `8` surrounding `256 m` perimeter terrain chunks cleanly via continuous `world_offset_xz` sampling, expanded biome coverage to `6` ecological JSON specs (`temperate_forest`, `coastal_wetland`, `mountain_pass`), closed remaining `DEFECT-003`, visually verified Intel Arc `130T` captures (`69` mobile draw calls on `BorealOutpostLevel`), and passed `283/283` tests cleanly twice consecutively.




### Subphase 13.2 — Blender-Sculpted Cliffs, Rock Outcrops, Scree, Riverbanks & Walkable Caves (2026-12-08)
- Replaced blocky cliff prisms (`DEFECT-004` geological half) with Blender `4.5.10 LTS` Voronoi-cleaved granite/basalt cliff massifs, moss-capped outcrops, half-submerged riverbank cobbles, and an open walkable rock cave sniper hideout (`LOD0` `3,680–5,100` tris → `LOD1–LOD3` + non-blocking multi-part `_COL`), mapped onto shared `1024x1024` PBR textures with `0` `Forward Mobile` SSS warnings (`78` mobile draw calls, `67/67` verified assets, `331/331` tests passing twice cleanly).




### Subphase 13.3 — Triplanar Macro-Variation Terrain Shader, Async Sector Streaming & HLOD Impostors (2026-12-08)
- **Stage 13 Complete:** Upgraded `terrain_biome_splat.gdshader` with $C^2$ simplex stochastic anti-tiling, macro valley variation, steep-slope triplanar projection, wet shoreline edges, and weather snow/rain coupling; added bounded async chunk streaming and colored AABB HLOD impostors in `WorldLodAndStreamingController`; visually verified zero tiling at `1x` and `16x` magnification (`74–221` draw calls) and passed `345/345` tests twice cleanly (`p99 <= 16.6 ms` across 3-sector traverse).




### Subphase 14.1 — Realistic Blender Tree Species (Pine, Birch, Oak, Fallen Logs) & Dynamic Wind Bending (2026-12-08)
- Replaced cone pine trees (`DEFECT-002` tree silhouettes) with Blender `4.5.10 LTS` multi-whorl boreal pines (`LOD0=3,469` tris), forked silver birches (`LOD0=1,350` tris), and moss-draped windfall logs (`LOD0=1,009` tris) using alpha-tested `512x512` foliage sprays, dynamic `BACKLIGHT` wind-flutter canopies, and batched `MultiMeshInstance3D` groves across `BorealOutpostLevel` & `ProvingGroundLevel` perimeter (`39–82` mobile draw calls `<= 250` cap, `72/72` verified assets, `381/381` tests passing twice cleanly).


### Subphase 14.2 — Realistic Grasses, Ferns, Bushes, Wildflowers & Ground Scatter (2026-12-08)
- Overhauled [`prop_grass_clump_v1`](file:///h:/sniper/tools/blender/build_grass_clump_asset.py) (`26` tiered arched blades, `LOD0=234` tris) and built `prop_fern_cluster_v1`, `prop_alpine_bush_v1`, and `prop_ground_debris_v1` via [`build_undergrowth_kit.py`](file:///h:/sniper/tools/blender/build_undergrowth_kit.py) with `LOD0-LOD2`, cavity vertex AO, and `_COL` proxies (`75/75` SHA-256 verified assets).
- Upgraded `FoliageField` (`foliage_wind_sway.gdshader` `INSTANCE_CUSTOM` tinting, slope/moisture placement, meadow patch clustering) and `StealthCamouflageEvaluator` (alpine bush/fern crouch & prone concealment), passing `423/423` tests consecutively cleanly and holding `41–85` mobile draw calls (`<= 250`) across `BorealOutpostLevel` & `ProvingGroundLevel`.


### Subphase 14.3 — Rigged Mammals, Birds, Insects/Aquatic Life & Ecological Wildlife AI (2026-12-08)
- **Stage 14 Complete:** Delivered rigged Blender wildlife (`chr_wildlife_deer_v1` 22-bone quadruped with 5 NLA animations, overhauled `prop_wildlife_crow_v1` 7-bone raven with 3 wing clips, plus GPU-instanced `prop_wildlife_insect_v1` butterflies & `prop_wildlife_trout_v1` fish -> `78/78` verified assets) and `WildlifeEcosystemController` (blizzard sheltering, stance-aware deer flush distances, suppressed vs loud gunshot stampedes, `AlpineTarn` schooling trout), passing `454/454` tests consecutively cleanly (`41–89` mobile draw calls `<= 250`).


### Subphase 15.1 — Culturally Coherent Village/Industrial Architecture Kits & Walkable Interiors (2026-12-08)
- Overhauled [`env_field_outpost_v1`](file:///h:/sniper/tools/blender/build_field_outpost_asset.py) and [`env_watchtower_v1`](file:///h:/sniper/tools/blender/build_watchtower_asset.py) and built `env_nordic_cabin_v1` & `env_industrial_substation_v1` via [`build_regional_house_asset.py`](file:///h:/sniper/tools/blender/build_regional_house_asset.py) (`80/80` SHA-256 verified assets mapped onto `1024x1024` PBR sets).
- Integrated `NordicRangerCabin` (`InteriorExposureZone` + automatic indoor acoustic reverb transition) and `RadarPowerSubstation` into `BorealOutpostLevel` plus textured `ObservationWatchtower` into `ProvingGroundLevel`, passing `486/486` tests consecutively cleanly (`41–91` mobile draw calls `<= 250`).


### Subphase 15.2 — Asphalt Highways, Mountain Dirt Tracks, Bridges, Power Lines, Signs & Drainage (2026-12-09)
- Authored 4 Blender `4.5.10 LTS` regional infrastructure kits (`env_concrete_bridge_v1`, `prop_utility_pole_v1`, `prop_road_sign_v1`, `prop_culvert_drain_v1`) via [`build_infrastructure_kit.py`](file:///h:/sniper/tools/blender/build_infrastructure_kit.py) (`84/84` SHA-256 verified assets).
- Implemented `RoadNetworkBuilder` ([`road_network_builder.gd`](file:///h:/sniper/game/world/road_network_builder.gd)) and wired a continuous valley asphalt highway, concrete bridge, dirt tracks to `NordicRangerCabin` & `BorealFieldOutpost`, 6 utility poles with sagging 3-phase catenary power cables to `RadarPowerSubstation`, road signs, and embankment culverts into `BorealOutpostLevel` (`513/513` tests passing twice consecutively, `41–104` mobile draw calls `<= 250`).


### Subphase 15.3 — Blender Vehicles, Storytelling Props & Zero-Primitive Runtime Audit (2026-12-09)
- **Stage 15 Complete:** Built `prop_utility_truck_v1` (4x4 off-road utility pickup with 4 independent axle-centered wheels, `LOD0=4,808` tris -> `LOD1–LOD2` + `_COL`) via [`build_utility_truck_asset.py`](file:///h:/sniper/tools/blender/build_utility_truck_asset.py), `prop_supply_crates_v1`, `prop_fuel_drum_v1`, `prop_sandbag_wall_v1`, and `prop_ammo_case_v1` via [`build_storytelling_props_kit.py`](file:///h:/sniper/tools/blender/build_storytelling_props_kit.py), and upgraded concrete barriers & range benches (`89/89` SHA-256 verified assets).
- Eliminated `DEFECT-006` across all runtime GDScript modules via `ProceduralMeshLibrary` ([`procedural_mesh_library.gd`](file:///h:/sniper/game/core/procedural_mesh_library.gd)) with `0` residual primitive meshes in `game/`, and deployed trucks & storytelling props cleanly into `BorealOutpostLevel` & `ProvingGroundLevel` (`538/538` tests passing twice consecutively, `47–121` mobile draw calls `<= 250`).


### Subphase 16.1 — High-Detail Anatomical Characters, Faces, Eyes, Hair & NPC Variation (2026-12-09)
- Overhauled `chr_operator_sniper_v1` (`LOD0=9,020` tris) and `chr_enemy_rifleman_v1` (`LOD0=8,508` tris) and authored new `chr_civilian_worker_v1` (`LOD0=8,308` tris) via [`build_humanoid_anatomy_kit.py`](file:///h:/sniper/tools/blender/build_humanoid_anatomy_kit.py) with sculpted faces, upper eyelids, 3D sclera/iris/pupil eyes, lips, articulated 5-digit hands, `LOD0–LOD3`, ARKit shape keys, and passing `validate_rig_rom.py` deformation checks (`90/90` SHA-256 verified assets).
- Upgraded `CharacterVisualRig` ([`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd)) with `apply_appearance_variation()` skin/cloth PBR texture bindings and tint presets, deploying distinct civilian technicians in `BorealOutpostLevel` (`540/540` tests passing twice consecutively, `47–128` mobile draw calls `<= 250`).


### Subphase 16.2 — Hero Weapons (`MR-762`, `P9C`, New `S90 Whisper` `.glb`) & Realistic Coated Optics (2026-12-09)
- Overhauled `wpn_mr762_talon_v1` (`LOD0=9,036` tris) and `wpn_p9c_kestrel_v1` (`LOD0=3,332` tris), authored new `wpn_s90_whisper_v1` (`LOD0=5,844` tris) via [`build_s90_whisper_weapon.py`](file:///h:/sniper/tools/blender/build_s90_whisper_weapon.py), and bound `S90 Whisper` into `WeaponViewmodelRig` & `CharacterVisualRig` (`91/91` SHA-256 verified assets).
- Created [`optic_coated_glass.gdshader`](file:///h:/sniper/game/world/shaders/optic_coated_glass.gdshader) and upgraded [`scope_lens.gdshader`](file:///h:/sniper/game/world/shaders/scope_lens.gdshader) to eliminate the flat cyan ocular lens disc with realistic Fresnel anti-reflective optic sheen (`541/541` tests passing twice consecutively, `47–128` mobile draw calls `<= 250`).


### Subphase 16.3 — Full-Body IK Slope Adaptation, Motion Warping, Breathing & Facial Expressions (2026-12-09)
- **Stage 16 Complete:** Upgraded [`full_body_ik_solver.gd`](file:///h:/sniper/game/characters/full_body_ik_solver.gd), [`locomotion_anim_controller.gd`](file:///h:/sniper/game/characters/locomotion_anim_controller.gd), [`motion_warper.gd`](file:///h:/sniper/game/characters/motion_warper.gd), [`character_damage_reactor.gd`](file:///h:/sniper/game/characters/character_damage_reactor.gd), and [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd) with two-bone slope/stair foot IK (`<= 2 cm` ground error on `25°` inclines), prone terrain conformity, left-hand forend grip IK, velocity-matched stride scaling, sprint-turn banking, heart-rate breathing chest oscillation, and ADS facial squint + clamped eye look (`543/543` tests passing twice consecutively, `47–128` mobile draw calls `<= 250`).


### Subphase 17.1 — Daily Human Schedules, Occupations, Civilian Reactions & Ambient Traffic (2026-12-09)
- Added [`daily_schedule_director.gd`](file:///h:/sniper/game/ai/daily_schedule_director.gd) (`guard`, `radio_tech`, `mechanic`, `woodcutter`, `scout` schedules with randomized per-actor phase offsets, weather shelter shifts, and civilian gunfire flee/shelter reactions) and [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd) (spline-following `prop_utility_truck_v1` traffic with wheel spin/steering, night/fog headlights, obstacle braking, and patrol ambush dismount vs civilian evasion).
- Wired `DailyScheduleDirector` & `RoadTrafficController` into [`boreal_outpost_level.gd`](file:///h:/sniper/game/world/boreal_outpost_level.gd) (`548/548` tests passing twice consecutively, `47–133` mobile draw calls `<= 250`).


### Subphase 17.2 — Persistent Snow/Mud Footprints, Tire Tracks, Foliage Trample & Impact Debris (2026-12-09)
- Upgraded [`forensic_trace_manager.gd`](file:///h:/sniper/game/world/forensic_trace_manager.gd) with projected PBR boot-lug/tire-tread/crater `Decal`s synced to [`player_controller.gd`](file:///h:/sniper/game/characters/player_controller.gd) footsteps & [`road_traffic_controller.gd`](file:///h:/sniper/game/ai/road_traffic_controller.gd) convoys under bounded pool caps.
- Upgraded [`foliage_wind_sway.gdshader`](file:///h:/sniper/game/world/shaders/foliage_wind_sway.gdshader) & [`foliage_field.gd`](file:///h:/sniper/game/world/foliage_field.gd) with multi-actor & prone trampling + smooth springback wakes, and enhanced [`impact_vfx_manager.gd`](file:///h:/sniper/game/vfx/impact_vfx_manager.gd) with masonry/wood chips, `snow_puff` bursts, wind-drifting dust, and brass casing ejection arcs (`552/552` tests passing twice consecutively, `47–134` mobile draw calls `<= 250`).


### Subphase 17.3 — Bullet-Cam Framing/DOF, Wide Establishing Shots & Location-Dependent Spatial Audio (2026-12-09)
- **Stage 17 Complete:** Upgraded [`bullet_follow_camera.gd`](file:///h:/sniper/game/cinematics/bullet_follow_camera.gd) with spring-damped projectile tracking, `CameraAttributesPractical` rack focus DOF, and trauma shake; added panoramic valley sweep [`establishing_boreal_valley.json`](file:///h:/sniper/game/data/cinematics/establishing_boreal_valley.json) & letterboxing in [`cutscene_director.gd`](file:///h:/sniper/game/cinematics/cutscene_director.gd); upgraded [`environmental_ambience_controller.gd`](file:///h:/sniper/game/audio/environmental_ambience_controller.gd) & [`procedural_audio_bank.gd`](file:///h:/sniper/game/audio/procedural_audio_bank.gd) with forest wind, river flow, high ridge howl, corrugated roof rain, and songbird cues (`555/555` tests passing twice consecutively, `47–134` mobile draw calls `<= 250`).


### Subphase 18.1 — Macro-to-Minute Before/After Visual QA & Intel Arc 130T / Mobile Profiling (2026-12-09)
- Completed 9-shot macro-to-minute visual QA comparing `before_v1_0_0/` vs [`after_v2_0_0/`](file:///h:/sniper/tests/visual_baseline/after_v2_0_0/baseline_metrics.json) (vista, close-up character portrait, interior, alpine water, close-up hero rifle), resolving glTF auto-stripped character collider box occlusion in [`character_visual_rig.gd`](file:///h:/sniper/game/characters/character_visual_rig.gd) and verifying `DEFECT-001` through `DEFECT-006` closed.
- Re-profiled v2.0.0 on **Intel Arc `130T`** (`--benchmark-stage10` + `Forward Mobile`) in [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md): `106.8 FPS` uncapped `Forward+` (`9.37 ms` avg, `16.67 ms` p99, `152.5 MB` peak RAM) and `47–212` `Forward Mobile` draw calls (`<= 250` limit) with `555/555` tests passing twice consecutively.


### Subphase 18.2 — Five-Platform Export, Provenance/Security Audit & Final Release Acceptance (`v2.0.0`, 2026-12-09)
- **All 21 Enhancement Subphases Complete (`v2.0.0`):** Executed [`release_pipeline.ps1`](file:///h:/sniper/scripts/release_pipeline.ps1) across `Windows`, `Linux`, `macOS`, `Android`, and `iOS` into `dist/release-v2.0.0/`, passing standalone Windows `ZeroLine.exe` (`Forward+`/`Forward Mobile` GPU + `555/555` tests), Linux `ZeroLine.x86_64` ELF (`debian:bookworm-slim` WSL2, `555/555` tests), `verify_release_manifest.py`, and all provenance/security/tracker audits (`91/91` SHA-256 assets, `0` secrets), and published [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md) & [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md).


---

## Stage 19–24 — Program F Complete Game Enhancement (`v3.0.0`, 2026-12-09)

### Stage 19 (`19.1`–`19.2`) — Camera, Binoculars, Optics & Combat Feedback
- Implemented deterministic `Input.MOUSE_MODE_CAPTURED` / modal cursor arbitration, `camera_reset` (`Home`/`R3`), dual-lens shader [`BinocularsOverlay`](file:///h:/sniper/game/ui/binoculars_overlay.gd) with `6x–12x` scroll zoom & real-time Laser Rangefinder / MIL holdover readout (`299.5 m`), full weapon/magazine/cartridge/fire-mode HUD + hotbar, live 3-slot weapon switching (`MR-762`, `P-9C`, `S-90`), `T` ammo cycling, `G`/`Y` bipod/suppressor toggles, color-coded hitmarkers, and hinged steel target knockdown/scoreboard feedback (`Passed=564 Failed=0`).

### Stage 20 (`20.1`–`20.2`) — Campaign Loop, Level Switching & Tactical AI Combat
- Implemented [`SceneDirector`](file:///h:/sniper/game/core/scene_director.gd), 2-column Tactical Main/Pause Menu, Recon Planning cycling, [`MissionDebriefOverlay`](file:///h:/sniper/game/ui/mission_debrief_overlay.gd), live extraction beacons, and full 3-agent squad AI (`SquadCoordinator` + `AiLodScheduler`) with radar acoustic disruption, counter-sniper return fire, player KIA failure flow, compass enemy blips, and awareness vignette (`Passed=572 Failed=0`).

### Stage 21 (`21.1`–`21.2`) — Career Persistence, Armory Workbench, Difficulty & Contracts
- Wired `ProgressionManager` (XP, `Recruit` to `Zero Line Operative` ranks, 12 achievements), `RegionalPersistence` alert-heat QRF consequences, atomic SHA-256 [`CampaignSaveController`](file:///h:/sniper/game/gameplay/campaign_save_controller.gd), standalone interactive Armory (`F8`) driving `WeaponViewmodelRig` mesh attachments & sensors, 3 [`DifficultyProfile`](file:///h:/sniper/game/gameplay/difficulty_profile.gd) tiers, and 3 replayable Tactical Contracts (`Passed=580 Failed=0`).

### Stage 22 (`22.1`–`22.2`) — Alpine Horizons, Contoured Range & Arid Highland Canyon (`Op Glass Watchtower`)
- Authored smooth-normal FBM [`horizon_mountain.gdshader`](file:///h:/sniper/game/world/shaders/horizon_mountain.gdshader) & `256 x 24` [`HorizonVistaRing`](file:///h:/sniper/game/world/horizon_vista_ring.gd), contoured `ProvingGroundLevel` valley embankments + live wind flags, and second playable biome [`AridCanyonLevel`](file:///h:/sniper/game/world/arid_canyon_level.gd) (`op_glass_watchtower`) with canyon crosswind corridors, floodlight grid switch, soaring raptors, and live zone audio (`Passed=586 Failed=0`).

### Stage 23 (`23.1`–`23.2`) — Blender `4.5.10 LTS` Range/Arid Assets, Live Cinematics, Keybind Remapping & Guided Tutorial
- Produced 4 new Blender `4.5.10 LTS` `.glb` assets (`prop_tactical_binoculars_v1`, `prop_wind_flag_v1`, `env_arid_watchtower_v1`, `env_sandstone_cliff_v1` — `95/95` SHA-256 verified), wired live `BulletFollowCamera` (`F6` / `Space` skip) and `CutsceneDirector` establishing sweeps, built conflict-safe tabbed [`SettingsControlsOverlay`](file:///h:/sniper/game/ui/settings_controls_overlay.gd) (`F5`), built 6-stage [`SniperTutorialController`](file:///h:/sniper/game/missions/sniper_tutorial_controller.gd), and updated [`USER_GUIDE.md`](file:///h:/sniper/docs/USER_GUIDE.md) (`Passed=594 Failed=0`).

### Stage 24 (`24.1`–`24.2`) — Sustained Profiling, `v3.0.0` E2E Regression & Five-Platform Acceptance
- Added [`test_v3_complete_game_e2e.gd`](file:///h:/sniper/tests/gameplay/test_v3_complete_game_e2e.gd) (`Passed=600 Failed=0`), captured 12 `after_v3_0_0/` Vulkan `Forward+` & `Forward Mobile` views, ran sustained 60s 3-biome Intel Arc `130T` profiling (`103.5 FPS` `High` tier uncapped, `66–223` Mobile draws `<= 250`), exported and verified all 5 `dist/release-v3.0.0/` platforms (`Windows .exe` GPU + `Linux ELF` `600/600` tests, `95/95` SHA-256 assets, `0` secrets), and published `v3.0.0` [`FINAL_ACCEPTANCE.md`](file:///h:/sniper/docs/FINAL_ACCEPTANCE.md) & [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md).
