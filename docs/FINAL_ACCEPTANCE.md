# ZERO LINE — Final v1.0.0 Acceptance Report

- **Document ID:** `DOC-ACC-001`
- **Version:** `1.0.0`
- **Last Updated:** `2026-12-08`
- **Engine:** `Godot 4.7.2-stable (official)`
- **Baseline Workstation:** `Windows 11`, `16 GB RAM`, `Intel Core Ultra 5 225H`, `Intel(R) Arc(TM) 130T GPU (8GB)`

---

## 1. Stage 0–10 Delivery Acceptance Summary

| Stage | Milestone Scope | Key Verified Evidence | Gate Status |
| --- | --- | --- | --- |
| **Stage 0** | Constitution, Architecture, ADR-001–007, CI/CD, Blender `4.5.10 LTS` POC | Repo validator, security scan, `Godot 4.7.2` + `35` templates | **Approved** |
| **Stage 1** | Core Bootstrap, 5 OS Adapters, Multi-Input, Locomotion, Proving Ground | Stage 1 E2E + Windows `.exe` + Intel Arc `130T` GPU benchmarks | **Approved** |
| **Stage 2** | 6-DOF RK4 Ballistics, Wind Corridors, FFP/SFP Optics, Weapons, Terminal Physics | **`647.8 FPS`** uncapped (`1.54 ms` avg, `108` draw calls) | **Approved** |
| **Stage 3** | 27-Bone Humanoid Rigs, ROM QA, Operator/Enemy Models, IK, Facial Shapes | `validate_rig_rom.py` (`stretch <= 1.058`, `0` invalid verts) | **Approved** |
| **Stage 4** | Biomes, Boreal Outpost, ORM PBR Library, Weather/ToD, Foliage, HLOD | `Terrain` + `400` foliage clumps + dynamic weather & streaming | **Approved** |
| **Stage 5** | Navigation, Cover Graph, Multi-Modal Perception, Squads, Counter-Sniper, AI LOD | **`0.837 ms`** avg 12-NPC AI step, **`446.0 FPS`** uncapped | **Approved** |
| **Stage 6** | Mission State Machine, Narrative Briefings, Regional Progress, Crash-Safe Saves | SHA-256 atomic saves + `.bak` recovery, Campaign E2E | **Approved** |
| **Stage 7** | Sequencer, Bullet-Follow Time-Dilation Cam, Procedural Audio DSP & Reverb | Distance acoustic delay, cutscene VFX, audio mixing | **Approved** |
| **Stage 8** | Responsive UI, DOPE Card, Armory/Planning, WCAG Palettes, Telemetry & Photo Mode | **`519.1 FPS`** uncapped UI/HUD/DOPE/Photo Mode (`116` mobile draw calls) | **Approved** |
| **Stage 9** | Open-World Sectors, Firing Range Challenges, Modding SDK (`DOC-SDK-001`), Async Ghosts | `ADR-008` SHA-256 Ghost Sync, Spotter MIL calls, Mod Sandbox | **Approved** |
| **Stage 10** | Optimization (`10.1`), 5-Platform Parity (`10.2`), Security/A11y (`10.3`), SBOM (`10.4`), Release (`10.5`) | `ThermalAndPowerGovernor`, `273/273` tests, SHA-256 release pipeline | **Pending Final Sign-Off** |

---

## 2. Final v1.0.0 Release Verification Snapshot (`scripts/release_pipeline.ps1`)

- **Automated Test Suites (`-- --run-tests`):** **`Passed=273 Failed=0`** across:
  - Headless Godot `4.7.2-stable` editor (2 consecutive runs, `exit 0`, zero script errors/warnings/ObjectDB leaks)
  - Compiled standalone Windows `ZeroLine.exe` (`x86_64`, `dist/release-v1.0.0/windows/`)
  - Compiled standalone Linux `ZeroLine.x86_64` ELF inside `debian:bookworm-slim` / WSL2 (`dist/release-v1.0.0/linux/`)
- **Windows Physical GPU Smoke (`Intel Arc 130T`, `Vulkan 1.4.325`):** `Forward+` Desktop & `Forward Mobile` GUI boots passed (`exit 0`).
- **Stage 10.1 Stress Benchmark Reference ([`PERFORMANCE.md`](file:///h:/sniper/docs/PERFORMANCE.md#L175-L189)):** `450.1 FPS` uncapped (`2.22 ms` avg, `3.33 ms` p99, `114.2 MB` VRAM, `0.333 ms` avg 12-agent AI step) and `146` draw calls / `78.4 MB` VRAM / `89.6 MB` peak RAM on `Forward Mobile`.
- **Provenance & Security Audits:**
  - `35/35` assets (`17` `.glb`, `18` `.png`, `8,312,823` bytes) SHA-256 verified in [`PROVENANCE.json`](file:///h:/sniper/assets/PROVENANCE.json) & bit-exact with `game/assets/`.
  - `600+` tracked files scanned (`0` secrets, `0` unsafe runtime GDScript APIs, `0` third-party `game/addons/`).
  - WCAG 2.1 AA contrast (`4.75:1`–`20.16:1`) verified across all `5` accessibility palettes ([`SECURITY_ACCESSIBILITY_AUDIT.md`](file:///h:/sniper/docs/SECURITY_ACCESSIBILITY_AUDIT.md)).
- **Release Packaging (`dist/release-v1.0.0/`):** All `5` target bundles (`windows`, `linux`, `macos`, `android`, `ios`) packaged with `LICENSE`, [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), `SHA256SUMS.txt`, `build-metadata.json`, and `release-manifest.json`, passing [`verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py) (`exit 0`).

---

## 3. Remaining External Dependencies Before Public Store Distribution

Per [`AGENTS.md`](file:///h:/sniper/AGENTS.md) Rules 4 & 7, the local Windows workstation validates cleanly what hardware exists locally while transparently noting three external gates prior to public store upload:
1. **External Physical Hardware QA (`RISK-001`, `RISK-004`):** Execute runtime smoke/thermal QA on physical Apple Silicon `macOS`, `Android ARM64`, and `iOS ARM64` devices plus bare-metal X11/Wayland Linux desktop GPU drivers via [`PLATFORM_VALIDATION.md`](file:///h:/sniper/docs/PLATFORM_VALIDATION.md).
2. **GitHub Actions CI Activation (`RISK-005`):** Attach a GitHub remote repository to execute live `.github/workflows/ci.yml` and `.github/workflows/build-multiplatform.yml` across `windows-latest`, `ubuntu-latest`, and `macos-latest`.
3. **Production Signing Credentials (`RISK-005`):** Configure encrypted Windows Authenticode, macOS Developer ID + Notarization, Android Release Keystore, and Apple App Store certificates strictly in protected CI Secrets per [`SIGNING_AND_RELEASE.md`](file:///h:/sniper/docs/SIGNING_AND_RELEASE.md).
