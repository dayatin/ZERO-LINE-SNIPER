# ZERO LINE — Master Requirements Specification

- **Document ID:** `DOC-REQ-001`
- **Version:** `0.1.0`
- **Status:** Baseline (Stage 0, Subphase 0.1)
- **Last Updated:** 2026-12-08
- **Owner:** Chief Game Architect / AI Orchestrator

---

## 1. Original Game Vision & Identity

### 1.1 Working Title & Premise
**Working Title:** *Zero Line* (original IP; subject to final branding lock in Stage 0.3 / Stage 10).

*Zero Line* is an original, grounded, contemporary realistic tactical sniper experience built around precision long-range marksmanship, patient reconnaissance, atmospheric world simulation, and consequential stealth. Players operate as an independent long-range reconnaissance specialist deployed across contested geopolitical borderlands—alpine passes, boreal forests, arid canyons, sub-arctic ridges, coastal ports, industrial refineries, rural villages, and dense urban districts.

Every shot is an irreversible physical event: wind shifts across valleys, heat haze distorts distant silhouettes, supersonic cracks betray approximate bearings, and intelligent adversaries investigate, flank, coordinate counter-sniper teams, and remember disruptions across a living world.

### 1.2 Core Design Pillars
1. **Authentic Precision & Physical Ballistics:** Every rifle, optic, cartridge, and atmospheric variable behaves consistently and legibly without arcade shortcuts.
2. **Living, Reactive World:** Weather, terrain, vegetation, wildlife, footprints, acoustic propagation, and NPC memory interact as one coherent simulation.
3. **Tactical Freedom & Consequence:** Recon, infiltration, stealth, non-lethal bypass, ambush, and exfiltration are equally viable; every action leaves persistent traces.
4. **Cinematic Realism Without Compromising Control:** Seamless first-person marksmanship with optional tactical third-person traversal/cover transitions, physicalized animations, and dramatic bullet-follow/impact cinematography.
5. **True Five-Platform Parity:** One shared core simulation delivering native-feeling controls, responsive UI, and hardware-scaled visual fidelity across Windows, Linux, macOS, Android, and iOS.

### 1.3 Originality & IP Compliance
- `REQ-VIS-001`: All narrative, characters, factions, maps, weapon designations/models, audio, UI, and visual designs SHALL be 100% original or sourced under verified permissive/compatible open licenses. Leading genre titles may be studied strictly as quality benchmarks; zero protected IP, assets, layouts, or trademarked designs shall be copied.
- `REQ-VIS-002`: The game SHALL implement at least four innovative simulation/gameplay features beyond conventional sniper titles:
  1. **Layered Micro-Climate Wind Corridors:** Wind velocity and direction vary across elevation bands and terrain funnels (valleys, ridgelines, coastal gusts), readable via foliage sway, dust, snow drift, and scope mirage shimmer.
  2. **Acoustic Triangulation & Sound-Delay Ballistics:** Supersonic bullet crack arrives ahead of muzzle report; NPCs triangulate approximate shooter sectors from directional echo, suppressed vs. subsonic signatures, and repeated shots from the same nest.
  3. **Forensic Trace & Counter-Sniper Adaptation:** Spent brass, disturbed foliage, footprints in mud/snow, scope glint, and eliminated patrols can be discovered by enemy recon squads who deploy counter-snipers, mortar/drone sweeps, or rerouted patrols.
  4. **Dynamic Regional Persistence:** Mission outcomes, alerted garrisons, damaged infrastructure, and weather shifts carry consequences across linked operations and expandable open-world sectors.

---

## 2. Functional Requirements

### 2.1 Sniper Gameplay, Optics & Ballistics (`REQ-SNP`)
- `REQ-SNP-001`: **Projectile Physics:** Real-time numerical ballistic solver simulating muzzle velocity, aerodynamic drag (G1/G7 ballistic coefficients), gravity, projectile mass, wind vector fields, altitude/temperature/humidity air density, and optional spin-drift/Coriolis tiers.
- `REQ-SNP-002`: **Optics & Scope Simulation:** Realistic First-Focal-Plane (FFP) and Second-Focal-Plane (SFP) reticles (MIL/MOA), variable magnification, turret elevation/windage zeroing, parallax/eye-box framing, lens reflection/glint risk, and picture-in-picture or hardware-scaled optical rendering per quality tier.
- `REQ-SNP-003`: **Weapon Handling & Ergonomics:** Breathing cycle, heart-rate/exertion sway, stance stability modifiers (standing, crouch, prone, supported/bipod, braced cover), realistic recoil impulse, bolt-cycling, magazine/round-by-round reloads, malfunctions/overheating (optional realism mode), and weapon weight/length collision near cover.
- `REQ-SNP-004`: **Ammunition & Suppression:** Distinct ballistic profiles for standard, match-grade, armor-piercing, and subsonic cartridges; suppressors reduce muzzle blast and flash while preserving realistic sonic-boom physics for supersonic rounds.
- `REQ-SNP-005`: **Terminal Ballistics & Impact Simulation:** Material-aware penetration, energy loss, ricochet angles, surface-specific impact VFX (stone, metal, wood, glass, soil, snow, water, foliage), anatomical/armor hit zones, and physicalized impact reactions.
- `REQ-SNP-006`: **Field Tools & Recon Gear:** Binoculars/spotting scope with rangefinding, wind meter/anemometer, ballistic calculator/DOPE card, distractions, mines/traps, climbing/rappelling anchors, camouflage/ghillie concealment, and sidearm/close-quarters backup.

### 2.2 Character Locomotion & Physicality (`REQ-LOC`)
- `REQ-LOC-001`: **Full Stance & Movement Suite:** Smooth transitions across walking, jogging, sprinting, crouching, prone, crawling, supine/rolling, peeking/leaning around cover, climbing, mantling, and vaulting.
- `REQ-LOC-002`: **Terrain Adaptation & IK:** Full-body and foot IK adapting to slopes, stairs, rocks, and uneven ground without foot sliding, floating, or clipping.
- `REQ-LOC-003`: **Physical Coupling:** Movement speed, posture, surface material, and gear load directly govern noise emission, visibility/silhouette profile, stamina drain, and post-sprint heart-rate sway.

### 2.3 NPC AI & Living World Simulation (`REQ-AI`)
- `REQ-AI-001`: **Multi-Modal Perception:** Vision (distance, light level, fog/weather, camouflage index, foliage occlusion, motion, scope glint) and hearing (footsteps, reloads, suppressed/unsuppressed gunfire, supersonic crack, impacts, wildlife alarms).
- `REQ-AI-002`: **Cognitive States & Memory:** Unaware, Curious/Suspicious, Investigating, Alerted/Searching, Combat, Suppressed/Pinned, and Retreating/Regrouping states with persistent memory of last known positions, missing allies, and environmental clues.
- `REQ-AI-003`: **Squad Communication & Coordination:** Vocal callouts, hand signals, flares, and radio relays; squads execute bounding overwatch, flanking, smoke deployment, cover fire, casualty checks, and counter-sniper sweeps.
- `REQ-AI-004`: **Dynamic Patrols & Living World:** Schedule-driven patrols, shift changes, vehicle convoys, wildlife reacting to threats, and dynamic reactions to weather/day-night transitions.

### 2.4 Environments, Weather & World Persistence (`REQ-ENV`)
- `REQ-ENV-001`: **Biome Diversity:** Support modular production environments spanning forests, jungles, mountains, deserts, snow/alpine, villages, cities, industrial complexes, detailed interiors, and coastal regions.
- `REQ-ENV-002`: **Dynamic Weather & Time-of-Day:** Continuous or mission-driven day/night cycle and weather transitions (clear, overcast, windstorms, rain, fog, snow, dust) affecting visibility, acoustics, ballistics, and NPC behavior.
- `REQ-ENV-003`: **Interactive & Persistent World Details:** Reactive vegetation, footprints/tracks in soft surfaces, persistent spent casings, bullet holes, broken glass, destructible lights/power/comms, and ambient wildlife.
- `REQ-ENV-004`: **World Streaming:** Seamless chunk/sector streaming and HLOD support to enable both large tactical sandboxes and expandable open-world regions within desktop and mobile memory budgets.

### 2.5 Game Modes, Progression & Extensibility (`REQ-MOD`)
- `REQ-MOD-001`: **Core Modes:** Narrative campaign, replayable tactical missions, dynamic contracts, stealth/survival operations, firing-range & ballistic training, precision challenges, and expandable open-world exploration (Stage 9).
- `REQ-MOD-002`: **Mission Planning & Customization:** Pre-mission recon map, insertion/exfiltration selection, time-of-day/loadout planning, modular weapon/optic/attachment customization, camouflage selection, inventory management, and progression unlocks.
- `REQ-MOD-003`: **Replay, Photo Mode & Extensibility:** Free-cam photo mode, shot/mission replay telemetry (trajectory, wind, hit data), and data-driven mission/weapon/asset schemas designed to support future modding and a scenario editor (Stage 9).

### 2.6 Cinematics, Camera & Audio (`REQ-CIN`)
- `REQ-CIN-001`: **Camera Architecture:** First-person primary gameplay camera with physically grounded weapon/optic alignment, optional third-person tactical movement/cover view, smooth state transitions, depth of field, and zero clipping through geometry.
- `REQ-CIN-002`: **Bullet-Follow & Cinematic Sequences:** Dynamic bullet-follow camera with configurable frequency/realism (always, critical shots, off), slow-motion time dilation, impact framing, and in-engine real-time cutscenes.
- `REQ-CIN-003`: **Spatial & Adaptive Audio:** 3D HRTF/spatialized audio, realistic speed-of-sound delay for distant gunshots/impacts, environment-aware reverb/occlusion (interior vs. canyon vs. forest), ambient soundscapes, and adaptive stealth/tension/combat music.

---

## 3. Cross-Platform Requirements — Mandatory (`REQ-XPL`)

Target platforms: **Windows, Linux, macOS, Android, iOS**.

- `REQ-XPL-001`: **Shared Core + Platform Adapters:** All gameplay, ballistics, AI, progression, and mission logic SHALL reside in platform-agnostic core modules. Rendering presets, input, storage/saves, audio backends, OS lifecycle, haptics, and packaging SHALL be isolated behind clean platform adapter interfaces.
- `REQ-XPL-002`: **Responsive Multi-Device UI/UX:** Dedicated adaptive layouts for desktop/laptop (mouse/keyboard + controller), tablet, and mobile phone (touch + controller). Mobile/tablet layouts SHALL be designed natively for ergonomics—never shrunk desktop screens.
- `REQ-XPL-003`: **Input & Haptics Parity:** Full support for Keyboard+Mouse, standard gamepads (Xbox/PlayStation/Switch Pro), customizable touch HUD + gestures + optional gyro aiming on mobile/tablet, platform haptics/rumble, safe-area insets, DPI scaling, ultrawide/mobile aspect ratios, and orientation handling.
- `REQ-XPL-004`: **Lifecycle & Resilience:** Graceful handling of focus loss, OS interruptions (calls/notifications), background suspend/resume, memory-pressure warnings, atomic crash-safe save/load with corruption recovery, and clean shutdown.
- `REQ-XPL-005`: **Real-Target Validation Gate:** No platform may be marked production-ready from compilation alone. Every platform requires validated executable builds, runtime profiling, and functional testing on representative hardware (or explicitly labeled unsigned/simulator validation builds during pre-signing stages).

---

## 4. Engine & Technology Governance (`REQ-ENG`)

- `REQ-ENG-001`: **Open-Source-First Selection:** Evaluate **Godot 4** as the leading candidate due to established export pipelines across Windows, Linux, macOS, Android, and iOS. Benchmark **O3DE** and other technically viable open-source engines fairly.
- `REQ-ENG-002`: **No Experimental Parity Equivalence:** Experimental platform support (e.g., O3DE macOS/iOS) SHALL NOT be treated as equivalent to established production export targets.
- `REQ-ENG-003`: **Deferred Engine Lock:** The game engine SHALL NOT be locked until Subphase 0.2 completes a documented comparison and validates the same representative vertical-slice POC against the five-platform requirement.
- `REQ-ENG-004`: **Native Extensions by Profiling Only:** Use C++/GDExtension or native modules strictly where profiling demonstrates measurable necessity (e.g., dense ballistic/wind queries, custom spatial indexing, or platform SDK bridges), keeping maintenance complexity minimal.

---

## 5. Mandatory AI-Driven 3D & Visual Production Pipeline (`REQ-ART`)

- `REQ-ART-001`: **Production Tooling:** AI agents SHALL operate **Blender** (primary open-source 3D tool via Blender Python API / CLI) alongside **Krita** (concept/2D textures), **Material Maker** (procedural PBR), **ArmorPaint** (3D texture painting), **MakeHuman** (anatomical base meshes), **Meshroom** (photogrammetry where needed), **Cascadeur** (where licensing/workflow permit), and engine-native scene/shader tools.
- `REQ-ART-002`: **Editable Source Mandate:** Every shipped 3D asset (characters, weapons, optics, props, architecture, terrain, foliage, rigs, animations) MUST have editable source files stored under `art-source/` and exported game-ready assets under `assets/`. Descriptions, AI-generated 2D images, primitive blockouts, or mockups SHALL NEVER substitute for finished production 3D assets.
- `REQ-ART-003`: **10-Step Asset Production Loop:** Every production asset SHALL follow: (1) Reference & art direction → (2) Concept & technical spec → (3) Editable 2D/3D source creation → (4) Geometry, UVs, PBR textures, rigs, animations, lighting/cameras → (5) Preview renders & inspection → (6) Defect detection & correction → (7) Production export → (8) In-engine import & gameplay/cinematic validation → (9) Target hardware profiling & optimization → (10) Versioning, provenance & licensing registration.
- `REQ-ART-004`: **Visual QA Rejection Criteria:** Automated and visual inspection MUST reject: unnatural human proportions, broken rigs/skin weights, texture seams/stretching, mesh clipping, floating objects/weapons, foot sliding, abrupt animation pops, inconsistent character appearance, and missing LODs/collision.
- `REQ-ART-005`: **Asset Library & Provenance:** Maintain a version-controlled manifest recording source file path, generator/tool version, export settings, preview render, author/agent, and license for every asset.

---

## 6. Visual Quality, Animation & Adaptive Performance (`REQ-PRF`)

- `REQ-PRF-001`: **Visual Coherence:** Modern PBR pipeline, believable lighting/shadows/reflections, grounded animation weight and seamless state blending, polished VFX, and zero placeholder assets in playable builds.
- `REQ-PRF-002`: **Runtime Adaptive Quality System:** Automatic hardware capability detection (CPU, GPU, RAM/VRAM, display resolution, thermal state, battery, storage) mapping to configurable quality tiers (*Ultra, High, Medium, Low, Mobile-Battery*) with manual overrides and hysteresis to prevent quality oscillation.
- `REQ-PRF-003`: **Optimization Mechanisms:** Dynamic resolution scaling, mesh/animation/NPC LODs, frustum & occlusion culling, texture compression/mipmaps, async asset streaming, VFX/audio distance budgets, and object/memory pooling.
- `REQ-PRF-004`: **Measurable Performance Targets:**
  - **Desktop (Windows/Linux/macOS):** Target stable **60 FPS** (`<= 16.6 ms` frame time, `p99 <= 22 ms`) on mid-tier hardware and development-class Intel Arc integrated graphics at balanced settings; support **90–120 FPS** modes on capable GPUs.
  - **Mobile (Android/iOS):** Target validated **30–60 FPS** depending on device class and quality tier, with thermal/battery throttling protection and strict RAM budgets (`<= 2.5 GB` active footprint on mid-tier mobile).
  - *All targets are measurable engineering goals validated via profiling, never unverified promises.*
- `REQ-PRF-005`: **Development Workstation Compatibility:** All build, asset-pipeline, and engine workflows MUST run reliably on **Windows 11, 16 GB RAM, Intel Core Ultra 5 225H, Intel Arc 130T integrated GPU** without requiring a discrete local GPU. Heavy baking/rendering may optionally offload to CI/remote runners.

---

## 7. UI/UX & Accessibility (`REQ-UIX`)

- `REQ-UIX-001`: Clean, high-craft tactical UI/UX with consistent typography, iconography, responsive breakpoints, and zero nonfunctional/dead buttons.
- `REQ-UIX-002`: **Accessibility Suite:** Full control remapping, colorblind-safe HUD/reticle palettes, high-contrast modes, scalable UI/subtitles, directional visual audio cues, hold/toggle aiming & crouch options, camera-shake/motion-blur toggles, and granular ballistic/stealth difficulty assists.

---

## 8. Engineering Governance, CI/CD, Security & Definition of Done (`REQ-GOV`)

- `REQ-GOV-001`: **Antigravity Multi-Agent Architecture:** Configure native Antigravity specialist agents, rules, skills, workflows, and task contracts under `.agent/` (Subphase 0.5) with the Chief Game Architect / Orchestrator owning integration, review, and acceptance.
- `REQ-GOV-002`: **Zero Fake or Placeholder Production Features:** No mocked, hardcoded, or stubbed production systems; no feature marked complete without working implementation, integration, tests, documentation, and verifiable evidence.
- `REQ-GOV-003`: **Testing & Coverage:** Unit, integration, gameplay, asset-validation, platform, and performance test suites. Target **>90% code coverage** on core simulation/gameplay logic where meaningful, with 100% of critical paths tested.
- `REQ-GOV-004`: **GitHub Actions CI/CD:** Automated formatting, static analysis, dependency/license/security scanning, unit/integration tests, asset validation, and `workflow_dispatch` manual target selection (all targets or single target) across Windows, Linux, macOS, Android, and iOS—producing independent per-platform standalone artifacts with checksums, build metadata, logs, and validation reports (never nested all-platform ZIPs). Support Development and Release builds; distinguish unsigned iOS validation builds from signed distribution builds.
- `REQ-GOV-005`: **Security & Licensing:** Zero secrets/keys/credentials in Git; strict license verification for every dependency and third-party asset; reproducible dependency pinning.
- `REQ-GOV-006`: **Append-Only Ledgers & Approval Gates:** `TODO.md` and `CHANGELOG.md` are strictly append-only. Execute exactly one subphase at a time, record estimated vs. actual time/tokens, and wait for explicit user approval before starting the next subphase.
