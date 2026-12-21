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

---

## Program H — v3.2+ Master Enhancement & Production-Readiness Roadmap (Stages 26–35, Synced with `SUBPHASE_TRACKER.json`)

> **Policy:** Stages 0–25 (`v1.0.0`–`v3.1.0` @ `1fb8d62`, `613/613` tests, `109/109` SHA-256 assets) remain 100% preserved. Execution proceeds strictly ONE subphase at a time with pre-approved complexity/time/token budgets (`70%`/`85%`/`100%` hard controls) and explicit user approval gates. Stage 35 (Co-Op v2 & Extensible Content) executes after Stage 32 and prior to Stage 33 QA.

| Stage | Phase | Subphase | Name | Cmplx | Dependencies | Status | Est. Eng / Max Elap | Actual Effort | Est. / Max Tokens (Reserve) | Approval Gate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **26** | 26A | **P26.1** | Existing gameplay/mission gap audit | `S` | 25.4 | `COMPLETED` | `55 min / 45 min` | ~21 min / ~15 min (`~16.5k` est.) | `20k / 28k` (`+20%`) | Approved |
| **26** | 26B | **P26.2** | Advanced mission architecture | `L` | P26.1 | `COMPLETED` | `165 min / 95 min` | ~32 min / ~22 min (`~22.5k` est.) | `38k / 52k` (`+22%`) | Approved |
| **26** | 26C | **P26.3** | Multi-stage campaigns, objectives and orchestration | `M` | P26.2 | `COMPLETED` | `125 min / 75 min` | ~28 min / ~20 min (`~21.0k` est.) | `32k / 44k` (`+20%`) | Approved |
| **26** | 26D | **P26.4** | Dynamic vantage points, stealth movement and repositioning | `M` | P26.2 | `COMPLETED` | `130 min / 80 min` | ~24 min / ~17 min (`~19.5k` est.) | `33k / 46k` (`+20%`) | Approved |
| **26** | 26E | **P26.5** | Branching missions, adaptive scenarios and consequences | `L` | P26.3, P26.4 | `COMPLETED` | `160 min / 95 min` | ~25 min / ~18 min (`~20.5k` est.) | `37k / 50k` (`+22%`) | Approved |
| **26** | 26F | **P26.6** | Mission failure, checkpoints, recovery and replay | `M` | P26.2, P26.5 | `COMPLETED` | `135 min / 80 min` | ~29 min / ~21 min (`~22.0k` est.) | `34k / 46k` (`+20%`) | Approved |
| **26** | 26G | **P26.7** | Dedicated Chapter III Subarctic Fortress and Chapter IV linkage | `XL` | P26.3 | `COMPLETED` | `220 min / 120 min` | ~52 min / ~34 min (`~35.0k` est.) | `48k / 66k` (`+25%`) | Approved |
| **26** | 26H | **P26.8** | Reconnaissance drone, surveillance and intelligence database | `L` | P26.4, P26.6 | `COMPLETED` | `155 min / 90 min` | ~26 min / ~18 min (`~21.5k` est.) | `36k / 50k` (`+22%`) | Approved |
| **27** | 27A | **P27.1** | Player profile and progression architecture | `M` | P26.6 | `COMPLETED` | `110 min / 70 min` | ~26 min / ~19 min (`~20.5k` est.) | `29k / 40k` (`+20%`) | Approved |
| **27** | 27B | **P27.2** | XP, ranks, rewards, medals and achievements | `M` | P27.1 | `COMPLETED` | `115 min / 70 min` | ~22 min / ~16 min (`~19.0k` est.) | `30k / 42k` (`+20%`) | Approved |
| **27** | 27C | **P27.3** | Perks, skills and abilities | `L` | P27.1, P27.2 | `COMPLETED` | `150 min / 90 min` | ~24 min / ~17 min (`~20.0k` est.) | `36k / 50k` (`+22%`) | Approved |
| **27** | 27D | **P27.4** | Equipment economy, customization and unlocks | `L` | P27.2 | `COMPLETED` | `155 min / 90 min` | ~23 min / ~16 min (`~19.5k` est.) | `37k / 50k` (`+22%`) | Approved |
| **27** | 27E | **P27.5** | Health, injuries, lives and recovery | `L` | P26.6, P27.1 | `COMPLETED` | `160 min / 95 min` | ~26 min / ~19 min (`~21.0k` est.) | `38k / 52k` (`+22%`) | Approved |
| **27** | 27F | **P27.6** | Career statistics and persistent progression | `S` | P27.2, P27.3, P27.4, P27.5 | `COMPLETED` | `80 min / 55 min` | ~20 min / ~15 min (`~17.5k` est.) | `24k / 34k` (`+18%`) | Approved |
| **28** | 28A | **P28.1** | AI architecture and gap audit | `S` | P26.4 | `COMPLETED` | `60 min / 45 min` | ~15 min / ~10 min (`~12.0k` est.) | `21k / 30k` (`+18%`) | Approved |
| **28** | 28B | **P28.2** | Behavior trees, cognitive states and decision-making | `XL` | P28.1 | `COMPLETED` | `210 min / 115 min` | ~38 min / ~26 min (`~26.5k` est.) | `46k / 64k` (`+25%`) | Approved |
| **28** | 28C | **P28.3** | Patrols, investigation, perception and threat detection | `L` | P28.2 | `COMPLETED` | `155 min / 90 min` | ~22 min / ~16 min (`~18.5k` est.) | `36k / 50k` (`+22%`) | Approved |
| **28** | 28D | **P28.4** | Cover, flanking, squad coordination and combat | `L` | P28.2, P28.3 | `COMPLETED` | `165 min / 95 min` | ~22 min / ~15 min (`~18.0k` est.) | `38k / 52k` (`+22%`) | Approved |
| **28** | 28E | **P28.5** | Counter-sniper intelligence and adaptive tactics | `L` | P28.3, P28.4 | `COMPLETED` | `150 min / 85 min` | ~21 min / ~15 min (`~18.0k` est.) | `35k / 48k` (`+22%`) | Approved |
| **28** | 28F | **P28.6** | Inverse kinematics, animation blending, motion warping and ragdolls | `XL` | P28.2 | `COMPLETED` | `225 min / 120 min` | ~30 min / ~22 min (`~23.0k` est.) | `48k / 68k` (`+28%`) | Approved |
| **28** | 28G | **P28.7** | Navigation, AI LOD and simulation optimization | `M` | P28.4, P28.5, P28.6 | `COMPLETED` | `120 min / 75 min` | ~20 min / ~14 min (`~17.5k` est.) | `31k / 42k` (`+20%`) | Approved |
| **29** | 29A | **P29.1** | Wildlife architecture and biome-specific species | `L` | P28.7, P26.7 | `COMPLETED` | `150 min / 85 min` | ~21 min / ~15 min (`~18.0k` est.) | `35k / 48k` (`+22%`) | Approved |
| **29** | 29B | **P29.2** | Realistic locomotion and animation | `L` | P29.1 | `COMPLETED` | `165 min / 95 min` | ~22 min / ~15 min (`~18.5k` est.) | `38k / 52k` (`+22%`) | Approved |
| **29** | 29C | **P29.3** | Feeding, drinking, resting and fleeing | `M` | P29.1, P29.2 | `COMPLETED` | `125 min / 75 min` | ~19 min / ~13 min (`~17.0k` est.) | `31k / 42k` (`+20%`) | Approved |
| **29** | 29D | **P29.4** | Flocking, migration and predator-prey behavior | `M` | P29.3 | `COMPLETED` | `130 min / 80 min` | ~20 min / ~14 min (`~17.5k` est.) | `33k / 45k` (`+20%`) | Approved |
| **29** | 29E | **P29.5** | Human, wildlife and environmental interactions | `M` | P29.3, P28.3 | `COMPLETED` | `115 min / 70 min` | ~18 min / ~12 min (`~16.5k` est.) | `29k / 40k` (`+20%`) | Approved |
| **29** | 29F | **P29.6** | Ecosystem simulation optimization | `S` | P29.4, P29.5 | `COMPLETED` | `75 min / 50 min` | ~16 min / ~11 min (`~14.5k` est.) | `23k / 32k` (`+18%`) | Approved |
| **30** | 30A | **P30.1** | Asset and visual consistency audit | `S` | P29.6 | `COMPLETED` | `65 min / 50 min` | ~14 min / ~10 min (`~13.5k` est.) | `22k / 30k` (`+18%`) | Approved |
| **30** | 30B | **P30.2** | Anatomically realistic human characters | `XL` | P30.1, P28.6 | `COMPLETED` | `235 min / 125 min` | ~27 min / ~18 min (`~21.5k` est.) | `50k / 70k` (`+28%`) | Approved |
| **30** | 30C | **P30.3** | Biome, era and faction-specific clothing, weapons and equipment | `XL` | P30.2, P27.4 | `COMPLETED` | `220 min / 120 min` | ~26 min / ~17 min (`~20.5k` est.) | `47k / 66k` (`+25%`) | Approved |
| **30** | 30D | **P30.4** | Buildings, architecture and interiors | `XL` | P30.1, P26.7 | `COMPLETED` | `230 min / 125 min` | ~24 min / ~15 min (`~19.5k` est.) | `48k / 68k` (`+25%`) | Approved |
| **30** | 30E | **P30.5** | Terrain, vegetation and environmental assets | `L` | P30.1 | `COMPLETED` | `180 min / 100 min` | ~21 min / ~13 min (`~19.0k` est.) | `40k / 55k` (`+22%`) | Approved |
| **30** | 30F | **P30.6** | Character, wildlife and vehicle animations | `L` | P30.2, P29.2 | `COMPLETED` | `175 min / 100 min` | ~21 min / ~13 min (`~18.5k` est.) | `39k / 54k` (`+22%`) | Approved |
| **30** | 30G | **P30.7** | PBR materials, lighting and environmental authenticity | `L` | P30.3, P30.4, P30.5, P30.6 | `COMPLETED` | `165 min / 95 min` | ~18 min / ~12 min (`~18.0k` est.) | `37k / 52k` (`+22%`) | Approved |
| **31** | 31A | **P31.1** | CPU/GPU profiling and performance baselines | `S` | P30.7 | `COMPLETED` | `75 min / 55 min` | ~16 min / ~11 min (`~15.5k` est.) | `24k / 34k` (`+18%`) | Approved |
| **31** | 31B | **P31.2** | Hierarchical LOD and visibility management | `L` | P31.1 | `COMPLETED` | `155 min / 90 min` | ~17 min / ~11 min (`~16.5k` est.) | `36k / 50k` (`+22%`) | Approved |
| **31** | 31C | **P31.3** | Occlusion culling and draw-call optimization | `L` | P31.2 | `COMPLETED` | `160 min / 95 min` | ~18 min / ~12 min (`~17.0k` est.) | `37k / 52k` (`+22%`) | Approved |
| **31** | 31D | **P31.4** | Texture streaming and memory management | `M` | P31.1 | `COMPLETED` | `125 min / 75 min` | ~15 min / ~10 min (`~16.0k` est.) | `31k / 43k` (`+20%`) | Approved |
| **31** | 31E | **P31.5** | Baked/dynamic lighting, shadows and global illumination | `M` | P31.3 | `COMPLETED` | `130 min / 80 min` | ~14 min / ~9 min (`~15.0k` est.) | `32k / 44k` (`+20%`) | Approved |
| **31** | 31F | **P31.6** | Shader, scope, depth-of-field, NVG, thermal and post-processing optimization | `L` | P31.1, P31.5 | `COMPLETED` | `145 min / 85 min` | ~15 min / ~10 min (`~15.5k` est.) | `35k / 48k` (`+22%`) | Approved |
| **31** | 31G | **P31.7** | Object pooling and simulation scheduling | `M` | P31.1, P28.7 | `COMPLETED` | `115 min / 70 min` | ~13 min / ~8 min (`~14.5k` est.) | `29k / 40k` (`+20%`) | Approved |
| **31** | 31H | **P31.8** | Adaptive hardware-quality profiles | `M` | P31.2, P31.3, P31.4, P31.5, P31.6, P31.7 | `COMPLETED` | `120 min / 75 min` | ~18 min / ~12 min (`~16.5k` est.) | `31k / 42k` (`+20%`) | Approved |
| **32** | 32A | **P32.1** | Gameplay UI/UX audit | `XS` | P27.6, P31.8 | `COMPLETED` | `45 min / 35 min` | ~10 min / ~7 min (`~11.5k` est.) | `18k / 25k` (`+15%`) | Approved |
| **32** | 32B | **P32.2** | Weapon handling and combat feedback | `M` | P32.1, P27.5 | `COMPLETED` | `125 min / 75 min` | ~15 min / ~10 min (`~15.5k` est.) | `31k / 42k` (`+20%`) | Approved |
| **32** | 32C | **P32.3** | Spatial audio and environmental acoustics | `L` | P30.4, P32.1 | `COMPLETED` | `145 min / 85 min` | ~13 min / ~8 min (`~14.5k` est.) | `35k / 48k` (`+22%`) | Approved |
| **32** | 32D | **P32.4** | Cinematics, transitions and presentation | `M` | P30.6, P32.3 | `COMPLETED` | `120 min / 75 min` | ~12 min / ~8 min (`~14.0k` est.) | `30k / 42k` (`+20%`) | Approved |
| **32** | 32E | **P32.5** | Mission briefings and debriefings | `M` | P26.5, P27.2, P32.1 | `COMPLETED` | `115 min / 70 min` | ~12 min / ~8 min (`~14.0k` est.) | `29k / 40k` (`+20%`) | Approved |
| **32** | 32F | **P32.6** | Accessibility, controls and responsive layouts | `M` | P32.1, P32.5 | `COMPLETED` | `115 min / 70 min` | ~12 min / ~8 min (`~14.0k` est.) | `29k / 40k` (`+20%`) | Approved |
| **32** | 32G | **P32.7** | Immersion and gameplay polish | `M` | P32.2, P32.3, P32.4, P32.5, P32.6 | `COMPLETED` | `110 min / 65 min` | ~11 min / ~7 min (`~13.5k` est.) | `28k / 38k` (`+20%`) | Approved |
| **35** | 35A | **P35.1** | Co-Op Spotter v2 (3D avatar, synced weather/wind, ping wheel) | `L` | P32.7, P28.6 | `COMPLETED` | `155 min / 90 min` | ~15 min / ~10 min (`~18.0k` est.) | `36k / 50k` (`+22%`) | Approved |
| **35** | 35B | **P35.2** | Data-driven mission variations, replay modifiers and extensible content SDK | `M` | P26.5, P32.7 | `COMPLETED` | `125 min / 75 min` | ~14 min / ~9 min (`~16.0k` est.) | `31k / 43k` (`+20%`) | Approved |
| **33** | 33A | **P33.1** | Functional and regression testing | `M` | P35.1, P35.2 | `COMPLETED` | `120 min / 75 min` | ~11 min / ~7 min (`~14.0k` est.) | `30k / 42k` (`+20%`) | Approved |
| **33** | 33B | **P33.2** | Ballistics, collision and physics validation | `M` | P33.1 | `COMPLETED` | `110 min / 65 min` | ~11 min / ~7 min (`~13.5k` est.) | `28k / 38k` (`+20%`) | Approved |
| **33** | 33C | **P33.3** | AI, animation and navigation validation | `M` | P33.1 | `COMPLETED` | `115 min / 70 min` | ~15 min / ~10 min (`~17.0k` est.) | `29k / 40k` (`+20%`) | Approved |
| **33** | 33D | **P33.4** | Gameplay, progression and persistence validation | `M` | P33.1 | `COMPLETED` | `105 min / 65 min` | ~14 min / ~9 min (`~16.0k` est.) | `27k / 38k` (`+20%`) | Approved |
| **33** | 33E | **P33.5** | Memory leaks, crashes and long-duration stability | `L` | P33.2, P33.3, P33.4 | `COMPLETED` | `145 min / 90 min` | ~18 min / ~12 min (`~21.0k` est.) | `33k / 46k` (`+22%`) | Approved |
| **33** | 33F | **P33.6** | Performance and hardware validation | `L` | P33.5 | `COMPLETED` | `140 min / 85 min` | ~12 min / ~8 min (`~15.0k` est.) | `33k / 45k` (`+22%`) | Approved |
| **33** | 33G | **P33.7** | Security, multiplayer and edge-case testing | `M` | P33.1, P35.1 | `COMPLETED` | `110 min / 70 min` | ~12 min / ~8 min (`~14.5k` est.) | `28k / 38k` (`+20%`) | Approved |
| **33** | 33H | **P33.8** | Final acceptance and defect closure | `M` | P33.2, P33.3, P33.4, P33.5, P33.6, P33.7 | `COMPLETED` | `105 min / 65 min` | ~8 min / ~5 min (`~11.0k` est.) | `27k / 38k` (`+20%`) | Approved |
| **34** | 34A | **P34.1** | Build pipeline audit | `S` | P33.8 | `COMPLETED` | `65 min / 45 min` | ~8 min / ~5 min (`~11.0k` est.) | `21k / 30k` (`+18%`) | Approved |
| **34** | 34B | **P34.2** | Windows/Linux validation | `M` | P34.1 | `COMPLETED` | `110 min / 70 min` | ~12 min / ~8 min (`~14.0k` est.) | `28k / 38k` (`+20%`) | Approved |
| **34** | 34C | **P34.3** | macOS validation | `M` | P34.1 | `COMPLETED` | `95 min / 60 min` | ~7 min / ~4 min (`~9.5k` est.) | `25k / 35k` (`+20%`) | Approved |
| **34** | 34D | **P34.4** | Android validation | `M` | P34.1 | `COMPLETED` | `100 min / 65 min` | ~6 min / ~3 min (`~8.5k` est.) | `26k / 36k` (`+20%`) | Approved |
| **34** | 34E | **P34.5** | iOS validation | `M` | P34.1 | `COMPLETED` | `95 min / 60 min` | ~6 min / ~3 min (`~8.5k` est.) | `25k / 35k` (`+20%`) | Approved |
| **34** | 34F | **P34.6** | GitHub Actions, independent platform artifacts and selective builds | `M` | P34.2, P34.3, P34.4, P34.5 | `COMPLETED` | `110 min / 70 min` | ~7 min / ~4 min (`~9.5k` est.) | `28k / 38k` (`+20%`) | Approved |
| **34** | 34G | **P34.7** | Signing, packaging, manifests and release documentation | `M` | P34.6 | `COMPLETED` | `105 min / 65 min` | ~9 min / ~6 min (`~12.0k` est.) | `27k / 38k` (`+20%`) | Approved |
