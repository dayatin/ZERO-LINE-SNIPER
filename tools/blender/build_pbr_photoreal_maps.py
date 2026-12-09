"""Zero Line — Photorealistic 1024x1024 PBR Bark, Foliage & Coastal Material Builder (Subphase 25.1).

Uses Blender 4.5.10 LTS Cycles shader-ball baking (reusing build_pbr_material_library.py)
and botanical Sobel relief synthesis to generate:
  - mat_birch_bark (1024x1024 Albedo/ORM/Normal + .blend + Cycles preview + _qa.json)
  - mat_coastal_basalt (1024x1024 Albedo/ORM/Normal + .blend + Cycles preview + _qa.json)
  - mat_dock_timber (1024x1024 Albedo/ORM/Normal + .blend + Cycles preview + _qa.json)
  - mat_pine_needle_card_{albedo,normal}.png (1024x1024 RGBA + OpenGL +Y Normal)
  - mat_birch_leaf_card_{albedo,normal}.png (1024x1024 RGBA + OpenGL +Y Normal)
"""

from __future__ import annotations

import argparse
import math
import random
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_foliage_cards as card_lib  # noqa: E402
import build_pbr_material_library as pbr_lib  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent

PHOTOREAL_MAT_SPECS = [
    {
        "id": "mat_birch_bark",
        "title": "High-Res Silver Paper-Birch Bark & Lenticels",
        "c_dark": (42, 38, 35),
        "c_mid": (148, 144, 138),
        "c_light": (204, 200, 194),
        "r_min": 0.68,
        "r_max": 0.92,
        "metallic": 0.0,
        "noise_scale": 14.0,
        "detail": 11.0,
        "bump_strength": 0.68,
        "anisotropic_x": 0.25,
    },
    {
        "id": "mat_coastal_basalt",
        "title": "Salt-Sprayed Maritime Columnar Basalt Rock",
        "c_dark": (36, 39, 44),
        "c_mid": (58, 63, 70),
        "c_light": (88, 94, 100),
        "r_min": 0.38,
        "r_max": 0.86,
        "metallic": 0.0,
        "noise_scale": 12.0,
        "detail": 12.0,
        "bump_strength": 0.78,
        "anisotropic_x": 0.75,
    },
    {
        "id": "mat_dock_timber",
        "title": "Salt-Bleached Maritime Oak Pier Planks",
        "c_dark": (46, 42, 38),
        "c_mid": (82, 76, 68),
        "c_light": (122, 114, 102),
        "r_min": 0.60,
        "r_max": 0.90,
        "metallic": 0.0,
        "noise_scale": 11.0,
        "detail": 10.0,
        "bump_strength": 0.64,
        "anisotropic_x": 4.2,
        "pattern_mode": "planks",
    },
]


def _read_png_rgba(path: Path) -> tuple[int, int, list[bytearray]]:
    raw = path.read_bytes()
    assert raw[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    w = h = 0
    idat_chunks: list[bytes] = []
    while pos < len(raw):
        length = struct.unpack(">I", raw[pos : pos + 4])[0]
        tag = raw[pos + 4 : pos + 8]
        data = raw[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            w, h = struct.unpack(">II", data[:8])
        elif tag == b"IDAT":
            idat_chunks.append(data)
        elif tag == b"IEND":
            break
    decompressed = zlib.decompress(b"".join(idat_chunks))
    stride = w * 4
    rows = [bytearray(stride) for _ in range(h)]
    src = 0
    for y in range(h):
        ftype = decompressed[src]
        src += 1
        assert ftype == 0, f"Expected uncompressed filter 0, got {ftype}"
        rows[y][:] = decompressed[src : src + stride]
        src += stride
    return w, h, rows


def _synthesize_botanical_normal_map(albedo_png: Path, normal_png: Path, strength: float = 2.6) -> None:
    w, h, rgba_rows = _read_png_rgba(albedo_png)
    # Build smooth continuous scalar height from weighted luma + alpha silhouette bevel
    height_field = [[0.0] * w for _ in range(h)]
    for y in range(h):
        row = rgba_rows[y]
        for x in range(w):
            i = x * 4
            r, g, b, a = row[i], row[i + 1], row[i + 2], row[i + 3]
            luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            alpha_f = a / 255.0
            height_field[y][x] = alpha_f * (0.45 + 0.55 * luma)

    nrm_rows: list[bytearray] = [bytearray(w * 3) for _ in range(h)]
    for y in range(h):
        ym = max(0, y - 1)
        yp = min(h - 1, y + 1)
        out = nrm_rows[y]
        for x in range(w):
            xm = max(0, x - 1)
            xp = min(w - 1, x + 1)
            # Sobel finite-difference gradient in tangent space (+Y up OpenGL convention)
            gx = (
                (height_field[ym][xp] + 2.0 * height_field[y][xp] + height_field[yp][xp])
                - (height_field[ym][xm] + 2.0 * height_field[y][xm] + height_field[yp][xm])
            ) * strength
            gy = (
                (height_field[yp][xm] + 2.0 * height_field[yp][x] + height_field[yp][xp])
                - (height_field[ym][xm] + 2.0 * height_field[ym][x] + height_field[ym][xp])
            ) * strength
            nx, ny, nz = -gx, gy, 1.0
            inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            idx = x * 3
            out[idx] = max(0, min(255, int(round((nx * inv_len * 0.5 + 0.5) * 255.0))))
            out[idx + 1] = max(0, min(255, int(round((ny * inv_len * 0.5 + 0.5) * 255.0))))
            out[idx + 2] = max(0, min(255, int(round((nz * inv_len * 0.5 + 0.5) * 255.0))))
    card_lib.write_png(normal_png, w, h, nrm_rows, has_alpha=False)


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build 1024x1024 photorealistic PBR bark, coastal & foliage maps.")
    parser.add_argument("--root", default=".", help="Repository root directory")
    parser.add_argument("--res", type=int, default=1024, help="Texture square resolution")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    root = Path(args.root).resolve()
    res = int(args.res)

    # 1. Bake Cycles PBR materials (mat_birch_bark, mat_coastal_basalt, mat_dock_timber)
    for spec in PHOTOREAL_MAT_SPECS:
        pbr_lib.process_material(spec, root, res)

    # 2. Upgrade pine needle & birch leaf cards to 1024x1024 + synthesize OpenGL +Y normal maps
    pine_alb = root / "assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png"
    pine_nrm = root / "assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_normal.png"
    birch_alb = root / "assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png"
    birch_nrm = root / "assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_normal.png"

    card_lib.generate_pine_needle_card(pine_alb, res)
    card_lib.generate_birch_leaf_card(birch_alb, res)
    _synthesize_botanical_normal_map(pine_alb, pine_nrm, strength=2.8)
    _synthesize_botanical_normal_map(birch_alb, birch_nrm, strength=2.2)

    # Refresh preview scene for foliage cards at 1024x1024
    bark_old = root / "assets/textures/materials/mat_conifer_bark/mat_birch_bark_albedo.png"
    card_lib.generate_birch_bark_texture(bark_old, 512)
    print(f"PHOTOREAL PBR MAPS GENERATED AT {res}x{res}")


if __name__ == "__main__":
    main()
