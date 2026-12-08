# ZERO LINE

An original, realistic, cross-platform tactical sniper game built with **Godot `4.7.2-stable`** and an open-source-first **Blender** 3D production pipeline targeting **Windows, Linux, macOS, Android, and iOS**.

---

## Repository Structure

| Directory | Purpose |
| --- | --- |
| `.agent/` | Native Antigravity specialist agents, rules, skills, workflows, and task contracts (Stage 0.5). |
| `.github/workflows/` | GitHub Actions CI/CD pipelines & `workflow_dispatch` 5-platform build matrix (Stage 0.6). |
| `docs/` | Master project specifications, architecture, GDD, Art Bible, testing, performance, security, and guides. |
| `game/` | Shared platform-agnostic Godot 4 core (`core/`, `ballistics/`, `weapons/`, `characters/`, `animation/`, `gameplay/`, `ai/`, `world/`, `missions/`, `cinematics/`, `audio/`, `ui/`, `data/`) and 5-platform adapters (`platform/`). |
| `assets/` | Exported, game-ready production assets (`.glb`, ORM/Normal PBR textures, animations, audio, VFX) + `PROVENANCE.json`. |
| `art-source/` | Editable master source files (`.blend`, `.kra`, `.ptex`, `.arm`, raw `.wav`). |
| `tools/` | Asset automation, Blender Python scripts, import/export helpers, and repository/QA validators. |
| `tests/` | Automated `unit`, `integration`, `gameplay`, `asset`, `platform`, and `performance` test suites. |
| `scripts/` | Local build, packaging, checksum, and validation automation scripts. |
| `poc/` | Isolated Stage 0.2 vertical-slice engine evaluation POC (`poc/godot4-sniper-slice/`). |

---

## Master Documentation Index

- **Governance & Tracking:** [SUBPHASE_TRACKER.md](SUBPHASE_TRACKER.md) · [TODO.md](TODO.md) · [CHANGELOG.md](CHANGELOG.md) · [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)
- **Vision & Specs:** [REQUIREMENTS.md](docs/REQUIREMENTS.md) · [GAME_DESIGN_DOCUMENT.md](docs/GAME_DESIGN_DOCUMENT.md) · [ART_BIBLE.md](docs/ART_BIBLE.md) · [MODDING_SDK.md](docs/MODDING_SDK.md)
- **Architecture & Tech:** [ARCHITECTURE.md](docs/ARCHITECTURE.md) · [TECH_STACK.md](docs/TECH_STACK.md) · [ENGINE_EVALUATION.md](docs/ENGINE_EVALUATION.md) · [DECISIONS.md](docs/DECISIONS.md) · [RISKS.md](docs/RISKS.md)
- **Engineering, Audits & Release:** [CODEBASE_GUIDE.md](docs/CODEBASE_GUIDE.md) · [TEST_STRATEGY.md](docs/TEST_STRATEGY.md) · [PERFORMANCE.md](docs/PERFORMANCE.md) · [PLATFORM_VALIDATION.md](docs/PLATFORM_VALIDATION.md) · [SECURITY.md](docs/SECURITY.md) · [SECURITY_ACCESSIBILITY_AUDIT.md](docs/SECURITY_ACCESSIBILITY_AUDIT.md) · [PROVENANCE_AND_LICENSES.md](docs/PROVENANCE_AND_LICENSES.md) · [SIGNING_AND_RELEASE.md](docs/SIGNING_AND_RELEASE.md) · [FINAL_ACCEPTANCE.md](docs/FINAL_ACCEPTANCE.md) · [USER_GUIDE.md](docs/USER_GUIDE.md) · [RELEASE_NOTES.md](docs/RELEASE_NOTES.md)

---

## Quick Validation & v1.0.0 Release Pipeline

```powershell
python tools/validate_repo.py
python tools/audit_security_licenses.py
python tools/audit_provenance_and_deps.py
python tests/asset/test_asset_pipeline.py
.\scripts\release_pipeline.ps1
```
