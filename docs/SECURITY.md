# ZERO LINE — Security, Secrets, Dependency & Licensing Policy

- **Document ID:** `DOC-SEC-001`
- **Version:** `0.4.0`
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-GOV-005`, `REQ-XPL-004`, `ADR-001`

---

## 1. Zero-Secrets Source Control Mandate

- **Strictly Forbidden in Git:** API keys, tokens, passwords, `.env` files, Android `.keystore`/`.jks` files, Apple `.p12` certificates, `.mobileprovision` profiles, `export_credentials.cfg`, and SSH private keys.
- **Enforcement:**
  - All sensitive file patterns are blocked in `.gitignore`.
  - Automated secret scanning runs in CI (Subphase 0.6) and fails any commit/PR containing high-entropy credentials or forbidden files.
- **Signing Credential Storage:** Android release keystores and Apple Developer signing certificates/notarization credentials MUST live exclusively in encrypted **GitHub Actions Secrets** with environment protection rules for release workflows.

---

## 2. Build Integrity & Supply-Chain Security

- **Pinned Tooling & Dependencies:** Godot (`4.7.2-stable`), GitHub Actions (pinned by commit SHA or locked major/minor tags), and Python tools are explicitly version-pinned.
- **Artifact Checksums:** Every standalone platform build artifact uploaded by CI includes a `SHA256SUMS.txt` manifest and build metadata JSON.
- **Unsigned vs. Signed Distinction:** CI clearly labels unsigned validation/simulator builds (especially macOS/iOS) separately from signed distribution releases.

---

## 3. Licensing & Asset Provenance Compliance

- **Runtime Code & Linked Libraries:** Permissive App Store–compatible licenses only (`MIT`, `Apache-2.0`, `BSD-2/3`, `Zlib`, `ISC`, `CC0`). Zero GPL/AGPL runtime dependencies.
- **Authoring Tools:** Open-source authoring tools (Blender GPLv3, Krita GPLv3) produce project-owned assets; outputs are unrestricted.
- **Asset Provenance:** Every file in `assets/` must have a matching entry in `assets/PROVENANCE.json` documenting its editable source in `art-source/`, tool version, and verified license.

---

## 4. Runtime Save & Modding Safety

- **Save File Integrity:** Save files use atomic write-and-rename with SHA-256 checksum verification (`IStorageAdapter`) and strict schema validation on load—never deserializing untrusted executable objects.
- **Modding Sandbox (Stage 9):** Community scenarios and mods use declarative data-only JSON schemas (missions, spawns, weather, weapon parameters); arbitrary script execution from third-party packs is disabled by default.
