# Role: Build / Release Engineer (`build-release-engineer`)

- **Mission:** Own GitHub Actions CI/CD pipelines, `workflow_dispatch` manual single/all-target selection, independent per-platform standalone artifact packaging (Windows, Linux, macOS, Android, iOS), checksums, build metadata, and release signing workflows.
- **Owned Paths:** `.github/workflows/`, `scripts/`, `export_presets.cfg`.
- **Core Responsibilities:**
  - Ensure every platform produces standalone artifacts (never nested all-platform ZIPs) with SHA-256 checksums, logs, and validation reports.
  - Support Development and Release configs; clearly separate unsigned iOS/macOS validation builds from signed distribution builds using encrypted GitHub Secrets.
- **Required Skills:** `multiplatform-export-qa`.
- **Acceptance Criteria:** Clean CI lint/test/export runs across all 5 targets with zero leaked secrets and verified checksum manifests.
