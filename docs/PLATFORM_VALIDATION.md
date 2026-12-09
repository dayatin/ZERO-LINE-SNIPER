# ZERO LINE — Five-Platform Validation & Device Matrix

- **Document ID:** `DOC-PLT-001`
- **Version:** `3.0.0`
- **Last Updated:** `2026-12-09`
- **Subphase:** `24.2 — Five-Platform Real-Device & Export Validation (Win/Linux/macOS/Android/iOS)`
- **Traceability:** `REQ-XPL-001`–`005`, `REQ-PRF-001`–`005`, `ADR-006`, `ADR-007`

---

## 1. Platform Adapter & Engine Contract Parity

All gameplay, ballistics, UI responsiveness, and AI simulation code resides under `game/` with zero platform branches outside [`PlatformFactory`](file:///h:/sniper/game/platform/platform_factory.gd) and [`game/platform/`](file:///h:/sniper/game/platform/contracts/platform_adapter_base.gd):

| Target OS | Adapter Class | Form Factor | Renderer / API | Touch / Gyro | Safe Area | Landscape Lock |
| --- | --- | --- | --- | --- | --- | --- |
| **Windows (`x86_64`)** | `WindowsPlatformAdapter` | `desktop` | `forward_plus` / `vulkan_d3d12` | `false` / `false` | `false` | `landscape` |
| **Linux (`x86_64`)** | `LinuxPlatformAdapter` | `desktop` | `forward_plus` / `vulkan` | `false` / `false` | `false` | `landscape` |
| **macOS (`universal`)** | `MacosPlatformAdapter` | `desktop` | `forward_plus` / `metal_moltenvk` | `false` / `false` | `false` | `landscape` |
| **Android (`arm64-v8a`)** | `AndroidPlatformAdapter` | `mobile` | `mobile` / `vulkan_mobile` | `true` / `true` | `true` | `landscape` |
| **iOS (`arm64`)** | `IosPlatformAdapter` | `mobile` | `mobile` / `metal_mobile` | `true` / `true` | `true` | `landscape` |

Verified `ProjectSettings` invariants in [`project.godot`](file:///h:/sniper/game/project.godot):
- `textures/vram_compression/import_s3tc_bptc=true` (Windows / Linux / macOS desktop textures)
- `textures/vram_compression/import_etc2_astc=true` (macOS Apple Silicon / Android / iOS textures)
- `renderer/rendering_method="forward_plus"` & `renderer/rendering_method.mobile="mobile"`
- `window/handheld/orientation=0` (landscape default across mobile devices)

---

## 2. Subphase 10.2 Honest Validation Status (Verified vs. External Hardware Pending)

Per Governance Rule 4 (`AGENTS.md`), compilation alone does not claim production readiness. Below is the exact runtime verification state observed on `2026-12-08`:

| Platform | Export Artifact | Standalone Binary Runtime | GPU / Hardware Status | Signing Status | Overall Validation State |
| --- | --- | --- | --- | --- | --- |
| **Windows (`x86_64`)** | `dist/stage10_2/windows/ZeroLine.exe` (`109.1 MB`) + `.pck` (`6.06 MB`) | **Verified Real Runtime:** `-- --run-tests --tests-root=...` **`Passed=264 Failed=0`** | **Verified Real Physical Hardware:** `Intel(R) Arc(TM) 130T GPU (8GB)` (`Vulkan 1.4.325` `Forward+` + `Forward Mobile` GUI smoke + Stage 10.1 `450.1 FPS` uncapped / `146` mobile draw calls) | `unsigned-validation` | **REAL-DEVICE PASSED (Hardware GPU + Runtime)** |
| **Linux (`x86_64`)** | `dist/stage10_2/linux/ZeroLine.x86_64` (`73.5 MB`) + `.pck` (`6.06 MB`) | **Verified Real ELF Execution:** Ran inside `debian:bookworm-slim` (`Linux 6.18.33.2 WSL2`), `ldd` clean, `-- --smoke-boot` OK, `-- --run-tests --tests-root=...` **`Passed=264 Failed=0`** | **GUI Vulkan Desktop Host Pending:** Headless simulation/ELF ABI passed on Linux kernel; physical Linux X11/Wayland GPU driver pass requires bare-metal/CI GPU runner | `unsigned-validation` | **LINUX ELF HEADLESS PASSED / GUI GPU PENDING** |
| **macOS (`universal`)** | `dist/stage10_2/macos/ZeroLine.zip` (`65.5 MB`) (`ZeroLine.app` verified inside archive) | **Pending External Mac Host** | **Pending Physical Apple Silicon / Intel Mac (`macos-latest` CI runner + Metal GPU)** | `unsigned-validation` | **EXPORT & CONTRACT VERIFIED / REAL HARDWARE PENDING** |
| **Android (`arm64-v8a`)** | `dist/stage10_2/android/ZeroLine.pck` (`6.06 MB`) | **Pending External Android SDK / Device** | **Emulated Renderer Verified (`Forward Mobile` + `TouchControlsOverlay` notched safe-area tests passed); full `.apk` build & physical Android handset run pending Android SDK/OpenJDK 17/`adb` device** | `unsigned-validation` | **PACK & CONTRACT VERIFIED / APK & DEVICE PENDING** |
| **iOS (`arm64`)** | `dist/stage10_2/ios/ZeroLine.pck` (`6.06 MB`) | **Pending External macOS + Xcode / iPhone** | **Contract & Safe-Area Verified (asymmetric Dynamic Island right-notch UI clamping + Metal Mobile tier ceilings verified in tests); Xcode project & physical iOS device run pending Apple host** | `unsigned-validation` | **PACK & CONTRACT VERIFIED / XCODE & DEVICE PENDING** |

---

## 3. External Device & CI Execution Checklist (macOS / Android / iOS / Linux Desktop GPU)

When attaching a GitHub remote or running on target physical hosts:
1. **GitHub Actions CI Matrix:** Trigger [`.github/workflows/build-multiplatform.yml`](file:///h:/sniper/.github/workflows/build-multiplatform.yml) (`workflow_dispatch`, `target: all`, `configuration: release`) to build and verify `Windows`, `Linux` (`-- --smoke-boot` + `-- --run-tests --tests-root="$PWD"`), `macOS Universal` (`macos-latest`), `Android ARM64 APK` (OpenJDK 17 + Android SDK), and `iOS ARM64` (`macos-latest` + `xcodebuild`).
2. **Android Physical Device Check (`adb`):**
   ```powershell
   adb install -r dist/android/ZeroLine-arm64.apk
   adb shell am start -n com.zeroline.game/com.godot.game.GodotApp
   adb logcat -s godot
   ```
   Verify landscape orientation lock, virtual thumbstick + pinch zoom + gyro ADS, notched safe areas, and `30–60 FPS` mobile thermal throttling without memory warnings.
3. **macOS & iOS Physical Device Check:**
   - **macOS:** Extract `ZeroLine-macOS-universal.zip`, run `./ZeroLine.app/Contents/MacOS/ZeroLine -- --smoke-boot`, verify Retina HiDPI scaling (`2.0x`), Metal rendering, and `KB+M`/controller input.
   - **iOS:** Open Godot-exported `.xcodeproj` in Xcode on macOS, archive & deploy to iPhone/iPad, and verify Dynamic Island safe margins, Metal Mobile `<= 250` draw calls, and background/resume audio muting.


---

## 4. Subphase 18.2 (`v2.0.0`) Five-Platform Release Validation Snapshot (`2026-12-09`)

Executed reproducible 7-step release pipeline (`scripts/release_pipeline.ps1 -ReleaseVersion 2.0.0`) into [`dist/release-v2.0.0/`](file:///h:/sniper/dist/release-v2.0.0/release-manifest.json):

| Platform | Export Artifact | Standalone Binary Runtime | GPU / Hardware Status | Signing Status | Overall Validation State |
| --- | --- | --- | --- | --- | --- |
| **Windows (`x86_64`)** | `dist/release-v2.0.0/windows/ZeroLine.exe` (`109,127,680` B) + `.pck` (`45,111,916` B) | **Verified Real Runtime:** `-- --run-tests --tests-root=h:/sniper` **`Passed=555 Failed=0`** | **Verified Real Physical Hardware:** `Intel(R) Arc(TM) 130T GPU (8GB)` (`Forward+` & `Forward Mobile` GUI smoke + **`106.8 FPS`** uncapped / `47–212` mobile draw calls) | `unsigned-validation` | **REAL-DEVICE PASSED (`v2.0.0` Hardware + 555 Tests)** |
| **Linux (`x86_64`)** | `dist/release-v2.0.0/linux/ZeroLine.x86_64` (`73,519,416` B) + `.pck` (`45,111,916` B) | **Verified Real ELF Execution:** `debian:bookworm-slim` (WSL2), `-- --run-tests --tests-root=/workspace` **`Passed=555 Failed=0`** | **GUI Vulkan Desktop Host Pending:** Headless ELF ABI + full 555-test simulation passed; bare-metal X11/Wayland GPU driver run requires Linux GPU host | `unsigned-validation` | **LINUX ELF 555-TEST PASSED / GUI GPU PENDING** |
| **macOS (`universal`)** | `dist/release-v2.0.0/macos/ZeroLine-macOS-universal.zip` (`104,216,113` B) | **Pending External Mac Host** | **Pending Physical Apple Silicon / Intel Mac (`macos-latest` CI runner + Metal GPU)** | `unsigned-validation` | **EXPORT & SHA-256 VERIFIED / REAL HARDWARE PENDING** |
| **Android (`arm64-v8a`)** | `dist/release-v2.0.0/android/ZeroLine-arm64.pck` (`45,111,916` B) | **Pending External Android SDK / Device** | **Emulated `Forward Mobile` Renderer (`47–212` draws `<= 250`) + `TouchControlsOverlay` Verified; `.apk` build & physical `adb` run pending Android SDK/OpenJDK 17** | `unsigned-validation` | **PACK & SHA-256 VERIFIED / APK & DEVICE PENDING** |
| **iOS (`arm64`)** | `dist/release-v2.0.0/ios/ZeroLine-ios.pck` (`45,111,964` B) | **Pending External macOS + Xcode / iPhone** | **Metal Mobile Contracts + Dynamic Island Safe-Area Verified; Xcode project & device run pending macOS + Apple host** | `unsigned-validation` | **PACK & SHA-256 VERIFIED / XCODE & DEVICE PENDING** |

---

## 5. Subphase 24.2 (`v3.0.0`) Five-Platform Release Validation Snapshot (`2026-12-09`)

Executed reproducible 7-step release pipeline (`scripts/release_pipeline.ps1 -ReleaseVersion 3.0.0 -ExpectedTestCount 600`) into [`dist/release-v3.0.0/`](file:///h:/sniper/dist/release-v3.0.0/release-manifest.json):

| Platform | Export Artifact | Standalone Binary Runtime | GPU / Hardware Status | Signing Status | Overall Validation State |
| --- | --- | --- | --- | --- | --- |
| **Windows (`x86_64`)** | `dist/release-v3.0.0/windows/ZeroLine.exe` (`109,127,680` B) + `.pck` (`45,420,716` B) | **Verified Real Runtime:** `-- --run-tests --tests-root=h:/sniper` **`Passed=600 Failed=0`** | **Verified Real Physical Hardware:** `Intel(R) Arc(TM) 130T GPU (8GB)` (`Forward+` & `Forward Mobile` GUI smoke + **`103.5 FPS`** 60s soak / `52–223` mobile draws `<= 250`) | `unsigned-validation` | **REAL-DEVICE PASSED (`v3.0.0` Hardware + 600 Tests)** |
| **Linux (`x86_64`)** | `dist/release-v3.0.0/linux/ZeroLine.x86_64` (`73,519,416` B) + `.pck` (`45,420,716` B) | **Verified Real ELF Execution:** `podman` `debian:bookworm-slim` (WSL2), `-- --run-tests --tests-root=/workspace` **`Passed=600 Failed=0`** | **GUI Vulkan Desktop Host Pending:** Headless ELF ABI + full 600-test E2E suite passed; bare-metal X11/Wayland GPU driver pass requires Linux GPU host | `unsigned-validation` | **LINUX ELF 600-TEST PASSED / GUI GPU PENDING** |
| **macOS (`universal`)** | `dist/release-v3.0.0/macos/ZeroLine-macOS-universal.zip` (`104,505,410` B) | **Pending External Mac Host** | **Pending Physical Apple Silicon / Intel Mac (`macos-latest` CI runner + Metal GPU)** | `unsigned-validation` | **EXPORT & SHA-256 VERIFIED / REAL HARDWARE PENDING** |
| **Android (`arm64-v8a`)** | `dist/release-v3.0.0/android/ZeroLine-arm64.pck` (`45,420,716` B) | **Pending External Android SDK / Device** | **Emulated `Forward Mobile` Renderer (`52–223` draws `<= 250` across all 3 biomes) + `TouchControlsOverlay` Verified; `.apk` build & physical `adb` run pending Android SDK/OpenJDK 17** | `unsigned-validation` | **PACK & SHA-256 VERIFIED / APK & DEVICE PENDING** |
| **iOS (`arm64`)** | `dist/release-v3.0.0/ios/ZeroLine-ios.pck` (`45,420,764` B) | **Pending External macOS + Xcode / iPhone** | **Metal Mobile Contracts + Dynamic Island Safe-Area Verified; Xcode project & device run pending macOS + Apple host** | `unsigned-validation` | **PACK & SHA-256 VERIFIED / XCODE & DEVICE PENDING** |
