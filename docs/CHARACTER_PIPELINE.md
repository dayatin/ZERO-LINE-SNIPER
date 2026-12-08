# ZERO LINE — Character Production Pipeline & Anatomical Specification

- **Document ID:** `DOC-CHR-001`
- **Stage / Subphase:** Stage 3, Subphase 3.1
- **Last Updated:** 2026-12-08
- **Traceability:** `DOC-ART-001` (§4.1), `DOC-ARC-001`, `REQ-ART-002`, `REQ-ART-004`, `REQ-PRF-003`

---

## 1. Anatomical & Stance Proportion Baseline (`1 unit = 1 m`)

All playable operators and AI combatants share a metric anatomical envelope aligned 1:1 with `PlayerController` eye/capsule constants:

| Landmark / Metric | Specification | In-Engine Correspondence |
| --- | --- | --- |
| Total Stature (Crown) | `1.80 m` (`7.7` heads) | Matches `CAPSULE_STANDING_H = 1.82 m` |
| Eye Level (Standing) | `1.68 m` (`+Z` Blender / `+Y` Godot) | `PlayerController.EYE_HEIGHTS[STANDING] = 1.68 m` |
| Shoulder Span (Bi-Acromial) | `0.45 m` (`±0.225 m` X) | Fits cleanly inside `CAPSULE_RADIUS = 0.34 m` |
| Pelvis / Hips Pivot | `0.96 m` height | Root center of mass & crouch compression origin |
| Knee Joint Height | `0.49 m` | Matches stair step-up (`0.38 m`) & vault clearance |
| Feet / Ground Origin | `0.00 m` (Y-up in Godot) | World floor contact plane (`LeftFoot` / `RightFoot` IK target) |

---

## 2. Canonical `SkeletonProfileHumanoid` Bone Hierarchy

Every character `.blend` and `.glb` MUST export clean rest-pose transforms (`T-Pose` facing `+Y` forward in Blender / `-Z` in Godot) with exact bone names matching Godot's `SkeletonProfileHumanoid` retargeting contract plus Zero Line tactical mount sockets:

```text
Hips (0.96 m)
├── Spine (1.08 m)
│   └── Chest (1.26 m)
│       └── UpperChest (1.42 m)
│           ├── Neck (1.54 m)
│           │   └── Head (1.62 m -> crown 1.80 m)
│           │       ├── LeftEye (1.68 m)
│           │       ├── RightEye (1.68 m)
│           │       └── Jaw (1.60 m)
│           ├── LeftShoulder -> LeftUpperArm -> LeftLowerArm -> LeftHand
│           └── RightShoulder -> RightUpperArm -> RightLowerArm -> RightHand
│               └── WeaponMount_R (tactical rifle/pistol grip socket)
├── BackSlingMount (chest child: stowed primary rifle socket)
├── LeftUpperLeg -> LeftLowerLeg -> LeftFoot -> LeftToes
└── RightUpperLeg -> RightLowerLeg -> RightFoot -> RightToes
```

---

## 3. Topology, Skin Weights & LOD Budgets

- **Quad-Dominant Edge Flow:** Minimum 3 concentric edge loops around shoulders, elbows, hips, and knees for clean deformation without volume collapse across prone (`0.38 m` eye) and crouch (`1.10 m` eye) extremes.
- **Vertex Skinning Constraints:**
  - **Max influences per vertex:** `<= 4` (hard requirement for mobile GLES/Vulkan & iOS Metal shaders).
  - **Weight normalization:** Every deforming vertex weight sum in `[0.98, 1.02]`; zero unskinned floating vertices.
  - **glTF Export Rule:** `export_skins=True`, `export_all_influences=False` (clamps <=4), `export_def_bones=True`.
- **LOD Budgets (`DOC-ART-001`):**
  - `LOD0`: `<= 40,000` tris (`25k–40k` full-gear hero; `<= 40k` max validated gate)
  - `LOD1`: `<= 14,000` tris
  - `LOD2`: `<= 6,500` tris
  - `LOD3`: `<= 2,000` tris
- **Collision & Hit-Zones:** Character hitbox capsules bind dynamically to key skeleton bones (`Head`, `Chest`, `Hips`, limbs) in Stage 3.3 / 3.6 matching `HitZoneTarget` multipliers (`HEAD 3.0x`, `VITAL_TORSO 1.5x`, `TORSO 1.0x`, `LIMB 0.65x`).

---

## 4. Automated QA Verification Commands

1. **Blender Headless Validation:**
   ```powershell
   blender -b --factory-startup art-source/characters/<asset>.blend -P tools/blender/validate_asset.py -- --require-humanoid-rig --max-lod0-tris 40000 --out art-source/characters/previews/<asset>_qa.json
   ```
2. **Godot `Skeleton3D` Runtime Contract:**
   Call `HumanoidRigSpec.verify_skeleton(skeleton_3d)` in Godot integration tests (`tests/integration/test_character_rig_spec.gd`) to assert bone completeness and metric proportions.
