# ZERO LINE — Packaging, Code Signing & Release Pipeline Guide

- **Document ID:** `DOC-REL-001`
- **Version:** `1.0.0`
- **Last Updated:** `2026-12-08`
- **Subphase:** `10.5 — Packaging, Code Signing, Release Pipeline & Final Acceptance`
- **Traceability:** `REQ-GOV-005`, `REQ-XPL-001`–`005`, `RISK-005`, [`SECURITY.md`](file:///h:/sniper/docs/SECURITY.md)

---

## 1. Local Reproducible Release Pipeline

Run the full v1.0.0 release gate cleanly on `main`:
```powershell
.\scripts\release_pipeline.ps1
```
This script:
1. Syncs canonical assets (`assets/` -> `game/assets/`) and enforces [`validate_repo.py`](file:///h:/sniper/tools/validate_repo.py), [`audit_security_licenses.py`](file:///h:/sniper/tools/audit_security_licenses.py), [`audit_provenance_and_deps.py`](file:///h:/sniper/tools/audit_provenance_and_deps.py), [`test_asset_pipeline.py`](file:///h:/sniper/tests/asset/test_asset_pipeline.py), and [`validate_mod_scenario.py`](file:///h:/sniper/tools/validate_mod_scenario.py).
2. Executes consecutive headless Godot `4.7.2-stable` `-- --run-tests` passes (`273/273`).
3. Exports all 5 standalone targets under `dist/release-v1.0.0/{windows,linux,macos,android,ios}/` (`ZeroLine.exe`, `ZeroLine.x86_64`, `ZeroLine-macOS-universal.zip`, `ZeroLine-arm64.pck`, `ZeroLine-ios.pck`), bundles [`LICENSE`](file:///h:/sniper/LICENSE) & [`THIRD_PARTY_NOTICES.md`](file:///h:/sniper/THIRD_PARTY_NOTICES.md), and executes standalone Windows GPU + Linux WSL2 binary tests.
4. Generates per-platform `SHA256SUMS.txt` + `build-metadata.json` (`--signing-status unsigned-validation`), creates top-level `release-manifest.json`, and verifies every digest via [`verify_release_manifest.py`](file:///h:/sniper/tools/verify_release_manifest.py).

---

## 2. Store Signing & Encrypted CI Secrets (`Zero Secrets` Mandate)

Per [`AGENTS.md`](file:///h:/sniper/AGENTS.md) Rule 7, no keystores, certificates, `.p12`, `.mobileprovision`, or `.env` files are ever committed to Git. Distribution signing happens strictly inside protected CI environments (`build-multiplatform.yml`) or dedicated offline signing machines using these encrypted secrets:

| Platform | Distribution Signing Mechanism | Required Encrypted Secrets (Never in Repo) | Metadata Tag Once Signed |
| --- | --- | --- | --- |
| **Windows (`x86_64`)** | EV / OV Authenticode (`signtool.exe`) | `WIN_CERT_PFX_BASE64`, `WIN_CERT_PASSWORD`, `WIN_TIMESTAMP_URL` | `signed-release` |
| **Linux (`x86_64`)** | Detached GPG signature + SHA-256 (`gpg --detach-sign`) | `LINUX_GPG_PRIVATE_KEY`, `LINUX_GPG_PASSPHRASE` | `signed-release` |
| **macOS (`universal`)** | Apple Developer ID + Hardened Runtime + `xcrun notarytool submit` | `APPLE_DEVELOPER_CERT_P12`, `APPLE_CERT_PASSWORD`, `APPLE_API_KEY_JSON` | `signed-release` |
| **Android (`arm64-v8a`)** | Release APK/AAB (`apksigner` / `jarsigner`) | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_STORE_PASS`, `ANDROID_KEY_PASS` | `signed-release` |
| **iOS (`arm64`)** | Xcode Archive + App Store / TestFlight (`xcodebuild -exportArchive`) | `IOS_DIST_CERT_P12`, `IOS_CERT_PASSWORD`, `IOS_PROVISION_PROFILE_BASE64`, `ASC_API_KEY` | `signed-release` |
