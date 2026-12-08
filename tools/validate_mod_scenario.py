#!/usr/bin/env python3
"""Zero Line — Modding SDK Scenario JSON Validator CLI (Stage 9.3)."""

from __future__ import annotations

import json
import sys
from pathlib import Path

MAX_BYTES = 262_144
MAX_SQUADS = 24
MAX_EXTENT_M = 1000.0
ALLOWED_SCENES = {"res://scenes/boreal_outpost.tscn", "res://scenes/proving_ground.tscn"}
ALLOWED_WEATHERS = {"clear_day", "overcast_mist", "heavy_rain", "alpine_blizzard", "desert_haze"}
ALLOWED_ROLES = {"PATROL", "RADIO_OPERATOR", "COUNTER_SNIPER"}
ALLOWED_WEAPONS = {"mr762_talon", "s90_whisper", "p9c_kestrel"}
ALLOWED_OBJ_KINDS = {"eliminate_target", "destroy_hitzone", "interact_object", "reach_exfil", "stealth_ghost"}
BLOCKED_TOKENS = ("..", ".gd", ".gdc", ".pck", ".exe", ".dll", "gdscript", "os.execute", "fileaccess")


def validate_scenario_file(path: Path) -> list[str]:
    errors: list[str] = []
    if not path.is_file():
        return [f"Scenario file not found: {path}"]
    raw = path.read_text(encoding="utf-8")
    if len(raw.encode("utf-8")) > MAX_BYTES:
        return [f"Payload exceeds {MAX_BYTES} bytes"]
    lower_raw = raw.lower()
    for tok in BLOCKED_TOKENS:
        if tok in lower_raw:
            errors.append(f"Blocked security token or traversal sequence '{tok}' rejected")

    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        return [f"Malformed JSON: {exc}"]

    if not isinstance(data, dict):
        return ["Root JSON node must be an object dictionary"]

    if data.get("schema_version") != 1:
        errors.append(f"Unsupported schema_version: {data.get('schema_version')} (expected 1)")
    for req_key in ("id", "title", "biome_id", "scene_path", "weather_id"):
        if not str(data.get(req_key, "")).strip():
            errors.append(f"Missing or empty required string field '{req_key}'")

    if data.get("scene_path") not in ALLOWED_SCENES:
        errors.append(f"Disallowed scene_path '{data.get('scene_path')}'")
    if data.get("weather_id") not in ALLOWED_WEATHERS:
        errors.append(f"Unknown weather_id '{data.get('weather_id')}'")

    spawns = data.get("squad_spawns", [])
    if not isinstance(spawns, list) or not (1 <= len(spawns) <= MAX_SQUADS):
        errors.append(f"squad_spawns must contain 1..{MAX_SQUADS} entries")
    else:
        for idx, sp in enumerate(spawns):
            if not isinstance(sp, dict):
                errors.append(f"squad_spawns[{idx}] must be an object")
                continue
            if sp.get("role") not in ALLOWED_ROLES:
                errors.append(f"squad_spawns[{idx}] disallowed role '{sp.get('role')}'")
            pos = sp.get("pos")
            if not isinstance(pos, list) or len(pos) != 3:
                errors.append(f"squad_spawns[{idx}] pos must be [x, y, z]")
            else:
                if any(abs(float(v)) > MAX_EXTENT_M for v in pos):
                    errors.append(f"squad_spawns[{idx}] exceeds +/-{MAX_EXTENT_M}m coordinate bounds")

    for w_id in data.get("recommended_weapons", []):
        if w_id not in ALLOWED_WEAPONS:
            errors.append(f"Disallowed recommended weapon '{w_id}'")

    objs = data.get("objectives", [])
    if not isinstance(objs, list) or not objs:
        errors.append("objectives must contain at least one primary objective")
    else:
        seen_ids = set()
        primary_cnt = 0
        for obj in objs:
            oid = str(obj.get("id", "")).strip()
            if not oid or oid in seen_ids:
                errors.append(f"Invalid or duplicate objective id '{oid}'")
            seen_ids.add(oid)
            if obj.get("kind") not in ALLOWED_OBJ_KINDS:
                errors.append(f"Objective '{oid}' invalid kind '{obj.get('kind')}'")
            if obj.get("priority", "primary") == "primary":
                primary_cnt += 1
        if primary_cnt == 0:
            errors.append("Scenario requires at least one primary objective")

    return errors


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("Usage: python tools/validate_mod_scenario.py <path/to/scenario.json>", file=sys.stderr)
        return 1
    p = Path(argv[1])
    errs = validate_scenario_file(p)
    if errs:
        print(f"MOD SCENARIO VALIDATION FAILED ({p}):", file=sys.stderr)
        for e in errs:
            print(f"  - {e}", file=sys.stderr)
        return 1
    print(f"MOD SCENARIO VALIDATION PASSED: {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
