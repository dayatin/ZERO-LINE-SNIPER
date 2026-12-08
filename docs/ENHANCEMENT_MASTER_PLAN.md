# ZERO LINE — Master Photorealistic & Living-World Technical Enhancement Plan

- **Document ID:** `DOC-ENH-001`
- **Version:** `2.0.0` (Comprehensive Stage/Phase/Subphase Implementation Blueprint)
- **Last Updated:** `2026-12-08`
- **Preserved Baseline:** *Zero Line v1.0.0* (`Stages 0–10`, commit `6bb37e6`, `120` `.gd` files / `18,342` LOC, `33` JSON catalogs, `35` SHA-256 assets, `273/273` tests passing; `Subphase 11.1` baseline captured at `201978c` with `275/275` tests passing)
- **Synchronized Trackers:** [`SUBPHASE_TRACKER.json`](file:///h:/sniper/SUBPHASE_TRACKER.json) · [`SUBPHASE_TRACKER.md`](file:///h:/sniper/SUBPHASE_TRACKER.md)
- **Workstation & Runtime Guardrails:** Windows 11, `16 GB` RAM, Intel Core Ultra 5 225H, **Intel Arc 130T iGPU (8 GB)** (`>= 60 FPS` uncapped / `<= 16.6 ms` avg on `Medium` tier, `<= 3.5 GB` desktop RAM, `<= 1.8 GB` mobile RAM, `<= 250` draw calls on `Forward Mobile`).

---

## 1. Audited Before-State Baseline & Logged Visual Defects (`v1.0.0`)

Measured via `--capture-visual-baseline` on Intel Arc `130T` (`Vulkan 1.4.325`) under [`tests/visual_baseline/before_v1_0_0/`](file:///h:/sniper/tests/visual_baseline/before_v1_0_0/baseline_metrics.json):

| Capture | Renderer | Resolution | Draw Calls | Primitives / Frame | RAM (MB) | VRAM (MB) |
| --- | --- | --- | --- | --- | --- | --- |
| `proving_ground_forward_plus.png` | `Forward+` | `1280x720` | `109` | `24,872` | `83.3` | `99.0` |
| `boreal_outpost_forward_plus.png` | `Forward+` | `1280x720` | `170` | `152,806` | `89.7` | `110.8` |
| `proving_ground_mobile.png` | `Forward Mobile` | `1280x720` | `34` | `24,874` | `75.8` | `63.2` |
| `boreal_outpost_mobile.png` | `Forward Mobile` | `1280x720` | `59` | `152,806` | `82.3` | `77.0` |

### Visual & Technical Defects Confirmed from Live Screenshots
- **`DEFECT-001` (High — UI/HUD):** Top-left HUD overlay clips at `x < 0` with overlapping telemetry labels in both `ProvingGroundLevel` and `BorealOutpostLevel`.
- **`DEFECT-002` (Critical — Vegetation):** `prop_pine_tree_v1` (`220` tris LOD0) renders as faceted stacked cones with flat shading; `prop_grass_clump_v1` (`54` tris) renders as sparse dark silhouettes.
- **`DEFECT-003` (Critical — Atmosphere/Horizon):** Sky is a flat pale gradient with zero clouds, zero distant mountain skyline/horizon ring, and no aerial perspective or height fog.
- **`DEFECT-004` (Critical — Architecture/Geology):** `env_cliff_modular_v1` (`792` tris) renders as stepped grey boxes; `env_field_outpost_v1` (`264` tris) renders as a stark dark box with a square hole; proving ground sits on a flat grey slab.
- **`DEFECT-005` (High — Weapons/Characters):** `wpn_mr762_talon_v1` (`1,148` tris) has blocky receiver/scope and flat cyan ocular disk; characters are `836–996` tris LOD0 with no facial microdetail; `s90_whisper.json` has no 3D `.glb`.
- **`DEFECT-006` (Medium — Residual Code Primitives):** `BoxMesh`/`CylinderMesh`/`QuadMesh`/`PlaneMesh` remain in `forensic_trace_manager.gd`, `proving_ground.gd`, `boreal_outpost_level.gd`, `atmosphere_controller.gd`, and `foliage_field.gd`.

---

## 2. Four-Level Photorealistic Fidelity Standards (Macro → Minute)

| Detail Level | Scope | Quantitative Engineering & Art Standards |
| --- | --- | --- |
| **Macro** | World scale, terrain, biomes, sky & horizon | `1.5–2.5 km` connected playable basins, `4–12 km` distant horizon mountain ring, carved watersheds/rivers/lakes, physical Rayleigh/Mie sky + layered clouds + aerial perspective |
| **Meso** | Architecture, trees, roads, rocks & wildlife | Blender trees `1,800–4,500` tris LOD0 (`LOD0–LOD3`, roots/branches/leaf cards); regional timber/concrete architecture with walkable sniper interiors; spline roads/bridges/poles; rigged deer/raptors/insects |
| **Micro** | Characters, weapons, PBR materials & lighting | Characters `8,000–15,000` tris LOD0 (anatomical faces, eyes, hair, layered tactical gear, skin PBR); hero rifles `5,000–12,000` tris LOD0 (rails, knurled turrets, coated lens shader); `16+` seamless `1024–2048 px` PBR families (`S3TC/BPTC` + `ETC2/ASTC`) |
| **Minute** | Surface wear, decals & living micro-reactions | Zero runtime primitive placeholders; snow/mud footprint decals, grass bending under actors, persistent bullet/masonry impact chips, rain wetness darkening, wind-swept cloth/debris, NPC daily schedules & traffic |

---

## 3. Comprehensive Technical Breakdown: Stages 11–18 (Phases, Subphases & Exact Implementation)

---

### STAGE 11 — Baseline Audit, Machine-Readable Governance & Visual Realism Architecture

#### Phase 11A · Subphase `11.1` — Enhancement Baseline Capture, Machine-Readable Governance & Art/World Specs (`COMPLETED` at `201978c`)
- **Objective:** Lock verifiable Vulkan before-state screenshots/metrics, machine-readable `SUBPHASE_TRACKER.json`, DAG validator, and `DOC-ENH-001` before modifying art/rendering.
- **Implemented:** `--capture-visual-baseline` in `game/core/app_root.gd`, 4 Intel Arc `130T` PNGs + `baseline_metrics.json`, `SUBPHASE_TRACKER.json`, `tools/validate_enhancement_tracker.py` (wired into `.github/workflows/ci.yml`), `tests/unit/test_visual_baseline_and_tracker.gd` (`275/275` passing), and `DOC-ENH-001`.
- **Budget:** Est `1.10 h` / `40k` cap | Actual `~0.85 h` / `~28k` tokens.

---

### STAGE 12 — Photorealistic PBR Materials, Physically Plausible Lighting, Volumetrics & Water

#### Phase 12A · Subphase `12.1` — Expanded High-Resolution PBR Material Library & Surface Weathering
- **Objective:** Expand the PBR catalog from `6` to `16` seamless `1024x1024` PBR material families with ORM channel packing (`R=AO, G=Roughness, B=Metallic`), OpenGL Normal maps, and runtime weather wetness.
- **Exact Implementation Tasks:**
  1. Extend `tools/blender/build_pbr_material_library.py` (Blender `4.5.10 LTS`) to procedurally generate, bake, and export `10` new seamless tileable PBR families (`30` PNG maps):
     - `mat_conifer_bark` (deep vertical bark fissures, lichen tint, roughness `0.78–0.94`)
     - `mat_foliage_needles` (evergreen needle clusters + leaf veins, translucency/SSS metadata)
     - `mat_weathered_asphalt` (aggregate grain, tar cracks, faded wheel tracks)
     - `mat_aged_timber` (weathered Nordic planks, nail stains, grain normal)
     - `mat_weathered_plaster` (chipped rural concrete/stucco with damp base staining)
     - `mat_tactical_fabric` (ripstop canvas/Cordura weave micro-normal)
     - `mat_human_skin` (micro-pore albedo/roughness `0.38–0.55`, subtle subsurface tint)
     - `mat_wet_mud` (dark organic mud, specular wet pockets roughness `0.18–0.65`)
     - `mat_forest_moss` (velvety moss/humus ground transition)
     - `mat_coated_optic_glass` (low-albedo dark multi-coated anti-reflective tactical glass, metallic `0.1`, roughness `0.05`)
  2. Save editable `.blend` material sources under `art-source/materials/`, render visual QA preview PNGs, emit `PASS` QA JSON reports, visually inspect renders, and register all `30` new PNGs in `assets/PROVENANCE.json` with exact `asset_sha256` & `size_bytes`.
  3. Update `game/data/materials/pbr_library.json` and `game/world/pbr_material_library.gd` to load all `16` families and expose `apply_weather_wetness(wetness_01: float)` (darkening porous albedos up to `0.62x`, clamping wet roughness toward `0.16`, zero per-frame allocations).
  4. Sync via `scripts/sync_assets_to_game.py` and extend `tests/unit/test_pbr_material_library.gd`.
- **Agents:** `material-texture-artist`, `technical-artist-pipeline`, `graphics-rendering-engineer`.
- **Acceptance Criteria:** `65/65` assets pass `test_asset_pipeline.py` & `audit_provenance_and_deps.py`; visual QA previews verified; `apply_weather_wetness()` tested; `275+` Godot tests pass x2.
- **Budget:** `2.20 h` aggregate (`0.85 h` elapsed) | `34k` best / `52k` cap.

#### Phase 12B · Subphase `12.2` — Physical Sun/Sky, Volumetric Clouds, Aerial Fog, GI Transitions & HUD Clipping Fix
- **Objective:** Eliminate flat pale skies (`DEFECT-003`) and top-left HUD clipping (`DEFECT-001`) while adding physically plausible sky scattering, layered clouds, aerial perspective, and interior/exterior lighting transitions.
- **Exact Implementation Tasks:**
  1. Author `game/world/shaders/sky_volumetric_clouds.gdshader`: physical Rayleigh + Mie sun-disc atmospheric scattering, horizon haze gradient, dual-layer animated FBM cumulus/cirrus clouds driven by `wind_velocity` & `cloud_coverage`, and sun-angle dawn/dusk color shift.
  2. Upgrade `game/world/atmosphere_controller.gd`: replace flat `ProceduralSkyMaterial` with `ShaderMaterial` (`sky_volumetric_clouds.gdshader`), configure `Environment` ACES Filmic tonemapping, subtle SSAO + glow bloom on `Forward+`, aerial perspective distance/height fog (`fog_aerial_perspective`, `volumetric_fog_enabled` on Desktop `High`/`Medium`, fast depth fog on `Low`/`Forward Mobile`), and automatic `apply_weather_wetness()` binding to `PbrMaterialLibrary`.
  3. Implement `InteriorExposureZone` helper (`game/world/interior_exposure_zone.gd`) with `ReflectionProbe` + smooth camera exposure/ambient adaptation when entering/exiting buildings or caves.
  4. **Fix `DEFECT-001`:** Audit and fix `game/ui/tactical_hud_controller.gd` & `game/ui/responsive_safe_container.gd` anchor/offset math so top-left HUD cards never clip at `x < 0` or overlap weapon/mission labels at `1280x720`, `1920x1080`, or ultrawide/mobile viewports.
  5. Capture Vulkan `Forward+` & `Forward Mobile` verification screenshots and inspect them visually.
- **Agents:** `graphics-rendering-engineer`, `ui-ux-designer`, `qa-performance-engineer`.
- **Acceptance Criteria:** Visually verified clouds/sky/aerial haze + unclipped non-overlapping HUD; `Forward+` uncapped `>= 180 FPS` on Intel Arc `130T`; `Forward Mobile` `<= 250` draw calls; unit & integration tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `32k` best / `48k` cap.

#### Phase 12C · Subphase `12.3` — Rivers, Lakes, Wet Shorelines & Dynamic Water Shader System
- **Objective:** Add physically plausible animated rivers, alpine lakes, wet shorelines, and surface reflections/refractions that scale cleanly to mobile.
- **Exact Implementation Tasks:**
  1. Author `game/world/shaders/realistic_water.gdshader`: depth-based Beer-Lambert water absorption (shallow turquoise/amber to deep slate), dual scrolling normal waves driven by flow direction & wind speed, Schlick Fresnel sky/environment reflections, depth-based shoreline foam, and `MOBILE_QUALITY` fast path.
  2. Create `game/world/water_body_controller.gd` managing lake planes and spline river ribbons with wet-bank shoreline transitions, buoyancy/splash hook into `ImpactVfxManager` & `AcousticBallisticsController` (bullet water splashes + acoustic splash sound), and `BorealOutpostLevel` alpine stream/pond integration.
  3. Add unit/integration tests (`tests/unit/test_water_and_lighting.gd`) verifying shader uniform updates, wind coupling, and ballistic water impact classification.
- **Agents:** `graphics-rendering-engineer`, `environment-artist`, `audio-vfx-specialist`.
- **Acceptance Criteria:** Visually verified water reflections, depth fade, and shoreline foam in playable scene; water bullet impacts trigger splash VFX/audio; all tests pass x2.
- **Budget:** `1.80 h` aggregate (`0.70 h` elapsed) | `28k` best / `44k` cap.

---

### STAGE 13 — Expansive Multi-Biome Landscapes, Panoramic Vistas & Macro-to-Minute Terrain

#### Phase 13A · Subphase `13.1` — Multi-Kilometer World Partitioning, Watersheds, Distant Horizons & Biomes
- **Objective:** Transform small single-patch maps into connected multi-kilometer panoramic landscapes (`>= 2 km` sightlines) with carved watersheds, distant mountain horizons, and rich biome transitions.
- **Exact Implementation Tasks:**
  1. Create `game/world/horizon_vista_ring.gd` generating a low-draw-call (`<= 4` draw calls) `4–12 km` distant mountain/ridge/valley panorama ring seamlessly encircling the playable basin with atmospheric aerial-perspective blending.
  2. Upgrade `game/world/terrain_chunk_builder.gd` to support multi-tile (`3x3` / `5x5` partitioned `256m–512m` chunks = `1.5–2.5 km` playable span) hydraulic-erosion-inspired ridges, river valleys, lakes, and smooth altitude/moisture biome masks.
  3. Expand `game/data/biomes/` with new ecological biome specs (`temperate_forest.json`, `coastal_wetland.json`, `mountain_pass.json`) alongside upgraded `boreal_alpine.json`, `arid_canyon.json`, and `subarctic_snow.json` so `OpenWorldDirector` transitions geographically coherent landscapes.
  4. Integrate multi-chunk terrain + distant horizon vista ring into `BorealOutpostLevel` & `ProvingGroundLevel` (replacing the flat green proving-ground plane with a scenic fenced mountain valley firing range!).
- **Agents:** `environment-artist`, `gameplay-engine-engineer`, `graphics-rendering-engineer`.
- **Acceptance Criteria:** Visually verified panoramic mountain vistas and multi-biome valley depth in both levels; sightlines `>= 1,500 m`; `Forward Mobile` draw calls `<= 250`; tests pass x2.
- **Budget:** `2.40 h` aggregate (`0.90 h` elapsed) | `36k` best / `54k` cap.

#### Phase 13B · Subphase `13.2` — Blender-Sculpted Cliffs, Rock Outcrops, Scree, Riverbanks & Walkable Caves
- **Objective:** Replace blocky stepped cliffs (`DEFECT-004`) with geographically realistic sculpted rock strata, mossy outcrops, talus scree, and traversable rock cave overhangs.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_cliff_modular_asset.py` and `tools/blender/build_boulder_cluster_asset.py` in Blender `4.5.10 LTS` using multi-octave displaced strata, sharp fracture edges, bevels, clean UV unwrap, baked normal/AO detail, and `LOD0` (`3,500–6,000` tris) → `LOD1` → `LOD2` → `LOD3` + convex `_COL`.
  2. Author new `tools/blender/build_cave_overhang_asset.py` (walkable alpine rock cave / sniper hideout with interior rock ribs, exterior moss cap, and `InteriorExposureZone` hook) and `tools/blender/build_riverbank_scree_asset.py`.
  3. Render Blender visual QA previews, inspect geometry/silhouettes, register SHA-256 checksums in `assets/PROVENANCE.json`, sync to `game/assets/`, and place in `BorealOutpostLevel` with natural non-symmetrical clustering.
- **Agents:** `environment-artist`, `technical-artist-pipeline`, `material-texture-artist`.
- **Acceptance Criteria:** Zero blocky cliff prisms in visual QA; all new/updated `.glb` pass `validate_asset.py` & `test_asset_pipeline.py`; playable cave overhang traversable by player; tests pass x2.
- **Budget:** `2.40 h` aggregate (`0.95 h` elapsed) | `36k` best / `54k` cap.

#### Phase 13C · Subphase `13.3` — Triplanar Macro-Variation Terrain Shader, Async Streaming & HLOD Impostors
- **Objective:** Eliminate repeating ground texture tiling at sniper zoom distances (`16x–24x`) and stream multi-kilometer terrain chunks + HLODs smoothly without frame hitches.
- **Exact Implementation Tasks:**
  1. Upgrade `game/world/shaders/terrain_biome_splat.gdshader`: add stochastic UV rotation/offset anti-tiling, macro color/roughness variation noise (`50–200 m` wavelength), triplanar cliff-wall projection on steep slopes (`slope > 38 deg`), wet-bank mud blending near water elevation, and snow-line accumulation driven by weather.
  2. Upgrade `game/world/world_lod_and_streaming.gd` with bounded per-frame async chunk activation, distance-based HLOD impostor swapping for distant buildings/forest clusters, and hysteresis to prevent pop-in thrashing.
  3. Add stress benchmark & unit test verifying zero tiling seam artifacts and `p99 <= 16.6 ms` during sector streaming transitions.
- **Agents:** `graphics-rendering-engineer`, `gameplay-engine-engineer`, `qa-performance-engineer`.
- **Acceptance Criteria:** Visually verified zero ground tiling at `1x` and `16x` scope zoom; smooth streaming across `3` sectors with `0` script errors/leaks; tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `32k` best / `48k` cap.

---

### STAGE 14 — Living Vegetation, Multi-Species Ecosystems & Believable Wildlife

#### Phase 14A · Subphase `14.1` — Realistic Blender Tree Species (Pine, Birch, Oak, Fallen Logs) & Dynamic Wind
- **Objective:** Eliminate cone pine trees (`DEFECT-002`) by producing realistic multi-species Blender trees with buttress roots, bark-textured trunks, secondary branches, layered alpha-tested foliage cards, and wind physics.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_pine_tree_asset.py` (mature boreal spruce/pine, `2,400–3,800` tris LOD0: flared roots, organic curved trunk, 4–5 tiers of irregular boughs with layered needle-card planes, `LOD0–LOD3` billboard/low-poly impostor, trunk `_COL`).
  2. Author new `tools/blender/build_birch_tree_asset.py` (white-bark silver birch with fine upper branches & autumn/summer leaf canopy cards) and `tools/blender/build_fallen_log_asset.py` (moss-covered downed timber with splintered trunk & root wad for sniper cover).
  3. Upgrade `game/world/shaders/foliage_wind_sway.gdshader` with vertex-color masked trunk sway + branch gust oscillation + leaf flutter + backlit subsurface translucency (`BACKLIGHT`) responding to real-time `WindField` gusts.
  4. Render & inspect Blender previews, register SHA-256 in `PROVENANCE.json`, sync, and populate `BorealOutpostLevel` & `ProvingGroundLevel` perimeter with ecologically clustered multi-species forests (no grid spacing or cloned identical rotations/scales).
- **Agents:** `environment-artist`, `technical-artist-pipeline`, `graphics-rendering-engineer`.
- **Acceptance Criteria:** Zero cone trees remaining; visually verified realistic forest silhouette & backlit foliage; `Forward Mobile` draw calls `<= 250` via `MultiMeshInstance3D`; tests pass x2.
- **Budget:** `2.60 h` aggregate (`1.00 h` elapsed) | `38k` best / `56k` cap.

#### Phase 14B · Subphase `14.2` — Realistic Grasses, Ferns, Bushes, Wildflowers, Moss & Ground Scatter
- **Objective:** Replace sparse dark grass tufts with lush, ecologically grounded multi-layer ground cover and minute forest-floor debris.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_grass_clump_asset.py` (curved natural meadow blades with tip color gradient & AO darkening at base, `180–320` tris LOD0 / `48` tris LOD1).
  2. Author `tools/blender/build_undergrowth_kit.py` producing `prop_fern_cluster_v1.glb`, `prop_alpine_bush_v1.glb` (juniper/heather shrub usable for prone sniper concealment), and `prop_ground_debris_v1.glb` (pebbles, pine cones, dead twigs, wildflower sprigs).
  3. Upgrade `game/world/foliage_field.gd`: slope/altitude/moisture-aware Poisson-disc clustering (ferns in damp shade near trees/streams, heather on rocky slopes, dense grass in clearings, zero placement on roads/interiors), per-instance seasonal tint variation, distance fade, and stealth concealment integration with `StealthCamouflageEvaluator`.
- **Agents:** `environment-artist`, `technical-artist-pipeline`, `gameplay-engine-engineer`.
- **Acceptance Criteria:** Visually verified lush multi-layer ground cover with zero floating blades; concealment in bushes updates `StealthCamouflageEvaluator`; `MultiMesh` batching keeps draw calls within budget; tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `30k` best / `46k` cap.

#### Phase 14C · Subphase `14.3` — Rigged Mammals, Birds, Insects/Aquatic Life & Ecological Wildlife AI
- **Objective:** Build an authentic multi-species wildlife ecosystem reacting naturally to weather, time of day, human movement, and gunshots.
- **Exact Implementation Tasks:**
  1. Author rigged Blender wildlife:
     - `tools/blender/build_wildlife_deer_asset.py` (`chr_wildlife_deer_v1.glb`: anatomical quadruped skeleton, `2,800–4,200` tris LOD0, `LOD0–LOD2`, baked walk/trot/graze/alert/flee clips).
     - Overhaul `tools/blender/build_wildlife_crow_asset.py` (`prop_wildlife_crow_v1.glb`: articulated wings/tail/beak, `550–850` tris LOD0, wing-flap & glide cycles).
     - `tools/blender/build_wildlife_ambient_kit.py` (butterflies/dragonflies & shallow-river trout mesh cards for GPU-instanced ambient life).
  2. Create `game/world/wildlife_ecosystem_controller.gd` extending `WildlifeFlockController`: habitat home ranges (deer grazing clearings at dawn/dusk, sheltering in timber during blizzards/rain; crows perching/circling; insects near water in clear weather), acoustic/visual human detection, stampede/flush alerts that can also tip off nearby enemy guards (`EventBus.wildlife_alarm_triggered`).
  3. Add unit/integration tests (`tests/integration/test_wildlife_ecosystem_sim.gd`).
- **Agents:** `character-artist-3d`, `rigging-animation-specialist`, `npc-ai-simulation-engineer`.
- **Acceptance Criteria:** Visually verified rigged deer & crows with zero rig/skinning errors; wildlife reacts to weather & gunshots cleanly; tests pass x2.
- **Budget:** `2.40 h` aggregate (`0.95 h` elapsed) | `36k` best / `54k` cap.

---

### STAGE 15 — Regional Architecture, Walkable Interiors, Roads & Infrastructure

#### Phase 15A · Subphase `15.1` — Culturally Coherent Village/Industrial Architecture Kits & Walkable Interiors
- **Objective:** Replace stark blocky buildings (`DEFECT-004`) with authentic Nordic/Alpine timber-and-concrete structures featuring weathered exteriors, pitched roofs, framed windows, and furnished walkable sniper interiors.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_field_outpost_asset.py` (corrugated roof overhang, weathered concrete foundation, steel reinforcement beams, glazed window mullions, interior desk/radio/weapon rack/wall paneling, walkable doorway/stairs, `LOD0–LOD2` + exact multi-part `_COL`).
  2. Overhaul `tools/blender/build_watchtower_asset.py` (cross-braced timber/steel frame, weathered catwalk planks, safety rails, corrugated canopy roof, climbed ladder aligned with `ClimbableVolume`).
  3. Author `tools/blender/build_regional_house_asset.py` (`env_nordic_cabin_v1.glb` & `env_industrial_substation_v1.glb`) with regional architectural details (stone plinths, wood siding, chimneys, gutters, weathering grime) and furnished sniper overlook windows.
  4. Integrate `InteriorExposureZone` + acoustic interior reverb triggers into walkable interiors in `BorealOutpostLevel`.
- **Agents:** `environment-artist`, `material-texture-artist`, `technical-artist-pipeline`.
- **Acceptance Criteria:** Zero flat-box buildings in visual QA; player walks smoothly into/out of outpost & cabin with interior lighting/audio transition; `test_asset_pipeline.py` & Godot tests pass x2.
- **Budget:** `2.60 h` aggregate (`1.00 h` elapsed) | `38k` best / `56k` cap.

#### Phase 15B · Subphase `15.2` — Asphalt Highways, Mountain Dirt Tracks, Bridges, Power Lines, Signs & Drainage
- **Objective:** Connect landmarks, villages, and outposts with geographically believable road networks, bridges, utility infrastructure, and surface deterioration.
- **Exact Implementation Tasks:**
  1. Create `game/world/road_network_builder.gd` generating terrain-conforming spline ribbons for weathered asphalt highways (painted lane markings, shoulder gravel, cracks) and mountain dirt tracks (wheel ruts, mud puddles) with automatic foliage exclusion masks.
  2. Author `tools/blender/build_infrastructure_kit.py` producing: `env_concrete_bridge_v1.glb` (spanning river valleys with guardrails & abutments), `prop_utility_pole_v1.glb` (wooden/steel power poles with insulators & catenary cable meshes), `prop_road_sign_v1.glb` (weathered regional kilometer/warning signs), and `prop_culvert_drain_v1.glb`.
  3. Integrate a continuous mountain supply road + bridge + power line corridor into `BorealOutpostLevel` linking the sector outpost, cabin, and river crossing.
- **Agents:** `environment-artist`, `gameplay-engine-engineer`, `technical-artist-pipeline`.
- **Acceptance Criteria:** Visually verified road/bridge/power-line continuity conforming to terrain with zero floating poles or z-fighting; AI patrol & navmesh traverse bridge cleanly; tests pass x2.
- **Budget:** `2.20 h` aggregate (`0.85 h` elapsed) | `34k` best / `50k` cap.

#### Phase 15C · Subphase `15.3` — Blender Vehicles, Storytelling Props & Zero-Primitive Runtime Audit
- **Objective:** Add weathered military/civilian vehicles and environmental storytelling props while eliminating every residual runtime code primitive (`DEFECT-006`).
- **Exact Implementation Tasks:**
  1. Author `tools/blender/build_utility_truck_asset.py` (`prop_utility_truck_v1.glb`: 4x4 tactical/civilian off-road utility vehicle with chassis, cab interior, glass, tires, suspension, headlights, `3,500–5,500` tris LOD0, `LOD0–LOD2`, separate wheels for Stage 17 traffic rotation).
  2. Author `tools/blender/build_storytelling_props_kit.py` (`prop_supply_crates_v1.glb`, `prop_fuel_drum_v1.glb`, `prop_sandbag_wall_v1.glb`, `prop_ammo_case_v1.glb`) and upgrade `prop_concrete_barrier_v1` & `prop_range_bench_v1` with chipped concrete/steel wear.
  3. **Eliminate `DEFECT-006`:** Replace residual `BoxMesh`/`CylinderMesh`/`PlaneMesh`/`QuadMesh` in `forensic_trace_manager.gd`, `proving_ground.gd`, `boreal_outpost_level.gd`, `atmosphere_controller.gd`, and `foliage_field.gd` with proper Blender meshes, `Decal` nodes, or procedural terrain/shader meshes. Add an automated test asserting zero primitive blockout meshes in production level builders!
- **Agents:** `environment-artist`, `technical-artist-pipeline`, `qa-performance-engineer`.
- **Acceptance Criteria:** Automated zero-primitive audit passes (`0` residual placeholder primitives); vehicles & props visually inspected and SHA-256 registered; tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `32k` best / `48k` cap.

---

### STAGE 16 — Photorealistic Characters, Hero Weapons, Facial Microdetail & Natural Animation

#### Phase 16A · Subphase `16.1` — High-Detail Anatomical Characters (`8k–15k` LOD0), Faces, Eyes, Hair & NPC Variation
- **Objective:** Replace ultra-low-poly `836–996` tri characters (`DEFECT-005`) with photorealistic, anatomically proportioned 27-bone rigged characters with detailed heads, faces, eyes, hair, layered tactical clothing, and NPC variation.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_operator_sniper_character.py` (`8,000–13,000` tris LOD0 -> `LOD1` ~4k -> `LOD2` ~1.5k -> `LOD3` ~600): realistic anatomical silhouette, sculpted face with eye sockets/eyeballs/brows/nose/lips, layered hood/ghillie shoulders, plate carrier pouches, gloves, boots, skin + fabric PBR materials, preserving canonical 27-bone `SkeletonProfileHumanoid` & ARKit facial blendshapes.
  2. Overhaul `tools/blender/build_enemy_rifleman_character.py` (`8,000–12,000` tris LOD0) with realistic helmet/balaclava/face variants, chest rig, radio pack, knee pads, and PBR weathering.
  3. Author `tools/blender/build_civilian_variant_character.py` (`chr_civilian_worker_v1.glb`: winter parka/field jacket, beanie/hair, natural civilian posture) and material-tint variation slots in `CharacterVisualRig` so squads and civilians never look cloned.
  4. Run `validate_rig_rom.py` (stretch `<= 1.06`, `0` invalid verts) and inspect multi-angle Blender turntable + close-up face renders.
- **Agents:** `character-artist-3d`, `material-texture-artist`, `rigging-animation-specialist`.
- **Acceptance Criteria:** `validate_rig_rom.py` passes on all character models; close-up facial/gear visual QA approved; SHA-256 provenance updated; tests pass x2.
- **Budget:** `2.80 h` aggregate (`1.10 h` elapsed) | `40k` best / `58k` cap.

#### Phase 16B · Subphase `16.2` — Hero Weapons (`MR-762`, `P9C`, New `S90 Whisper` `.glb`) & Realistic Coated Optics
- **Objective:** Upgrade first-person and world weapons to hero photorealistic fidelity (`5k–12k` tris LOD0), eliminate the flat cyan scope disk (`DEFECT-005`), and deliver the missing `s90_whisper` 3D rifle.
- **Exact Implementation Tasks:**
  1. Overhaul `tools/blender/build_mr762_talon_weapon.py` (`7,000–11,000` tris LOD0): fluted precision barrel, detailed muzzle brake/suppressor threads, full M-LOK handguard & Picatinny top rail, articulated bolt handle/chamber, knurled elevation/windage optic turrets, articulated bipod legs, adjustable cheek rest, weathered gunmetal + polymer PBR maps.
  2. Overhaul `tools/blender/build_p9c_kestrel_weapon.py` (`4,500–6,500` tris LOD0): slide serrations, tritium iron sights, tactical threaded barrel/suppressor, textured polymer grip.
  3. Author **new `tools/blender/build_s90_whisper_weapon.py`** (`wpn_s90_whisper_v1.glb`: integrally suppressed subsonic bolt-action tactical rifle with baffled shroud, wrapped forend, and compact low-profile optic) and bind it in `game/data/weapons/s90_whisper.json` & `WeaponViewmodelRig`.
  4. Upgrade `game/world/shaders/scope_lens.gdshader` & ocular mesh material to dark multi-coated optical glass with subtle green/magenta Fresnel lens reflection and realistic vignette/reticle depth (eliminating the solid cyan disk!).
- **Agents:** `character-artist-3d`, `material-texture-artist`, `technical-artist-pipeline`.
- **Acceptance Criteria:** All `3` weapon specs have dedicated hero `.glb` models; first-person Vulkan screenshot visually verified; `test_asset_pipeline.py` & weapon tests pass x2.
- **Budget:** `2.40 h` aggregate (`0.90 h` elapsed) | `36k` best / `54k` cap.

#### Phase 16C · Subphase `16.3` — Full-Body IK Slope Adaptation, Motion Warping, Breathing & Facial Expressions
- **Objective:** Eliminate foot sliding, floating feet on slopes, weapon-wall clipping, and stiff transitions with full-body IK, grounded locomotion blending, and facial/breathing life.
- **Exact Implementation Tasks:**
  1. Upgrade `game/characters/full_body_ik_solver.gd`: dual-foot raycast terrain normal alignment, pelvis height drop on uneven slopes/stairs, prone spine/hip terrain conformity, and left-hand forend IK grip locking to weapon rail socket.
  2. Upgrade `game/characters/locomotion_anim_controller.gd` & `game/characters/motion_warper.gd`: velocity-matched stride scaling (zero foot sliding), momentum lean on sprint turns, smooth stand/crouch/prone/crawl/vault/climb blend curves, breathing chest/shoulder oscillation synced with `PlayerController.heart_rate_bpm`, and eye-blink / alert-squint / recoil-flinch facial blendshape drivers.
  3. Extend `tests/integration/test_ik_and_motion_warping.gd` to assert foot-ground error `<= 2 cm` on `25 deg` slopes and valid prone alignment.
- **Agents:** `rigging-animation-specialist`, `gameplay-engine-engineer`.
- **Acceptance Criteria:** Zero foot sliding or slope floating in integration tests; prone conformity & facial drivers verified; all tests pass x2.
- **Budget:** `2.20 h` aggregate (`0.85 h` elapsed) | `34k` best / `50k` cap.

---

### STAGE 17 — Living World AI, Schedules, Traffic & Cinematic Audio-Visual Polish

#### Phase 17A · Subphase `17.1` — Daily Human Schedules, Occupations, Civilian Reactions & Ambient Traffic
- **Objective:** Make settlements and patrol routes feel genuinely inhabited with non-synchronized daily schedules, varied human occupations, and road traffic.
- **Exact Implementation Tasks:**
  1. Create `game/ai/daily_schedule_director.gd`: time-of-day (`AtmosphereController.hour_24`) and weather-driven routine slots (dawn guard shift change, daytime radio/mechanic/woodcutting/supply tasks, rain sheltering under eaves/indoors, dusk perimeter sweep, night lantern/watchtower duty) with randomized phase offsets so NPCs never move in robotic unison.
  2. Create `game/ai/road_traffic_controller.gd`: drives `prop_utility_truck_v1` convoys/civilian vehicles along `RoadNetworkBuilder` splines with rotating wheels, headlights at night/fog, dust wakes, braking for obstacles/pedestrians, and tactical stop-and-dismount when ambushed.
  3. Add unit/integration tests (`tests/integration/test_living_schedules_and_traffic_sim.gd`).
- **Agents:** `npc-ai-simulation-engineer`, `gameplay-engine-engineer`.
- **Acceptance Criteria:** NPCs shift tasks smoothly across dawn/day/rain/night without synchronization; vehicles follow road splines and react to gunfire; AI step time remains `<= 1.5 ms` avg under `AiLodScheduler`; tests pass x2.
- **Budget:** `2.20 h` aggregate (`0.85 h` elapsed) | `34k` best / `50k` cap.

#### Phase 17B · Subphase `17.2` — Persistent Snow/Mud Footprints, Disturbed Foliage, Impact Scars & Wear
- **Objective:** Deliver minute reactive physical interactions across snow, mud, vegetation, and destructible surface materials.
- **Exact Implementation Tasks:**
  1. Upgrade `game/world/forensic_trace_manager.gd`: spawn oriented PBR boot-print `Decal` nodes on snow/mud/soil synced to actual left/right footstep phases, tire-track decals behind `RoadTrafficController` vehicles, and persistent chipped stone/concrete/wood/metal bullet impact decals.
  2. Wire actor world-position shader uniform (`u_actor_trample_pos` / radius) into `foliage_wind_sway.gdshader` so grass & ferns visibly bend away from the player, crawling sniper, and walking deer/NPCs and spring back smoothly.
  3. Upgrade `game/vfx/impact_vfx_manager.gd` with surface-matched debris chips, dust hang-time drifting with wind velocity, snow puff clouds, and brass casing ejection arcs.
- **Agents:** `graphics-rendering-engineer`, `audio-vfx-specialist`, `gameplay-engine-engineer`.
- **Acceptance Criteria:** Footprints, tire tracks, grass trample, and bullet decals verified cleanly with bounded pool caps (zero leaks); tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `32k` best / `48k` cap.

#### Phase 17C · Subphase `17.3` — Enhanced Bullet-Cam Framing/DOF, Wide Establishing Shots & Spatial Audio Polish
- **Objective:** Elevate cinematic storytelling, camera optics, and location-dependent acoustic immersion.
- **Exact Implementation Tasks:**
  1. Upgrade `game/cinematics/bullet_follow_camera.gd`: smooth spring-damped barrel-exit-to-projectile tracking, dynamic depth-of-field (`CameraAttributesPractical` rack focus onto supersonic round & target), slight camera shake on muzzle blast & supersonic shockwave, and clean collision-safe return to scope/third-person camera.
  2. Upgrade `game/cinematics/cutscene_director.gd`: wide panoramic establishing shots showcasing mountains, valleys, weather, and outpost scale with seamless letterbox & gameplay handoff.
  3. Upgrade `game/audio/environmental_ambience_controller.gd`: location-dependent spatial soundscape blending (forest wind-through-pines, riverside water flow, elevated ridge wind howl, muffled interior rain on corrugated roof, distant bird/wildlife calls).
- **Agents:** `cinematic-camera-director`, `audio-vfx-specialist`.
- **Acceptance Criteria:** Bullet-cam DOF & establishing shots verified cleanly in integration tests without clipping; ambience crossfades dynamically across forest/water/interior zones; tests pass x2.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `30k` best / `46k` cap.

---

### STAGE 18 — Integrated Visual QA, Streaming/LOD Profiling & Five-Platform Release Acceptance

#### Phase 18A · Subphase `18.1` — Macro-to-Minute Before/After Visual QA & Intel Arc `130T` / Mobile Profiling
- **Objective:** Prove measurable visual and performance success against the Subphase `11.1` before-state baseline with zero regressions.
- **Exact Implementation Tasks:**
  1. Capture complete after-state Vulkan screenshots (`Forward+` and `Forward Mobile`, `ProvingGroundLevel` + `BorealOutpostLevel` + panoramic vista + close-up hero rifle + character + interior + water) under `tests/visual_baseline/after_v2_0_0/`.
  2. Visually inspect EVERY screenshot side-by-side against `tests/visual_baseline/before_v1_0_0/`, confirming closure of `DEFECT-001` through `DEFECT-006`.
  3. Run full Intel Arc `130T` GPU benchmarks (`Forward+` VSync/Uncapped, `Forward Mobile`, standalone release EXE), verifying `>= 60 FPS` uncapped on `Medium` tier, `<= 3.5 GB` desktop RAM / `<= 1.8 GB` mobile RAM, `<= 250` mobile draw calls, and update `docs/PERFORMANCE.md`.
- **Agents:** `qa-performance-engineer`, `technical-artist-pipeline`, `graphics-rendering-engineer`.
- **Acceptance Criteria:** All 6 baseline defects verified closed via visual inspection; all performance budgets pass on Intel Arc `130T` & `Forward Mobile`; zero regressions.
- **Budget:** `2.00 h` aggregate (`0.80 h` elapsed) | `30k` best / `46k` cap.

#### Phase 18B · Subphase `18.2` — Five-Platform Parity, Provenance/Security Audit & Final v2.0.0 Release Acceptance
- **Objective:** Execute full five-platform packaging, SHA-256 asset provenance & SBOM validation, standalone Windows + Linux WSL2 execution, and final release sign-off.
- **Exact Implementation Tasks:**
  1. Execute `scripts/release_pipeline.ps1` targeting `dist/release-v2.0.0/` across `Windows`, `Linux`, `macOS`, `Android`, and `iOS` with `LICENSE` & `THIRD_PARTY_NOTICES.md` bundled.
  2. Verify `validate_enhancement_tracker.py`, `validate_repo.py`, `audit_security_licenses.py`, `audit_provenance_and_deps.py`, `test_asset_pipeline.py`, `verify_release_manifest.py`, consecutive headless Godot tests, Windows standalone EXE, and Linux WSL2 ELF execution.
  3. Update `docs/FINAL_ACCEPTANCE.md`, `docs/PLATFORM_VALIDATION.md`, `SUBPHASE_TRACKER.json`, `SUBPHASE_TRACKER.md`, `TODO.md`, `CHANGELOG.md`, and `docs/RELEASE_NOTES.md`.
- **Agents:** `build-release-engineer`, `security-licensing-engineer`, `chief-orchestrator`, `documentation-agent`.
- **Acceptance Criteria:** All automated audits, tests, visual QA, and 5-platform SHA-256 manifests pass (`exit 0`); transparent reporting of any external physical Apple/Android/signing gates.
- **Budget:** `1.80 h` aggregate (`0.70 h` elapsed) | `28k` best / `44k` cap.

---

## 4. Non-Negotiable Governance & Budget Controls
1. **Single-Subphase Execution:** Execute exactly ONE approved subphase at a time; never advance automatically.
2. **80% / 100% Budget Gates:** Warn at `80%` token/time usage; pause and request revised approval at `100%`.
3. **Append-Only Ledgers:** `TODO.md` and `CHANGELOG.md` are strictly append-only.
4. **Zero Fake Features / Zero Primitives:** All 3D assets authored in Blender `4.5.10 LTS` with editable `.blend` sources, previews, QA JSONs, and SHA-256 provenance.
