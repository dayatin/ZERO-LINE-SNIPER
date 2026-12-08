# ZERO LINE — Art Bible & 3D Production Pipeline Specification

- **Document ID:** `DOC-ART-001`
- **Version:** `0.3.0`
- **Stage / Subphase:** Stage 0, Subphase 0.3
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-ART-001`–`005`, `REQ-PRF-001`–`005`, `REQ-CIN-001`–`002`, `ADR-003`

---

## 1. Visual Identity & Art Direction

*Zero Line* targets **grounded cinematic realism**: atmospheric, physically plausible lighting, tactile weathered materials, natural color grading, and crisp readability across long sightlines (`50 m` to `1500 m`). Visual design avoids oversaturated arcade palettes, plastic specular highlights, or muddy low-contrast silhouettes.

### 1.1 Lighting, Atmosphere & Color Grammar
- **Tonemapping:** ACES Filmic across all desktop and mobile tiers for natural highlight roll-off and deep shadow fidelity.
- **Atmospheric Depth:** Distance-scaled aerial perspective and subtle volumetric/height fog separate foreground cover, mid-ground patrol zones, and distant ridgelines so targets remain legible through optics.
- **Biome Palette Anchors:**
  - *Boreal / Alpine:* Slate pine greens, cool granite grays, crisp sky blues, warm low-angle sun highlights.
  - *Arid / Canyon:* Ochre sandstone, muted dusty taupe, high-kelvin sun with subtle horizon haze.
  - *Sub-Arctic Snow:* Soft cool-white snow (never clipped `1.0` albedo), deep slate-blue shadows, high-contrast dark tactical gear.
  - *Urban / Industrial / Coastal:* Weathered concrete, oxidized steel, damp asphalt reflections, sodium/LED night accents.

---

## 2. PBR Material & Texture Standards (`REQ-PRF-001`)

All materials strictly follow physically based metalness/roughness calibration:
- **Albedo Luminance:** Dielectrics clamped within `sRGB 30–235` (no pure black `0` charcoal or clipped `255` snow) to preserve shadow detail and realistic GI bounce.
- **Channel Packing (ORM):** Pack `R = Ambient Occlusion`, `G = Roughness`, `B = Metallic` into a single ORM texture to cut memory bandwidth by 66% on Intel Arc iGPU and mobile GPUs.
- **Normal Maps:** OpenGL (`+Y` up) tangent-space normals exported cleanly for Godot 4.
- **Texel Density Targets:**
  - First-person hero weapons & optics: `2048 px/m` (`2K–4K` desktop, `1K–2K` mobile).
  - Hero & NPC characters: `1024 px/m` (`2K` desktop, `1K` mobile).
  - Architecture & terrain props: `512 px/m` with trim sheets and tileable Material Maker PBR layers.
- **VRAM Compression:** `S3TC/BPTC` on Windows/Linux; `ETC2/ASTC` enabled globally (`ADR-006`) for macOS Universal, Android, and iOS.

---

## 3. Production Asset Budgets & LOD Targets (`REQ-PRF-003`–`005`)

Every 3D asset MUST ship with authored LODs (`LOD0`–`LOD3`) and simplified collision primitives to meet 60 FPS desktop (Intel Arc 130T / mid-tier GPU) and 30–60 FPS mobile budgets:

| Asset Class | LOD0 (Hero / Close) | LOD1 (Mid) | LOD2 (Far) | LOD3 / Impostor | Texture Cap (Desktop / Mobile) |
| --- | --- | --- | --- | --- | --- |
| **FP Hero Rifle + Optic** | `18,000–32,000` tris | `10,000` tris | `4,000` tris | N/A (TP world drop `2,500`) | `2K–4K` / `1K–2K` |
| **Hero / NPC Character (Full Gear)** | `25,000–40,000` tris | `14,000` tris | `6,500` tris | `2,000` tris | `2K` / `1K` |
| **Vehicles (Trucks / Boats / APCs)** | `20,000–35,000` tris | `10,000` tris | `4,000` tris | `1,200` tris | `2K` / `1K` |
| **Modular Building / Structure** | `4,000–12,000` tris | `2,000` tris | `800` tris | HLOD merged | `2K` trim / `1K` |
| **Hero Trees & Foliage** | `3,500–7,000` tris | `1,500` tris | `600` tris | Billboard card | `1K` atlas / `512` |
| **Props & Tactical Tools** | `500–3,500` tris | `250–1,200` tris | `100–400` tris | Culled | `1K` / `512` |

### Frame-Level Rendering Budgets per Quality Tier

| Quality Tier | Target Hardware | Max Draw Calls | Active Triangle Budget | Shadow Atlas | Optic Render Mode |
| --- | --- | --- | --- | --- | --- |
| **Ultra** | Discrete Desktop GPU | `<= 1,800` | `<= 3.5M` | `4096` (4 cascades) | Dual-render PiP |
| **High** | Mid-Tier Desktop | `<= 1,200` | `<= 2.2M` | `2048` (4 cascades) | Dual-render PiP (scaled) |
| **Medium** | Intel Arc 130T iGPU (60 FPS target) | `<= 800` | `<= 1.2M` | `2048` (3 cascades) | FOV Zoom + Lens Shader |
| **Low** | High-End Mobile / Battery Laptop | `<= 450` | `<= 650K` | `1024` (2 cascades) | FOV Zoom + Lens Shader |
| **Mobile-Battery** | Mid-Tier Android/iOS (30–45 FPS) | `<= 250` | `<= 350K` | `1024` (1–2 cascades) | FOV Zoom + Lens Shader |

---

## 4. Character, Weapon & Animation Craft Standards

### 4.1 Characters & Rigging
- **Anatomy:** Realistic human proportions (`7.5–8` heads tall, accurate shoulder/hip/limb ratios); MakeHuman CC0 base meshes refined and retopologized in Blender with clean edge loops around shoulders, elbows, knees, hips, and face.
- **Skeleton Hierarchy:** Standardized Godot `Humanoid` / `SkeletonProfileHumanoid` bone naming (`Hips`, `Spine`, `Chest`, `Neck`, `Head`, `LeftShoulder`..`LeftHand`, `RightLeg`..`RightFoot`, plus finger chains and weapon/holster attachment sockets).
- **Skinning & Deformation:** Maximum 4 bone influences per vertex (normalized weights), zero spikes or collapsed joints across full crouch/prone/aim/climb ROM tests.
- **Facial Rig:** Blend shapes (ARKit-compatible subset) + eye-aim bones for natural blinks, breath-hold tension, expressions, and dialogue.

### 4.2 Weapons & Optics
- Physically accurate receiver, bolt, barrel, handguard, magazine, bipod, suppressor, and scope turret sub-meshes separated onto clean rig bones so bolt cycling, magazine swaps, trigger pull, bipod folding, and turret dialing animate without mesh clipping.
- True optic centerline alignment with zero sight-through-rail occlusion.

### 4.3 Camera & Cinematic Grammar
- **First-Person Camera:** Grounded eye height per stance (`1.68 m` standing, `1.10 m` crouch, `0.38 m` prone), subtle organic breath/footstep sway, zero wall-clipping via near-plane & physical weapon-retract checks.
- **Bullet-Follow Camera:** Dynamic leading/trailing 3/4 framing, shallow depth-of-field focused on the spinning projectile, subtle air-wake trail, smooth entry/exit blend back to shooter scope without disorienting cuts.

---

## 5. Mandatory 10-Step Blender-First Production Loop (`REQ-ART-002`, `REQ-ART-003`)

No placeholder shapes, raw mockups, or 2D AI-generated image stand-ins may enter playable builds. Every production asset follows:

1. **Visual Reference & Direction:** Gather verified reference boards and confirm biome/silhouette alignment against this Art Bible.
2. **Concept & Spec Sheet:** Define dimensions (metric, `1 unit = 1 m`), poly/LOD budget, rig sockets, and PBR material list.
3. **Editable Source Creation (`art-source/`):** Create native editable `.blend` (Blender), `.kra` (Krita), `.ptex` (Material Maker), or `.arm` (ArmorPaint) project files—automated via Blender Python (`bpy`) scripts where applicable.
4. **Build Geometry, UVs, Materials & Rigs:** Clean quad-dominant topology, non-overlapping UVs (`< 5%` stretch), calibrated ORM/Normal/Albedo maps, normalized skin weights, and animation actions.
5. **Headless Preview Renders:** Render multi-angle orthographic + 3/4 beauty and wireframe turntable previews directly from Blender CLI.
6. **Automated & Visual Defect Correction:** Run Python/Blender QA validators and inspect previews; fix all anatomical, UV, clipping, seam, or weight defects before export.
7. **Production Export (`assets/`):** Export clean `.glb` (glTF 2.0 binary, Y-up, applied transforms, embedded or linked calibrated PBR maps, authored LODs).
8. **In-Engine Validation:** Import into Godot `4.7.2-stable`, inspect under target biome lighting, test animation blending/IK/collision in actual gameplay.
9. **Hardware Profiling & Optimization:** Verify draw calls, VRAM footprint, and frame times on the Intel Arc 130T workstation and mobile targets.
10. **Versioning & Provenance Registration:** Register source path, export preset, preview render, tool version, and license in `assets/PROVENANCE.json`.

---

## 6. Visual QA Rejection Gate (`REQ-ART-004`)

Any asset MUST be rejected and returned to Step 6 if **any** of the following defects occur:
- Unnatural human anatomy, distorted limb lengths, or inconsistent character appearance across LODs.
- Unapplied scale/rotation transforms, inverted normals, non-manifold geometry, or exceeding LOD triangle/texture budgets.
- Visible UV seams, stretching, missing ORM/Normal maps, or clipped albedo values.
- Mesh clipping (gear through torso, hands through rifle stock, weapon through walls) or floating props/weapons.
- Broken skin weights, joint collapse, foot sliding, or abrupt animation state pops.
- Missing collision shapes or unregistered provenance/license metadata.
