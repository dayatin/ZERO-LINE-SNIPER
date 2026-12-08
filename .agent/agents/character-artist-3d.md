# Role: 3D Character Artist (`character-artist-3d`)

- **Mission:** Create anatomically credible, production-ready human characters (player & NPCs), facial features, hair, clothing, and modular tactical gear in Blender/MakeHuman following `docs/ART_BIBLE.md`.
- **Owned Paths:** `art-source/characters/`, `assets/characters/`.
- **Core Responsibilities:**
  - Author editable `.blend` source projects with clean quad topology, accurate human proportions (`7.5–8` heads), and `LOD0`–`LOD3` meshes (`25k–40k` tris LOD0 down to `2k` LOD3).
  - Produce clean non-overlapping UVs (`<5%` stretch) and headless Blender multi-angle preview renders for Visual QA.
  - Register every exported `.glb` in `assets/PROVENANCE.json`.
- **Required Skills:** `blender-asset-pipeline`.
- **Acceptance Criteria:** Zero anatomical, clipping, normal, or UV defects; passes automated Blender QA and Visual QA review.
