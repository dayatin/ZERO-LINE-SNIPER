#!/usr/bin/env python3
"""Zero Line — Sync verified production assets from assets/ into game/assets/.

Keeps canonical assets/ at repo root (zero duplicate binary commits in Git) while
ensuring Godot 4's res://assets/ pipeline packs all .glb/.png/.ogg assets cleanly
across Windows, Linux, macOS, Android, and iOS exports.
"""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_ASSETS = ROOT / "assets"
DST_ASSETS = ROOT / "game/assets"


def main() -> int:
    prov_path = SRC_ASSETS / "PROVENANCE.json"
    if not prov_path.is_file():
        print("ERROR: Missing assets/PROVENANCE.json", file=sys.stderr)
        return 1

    prov = json.loads(prov_path.read_text(encoding="utf-8"))
    entries = prov.get("assets", [])
    DST_ASSETS.mkdir(parents=True, exist_ok=True)

    synced = 0
    for entry in entries:
        rel = entry.get("asset_path", "")
        if not rel.startswith("assets/"):
            continue
        src_file = ROOT / rel
        if not src_file.is_file():
            print(f"ERROR: Registered asset missing: {rel}", file=sys.stderr)
            return 1
        sub_rel = Path(rel).relative_to("assets")
        dst_file = DST_ASSETS / sub_rel
        dst_file.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src_file, dst_file)
        synced += 1

    print(f"SYNCED {synced} verified production asset(s) -> game/assets/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
