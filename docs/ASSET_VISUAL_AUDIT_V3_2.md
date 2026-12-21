# Zero Line v3.2+ — Asset & Visual Consistency Audit (`P30.1`)

**Subphase:** `P30.1` (Stage 30 Opener)  
**Date:** 2026-12-21  
**Baseline Audited:** `109` registered assets (`47` `.glb` 3D models + `62` `.png` PBR texture maps, `77,255,990` bytes, 100% SHA-256 verified in `assets/PROVENANCE.json`), `4` campaign levels (`BorealOutpostLevel`, `AridCanyonLevel`, `SubarcticFortressLevel`, `CoastalHarborLevel`), and `ProvingGroundLevel`.  
**Tooling Baseline:** Blender `4.5.10 LTS` (`blender-asset-pipeline` 10-step loop) + Godot `4.7.2-stable` (`Forward+` & `Forward Mobile`).

---

## 1. Verified 109-Asset Inventory Summary

| Category | Count | Formats | Notes |
| --- | ---: | --- | --- |
| `props` | 24 | `.glb` | Trees (`pine`, `birch`, `fallen_log`), undergrowth (`grass`, `fern`, `alpine_bush`, `ground_debris`), wildlife (`crow`, `insect`, `trout`), infrastructure (`pole`, `sign`, `culvert`, `truck`), tactical (`crates`, `fuel_drum`, `sandbag`, `ammo_case`, `binoculars`, `wind_flag`, `shipping_container`, `steel_target`, `barrier`, `bench`). |
| `environments` | 14 | `.glb` | Geology (`boulder_cluster`, `cave_overhang`, `cliff_modular`, `riverbank_scree`, `sandstone_cliff`), structures (`field_outpost`, `watchtower`, `radar_dish`, `nordic_cabin`, `industrial_substation`, `concrete_bridge`, `arid_watchtower`, `coastal_pier`, `harbor_lighthouse`). |
| `characters` | 6 | `.glb` | `chr_operator_sniper_v1`, `chr_enemy_rifleman_v1`, `chr_civilian_worker_v1`, `chr_wildlife_deer_v1`, `chr_humanoid_anims_v1`, `chr_humanoid_ref_v1` (reference rig). |
| `weapons` | 3 | `.glb` | `wpn_mr762_talon_v1`, `wpn_p9c_kestrel_v1`, `wpn_s90_whisper_v1`. |
| `textures` | 62 | `.png` | 19+ calibrated Albedo/ORM/Normal PBR families + botanical alpha cutout cards. |
| **Total** | **109** | — | **`77,255,990` bytes**, `0` unregistered files, `1:1` sync between `assets/` and `game/assets/`. |

---

## 2. Defects & Visual Consistency Gaps Identified

| ID | Location | Defect / Gap | Severity | Target Subphase |
| --- | --- | --- | --- | --- |
| `AUD-30-01` | `game/world/coastal_harbor_level.gd:16` & `game/world/arid_canyon_level.gd:16` | Dead constants `BOULDER_SCENE_PATH` and `SAND_BOULDER_SCENE_PATH` pointing to non-existent `res://assets/props/prop_mossy_boulder_v1.glb`. | Medium | **Resolved in `P30.1`** |
| `AUD-30-02` | `game/world/coastal_harbor_level.gd:336` | `PierFuelDepot` (`FuelDepotHitZone`) uses a `1.5x`-scaled `prop_supply_crates_v1.glb` proxy instead of a pressurized maritime fuel tank. | High | **`P30.3`** |
| `AUD-30-03` | `game/characters/` & all 4 campaign levels | Only 3 playable/NPC human `.glb` meshes reused across 4 biomes; counter-snipers share standard rifleman geometry without thermal cloak / ghillie hood silhouette. | High | **`P30.2` & `P30.3`** |
| `AUD-30-04` | `game/gameplay/recon_drone_controller.gd` & gadgets | Recon Micro-UAV (`P26.8`) and field gadgets (`tripwire`, `decoy`) lack dedicated Blender `.glb` meshes for 3D world/armory rendering. | Medium | **`P30.3`** |
| `AUD-30-05` | `game/world/subarctic_fortress_level.gd` & `coastal_harbor_level.gd` | `SubarcticFortressLevel` reuses Nordic timber `env_field_outpost_v1.glb` instead of a reinforced concrete arctic bunker; `env_harbor_lighthouse_v1.glb` lacks a climbable interior gallery. | High | **`P30.4`** |
| `AUD-30-06` | `arid_canyon_level.gd`, `coastal_harbor_level.gd`, `subarctic_fortress_level.gd` | Missing biome-specific boulders & flora (`coastal_basalt_boulder`, `arid_scrub`, `snowdrift_berm`) leaving non-boreal ground scatter sparse. | Medium | **`P30.5`** |
| `AUD-30-07` | `assets/characters/chr_humanoid_anims_v1.glb` | Needs additional NLA animation clips for cover-lean, prone-crawl, gadget-deploy, and counter-sniper brace, plus wildlife/vehicle motion clips. | Medium | **`P30.6`** |
| `AUD-30-08` | `game/data/materials/pbr_library.json` | Missing dedicated coastal wet basalt, frost-crusted concrete, and arid sun-bleached tactical fabric PBR sets for cross-biome visual authenticity. | Medium | **`P30.7`** |

---

## 3. Stage 30 Blender `4.5.10 LTS` Production Contracts (`P30.2`–`P30.7`)

Every new or upgraded `.glb` produced in Stage 30 MUST follow the 10-step `blender-asset-pipeline` runbook:
- Editable `.blend` source under `art-source/<category>/` built via deterministic `tools/blender/*.py` scripts.
- Metric scale (`1 unit = 1 m`), applied transforms, Y-up glTF 2.0 export, `LOD0`–`LOD2`/`LOD3` hierarchy + `_COL` hull, Cycles preview render, `validate_asset.py` pass (`--require-humanoid-rig` + `validate_rig_rom.py` for humanoids), SHA-256 registration in `assets/PROVENANCE.json`, and `scripts/sync_assets_to_game.py` parity.

| Subphase | Planned Blender `.glb` / `.png` Deliverables | Integration Targets |
| --- | --- | --- |
| **`P30.2`** | `chr_counter_sniper_v1.glb` (27-bone `SkeletonProfileHumanoid`, hooded thermal-baffled cloak, sculpted cranium/face, `LOD0`–`LOD3` + `_COL`) + anatomical refinement pass on `build_humanoid_anatomy_kit.py` | `CharacterVisualRig`, `BorealOutpostLevel`, `SubarcticFortressLevel`, `tests/integration/test_production_character_models.gd` |
| **`P30.3`** | `prop_maritime_fuel_tank_v1.glb` (replaces `PierFuelDepot` crate proxy), `prop_recon_drone_v1.glb` (quad-rotor micro-UAV), `prop_field_gadget_kit_v1.glb` + biome uniform presets (`boreal`, `arid`, `subarctic`, `coastal`) | `CoastalHarborLevel`, `ReconDroneController`, `CharacterVisualRig` |
| **`P30.4`** | `env_subarctic_bunker_v1.glb` (reinforced arctic concrete bunker with walkable interior, embrasure firing slits & comms bay) + upgraded `env_harbor_lighthouse_v1.glb` (walkable observation gallery & doorway) | `SubarcticFortressLevel`, `CoastalHarborLevel`, `InteriorExposureZone` |
| **`P30.5`** | `prop_coastal_basalt_boulder_v1.glb`, `prop_arid_scrub_v1.glb`, `prop_snowdrift_berm_v1.glb` (`LOD0`–`LOD2` + `_COL`) | `CoastalHarborLevel`, `AridCanyonLevel`, `SubarcticFortressLevel`, `FoliageField` |
| **`P30.6`** | Expanded `chr_humanoid_anims_v1.glb` (`Cover_Lean_L`, `Cover_Lean_R`, `Prone_Crawl`, `Gadget_Deploy`, `Sniper_Brace`) + wildlife/vehicle motion clip hooks | `LocomotionAnimController`, `WildlifeLocomotionController`, `RoadTrafficController` |
| **`P30.7`** | Calibrated PBR texture sets (`mat_wet_basalt`, `mat_frost_concrete`, `mat_desert_fabric`) + cross-biome lighting/ACES authenticity pass | `PbrMaterialLibrary`, `AtmosphereController`, all 4 campaign levels |
