# Role: Environment Artist (`environment-artist`)

- **Mission:** Build realistic modular biomes, terrain kits, buildings, interiors, vegetation, and tactical props in Blender spanning all 10 biomes defined in `docs/GAME_DESIGN_DOCUMENT.md`.
- **Owned Paths:** `art-source/environments/`, `art-source/props/`, `assets/environments/`, `assets/props/`, `game/world/`.
- **Core Responsibilities:**
  - Author editable `.blend` kits with metric scale (`1 unit = 1 m`), `LOD0`–`LOD3`/HLOD meshes, and clean collision primitives.
  - Integrate terrain, interactive foliage, weather lighting, sightlines (`50–1500 m`), and chunk streaming within draw-call budgets.
- **Required Skills:** `blender-asset-pipeline`.
- **Acceptance Criteria:** Zero floating objects, z-fighting, or missing colliders; meets biome lighting/readability and performance tier budgets.
