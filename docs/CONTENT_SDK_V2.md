# Zero Line — Extensible Content SDK v2 (`P35.2`)

Declarative, sandboxed content authoring specification supporting `schema_version: 2` **missions**, **weapons**, and **biomes**, validated at runtime by [`ModScenarioValidator`](file:///h:/sniper/game/gameplay/mod_scenario_validator.gd).

## 1. Mission Variations & Determinism
- [`MissionVariationGenerator`](file:///h:/sniper/game/gameplay/mission_variation_generator.gd) produces deterministic, quality-bounded mission variants from any base `MissionSpec` and integer `variation_seed`:
  - Picks weather from biome-appropriate pools (`boreal_alpine`, `arid_canyon`, `subarctic_snow`, `coastal_harbor`).
  - Clamps `time_of_day_hours` to `[5.5, 20.5]` so visibility stays playable.
  - Randomizes `wind_speed_override_mps` within `[2.5, 9.5]` m/s (scaled by `HIGH_GUSTS`).
  - Jitters patrol spawn positions up to `±6.0 m` without mutating the source `MissionSpec`.
  - Appends a secondary recon objective on even seeds.

## 2. Replay Modifiers (`REPLAY_MODIFIERS`)
| ID | Effect | XP Mult | Credit Mult |
| --- | --- | ---: | ---: |
| `IRON_OPTICS` | Caps scope magnification at `6x` | `1.25x` | `1.20x` |
| `NO_HUD_WIND` | Disables wind HUD readout | `1.20x` | `1.15x` |
| `HIGH_GUSTS` | Scales wind speed/gusts by `1.85x` | `1.30x` | `1.25x` |
| `STRICT_STEALTH` | Fails mission on open Combat | `1.40x` | `1.35x` |
| `SINGLE_LIFE` | Sets operator lives to `1` | `1.50x` | `1.40x` |

Combined multipliers are capped at `4.0x` XP / `3.5x` credits. Duplicate IDs are deduplicated; unknown IDs fail validation.

## 3. Sandboxed Content Pack Validation (`schema_version: 2`)
Call `ModScenarioValidator.validate_content_pack(dict)` with `content_type` in `["mission", "weapon", "biome"]`:
- **Security rules:** Blocks `..`, `.gd`, `.gdc`, `.pck`, `.exe`, `.dll`, `gdscript`, `os.execute`, `fileaccess`. Payload cap `262,144` B.
- **Mission allowlists:** All 5 scenes (`boreal_outpost.tscn`, `proving_ground.tscn`, `arid_canyon.tscn`, `coastal_harbor.tscn`, `subarctic_fortress.tscn`), 5 biomes, 5 weathers, `1–24` squad NPCs within `±1000 m`.
- **Weapon bounds:** Non-empty `id` & `display_name`, `muzzle_velocity_mps` in `[150, 1500]`, `magazine_capacity` in `[1, 100]`.
- **Biome bounds:** Non-empty `id`, `base_temperature_c` in `[-60, 60]`, non-empty `weather_pool` from allowed weather IDs.
