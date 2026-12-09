# ZERO LINE — Master Subphase Tracker

- **Project:** *Zero Line* (Original Cross-Platform Tactical Sniper Game)
- **Last Updated:** 2026-12-09
- **Active Gate Rule:** Execute exactly ONE subphase at a time. Stop after completion and wait for explicit user approval before starting the next subphase.

---

## Stage 0 — Foundation

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **0.1** | Requirements & Game Vision | None | `Completed` | 40 min | ~4 min | 18k–28k (cap 40k) | ~12k (est.) | Approved |
| **0.2** | Engine/Toolchain & 5-Platform Feasibility + Vertical-Slice POC | 0.1 | `Completed` | 85 min | ~6 min | 30k–45k (cap 65k) | ~22k (est.) | Approved |
| **0.3** | Architecture, GDD & Art Bible | 0.1, 0.2 | `Completed` | 60 min | ~3 min | 30k–45k (cap 65k) | ~18k (est.) | Approved |
| **0.4** | Repository Structure & Remaining Core Docs | 0.3 | `Completed` | 60 min | ~3 min | 25k–38k (cap 55k) | ~17k (est.) | Approved |
| **0.5** | Antigravity Agents, Rules, Skills, Workflows & Contracts | 0.4 | `Completed` | 65 min | ~4 min | 28k–42k (cap 60k) | ~22k (est.) | Approved |
| **0.6** | GitHub Repo, Branching & Multi-Platform CI/CD | 0.2, 0.4 | `Completed` | 60 min | ~3 min | 25k–38k (cap 55k) | ~17k (est.) | Approved |
| **0.7** | Engineering, Blender Asset Pipeline & Platform Validation | 0.2, 0.5, 0.6 | `Completed` | 80 min | ~6 min | 30k–45k (cap 65k) | ~24k (est.) | Approved |

---

## Stage 1 — Playable Foundation

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **1.1** | Engine Project Bootstrap & Platform Abstraction Layer | Stage 0 | `Completed` | 70 min | ~5 min | 30k–45k (cap 65k) | ~21k (est.) | Approved |
| **1.2** | Multi-Platform Input & Control Mapping (KB+M, Gamepad, Touch/Gyro) | 1.1 | `Completed` | 65 min | ~4 min | 26k–38k (cap 55k) | ~20k (est.) | Approved |
| **1.3** | Character Controller, Camera System & Core Locomotion | 1.2 | `Completed` | 65 min | ~5 min | 28k–40k (cap 58k) | ~23k (est.) | Approved |
| **1.4** | World Interaction, Stances, Cover/Leaning & Climbing/Vaulting | 1.3 | `Completed` | 65 min | ~6 min | 28k–40k (cap 58k) | ~24k (est.) | Approved |
| **1.5** | Initial Playable Proving Ground Level (Production Assets) | 1.4, 0.7 | `Completed` | 85 min | ~7 min | 32k–48k (cap 68k) | ~26k (est.) | Approved |
| **1.6** | Stage 1 Integrated QA, Profiling & 5-Platform Validation | 1.5 | `Completed` | 65 min | ~5 min | 26k–38k (cap 55k) | ~21k (est.) | Approved |

---

## Stage 2 — Sniper Gameplay

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **2.1** | Modular Weapon Architecture & Handling Mechanics | Stage 1 | `Completed` | 65 min | ~5 min | 28k–40k (cap 58k) | ~23k (est.) | Approved |
| **2.2** | Optics, Scopes (FFP/SFP), Zeroing & Aiming Systems | 2.1 | `Completed` | 65 min | ~6 min | 28k–40k (cap 58k) | ~24k (est.) | Approved |
| **2.3** | 6-DOF Ballistics, Wind Corridors & Projectile Physics | 2.1 | `Completed` | 65 min | ~6 min | 28k–40k (cap 58k) | ~25k (est.) | Approved |
| **2.4** | Terminal Ballistics, Material Penetration, Ricochet & Hit Zones | 2.3 | `Completed` | 65 min | ~5 min | 26k–38k (cap 55k) | ~23k (est.) | Approved |
| **2.5** | Production Weapon Assets (Blender), Weapon Animation & Recoil | 2.1, 2.2 | `Completed` | 90 min | ~8 min | 32k–48k (cap 68k) | ~26k (est.) | Approved |
| **2.6** | Impact VFX, Acoustic Ballistics (Crack/Report Delay) & Audio | 2.4, 2.5 | `Completed` | 65 min | ~6 min | 26k–38k (cap 55k) | ~24k (est.) | Approved |
| **2.7** | Stage 2 End-to-End Sniper Gameplay QA & Profiling | 2.6 | `Completed` | 65 min | ~7 min | 26k–38k (cap 55k) | ~25k (est.) | Approved |

---

## Stage 3 — Characters & Animation

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **3.1** | Character Production Pipeline & Anatomical Spec (Blender/MakeHuman) | Stage 2 | `Completed` | 65 min | ~6 min | 26k–38k (cap 55k) | ~24k (est.) | Approved |
| **3.2** | Production Character Models, Tactical Gear, UVs & PBR Materials | 3.1 | `Completed` | 90 min | ~8 min | 32k–48k (cap 68k) | ~26k (est.) | Approved |
| **3.3** | Skeletons, Rigging, Skin Weights & Deformation QA | 3.2 | `Completed` | 65 min | ~8 min | 26k–38k (cap 55k) | ~26k (est.) | Approved |
| **3.4** | Locomotion Animation Suite, State Machines & Motion Blending | 3.3 | `Completed` | 80 min | ~8 min | 28k–42k (cap 60k) | ~26k (est.) | Approved |
| **3.5** | Full-Body/Foot IK, Procedural Aiming & Motion Warping | 3.4 | `Completed` | 65 min | ~6 min | 26k–38k (cap 55k) | ~24k (est.) | Approved |
| **3.6** | Facial Animation, Hit/Death Reactions & Stage 3 Visual QA | 3.5 | `Completed` | 80 min | ~8 min | 28k–42k (cap 60k) | ~26k (est.) | Approved |

---

## Stage 4 — World & Environment

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **4.1** | Terrain Pipeline & Modular Biome Kit Foundation | Stage 3 | `Completed` | 80 min | ~8 min | 28k–42k (cap 60k) | ~26k (est.) | Approved |
| **4.2** | Production Environments (Core Biomes, Interiors & Props) | 4.1 | `Completed` | 90 min | ~9 min | 32k–48k (cap 68k) | ~31k (est.) | Approved |
| **4.3** | PBR Material Library (Material Maker / ArmorPaint / Blender) | 4.1 | `Completed` | 90 min | ~7 min | 30k–44k (cap 62k) | ~26k (est.) | Approved |
| **4.4** | Dynamic Weather, Day/Night Cycle & Atmospheric Lighting | 4.2, 4.3 | `Completed` | 80 min | ~6 min | 26k–38k (cap 56k) | ~24k (est.) | Approved |
| **4.5** | Interactive Vegetation, Footprints, Wildlife & Persistent Details | 4.4 | `Completed` | 90 min | ~8 min | 30k–45k (cap 64k) | ~29k (est.) | Approved |
| **4.6** | World Streaming, HLODs, Adaptive Quality & Stage 4 Optimization | 4.5 | `Completed` | 85 min | ~9 min | 28k–42k (cap 60k) | ~29k (est.) | Approved |

---

## Stage 5 — NPC AI & World Simulation

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **5.1** | Navigation Mesh, Dynamic Obstacles & Tactical Cover Graphs | Stage 4 | `Completed` | 85 min | ~7 min | 26k–38k (cap 56k) | ~25k (est.) | Approved |
| **5.2** | Multi-Modal Perception (Vision, Camouflage, Acoustics, Mirage/Glint) | 5.1 | `Completed` | 85 min | ~7 min | 26k–38k (cap 56k) | ~25k (est.) | Approved |
| **5.3** | Cognitive State Machine, Suspicion, Investigation & Memory | 5.2 | `Completed` | 85 min | ~9 min | 26k–38k (cap 56k) | ~29k (est.) | Approved |
| **5.4** | Patrols, Squad Coordination, Flanking & Counter-Sniper AI | 5.3 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~30k (est.) | Approved |
| **5.5** | Forensic Trace Discovery, Morale/Retreat & Living-World Reactions | 5.4 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **5.6** | AI LOD, Performance Profiling & Automated AI Validation | 5.5 | `Completed` | 85 min | ~9 min | 26k–38k (cap 56k) | ~33k (est.) | Approved |

---

## Stage 6 — Missions & Campaign

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **6.1** | Data-Driven Mission Framework, Objectives & Dynamic Outcomes | Stage 5 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **6.2** | Narrative Architecture, Briefings, Dialogue & Recon Planning | 6.1 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **6.3** | Campaign Missions, Tactical Contracts & Stealth/Survival Ops | 6.2 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **6.4** | Progression, Unlocks, Regional Persistence & Crash-Safe Save/Load | 6.3 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **6.5** | Stage 6 Campaign & Persistence End-to-End Validation | 6.4 | `Completed` | 85 min | ~9 min | 26k–38k (cap 56k) | ~33k (est.) | Approved |

---

## Stage 7 — Cinematics, Audio & Polish

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **7.1** | Cinematic Sequencer, Camera Rigs, Framing & Shot Transitions | Stage 6 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **7.2** | Bullet-Follow Camera, Slow-Motion Time Dilation & Impact Framing | 7.1 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **7.3** | Real-Time Cutscenes & Advanced Synchronized VFX | 7.2 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **7.4** | Spatial 3D Audio, Environmental Acoustics & Adaptive Music | 7.1 | `Completed` | 85 min | ~8 min | 26k–38k (cap 56k) | ~31k (est.) | Approved |
| **7.5** | Stage 7 Audio/Visual Synchronization & Cinematic Polish QA | 7.3, 7.4 | `Completed` | 85 min | ~12 min | 26k–38k (cap 56k) | ~36k (est.) | Approved |

---

## Stage 8 — UI/UX & Innovation

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **8.1** | Tactical UI Design System & Responsive Multi-Device Layouts | Stage 7 | `Completed` | 85 min | ~10 min | 26k–36k (cap 54k) | ~32k (est.) | Approved |
| **8.2** | Menus, HUD, Ballistic DOPE Overlay & Mobile Touch/Gyro Ergonomics | 8.1 | `Completed` | 85 min | ~10 min | 28k–38k (cap 56k) | ~35k (est.) | Approved |
| **8.3** | Weapon/Equipment Customization, Inventory & Mission Planning UI | 8.2 | `Completed` | 85 min | ~12 min | 26k–36k (cap 54k) | ~36k (est.) | Approved |
| **8.4** | Accessibility Suite (Colorblind, Remapping, Subtitles, Assists) | 8.2 | `Completed` | 85 min | ~12 min | 28k–38k (cap 56k) | ~35k (est.) | Approved |
| **8.5** | Replay Telemetry, Photo Mode & Innovative Feature Polish | 8.3, 8.4 | `Completed` | 85 min | ~15 min | 26k–38k (cap 56k) | ~38k (est.) | Approved |

---

## Stage 9 — Expansion (Post-Core Quality Gates)

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **9.1** | Expandable Open-World Sector Architecture & Free-Roam Operations | Stage 8 | `Completed` | 85 min | ~10 min | 26k–36k (cap 54k) | ~35k (est.) | Approved |
| **9.2** | Firing Range, Ballistic Training & Competitive Challenges | 9.1 | `Completed` | 85 min | ~10 min | 26k–36k (cap 54k) | ~34k (est.) | Approved |
| **9.3** | Scenario Editor & Modding SDK / Validation Pipeline | 9.1 | `Completed` | 85 min | ~12 min | 26k–36k (cap 54k) | ~36k (est.) | Approved |
| **9.4** | Optional Co-Op / Asynchronous Multiplayer Evaluation & Integration | 9.2, 9.3 | `Completed` | 85 min | ~12 min | 26k–38k (cap 56k) | ~36k (est.) | Approved |

---

## Stage 10 — Release

| Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Est. Tokens | Actual Tokens | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **10.1** | Full Performance, Memory, Thermal & Battery Optimization Pass | Stage 9 | `Completed` | 85 min | ~22 min | 26k–36k (cap 54k) | ~48k (est.) | Approved |
| **10.2** | Five-Platform Real-Device Validation (Win/Linux/macOS/Android/iOS) | 10.1 | `Completed` | 80 min | ~25 min | 22k–32k (cap 48k) | ~36k (est.) | Approved |
| **10.3** | Stability, Crash Recovery, Security & Accessibility Audit | 10.2 | `Completed` | 75 min | ~20 min | 22k–32k (cap 48k) | ~32k (est.) | Approved |
| **10.4** | Complete Asset Provenance, Dependency & License Audit | 10.3 | `Completed` | 65 min | ~18 min | 18k–26k (cap 42k) | ~26k (est.) | Approved |
| **10.5** | Packaging, Code Signing, Release Pipeline & Final Acceptance | 10.4 | `Completed` | 85 min | ~28 min | 24k–34k (cap 50k) | ~38k (est.) | Approved |

---

## Program E — Photorealistic & Living-World Enhancement Roadmap (Stages 11–18, Synced with `SUBPHASE_TRACKER.json`)

> **Policy:** Stages 0–10 (`v1.0.0`, `6bb37e6`) remain 100% preserved. Enhancement statuses use the strict 8-value enum (`NOT_STARTED`, `PLANNED`, `APPROVED`, `IN_PROGRESS`, `BLOCKED`, `FAILED`, `NEEDS_REVIEW`, `COMPLETED`).

| Stage | Phase | Subphase | Name | Dependencies | Status | Est. Effort | Actual Effort | Token Cap | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **11** | 11A | **11.1** | Enhancement Baseline Capture, Machine-Readable Governance & Art/World Specs | 10.5 | `COMPLETED` | `1.10 h` | `~0.85 h` | `40k` | Approved |
| **12** | 12A | **12.1** | Expanded High-Resolution PBR Material Library & Surface Weathering | 11.1 | `COMPLETED` | `2.20 h` | `~1.45 h` | `52k` | Approved |
| **12** | 12B | **12.2** | Physical Sun/Sky, Volumetric Clouds, Aerial Fog, GI Transitions & HUD Fix | 12.1 | `COMPLETED` | `2.00 h` | `~1.55 h` | `48k` | Approved |
| **12** | 12C | **12.3** | Rivers, Lakes, Wet Shorelines & Dynamic Water Shader System | 12.2 | `COMPLETED` | `1.80 h` | `~1.40 h` | `44k` | Approved |
| **13** | 13A | **13.1** | Multi-Kilometer World Partitioning, Watersheds, Distant Horizons & Biomes | 12.3 | `Completed` | `2.40 h` | `~1.75 h` | `54k` | Approved |
| **13** | 13B | **13.2** | Blender-Sculpted Cliffs, Rock Outcrops, Scree, Riverbanks & Walkable Caves | 13.1 | `Completed` | `2.40 h` | `~1.95 h` | `54k` | Approved |
| **13** | 13C | **13.3** | Triplanar Macro-Variation Terrain Shader, Async Streaming & HLOD Impostors | 13.2 | `Completed` | `2.00 h` | `~1.60 h` | `48k` | Approved |
| **14** | 14A | **14.1** | Realistic Blender Tree Species (Pine, Birch, Oak, Fallen Logs) & Wind | 13.3 | `Completed` | `2.60 h` | `~2.05 h` | `56k` | Approved |
| **14** | 14B | **14.2** | Realistic Grasses, Ferns, Bushes, Wildflowers, Moss & Ground Scatter | 14.1 | `Completed` | `2.00 h` | `~1.65 h` | `46k` | Approved |
| **14** | 14C | **14.3** | Rigged Mammals, Birds, Insects/Aquatic Life & Ecological Wildlife AI | 14.2 | `Completed` | `2.40 h` | `~1.80 h` | `54k` | Approved |
| **15** | 15A | **15.1** | Culturally Coherent Village/Industrial Architecture Kits & Walkable Interiors | 14.3 | `Completed` | `2.60 h` | `~1.95 h` | `56k` | Approved |
| **15** | 15B | **15.2** | Asphalt Highways, Mountain Dirt Tracks, Bridges, Power Lines & Signs | 15.1 | `Completed` | `2.20 h` | `~1.85 h` | `44k` | Approved |
| **15** | 15C | **15.3** | Blender Vehicles, Storytelling Props & Zero-Primitive Runtime Audit | 15.2 | `Completed` | `2.00 h` | `~1.65 h` | `36k` | Approved |
| **16** | 16A | **16.1** | High-Detail Anatomical Characters (`8k–15k` LOD0), Faces, Eyes, Hair & NPC Variation | 15.3 | `Completed` | `2.80 h` | `~2.45 h` | `45k` | Approved |
| **16** | 16B | **16.2** | High-Detail Hero Rifles (`MR-762`, `P9C`, New `S90 Whisper` `.glb`) & Optics | 16.1 | `Completed` | `2.40 h` | `~2.05 h` | `41k` | Approved |
| **16** | 16C | **16.3** | Full-Body IK Slope Adaptation, Motion Warping, Breathing & Facial Expressions | 16.2 | `Completed` | `2.20 h` | `~1.65 h` | `27k` | Approved |
| **17** | 17A | **17.1** | Daily Human Schedules, Occupations, Civilian Reactions & Ambient Traffic | 16.3 | `Completed` | `2.20 h` | `~1.60 h` | `26.5k` | Approved |
| **17** | 17B | **17.2** | Persistent Snow/Mud Footprints, Disturbed Foliage & Environmental Damage | 17.1 | `Completed` | `2.00 h` | `~1.75 h` | `29.5k` | Approved |
| **17** | 17C | **17.3** | Enhanced Bullet-Cam Framing/DOF, Establishing Shots & Spatial Audio Polish | 17.2 | `Completed` | `2.00 h` | `~1.65 h` | `27.5k` | Approved |
| **18** | 18A | **18.1** | Macro-to-Minute Before/After Visual QA & Intel Arc `130T` / Mobile Profiling | 17.3 | `Completed` | `2.00 h` | `~1.70 h` | `28.5k` | Approved |
| **18** | 18B | **18.2** | Five-Platform Export, Provenance/Security Audit & Final Release Acceptance | 18.1 | `Completed` | `1.80 h` | `~1.65 h` | `27k` | Approved |


---

## Program F — Complete Game Enhancement Program (Stages 19–24, `v3.0.0`, Synced with `SUBPHASE_TRACKER.json`)

> **Policy:** Stages 0–18 (`v2.0.0`, `e2dcad5`, `555/555` tests, `91/91` SHA-256 assets) remain 100% preserved. Full technical specs, audit scores (`52 / 100` baseline), tasks, deliverables, and acceptance criteria live in [`docs/ENHANCEMENT_PROGRAM_V3.md`](docs/ENHANCEMENT_PROGRAM_V3.md).

| Stage | Phase | Subphase | Name | Dependencies | Status | Est. Effort (Agg / Elap) | Actual Effort | Token Best / Cap | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **19** | 19A | **19.1** | Mouse Capture, Camera Reset, Binoculars + Laser Rangefinder, Scroll Zoom & Complete Weapon/Ammo HUD | 18.2 | `COMPLETED` | `2.40 h / 0.90 h` | `~1.85 h / 0.65 h` | `28k / 46k` (`~27.5k`) | Approved |
| **19** | 19B | **19.2** | Hit/Miss Combat Feedback, Live Weapon/Equipment Switching, Inventory & Target Reactions | 19.1 | `COMPLETED` | `2.30 h / 0.85 h` | `~1.80 h / 0.65 h` | `28k / 44k` (`~29.5k`) | Approved |
| **20** | 20A | **20.1** | Main Menu Launch Flow, Live Level/Mission Switcher, Briefings, Recon & Extraction Loop | 19.2 | `COMPLETED` | `2.60 h / 1.00 h` | `~2.10 h / 0.75 h` | `30k / 48k` (`~31.0k`) | Approved |
| **20** | 20B | **20.2** | Live Tactical Enemy Garrison, Perception/Suspicion HUD, Squad Coordination & Counter-Sniper Combat | 20.1 | `COMPLETED` | `2.60 h / 1.00 h` | `~2.15 h / 0.78 h` | `30k / 48k` (`~32.5k`) | Approved |
| **21** | 21A | **21.1** | Live XP, Ranks, Achievements, Unlocks, Persistent Save/Load & Mission Debrief Economy | 20.2 | `COMPLETED` | `2.25 h / 0.85 h` | `~1.90 h / 0.72 h` | `26k / 44k` (`~26.5k`) | Approved |
| **21** | 21B | **21.2** | Interactive Armory Customization, Loadout Workbench, Tactical Contracts & Branching Consequences | 21.1 | `COMPLETED` | `2.30 h / 0.90 h` | `~2.00 h / 0.75 h` | `26k / 44k` (`~27.5k`) | Approved |
| **22** | 22A | **22.1** | Photorealistic Alpine Mountain Horizons, Terrain/Proving Ground Overhaul & Volumetric Depth | 21.2 | `COMPLETED` | `2.70 h / 1.00 h` | `~2.15 h / 0.80 h` | `30k / 48k` (`~29.5k`) | Approved |
| **22** | 22B | **22.2** | Second Playable Biome Operation (`Arid Highland Canyon` / `Op Glass Watchtower`) & Dynamic World Systems | 22.1 | `COMPLETED` | `2.80 h / 1.05 h` | `~2.25 h / 0.85 h` | `30k / 48k` (`~31.5k`) | Approved |
| **23** | 23A | **23.1** | Blender 3D Binoculars/Rangefinder & Biome Assets + Live Bullet-Cam & Cutscene Integration | 22.2 | `COMPLETED` | `3.00 h / 1.10 h` | `~2.40 h / 0.90 h` | `32k / 50k` (`~34.5k`) | Approved |
| **23** | 23B | **23.2** | Interactive Keybind Remapping UI, Sensitivity/FOV/Audio/Graphics Settings & Guided Sniper Tutorial | 23.1 | `COMPLETED` | `2.40 h / 0.90 h` | `~1.95 h / 0.72 h` | `28k / 46k` (`~30.2k`) | Approved |
| **24** | 24A | **24.1** | Sustained Intel Arc `130T` Profiling, Automated E2E Gameplay Regression Suite & Macro-to-Minute Visual QA | 23.2 | `COMPLETED` | `2.30 h / 0.90 h` | `~1.85 h / 0.75 h` | `28k / 46k` (`~31.0k`) | Approved |
| **24** | 24B | **24.2** | Five-Platform `v3.0.0` Release Pipeline, Provenance/Security Audit & Final Production Acceptance | 24.1 | `COMPLETED` | `1.90 h / 0.75 h` | `~1.50 h / 0.60 h` | `26k / 42k` (`~25.0k`) | Approved |


---

## Program G — Next-Gen `v3.1.0` Enhancement Scope (Stage 25, Synced with `SUBPHASE_TRACKER.json`)

> **Policy:** Stages 0–24 (`v1.0.0`, `v2.0.0`, `v3.0.0` @ `7deb47e`, `600/600` tests, `95/95` SHA-256 assets) remain 100% preserved. Each Stage 25 subphase runs sequentially with strict single-subphase execution and explicit user approval gates.

| Stage | Phase | Subphase | Name | Dependencies | Status | Est. Effort (Agg / Elap) | Actual Effort | Token Best / Cap | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **25** | 25A | **25.1** | Photorealistic Rasterized PBR Bark, Foliage, Coastal & Terrain Texture Maps (`Blender` + Shader Detail) | 24.2 | `COMPLETED` | `2.60 h / 0.95 h` | `~2.15 h / 0.85 h` | `28k / 46k` (~29.5k) | Approved |
| **25** | 25B | **25.2** | Deeper Tactical Gear: Ghillie Concealment, Thermal/NVG Optic Mode, Ballistic Weather Meter & Field Gadgets | 25.1 | `COMPLETED` | `2.50 h / 0.95 h` | `~2.30 h / 0.90 h` | `29k / 48k` (~32.5k) | Approved |
| **25** | 25C | **25.3** | Real-Time Co-Op Spotter Networking (`ENetMultiplayerPeer` LAN/Loopback Peer Session & Live Target/DOPE Sync) | 25.2 | `COMPLETED` | `2.60 h / 0.95 h` | `~2.25 h / 0.85 h` | `30k / 48k` (~28.5k) | Approved |
| **25** | 25D | **25.4** | Third Playable Campaign Biome (`Coastal Fjord Harbor` / `Op Cold Tide`), Blender Maritime Props & `v3.1.0` Validation | 25.3 | `COMPLETED` | `3.10 h / 1.15 h` | `~2.75 h / 1.00 h` | `34k / 52k` (~36.0k) | Approved |
