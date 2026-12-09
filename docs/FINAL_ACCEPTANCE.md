# ZERO LINE — Final v3.0.0 Acceptance Report

- **Document ID:** `DOC-ACC-001`
- **Version:** `3.0.0`
- **Last Updated:** `2026-12-09`
- **Engine:** `Godot 4.7.2-stable (official)`
- **Baseline Workstation:** `Windows 11`, `16 GB RAM`, `Intel Core Ultra 5 225H`, `Intel(R) Arc(TM) 130T GPU (8GB)`

---

## 1. Stages 0–24 Complete Delivery Acceptance Summary

| Stage(s) | Milestone Scope | Key Verified Evidence | Gate Status |
| --- | --- | --- | --- |
| **Stages 0–10 (`v1.0.0`)** | Foundation, RK4 Ballistics, 27-Bone Rigs, Biomes, Multi-Modal AI, Campaigns, Audio DSP, Responsive UI, Free-Roam & Modding SDK | `273/273` foundation tests, CI/CD, SHA-256 atomic saves, SBOM/WCAG audits | **Approved** |
| **Stages 11–18 (`v2.0.0`)** | Complete Blender PBR/Anatomy/Weapon/Vehicle/Infrastructure Asset Overhaul (`91/91`), Terrain Sectors, Flocks, Schedules, Traffic, Decals, `after_v2_0_0/` & `release-v2.0.0` | `555/555` tests (`Win` + `Linux ELF`), `106.8 FPS`, `DEFECT-001`..`006` closed | **Approved** |
| **Stage 19 (`19.1`–`19.2`)** | Mouse Capture & Camera Reset, Dual-Lens Binoculars + Laser Rangefinder, Full Weapon/Ammo HUD, Live Switching, Ammo Cycling, Bipod/Suppressor & Combat Feedback | `564/564` tests x2, `proving_ground_hit_feedback.png` (`193` draws), `299.5 m` LRF verified | **Approved** |
| **Stage 20 (`20.1`–`20.2`)** | Main Menu Flow, `SceneDirector` Level Switching, Recon Planning, `MissionDebriefOverlay`, Extraction Beacons & Live Multi-Modal Enemy AI Garrison Combat | `572/572` tests x2, compass + awareness HUD, `136` Mobile draw calls (`<= 250`) | **Approved** |
| **Stage 21 (`21.1`–`21.2`)** | Persistent Career XP, Ranks (`Recruit` -> `Zero Line Operative`), 12 Achievements, Atomic SHA-256 Saves, Armory Workbench, 3 Difficulty Tiers & Tactical Contracts | `580/580` tests x2, live `WeaponViewmodelRig` customization & QRF alert heat consequences | **Approved** |
| **Stage 22 (`22.1`–`22.2`)** | Smooth-Normal FBM Alpine Mountain Horizons (`horizon_mountain.gdshader`), Contoured Proving Ground + 2nd Playable Biome (`AridCanyonLevel` / `Op Glass Watchtower`) | `586/586` tests x2, `49–81` Mobile draw calls (`<= 250`), biome ambience & adaptive music | **Approved** |
| **Stage 23 (`23.1`–`23.2`)** | 4 New Blender `4.5.10 LTS` Assets (`95/95`), Live `BulletFollowCamera` & `CutsceneDirector` Establishing Sweeps, `SettingsControlsOverlay` (`F5`) Keybind Remapping & 6-Stage Guided Tutorial | `594/594` tests x2, conflict-safe KB+M persistence (`input_profile` + `user_settings`), `USER_GUIDE.md` `v3.0.0` | **Approved** |
| **Stage 24 (`24.1`–`24.2`, `v3.0.0`)** | Full `v3.0.0` E2E Regression (`600/600`), 12 `after_v3_0_0/` Captures, 60s 3-Biome Intel Arc `130T` Soak (`103.5 FPS` `High` Tier), & Five-Platform `release-v3.0.0` | `600/600` (`Windows .exe` GPU + `Linux ELF`), `66–223` Mobile draws (`<= 250`), `95/95` SHA-256 assets | **Completed (`v3.0.0` Ready)** |

---

## 2. Final v3.0.0 Release Verification Snapshot (`scripts/release_pipeline.ps1 -ReleaseVersion 3.0.0`)

- **Automated Test Suites (`-- --run-tests`):** **`Passed=600 Failed=0`** across ALL verified targets (`test_v3_complete_game_e2e.gd` included, zero script errors or leaks):
  - Headless Godot `4.7.2-stable` editor (`2` consecutive runs inside pipeline, `exit 0`)
  - Compiled standalone Windows [`ZeroLine.exe`](file:///h:/sniper/dist/release-v3.0.0/windows/ZeroLine.exe) (`109,127,680` bytes + `45,420,716` byte `.pck`, `--tests-root=h:/sniper`, **`Passed=600 Failed=0`**, `exit 0`)
  - Compiled standalone Linux [`ZeroLine.x86_64`](file:///h:/sniper/dist/release-v3.0.0/linux/ZeroLine.x86_64) ELF (`73,519,416` bytes + `45,420,716` byte `.pck`) inside `podman` `debian:bookworm-slim` WSL2 (`--tests-root=/workspace`, **`Passed=600 Failed=0`**, `exit 0`)
- **Windows Physical GPU Smoke & 60s 3-Biome v3.0.0 Benchmarks ([`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md#L211-L246)):**
  - `ZeroLine.exe -- --smoke-boot` (`Forward+` & `Forward Mobile` Vulkan on `Intel(R) Arc(TM) 130T GPU (8GB)`) passed (`exit 0`).
  - Continuous **60.0 s 3-Biome Soak (`--benchmark-stage24 --no-vsync`, `6,212` frames):** Promoted cleanly to **`High`** tier (`1.00` scale) sustaining **`103.5 FPS` avg** (`9.66 ms` avg, `12.50 ms` p95, `13.64 ms` p99 <= `20.0 ms`, `192.4 MB` peak RAM, `164.4 MB` final static RAM with zero leak across biome switches).
  - `Forward Mobile` (`60.01 s` soak + `after_v3_0_0/` captures): **`66–83`** (`ProvingGround`), **`137–223`** (`BorealOutpost`), and **`52–74`** (`AridCanyon`) draw calls (`<= 250` Mobile limit across all 3 levels).
- **Asset Provenance, Visual QA & Security Audits:**
  - `95/95` Blender/PBR assets (`44` glTF `.glb` + `51` `.png` maps, **`61,449,194` bytes** SHA-256 verified) synced between [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) and `game/assets/` (`0` unregistered files, `0` third-party addons).
  - `778` tracked text files scanned by [`audit_security_licenses.py`](file:///h:/sniper/tools/audit_security_licenses.py) (`0` secrets, permissive licenses only, runtime GDScript clean).
  - `12` [`after_v3_0_0/`](file:///h:/sniper/tests/visual_baseline/after_v3_0_0/baseline_metrics.json) macro-to-minute captures visually verified across all 3 biomes, UI overlays, binoculars, optics, characters, interiors, and alpine tarn water.
- **Release Packaging ([`dist/release-v3.0.0/release-manifest.json`](file:///h:/sniper/dist/release-v3.0.0/release-manifest.json)):** All `5` target bundles (`windows`, `linux`, `macos`, `android`, `ios`) packaged cleanly with `LICENSE`, [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), `SHA256SUMS.txt`, `build-metadata.json`, and `release-manifest.json`, verified via [`verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py) (`exit 0`).

---

## 3. Transparent External Distribution Gates (`AGENTS.md` Rules 4 & 7)

All local Windows hardware, Linux WSL2 container, Visual QA, cryptographic asset provenance, and 5-platform packaging checks passed (`0` failures). Prior to external storefront distribution, three external environment gates remain by design:
1. **External Physical Hardware QA (`RISK-001`, `RISK-004`):** Bare-metal GPU runtime & input verification on physical Apple Silicon `macOS`, `Android ARM64`, `iOS ARM64`, and X11/Wayland Linux desktop drivers per [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md).
2. **GitHub Actions CI Remote Activation (`RISK-005`):** Attach a GitHub remote repository to trigger `.github/workflows/ci.yml` and `.github/workflows/build-multiplatform.yml` across `windows-latest`, `ubuntu-latest`, and `macos-latest`.
3. **Production Signing Credentials (`RISK-005`):** Supply Windows Authenticode, Apple Developer ID / Notarization, Android Release Keystore, and iOS provisioning profiles strictly inside encrypted CI Secrets per [`SIGNING_AND_RELEASE.md`](file:///h:/sniper/docs/SIGNING_AND_RELEASE.md).
