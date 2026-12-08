---
name: multiplatform-export-qa
description: >-
  Use this skill when configuring Godot 4 export presets, generating standalone
  five-platform builds (Windows, Linux, macOS, Android, iOS), computing SHA-256
  checksums, or verifying unsigned vs. signed release readiness.
---

# Five-Platform Export & QA Runbook

## Prerequisites
- Godot `4.7.2-stable` export templates installed in `%APPDATA%\Godot\export_templates\4.7.2.stable` (35 files).
- `textures/vram_compression/import_etc2_astc=true` enabled in `project.godot` (mandatory for macOS Universal/ARM64, Android, and iOS).

## Steps
1. Verify all 5 presets exist in `export_presets.cfg` (`Windows Desktop`, `Linux`, `macOS`, `Android`, `iOS`).
2. Export independent per-platform artifacts (never nested all-platform ZIPs):
   - Windows x86_64: `--export-release "Windows Desktop"` + run standalone `.exe` locally.
   - Linux x86_64: `--export-release "Linux"` (runtime verified on Linux CI/host).
   - macOS universal: `--export-release "macOS"` (runtime verified on macOS CI/Apple Silicon).
   - Android ARM64: `--export-release "Android"` (requires OpenJDK 17 + Android SDK in CI/host).
   - iOS ARM64: macOS runner + Xcode (`unsigned` validation/simulator vs. `signed` distribution via encrypted GitHub Secrets).
3. Generate `SHA256SUMS.txt` and build metadata JSON for every artifact.
4. Confirm zero secrets or `export_credentials.cfg` are staged (`python tools/validate_repo.py`).
