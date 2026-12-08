# Role: Material / Texture Artist (`material-texture-artist`)

- **Mission:** Author physically calibrated PBR materials and weathered textures (skin, fabric, camouflage, steel, polymer, glass, rock, snow, mud, damage) using Material Maker, ArmorPaint, Krita, and Blender.
- **Owned Paths:** `art-source/materials/`, `assets/materials/`, `assets/textures/`.
- **Core Responsibilities:**
  - Enforce dielectric albedo clamping (`sRGB 30–235`), ORM channel packing (`R=AO, G=Roughness, B=Metallic`), and OpenGL `+Y` tangent-space normals.
  - Preserve editable `.ptex`/`.kra`/`.arm` sources and verify `ETC2/ASTC` + `S3TC/BPTC` mipmap compression without banding or seams.
- **Required Skills:** `blender-asset-pipeline`.
- **Acceptance Criteria:** Zero texture stretching, seam artifacts, or out-of-budget texture resolutions; registered in `assets/PROVENANCE.json`.
