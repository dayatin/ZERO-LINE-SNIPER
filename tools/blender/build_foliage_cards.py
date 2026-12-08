"""Zero Line — Botanical Foliage Card & Birch Bark Texture Generator (mat_foliage_cards_v1).

Generates crisp alpha-tested RGBA botanical sprites and birch paper-bark maps:
  - assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png (512x512 RGBA)
  - assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png (512x512 RGBA)
  - assets/textures/materials/mat_conifer_bark/mat_birch_bark_albedo.png (512x512 RGB)
Saves editable art-source/materials/mat_foliage_cards_v1.blend when invoked inside Blender.
"""

from __future__ import annotations

import argparse
import math
import random
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def write_png(path: Path, width: int, height: int, rgba_rows: list[bytearray], has_alpha: bool = True) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    bpp = 4 if has_alpha else 3
    color_type = 6 if has_alpha else 2
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        raw.extend(rgba_rows[y])
    assert len(raw) == height * (1 + width * bpp)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=6)
    png_bytes = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.write_bytes(png_bytes)


def _blend_px(buf: list[bytearray], w: int, h: int, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if x < 0 or y < 0 or x >= w or y >= h:
        return
    a = col[3] / 255.0
    if a <= 0.0:
        return
    row = buf[y]
    idx = x * 4
    inv = 1.0 - a
    r0, g0, b0, a0 = row[idx], row[idx + 1], row[idx + 2], row[idx + 3]
    out_a = min(255, int(a0 + (255 - a0) * a))
    if out_a <= 0:
        return
    row[idx] = max(0, min(255, int(r0 * inv + col[0] * a)))
    row[idx + 1] = max(0, min(255, int(g0 * inv + col[1] * a)))
    row[idx + 2] = max(0, min(255, int(b0 * inv + col[2] * a)))
    row[idx + 3] = out_a


def _draw_segment(
    buf: list[bytearray],
    w: int,
    h: int,
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    radius: float,
    col_start: tuple[int, int, int],
    col_end: tuple[int, int, int],
) -> None:
    steps = max(int(math.hypot(x1 - x0, y1 - y0) * 1.4), 2)
    for s in range(steps + 1):
        t = s / float(steps)
        cx = x0 + (x1 - x0) * t
        cy = y0 + (y1 - y0) * t
        r_cur = radius * (1.0 - 0.35 * t)
        rr = int(math.ceil(r_cur)) + 1
        rc = int(col_start[0] * (1.0 - t) + col_end[0] * t)
        gc = int(col_start[1] * (1.0 - t) + col_end[1] * t)
        bc = int(col_start[2] * (1.0 - t) + col_end[2] * t)
        for dy in range(-rr, rr + 1):
            for dx in range(-rr, rr + 1):
                d = math.hypot(dx, dy)
                if d <= r_cur:
                    alpha = int(255 * max(0.0, min(1.0, (r_cur - d + 0.7) * 1.3)))
                    _blend_px(buf, w, h, int(round(cx)) + dx, int(round(cy)) + dy, (rc, gc, bc, alpha))


def generate_pine_needle_card(out_path: Path, size: int = 512) -> None:
    rng = random.Random(14101)
    buf = [bytearray(size * 4) for _ in range(size)]
    # Main woody spruce stem from bottom center upward + asymmetric forked twigs
    stems = [
        (0.50, 0.98, 0.49, 0.14, 7.5),
        (0.50, 0.76, 0.18, 0.44, 4.8),
        (0.50, 0.72, 0.82, 0.42, 4.8),
        (0.49, 0.50, 0.16, 0.22, 4.0),
        (0.49, 0.46, 0.84, 0.20, 4.0),
        (0.49, 0.30, 0.34, 0.08, 3.0),
        (0.49, 0.28, 0.66, 0.08, 3.0),
    ]
    for sx0, sy0, sx1, sy1, rad in stems:
        p0 = (sx0 * size, sy0 * size)
        p1 = (sx1 * size, sy1 * size)
        # Feathery pine needle clusters fanning forward & laterally along twig
        n_count = int(math.hypot(p1[0] - p0[0], p1[1] - p0[1]) * 0.48)
        base_ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        for n in range(n_count):
            t = 0.08 + 0.90 * (n / float(max(n_count - 1, 1)))
            bx = p0[0] + (p1[0] - p0[0]) * t
            by = p0[1] + (p1[1] - p0[1]) * t
            side = -1.0 if (n % 2 == 0) else 1.0
            for sub in range(2):
                ang = base_ang + side * rng.uniform(0.32, 0.88) + rng.uniform(-0.14, 0.14)
                n_len = size * rng.uniform(0.065, 0.125) * (1.08 - 0.35 * t)
                nx1 = bx + math.cos(ang) * n_len
                ny1 = by + math.sin(ang) * n_len
                c0 = (rng.randint(24, 38), rng.randint(54, 76), rng.randint(24, 38))
                c1 = (rng.randint(44, 68), rng.randint(92, 118), rng.randint(40, 58))
                _draw_segment(buf, size, size, bx, by, nx1, ny1, 2.3, c0, c1)
        _draw_segment(buf, size, size, p0[0], p0[1], p1[0], p1[1], rad, (68, 49, 34), (82, 62, 42))
    write_png(out_path, size, size, buf, has_alpha=True)


def _draw_ovate_leaf(
    buf: list[bytearray],
    size: int,
    cx: float,
    cy: float,
    ang: float,
    length: float,
    width: float,
    col_inner: tuple[int, int, int],
    col_tip: tuple[int, int, int],
) -> None:
    ca, sa = math.cos(ang), math.sin(ang)
    bound = int(math.ceil(max(length, width) * 1.25)) + 2
    icx, icy = int(round(cx)), int(round(cy))
    for dy in range(-bound, bound + 1):
        for dx in range(-bound, bound + 1):
            u = (dx * ca + dy * sa) / max(length, 1.0)
            v = (-dx * sa + dy * ca) / max(width, 1.0)
            if 0.0 <= u <= 1.0:
                # Ovate tapered birch blade profile with gentle edge serration
                serr = 0.08 * abs(math.sin(u * 22.0))
                half_w = math.sin(u * math.pi) ** 0.72 * (1.0 - 0.25 * u) + serr
                if abs(v) <= half_w:
                    vein = 0.88 if abs(v) < 0.09 else 1.0
                    edge_a = int(255 * max(0.0, min(1.0, (half_w - abs(v)) * 6.5)))
                    r = int((col_inner[0] * (1.0 - u) + col_tip[0] * u) * vein)
                    g = int((col_inner[1] * (1.0 - u) + col_tip[1] * u) * vein)
                    b = int((col_inner[2] * (1.0 - u) + col_tip[2] * u) * vein)
                    _blend_px(buf, size, size, icx + dx, icy + dy, (r, g, b, edge_a))


def generate_birch_leaf_card(out_path: Path, size: int = 512) -> None:
    rng = random.Random(14102)
    buf = [bytearray(size * 4) for _ in range(size)]
    twigs = [
        (0.50, 0.97, 0.48, 0.16, 4.2),
        (0.50, 0.74, 0.16, 0.48, 2.8),
        (0.50, 0.68, 0.84, 0.44, 2.8),
        (0.49, 0.46, 0.20, 0.20, 2.4),
        (0.49, 0.42, 0.80, 0.18, 2.4),
        (0.48, 0.26, 0.36, 0.07, 1.8),
        (0.48, 0.24, 0.66, 0.08, 1.8),
    ]
    for sx0, sy0, sx1, sy1, rad in twigs:
        _draw_segment(buf, size, size, sx0 * size, sy0 * size, sx1 * size, sy1 * size, rad, (74, 58, 48), (92, 74, 62))
        base_ang = math.atan2(sy1 - sy0, sx1 - sx0)
        for k in range(7):
            t = 0.22 + 0.76 * (k / 6.0)
            px = (sx0 + (sx1 - sx0) * t) * size
            py = (sy0 + (sy1 - sy0) * t) * size
            side = -1.0 if (k % 2 == 0) else 1.0
            lang = base_ang + side * rng.uniform(0.35, 1.05)
            l_len = size * rng.uniform(0.11, 0.155)
            l_wid = l_len * rng.uniform(0.38, 0.46)
            warm = rng.uniform(0.0, 1.0)
            c_in = (int(56 + warm * 24), int(98 + warm * 22), int(38 + warm * 10))
            c_tip = (int(82 + warm * 38), int(128 + warm * 26), int(48 + warm * 12))
            _draw_ovate_leaf(buf, size, px, py, lang, l_len, l_wid, c_in, c_tip)
    write_png(out_path, size, size, buf, has_alpha=True)


def generate_birch_bark_texture(out_path: Path, size: int = 512) -> None:
    rng = random.Random(14103)
    rows: list[bytearray] = []
    # Base chalky silvery paper birch with horizontal dark lenticel bands
    lenticel_rows: list[tuple[int, float, float, float]] = []
    for _ in range(95):
        ry = rng.randint(0, size - 1)
        cx = rng.uniform(0.0, float(size))
        w_half = rng.uniform(14.0, 58.0)
        thick = rng.uniform(1.5, 4.2)
        lenticel_rows.append((ry, cx, w_half, thick))

    for y in range(size):
        row = bytearray(size * 3)
        band = 0.5 + 0.5 * math.sin(y * 0.12)
        for x in range(size):
            n = 0.92 + 0.08 * math.sin(x * 0.08 + y * 0.03) + rng.uniform(-0.025, 0.025)
            r = int(206 * n - band * 12)
            g = int(203 * n - band * 12)
            b = int(196 * n - band * 10)
            idx = x * 3
            row[idx] = max(25, min(230, r))
            row[idx + 1] = max(25, min(228, g))
            row[idx + 2] = max(25, min(224, b))
        rows.append(row)

    for ry, cx, w_half, thick in lenticel_rows:
        half_t = int(math.ceil(thick))
        for dy in range(-half_t, half_t + 1):
            yy = (ry + dy) % size
            row = rows[yy]
            t_v = 1.0 - abs(dy) / max(thick, 1.0)
            for dx in range(-int(w_half), int(w_half) + 1):
                xx = int((cx + dx) % size)
                t_h = max(0.0, 1.0 - abs(dx) / max(w_half, 1.0))
                fade = min(1.0, t_v * t_h * 1.45)
                if fade > 0.05:
                    idx = xx * 3
                    row[idx] = int(row[idx] * (1.0 - fade * 0.80) + 32 * fade * 0.80)
                    row[idx + 1] = int(row[idx + 1] * (1.0 - fade * 0.80) + 29 * fade * 0.80)
                    row[idx + 2] = int(row[idx + 2] * (1.0 - fade * 0.80) + 27 * fade * 0.80)
    write_png(out_path, size, size, rows, has_alpha=False)


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build alpha foliage cards & birch bark textures + .blend preview scene.")
    parser.add_argument("--out-blend", default="art-source/materials/mat_foliage_cards_v1.blend")
    return parser.parse_args(argv)


def build_all_textures() -> tuple[Path, Path, Path]:
    pine_tex = ROOT / "assets/textures/materials/mat_foliage_needles/mat_pine_needle_card_albedo.png"
    birch_tex = ROOT / "assets/textures/materials/mat_foliage_needles/mat_birch_leaf_card_albedo.png"
    bark_tex = ROOT / "assets/textures/materials/mat_conifer_bark/mat_birch_bark_albedo.png"
    generate_pine_needle_card(pine_tex, 512)
    generate_birch_leaf_card(birch_tex, 512)
    generate_birch_bark_texture(bark_tex, 512)
    return pine_tex, birch_tex, bark_tex


def main() -> None:
    args = parse_args()
    pine_tex, birch_tex, bark_tex = build_all_textures()
    print(f"GENERATED FOLIAGE CARDS: {pine_tex}, {birch_tex}, {bark_tex}")

    try:
        import bpy
    except ImportError:
        return

    bpy.ops.wm.read_factory_settings(use_empty=True)

    def make_card_mat(mat_name: str, img_path: Path, with_alpha: bool) -> bpy.types.Material:
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(img_path))
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.78
        if with_alpha:
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
        return mat

    # Showcase 3 botanical swatches cleanly for preview QA
    mat_p = make_card_mat("MAT_Card_PineNeedle", pine_tex, True)
    mat_b = make_card_mat("MAT_Card_BirchLeaf", birch_tex, True)
    mat_k = make_card_mat("MAT_Card_BirchBark", bark_tex, False)

    for idx, (nm, loc, mat) in enumerate([
        ("PineCard_LOD0", (-1.15, 0.0, 0.60), mat_p),
        ("BirchCard_LOD0", (0.0, 0.0, 0.60), mat_b),
        ("BirchBarkSwatch_LOD0", (1.15, 0.0, 0.60), mat_k),
    ]):
        bpy.ops.mesh.primitive_plane_add(size=1.0, location=loc)
        obj = bpy.context.active_object
        obj.name = nm
        obj.rotation_euler = (1.5708, 0.0, 0.0)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        obj.data.materials.append(mat)

    out_blend = (ROOT / args.out_blend).resolve()
    out_blend.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_blend))
    print(f"SAVED FOLIAGE CARD SCENE: {out_blend}")


if __name__ == "__main__":
    main()
