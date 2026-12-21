# Zero Line v3.2+ — Build Pipeline & Release Readiness Audit (`P34.1`)

**Subphase:** `P34.1` (Stage 34 Opener)  
**Date:** 2026-12-21  
**Skill Applied:** [`.agent/skills/multiplatform-export-qa/SKILL.md`](file:///h:/sniper/.agent/skills/multiplatform-export-qa/SKILL.md)

---

## 1. Verified Prerequisites (Local Windows 11 Workstation)
| Check | Status | Details |
| --- | --- | --- |
| Godot `4.7.2.stable` export templates | **PASS** | All `35` template files present in `%APPDATA%\Godot\export_templates\4.7.2.stable` |
| Five-platform presets (`game/export_presets.cfg`) | **PASS** | `Windows Desktop`, `Linux`, `macOS`, `Android`, `iOS` configured (`exclude_filter="build/*"`, `script_export_mode=2`) |
| Texture VRAM compression (`game/project.godot`) | **PASS** | `import_s3tc_bptc=true` and `import_etc2_astc=true` enabled |
| Release tooling scripts | **PASS** | `scripts/package_artifact.py`, `scripts/release_pipeline.ps1`, `tools/verify_release_manifest.py` present |
| Secrets / credentials hygiene | **PASS** | `0` secrets, keystores, or `export_credentials.cfg` tracked |

---

## 2. Prioritized Pipeline Findings & Remediation Targets

| ID | Location | Finding | Severity | Target Subphase |
| --- | --- | --- | --- | --- |
| `REL-34-01` | `.github/workflows/build-multiplatform.yml:199-214` | **Nested-ZIP violation:** `build-macos` exports `dist/macos/ZeroLine-macOS-universal.zip` and uploads `dist/macos/` via `actions/upload-artifact@v4`, creating a ZIP-inside-ZIP (violates Section 10). Fix by unpacking `ZeroLine.app` and removing the inner `.zip` before upload (or uploading unpacked `.app` bundle). | **High** | **`P34.6`** |
| `REL-34-02` | `.github/workflows/build-multiplatform.yml:50,115,172,218,269` | **Tag-push trigger bug:** `on.push.tags: ["v*"]` invokes jobs guarded by `if: ${{ inputs.target == 'all' || ... }}`. On tag pushes `inputs.target` is empty, so **0 of 5 build jobs run**. Fix with `github.event_name == 'push' || inputs.target == 'all' || inputs.target == '<target>'`. | **Medium** | **`P34.6`** |
| `REL-34-03` | `scripts/release_pipeline.ps1:3-4` | Outdated defaults: `$ReleaseVersion = "3.0.0"` and `$ExpectedTestCount = 600`. Update defaults to `"3.2.0"` and `1100`. | **Low** | **`P34.7`** |
| `REL-34-04` | Local environment / Git remote | `git remote -v` is currently empty (no GitHub remote configured); `ANDROID_HOME`/`ANDROID_SDK_ROOT` and `java`/`javac` are absent locally; macOS Metal, Android handset, iOS Xcode, and signing secrets remain external CI/release gates. | **Info / External** | **`P34.4`–`P34.7`** |

---

## 3. Stage 34 Execution Plan (`P34.2`–`P34.7`)
- **`P34.2`:** Export & validate standalone Windows `ZeroLine.exe` (`--smoke-boot`, `Forward Mobile`, `--run-tests`) and Linux `ZeroLine.x86_64` (WSL2/Podman headless ELF check if available).
- **`P34.3`:** Export & validate macOS universal artifact pack (unsigned; note Apple Silicon/Metal runtime requires macOS runner/hardware).
- **`P34.4`:** Export & validate Android ARM64 `.pck`/preset (unsigned; APK compile/device runtime requires OpenJDK 17 + Android SDK/device).
- **`P34.5`:** Export & validate iOS ARM64 `.pck`/preset (unsigned; Xcode archive/IPA requires macOS runner + Apple signing).
- **`P34.6`:** Fix `REL-34-01` (macOS nested ZIP) & `REL-34-02` (tag-push trigger condition) in `.github/workflows/build-multiplatform.yml` and validate YAML cleanly.
- **`P34.7`:** Update `scripts/release_pipeline.ps1` (`REL-34-03`), generate verified `SHA256SUMS.txt` & release manifests, and publish `docs/RELEASE_READINESS.md`.
