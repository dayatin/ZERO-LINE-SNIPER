# ZERO LINE — Antigravity Multi-Agent Specialist Roster

All 16 specialist roles are governed by `AGENTS.md`, `.agent/rules/*.md`, and `.agent/workflows/TASK_CONTRACT_TEMPLATE.md`. Only the **Chief AI Orchestrator** may modify shared governance/architecture files or coordinate parallel specialist delegation.

| # | Role ID | Title | Primary Owned Paths |
| --- | --- | --- | --- |
| 1 | `chief-orchestrator` | Chief AI Orchestrator / Game Architect | `AGENTS.md`, `SUBPHASE_TRACKER.md`, `TODO.md`, `CHANGELOG.md`, `docs/ARCHITECTURE.md`, `docs/DECISIONS.md`, `docs/RISKS.md`, `game/core/` |
| 2 | `gameplay-engine-engineer` | Gameplay & C++/Engine Engineer | `game/gameplay/`, `game/ballistics/`, `game/weapons/`, `game/missions/`, `game/platform/`, `native/` |
| 3 | `graphics-rendering-engineer` | Graphics / Rendering Engineer | `game/world/shaders/`, `game/platform/*/quality*`, `docs/PERFORMANCE.md` (rendering sections) |
| 4 | `character-artist-3d` | 3D Character Artist | `art-source/characters/`, `assets/characters/` |
| 5 | `environment-artist` | Environment Artist | `art-source/environments/`, `art-source/props/`, `assets/environments/`, `assets/props/`, `game/world/` |
| 6 | `material-texture-artist` | Material / Texture Artist | `art-source/materials/`, `assets/materials/`, `assets/textures/` |
| 7 | `rigging-animation-specialist` | Rigging / Animation Specialist | `art-source/characters/rigs/`, `assets/animations/`, `game/animation/` |
| 8 | `cinematic-camera-director` | Cinematic / Camera Director | `game/cinematics/` |
| 9 | `npc-ai-simulation-engineer` | NPC AI / World Simulation Engineer | `game/ai/`, `game/world/simulation/` |
| 10 | `ui-ux-designer` | UI / UX Designer | `game/ui/` |
| 11 | `audio-vfx-specialist` | Audio / VFX Specialist | `art-source/audio/`, `assets/audio/`, `assets/vfx/`, `game/audio/` |
| 12 | `technical-artist-pipeline` | Technical Artist / Asset Pipeline Engineer | `tools/blender/`, `tools/asset*`, `assets/PROVENANCE.json`, `tests/asset/` |
| 13 | `build-release-engineer` | Build / Release Engineer | `.github/workflows/`, `scripts/`, `export_presets.cfg` |
| 14 | `qa-performance-engineer` | QA / Performance Engineer | `tests/unit/`, `tests/integration/`, `tests/gameplay/`, `tests/platform/`, `tests/performance/` |
| 15 | `security-licensing-engineer` | Security / Dependency / Licensing Engineer | `docs/SECURITY.md`, `tools/audit*`, license & secret checks |
| 16 | `documentation-agent` | Documentation Agent | `README.md`, `docs/USER_GUIDE.md`, `docs/CODEBASE_GUIDE.md`, `docs/RELEASE_NOTES.md` |
