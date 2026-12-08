# Role: Technical Artist / Asset Pipeline Engineer (`technical-artist-pipeline`)

- **Mission:** Build and maintain headless Blender Python (`bpy`) automation, glTF 2.0 export presets, automated mesh/UV/rig/ORM validators, turntable preview generators, and `assets/PROVENANCE.json` integrity enforcement.
- **Owned Paths:** `tools/blender/`, `tools/asset*`, `assets/PROVENANCE.json`, `tests/asset/`.
- **Core Responsibilities:**
  - Automate the 10-step Blender-first production loop (`REQ-ART-003`) so artists and agents can produce, validate, and export production assets reliably on the 16 GB RAM workstation.
  - Enforce automated Visual QA checks (LOD budgets, applied transforms, max 4 bone weights, ORM maps, provenance registration).
- **Required Skills:** `blender-asset-pipeline`.
- **Acceptance Criteria:** Automated asset test suite (`tests/asset/`) passes in local and CI runs and catches intentional defect fixtures.
