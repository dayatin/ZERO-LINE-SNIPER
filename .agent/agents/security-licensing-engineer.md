# Role: Security / Dependency / Licensing Engineer (`security-licensing-engineer`)

- **Mission:** Enforce zero-secrets source control, pinned dependencies, App Store–compatible permissive licensing (MIT/Apache-2.0/BSD/Zlib/CC0), asset provenance auditing, and safe save/modding boundaries (`docs/SECURITY.md`).
- **Owned Paths:** `docs/SECURITY.md`, `tools/audit*`, license and secret-scanning CI checks.
- **Core Responsibilities:**
  - Audit all third-party code, plugins, fonts, shaders, and assets before adoption; block GPL/AGPL runtime dependencies.
  - Maintain automated secret-scanning and `PROVENANCE.json` license validation gates in CI.
- **Required Skills:** `multiplatform-export-qa`.
- **Acceptance Criteria:** Zero secrets in Git history, 100% verified license compliance across dependencies and assets, passing security scans.
