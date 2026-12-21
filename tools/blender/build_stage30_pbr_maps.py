"""Zero Line — Stage 30 Cross-Biome 1024x1024 PBR Material Builder (Subphase P30.7).

Uses Blender 4.5.10 LTS Cycles shader-ball baking (reusing build_pbr_material_library.py)
to generate 3 new seamless ACES-calibrated PBR families (9 PNGs + .blend + previews + QA):
  - mat_wet_basalt       (spray-darkened coastal basalt shoreline rock)
  - mat_frost_concrete   (rime-frosted sub-arctic reinforced bunker concrete)
  - mat_desert_fabric    (sun-bleached arid canyon ripstop tactical fabric)
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pbr_material_library as pbr_lib  # noqa: E402

STAGE30_MAT_SPECS = [
    {
        "id": "mat_wet_basalt",
        "title": "Sea-Spray Wet Coastal Columnar Basalt",
        "c_dark": (30, 34, 40),
        "c_mid": (46, 52, 60),
        "c_light": (74, 82, 92),
        "r_min": 0.22,
        "r_max": 0.62,
        "metallic": 0.02,
        "noise_scale": 13.0,
        "detail": 12.0,
        "bump_strength": 0.72,
        "anisotropic_x": 0.80,
    },
    {
        "id": "mat_frost_concrete",
        "title": "Rime-Frosted Sub-Arctic Bunker Concrete",
        "c_dark": (78, 86, 94),
        "c_mid": (122, 132, 142),
        "c_light": (184, 194, 204),
        "r_min": 0.66,
        "r_max": 0.92,
        "metallic": 0.0,
        "noise_scale": 10.5,
        "detail": 11.0,
        "bump_strength": 0.66,
        "anisotropic_x": 1.0,
    },
    {
        "id": "mat_desert_fabric",
        "title": "Sun-Bleached Arid Canyon Ripstop Fabric",
        "c_dark": (108, 92, 68),
        "c_mid": (146, 126, 96),
        "c_light": (182, 160, 126),
        "r_min": 0.76,
        "r_max": 0.95,
        "metallic": 0.0,
        "noise_scale": 44.0,
        "detail": 8.0,
        "bump_strength": 0.36,
        "anisotropic_x": 1.0,
    },
]


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Bake Stage 30 cross-biome 1024x1024 PBR material maps.")
    parser.add_argument("--root", default=".", help="Repository root directory")
    parser.add_argument("--res", type=int, default=1024, help="Texture square resolution")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    root = Path(args.root).resolve()
    res = int(args.res)
    for spec in STAGE30_MAT_SPECS:
        pbr_lib.process_material(spec, root, res)
    print(f"STAGE 30 PBR BAKE COMPLETE: {len(STAGE30_MAT_SPECS)} families ({res}x{res})")


if __name__ == "__main__":
    main()
