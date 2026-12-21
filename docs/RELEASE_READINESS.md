# Zero Line `v3.2.0` — Release Readiness Report (`P34.7`)

**Version:** `3.2.0`  
**Engine:** Godot `4.7.2-stable` | **Art Toolchain:** Blender `4.5.10 LTS`  
**Date:** 2026-12-21  
**Program Status:** **`66 / 66` v3.2+ Master Enhancement subphases complete** (`Stages 26–35`)  
**Signing Status:** `unsigned-validation` *(production store signing credentials intentionally absent from repository)*

---

## 1. Verified Local & Containerized Deliverables (`dist/release-v3.2.0/`)

All five standalone platform bundles passed cryptographic SHA-256 verification via [`tools/verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py) against top-level `dist/release-v3.2.0/release-manifest.json`.

| Platform | Primary Artifact | `.pck` Bytes | Verified Locally | External Gate Remaining |
| --- | --- | ---: | --- | --- |
| **Windows (`x86_64`)** | `ZeroLine.exe` (`109,127,680` B) | `70,902,804` | GPU `--smoke-boot` (`Forward+` & `Forward Mobile` `exit 0`), standalone `--run-tests` (`exit 0`), SHA-256 manifest | Code-signing certificate (Authenticode) |
| **Linux (`x86_64`, ELF64)** | `ZeroLine.x86_64` (`73,519,416` B) | `70,902,804` | Podman `debian:bookworm-slim` headless **`Passed=1100 Failed=0`** (`exit 0`, zero leaks), SHA-256 manifest | Bare-metal Linux GPU / desktop GUI |
| **macOS (`universal`)** | `ZeroLine-macOS-universal.zip` (`129,722,359` B; `Zero Line.app` verified, CI unpacked non-nested) | `70,902,804` | Bundle structure (`Info.plist`, `MacOS/Zero Line`, `Resources/Zero Line.pck`), SHA-256 manifest | macOS Apple Silicon/Metal runtime, Developer ID signing & notarization |
| **Android (`arm64-v8a`)** | `ZeroLine-arm64.pck` | `70,902,804` | Pack export, `arm64-v8a=true`, `ETC2/ASTC=true`, SHA-256 manifest | OpenJDK 17 / Android SDK APK compile, physical handset QA & keystore signing |
| **iOS (`arm64`)** | `ZeroLine-ios.pck` | `70,902,852` | Pack export, `arm64=true`, `ETC2/ASTC=true`, `ResponsiveSafeContainer`, SHA-256 manifest | macOS Xcode archive/IPA, Apple signing/provisioning & physical iOS device QA |

*Every bundle includes `LICENSE`, `THIRD_PARTY_NOTICES.md`, `SHA256SUMS.txt`, and `build-metadata.json`.*

---

## 2. Quality, Performance & Governance Sign-Off Summary
- **Automated test suite (`P33.1`–`P33.8`):** `172` registered suites (`0` orphans) — **`Passed=1100 Failed=0`** (`exit 0`, zero leaks); `100/100` (`100.0%`) critical subsystem classes directly referenced.
- **Defects:** **`0` open `P0`/`P1` defects.** All `AUD-30-*`, `PERF-31-01/03`, `UX-32-01`–`06`, `SEC-33-01`, `REL-34-01`–`03` resolved; `NAV-33-01` mitigated (`4 → 2` non-fatal overlapping-collider warnings); `PERF-31-02` characterized (constant `7`-RID Vulkan exit warning, `0.0 MB` VRAM / `0` ObjectDB / `0` orphan growth across `12` biome switches).
- **Intel Arc `130T` Uncapped Vulkan Telemetry (`P33.6`, `--no-vsync`):**
  - `Forward+`: **`113.8 avg FPS`** (`18.3` 1% low, `7.0` 0.1% low, `15.05 ms` p99, `199.8 MB` peak RAM, `935.8 MB` peak VRAM).
  - `Forward Mobile`: **`181.2 avg FPS`** (`32.1` 1% low, `7.7` 0.1% low, `10.09 ms` p99, `175.8 MB` peak RAM, `535.4 MB` peak VRAM).
- **3D Assets & Security:** `126/126` SHA-256 verified assets (`94,310,462` B), `0` secrets across `806` scanned text files, `0` third-party game addons.
- **GitHub Actions CI ([`.github/workflows/build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml)):** `REL-34-01` (macOS non-nested `.app` bundle via `ditto -x -k`) and `REL-34-02` (`v*` tag-push trigger guard) fixed and `yaml.safe_load`-verified.

---

## 3. External Steps Required for Public Store Distribution
1. **Configure Git Remote & Push:** `git remote -v` is currently empty; add the GitHub remote and push commits/tag `v3.2.0` to trigger all 5 independent CI build jobs.
2. **Execute CI Runtime / Physical Hardware Checks:** Bare-metal Linux GPU, macOS Apple Silicon/Metal, physical Android handset, and physical iOS device testing.
3. **Provision Signing Secrets (Never Commit):**
   - Windows: Authenticode `.pfx` certificate.
   - macOS / iOS: Apple Developer ID / Distribution certificates, notarization credentials, and provisioning profiles.
   - Android: Release keystore (`ANDROID_KEYSTORE_*` GitHub Secrets) for signed `.aab`/`.apk`.

---

## 4. Authoritative References
- Testing & Defect Closure: [`TESTING.md`](file:///h:/sniper/docs/TESTING.md)
- Performance & Soak Telemetry: [`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md)
- Build Pipeline Audit: [`BUILD_PIPELINE_AUDIT_V3_2.md`](file:///h:/sniper/docs/BUILD_PIPELINE_AUDIT_V3_2.md)
- Content SDK v2 Spec: [`CONTENT_SDK_V2.md`](file:///h:/sniper/docs/CONTENT_SDK_V2.md)
- Master Tracker: [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md) & [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json)
