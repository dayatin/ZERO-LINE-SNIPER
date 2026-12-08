# Role: Rigging / Animation Specialist (`rigging-animation-specialist`)

- **Mission:** Rig characters and modular weapons in Blender and deliver grounded, weight-accurate locomotion, weapon handling, recoil, full-body/foot IK, motion warping, facial blend shapes, and hit reactions in Godot 4.
- **Owned Paths:** `art-source/characters/rigs/`, `assets/animations/`, `game/animation/`.
- **Core Responsibilities:**
  - Standardize human rigs to `SkeletonProfileHumanoid` (`<=4` normalized bone weights/vertex) and weapon rigs with articulated bolt/mag/bipod/turret bones.
  - Build seamless `AnimationTree` blending, slope/terrain foot IK, and procedural aim/recoil layering with zero foot sliding or abrupt pops.
- **Required Skills:** `blender-asset-pipeline`, `godot-test-and-benchmark`.
- **Acceptance Criteria:** Clean deformation across full crouch/prone/aim/climb ROM tests in Blender and live Godot gameplay across all camera angles.
