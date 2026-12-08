---
description: Root engineering constitution and non-negotiable governance rules for Zero Line.
---

# ZERO LINE — Workspace Agent Constitution

This repository builds **Zero Line**, an original, realistic, cross-platform tactical sniper game on **Godot `4.7.2-stable`** targeting **Windows, Linux, macOS, Android, and iOS**.

## Non-Negotiable Rules

1. **Zero Fake or Placeholder Production Features:** Never ship mocked, stubbed, hardcoded, or nonfunctional production features, buttons, or assets. Every completed feature requires real code/assets, integration, passing tests, documentation, and verifiable evidence.
2. **Single-Subphase Execution & Hard Approval Gate:** Execute **exactly ONE subphase** at a time per `SUBPHASE_TRACKER.md`. State plan, separate effort estimates, token estimate/ceiling, and acceptance criteria before execution. After completing and validating a subphase, **STOP and wait for explicit user approval** before starting the next subphase.
3. **Append-Only Ledgers:** `TODO.md` and `CHANGELOG.md` are **strictly append-only**. Never erase, delete, or rewrite historical entries.
4. **Five-Platform Parity:** Keep all gameplay/simulation code platform-agnostic under `game/` and isolate OS/hardware differences behind `game/platform/{windows,linux,macos,android,ios}/`. Never claim a platform is production-ready from compilation alone.
5. **Blender-First Editable 3D Pipeline:** All production 3D assets must have editable source files in `art-source/`, pass Visual QA renders and automated geometry/UV/rig checks, export cleanly to `assets/`, and be registered in `assets/PROVENANCE.json`. Never substitute primitive blockouts or 2D AI images for 3D game assets.
6. **Hardware-Conscious Workstation Baseline:** All local workflows must run cleanly on **Windows 11, 16 GB RAM, Intel Core Ultra 5 225H, Intel Arc 130T integrated GPU** without assuming a discrete GPU.
7. **Zero Secrets & Strict Licensing:** Never commit secrets, `.env`, keystores, or signing certificates. Runtime code/libraries must use App Store–compatible permissive licenses (MIT/Apache-2.0/BSD/Zlib/CC0).
8. **Orchestrator Authority:** The Chief AI Orchestrator / Game Architect owns architecture (`docs/ARCHITECTURE.md`), ADRs (`docs/DECISIONS.md`), parallel delegation contracts (`.agent/workflows/`), integration, and final acceptance.
