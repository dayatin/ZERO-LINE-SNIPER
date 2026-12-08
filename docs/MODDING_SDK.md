# ZERO LINE — Scenario Editor & Modding SDK Guide

- **Document ID:** `DOC-SDK-001`
- **Version:** `1.0.0`
- **Last Updated:** 2026-12-08

---

## 1. Declarative Mod & Scenario Architecture

All Zero Line custom scenarios and creator mods run inside a **strict declarative JSON sandbox (`schema_version: 1`)**. Runtime loading explicitly forbids dynamic scripts (`.gd`, `.gdc`, `.pck`), binaries (`.exe`, `.dll`), and path traversal (`..`), routing through `ModScenarioValidator` and `MissionSpec.validate()`.

Reference template: `game/data/mods/sample_night_overwatch.json`

## 2. Allowed Schema Limits & Allowlists
- **Max Payload:** `262,144` bytes (`256 KB`)
- **Allowlisted Scenes (`scene_path`):** `res://scenes/boreal_outpost.tscn`, `res://scenes/proving_ground.tscn`
- **Allowlisted Weathers (`weather_id`):** `clear_day`, `overcast_mist`, `heavy_rain`, `alpine_blizzard`, `desert_haze`
- **Allowlisted Squad Roles:** `PATROL`, `RADIO_OPERATOR`, `COUNTER_SNIPER` (`1–24` NPCs within `±1,000 m`)
- **Allowlisted Weapons:** `mr762_talon`, `s90_whisper`, `p9c_kestrel`
- **Objective Kinds:** `eliminate_target`, `destroy_hitzone`, `interact_object`, `reach_exfil`, `stealth_ghost`

## 3. CLI Validation Pipeline
Validate any custom scenario offline before testing in-game:
```bash
python tools/validate_mod_scenario.py game/data/mods/sample_night_overwatch.json
```

## 4. In-Game Scenario Editor (`F10`)
Press `F10` (or open **Scenario Editor (F10)** from the Pause Menu `ESC`) to cycle weather/time presets, swap objective archetypes, place validated enemy squads, save custom drafts cleanly via SHA-256 `StorageAdapter`, and **Validate & Playtest** directly onto active operations.
