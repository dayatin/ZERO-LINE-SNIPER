# ZERO LINE — Master Subphase Tracker

- **Project:** *Zero Line* (Original Cross-Platform Tactical Sniper Game)
- **Last Updated:** 2026-12-08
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
| **10.5** | Packaging, Code Signing, Release Pipeline & Final Acceptance | 10.4 | `Completed` | 85 min | ~28 min | 24k–34k (cap 50k) | ~38k (est.) | Pending Final User Acceptance |
