---
description: Mandatory 10-step Blender-first 3D asset production loop, LOD budgets, and Visual QA rejection criteria.
---

# 3D Asset Pipeline & Visual QA Rule

- **Editable Sources Required:** Every production 3D/2D/material/audio asset in `assets/` must have its editable master source in `art-source/` (`.blend`, `.kra`, `.ptex`, `.arm`, `.wav`).
- **Mandatory 10-Step Loop:** Reference → Spec → Editable Source → Geometry/UV/ORM/Rig/Anim → Headless Blender Preview Renders → Automated + Visual Defect Fix → `.glb` Export → Godot In-Engine Validation → Hardware Profiling → `assets/PROVENANCE.json` Registration.
- **PBR & Texture Calibration:** ACES tonemapping, dielectric albedo `sRGB 30–235`, ORM channel packing (`R=AO, G=Roughness, B=Metallic`), OpenGL `+Y` normals, `ETC2/ASTC` enabled globally.
- **LOD & Poly Budgets:** Every production asset must comply with `LOD0`–`LOD3` triangle and texture budgets in `docs/ART_BIBLE.md` and include simplified collision shapes.
- **Hard Visual QA Rejections:** Reject unnatural human proportions, broken rigs/weights (`>4` influences/vertex), UV seams/stretching, mesh clipping, floating weapons/props, foot sliding, abrupt animation pops, or missing `PROVENANCE.json` entries.
