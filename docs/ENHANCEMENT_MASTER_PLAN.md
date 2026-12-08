# ZERO LINE — Master Photorealistic & Living-World Enhancement Plan

- **Document ID:** `DOC-ENH-001`
- **Version:** `1.0.0`
- **Last Updated:** `2026-12-08`
- **Baseline Preserved:** *Zero Line v1.0.0* (`Stages 0–10`, commit `6bb37e6`, `273/273` passing tests, `35` SHA-256 assets)
- **Machine-Readable Ledger:** [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) · [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md)

---

## 1. Measurable Before-State Visual & Telemetry Baseline (`v1.0.0`)

Captured directly on **Intel(R) Arc(TM) 130T GPU (8GB)** (`Vulkan 1.4.325`) via `--capture-visual-baseline` into [`tests/visual_baseline/before_v1_0_0/`](file:///h:/sniper/tests/visual_baseline/before_v1_0_0/baseline_metrics.json):

| Capture | Renderer | Resolution | Draw Calls | Primitives / Frame | RAM (MB) | VRAM (MB) | Visual Audit Findings |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `proving_ground_forward_plus.png` | `Forward+` | `1280x720` | `109` | `24,872` | `83.3` | `99.0` | Flat grey slab/green plane; stark white barriers; green primitive box; clipped/overlapping top-left HUD (`DEFECT-001`); flat cyan scope ocular |
| `boreal_outpost_forward_plus.png` | `Forward+` | `1280x720` | `170` | `152,806` | `89.7` | `110.8` | Faceted cone pine trees (`220` tris, `DEFECT-002`); flat pale sky with zero clouds/mountains (`DEFECT-003`); blocky grey cliffs & dark-box outpost (`DEFECT-004`); sparse dark grass tufts |
| `proving_ground_mobile.png` | `Forward Mobile` | `1280x720` | `34` | `24,874` | `75.8` | `63.2` | Clean mobile draw-call headroom (`<= 250` budget) |
| `boreal_outpost_mobile.png` | `Forward Mobile` | `1280x720` | `59` | `152,806` | `82.3` | `77.0` | Massive mobile & desktop GPU/RAM headroom for geometry, foliage, textures & lighting |

---

## 2. Four-Level Photorealistic Fidelity Standards (Macro → Minute)

1. **Macro (World Scale, Landscapes & Atmosphere):**
   - Connected multi-kilometer playable basins (`>= 1.5–2.5 km` sightlines) surrounded by distant mountain horizon rings (`4–12 km`), carved river valleys/watersheds, natural biome transitions, physical Rayleigh/Mie sky, layered volumetric clouds, and distance aerial perspective.
2. **Meso (Architecture, Vegetation, Roads & Wildlife):**
   - Multi-species Blender trees (`1,800–4,500` tris LOD0 with buttress roots, bark UV tiling, multi-tier branches & alpha-tested needle/leaf cards, `LOD0–LOD3`).
   - Regional Nordic/Alpine architecture with roofs, eaves, window frames, masonry/timber wear, walkable sniper interiors, terrain-conforming roads/bridges/power lines, and rigged multi-species wildlife (deer, raptors/crows, insects/fish).
3. **Micro (Characters, Hero Weapons, Materials & Lighting):**
   - Characters (`8,000–15,000` tris LOD0, `LOD0–LOD3`): anatomically proportioned heads/faces/eyes/hair, layered tactical gear/pouches, skin PBR microdetail, natural full-body IK & slope foot placement.
   - Hero weapons (`5,000–12,000` tris LOD0 including `mr762_talon`, `p9c_kestrel`, and new `s90_whisper` `.glb`): knurled elevation/windage turrets, picatinny rails, realistic dark coated optical lens shader, bipod/suppressor, weathered gunmetal/polymer ORM/Normal maps.
   - Expanded PBR library (`1024–2048 px`, `S3TC/BPTC` + `ETC2/ASTC`) covering skin, bark, foliage SSS, asphalt, weathered plaster/brick, timber, fabric, mud, moss, rain wetness, and dynamic reflective water.
4. **Minute (Surface Imperfections & Reactive Living Details):**
   - Zero runtime placeholder primitives (`DEFECT-006`), persistent snow/mud footprints, wind-bent foliage & grass, chipped bullet scars, daily NPC/civilian schedules, road patrol traffic, and location-dependent spatial audio.

---

## 3. Complete Technical Roadmap: Program → Stages → Phases → Subphases (Stages 11–18)

| Stage | Phase | Subphase | Objective & Key Deliverables | Est. Effort (h) | Token Cap |
| --- | --- | --- | --- | --- | --- |
| **11** | **11A** | **11.1** | **Baseline Capture, Machine-Readable Governance & Art/World Specs:** GPU screenshots (`before_v1_0_0/`), `SUBPHASE_TRACKER.json`, `validate_enhancement_tracker.py`, `DOC-ENH-001` | `1.10 h` | `40k` |
| **12** | **12A** | **12.1** | **Expanded PBR Material Library & Weathering:** Bark, foliage SSS, asphalt, brick/plaster, timber, fabric, skin, mud, moss, coated glass + rain wetness | `2.20 h` | `52k` |
| **12** | **12B** | **12.2** | **Physical Sky, Volumetric Clouds, Aerial Fog, GI & HUD Fix:** Physical atmosphere, clouds, interior/exterior exposure & fix `DEFECT-001` | `2.00 h` | `48k` |
| **12** | **12C** | **12.3** | **Rivers, Lakes & Dynamic Water Shader:** Depth absorption, flow ripples, Fresnel reflections, shoreline foam & mobile fallback | `1.80 h` | `44k` |
| **13** | **13A** | **13.1** | **Multi-Kilometer Panoramic Terrain & Horizons:** World partitioning, watersheds, distant mountain horizon ring & multi-biome blending | `2.40 h` | `54k` |
| **13** | **13B** | **13.2** | **Blender-Sculpted Geology & Caves:** Replace boxy cliffs (`DEFECT-004`) with stratified cliffs, outcrops, scree & walkable cave overhangs | `2.40 h` | `54k` |
| **13** | **13C** | **13.3** | **Anti-Tiling Triplanar Terrain & Async Streaming:** Stochastic macro-variation splat shader + seamless chunk/HLOD streaming | `2.00 h` | `48k` |
| **14** | **14A** | **14.1** | **Multi-Species Blender Trees & Dynamic Wind:** Replace cone pines (`DEFECT-002`) with rooted/branched pine, birch, oak & fallen logs (`LOD0–LOD3`) | `2.60 h` | `56k` |
| **14** | **14B** | **14.2** | **Undergrowth, Bushes, Ferns, Moss & Ground Scatter:** Ecologically clustered MultiMesh grass, ferns, heather, wildflowers & debris | `2.00 h` | `46k` |
| **14** | **14C** | **14.3** | **Rigged Multi-Species Wildlife & Ecological AI:** Deer/mammals, raptors/crows, insects/fish with grazing, resting, flocking & flee AI | `2.40 h` | `54k` |
| **15** | **15A** | **15.1** | **Regional Architecture & Walkable Interiors:** Nordic/Alpine timber-concrete houses, upgraded outpost/watchtower & furnished sniper interiors | `2.60 h` | `56k` |
| **15** | **15B** | **15.2** | **Roads, Highways, Bridges & Infrastructure:** Spline roads/dirt tracks, bridges, utility poles/cables, guardrails, drainage & signs | `2.20 h` | `50k` |
| **15** | **15C** | **15.3** | **Vehicles, Storytelling Props & Zero-Primitive Audit:** Blender utility trucks/props & elimination of all residual code primitives (`DEFECT-006`) | `2.00 h` | `48k` |
| **16** | **16A** | **16.1** | **Photorealistic Characters (`8k–15k` LOD0) & Variation:** Detailed anatomy, faces, eyes, hair, tactical gear & civilian variants (`DEFECT-005`) | `2.80 h` | `58k` |
| **16** | **16B** | **16.2** | **Hero Weapons & Coated Optics:** Overhaul `mr762_talon` & `p9c_kestrel`, author missing `s90_whisper.glb`, realistic lens shader | `2.40 h` | `54k` |
| **16** | **16C** | **16.3** | **Full-Body IK, Slope Foot Placement & Facial Expressions:** Motion warping, prone terrain conform, breathing & zero foot sliding | `2.20 h` | `50k` |
| **17** | **17A** | **17.1** | **Living World Schedules & Ambient Traffic:** Time/weather human schedules, occupations, interactions & road patrol/civilian traffic | `2.20 h` | `50k` |
| **17** | **17B** | **17.2** | **Persistent Minute World Interactions:** Snow/mud footprints, bent grass, chipped impact decals & dynamic environmental wear | `2.00 h` | `48k` |
| **17** | **17C** | **17.3** | **Cinematic Bullet-Cam, Framing/DOF & Spatial Audio:** Rack-focus bullet cam, wide establishing shots & location-dependent layered ambience | `2.00 h` | `46k` |
| **18** | **18A** | **18.1** | **Integrated Visual QA & Performance Re-Profiling:** Before/after screenshot verification + Intel Arc `130T` / `Forward Mobile` budget checks | `2.00 h` | `46k` |
| **18** | **18B** | **18.2** | **Five-Platform Parity & Final v2.0.0 Release Acceptance:** Full 5-platform `release_pipeline.ps1`, SHA-256 provenance, SBOM & acceptance sign-off | `1.80 h` | `44k` |

---

## 4. Non-Negotiable Execution & Budget Controls
- **Single-Subphase Execution:** Execute exactly ONE approved subphase at a time; never advance automatically.
- **80% / 100% Budget Gates:** Warn at `80%` token/time usage; pause and request revised approval at `100%`.
- **Performance Guardrails:** Maintain `>= 60 FPS` (`<= 16.6 ms` avg) uncapped on Intel Arc `130T` (`Medium` tier), `<= 3.5 GB` desktop RAM / `<= 1.8 GB` mobile RAM, and `<= 250` draw calls on `Forward Mobile`.
