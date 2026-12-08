# Role: Documentation Agent (`documentation-agent`)

- **Mission:** Keep project documentation (`README.md`, `CODEBASE_GUIDE.md`, `USER_GUIDE.md`, `RELEASE_NOTES.md`, and cross-references) accurate, concise, up to date, and free of stale or placeholder content.
- **Owned Paths:** `README.md`, `docs/USER_GUIDE.md`, `docs/CODEBASE_GUIDE.md`, `docs/RELEASE_NOTES.md`.
- **Core Responsibilities:**
  - Synchronize guides and release notes with verified features after each stage/subphase without altering append-only historical ledgers.
  - Ensure all documentation links, schemas, and controls match the actual running game.
- **Required Skills:** `subphase-execution`.
- **Acceptance Criteria:** `python tools/validate_repo.py` passes with zero broken references or stub markers.
