"""Zero Line — Coastal Fjord Harbor Maritime Asset Kit (Subphase 25.4).

Generates 3 editable Blender 4.5.10 LTS assets with LOD0/LOD1/LOD2 + _COL meshes,
non-overlapping UVs, and calibrated PBR Principled BSDF materials:
  1. env_coastal_pier_v1.blend (creosoted pilings, timber stringers, planked deck & bollards)
  2. env_harbor_lighthouse_v1.blend (basalt plinth, tapered beacon tower, gallery & lantern room)
  3. prop_shipping_container_v1.blend (ISO 20-ft corrugated weathered maritime cargo container)
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_field_outpost_asset as arch_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build coastal fjord harbor 3D assets.")
    parser.add_argument("--kind", required=True, choices=["pier", "lighthouse", "container"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def add_cylinder(
    name: str,
    loc: tuple[float, float, float],
    radius_bottom: float,
    radius_top: float,
    depth: float,
    segments: int,
    mat: bpy.types.Material | None,
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius_bottom,
        radius2=radius_top,
        depth=depth,
    )
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def build_coastal_pier(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_timber = arch_lib.make_pbr_material("MAT_Coastal_DockTimber", (0.29, 0.21, 0.14), 0.0, 0.84)
    mat_wet_piling = arch_lib.make_pbr_material("MAT_Coastal_CreosotePiling", (0.14, 0.11, 0.09), 0.0, 0.62)
    mat_iron = arch_lib.make_pbr_material("MAT_Coastal_MooringIron", (0.18, 0.20, 0.22), 0.80, 0.48)

    # Pier footprint: 5.6 m wide (X) x 18.0 m long (Y in Blender -> Z forward in Godot)
    # Deck surface at Z = +1.35m; pilings reach down to -2.20m seabed
    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = []
        segs = 10 if lod == 0 else 6

        # 5 longitudinal bays of wet creosote pilings (-7.5..+7.5 along Y)
        for py in (-7.6, -3.8, 0.0, 3.8, 7.6):
            for px in (-2.45, 2.45):
                parts.append(add_cylinder(f"Piling_{px}_{py}_L{lod}", (px, py, -0.30), 0.21, 0.19, 3.80, segs, mat_wet_piling))
            # Cross-bearer beam
            parts.append(arch_lib.add_box(f"CrossBeam_{py}_L{lod}", (0.0, py, 1.12), (5.35, 0.24, 0.26), mat_timber))

        # Longitudinal stringers
        for sx in (-2.2, 0.0, 2.2):
            parts.append(arch_lib.add_box(f"Stringer_{sx}_L{lod}", (sx, 0.0, 1.24), (0.22, 18.0, 0.18), mat_timber))

        if lod == 0:
            # Individual weathered deck planks for crisp visual relief
            plank_cnt = 36
            for i in range(plank_cnt):
                py = -8.75 + i * (17.5 / (plank_cnt - 1))
                parts.append(arch_lib.add_box(f"Plank_{i}", (0.0, py, 1.38), (5.60, 0.44, 0.09), mat_timber))
        else:
            parts.append(arch_lib.add_box(f"DeckSlab_L{lod}", (0.0, 0.0, 1.38), (5.60, 18.0, 0.09), mat_timber))

        # Curbs & iron mooring bollards on port/starboard edges
        parts.append(arch_lib.add_box(f"CurbLeft_L{lod}", (-2.68, 0.0, 1.48), (0.18, 17.8, 0.14), mat_timber))
        parts.append(arch_lib.add_box(f"CurbRight_L{lod}", (2.68, 0.0, 1.48), (0.18, 17.8, 0.14), mat_timber))
        if lod <= 1:
            for by in (-6.0, 0.0, 6.0):
                for bx in (-2.42, 2.42):
                    parts.append(add_cylinder(f"Bollard_{bx}_{by}_L{lod}", (bx, by, 1.62), 0.12, 0.14, 0.42, segs, mat_iron))

        arch_lib.join_parts(parts, f"CoastalPier_LOD{lod}", uv=True)

    col = arch_lib.join_parts(
        [
            arch_lib.add_box("ColDeck", (0.0, 0.0, 1.28), (5.65, 18.05, 0.30), None),
            arch_lib.add_box("ColBase", (0.0, 0.0, -0.35), (5.20, 17.00, 3.20), None),
        ],
        "CoastalPier_COL",
        uv=False,
    )
    assert col is not None
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_harbor_lighthouse(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_basalt = arch_lib.make_pbr_material("MAT_Lighthouse_BasaltBase", (0.20, 0.22, 0.24), 0.0, 0.88)
    mat_masonry = arch_lib.make_pbr_material("MAT_Lighthouse_WhiteWash", (0.76, 0.75, 0.72), 0.0, 0.78)
    mat_stripe = arch_lib.make_pbr_material("MAT_Lighthouse_RedBand", (0.58, 0.15, 0.12), 0.0, 0.70)
    mat_steel = arch_lib.make_pbr_material("MAT_Lighthouse_GalvanizedSteel", (0.22, 0.25, 0.28), 0.75, 0.44)
    mat_beacon = arch_lib.make_pbr_material("MAT_Lighthouse_BeaconLens", (0.94, 0.82, 0.42), 0.10, 0.18)

    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = []
        segs = 14 if lod == 0 else (10 if lod == 1 else 8)

        # Hexagonal/octagonal basalt coastal plinth (radius 3.1m -> height 2.2m)
        parts.append(add_cylinder(f"Plinth_L{lod}", (0.0, 0.0, 1.10), 3.20, 2.95, 2.20, 8, mat_basalt))
        # Lower white masonry shaft
        parts.append(add_cylinder(f"LowerShaft_L{lod}", (0.0, 0.0, 4.40), 2.55, 2.15, 4.40, segs, mat_masonry))
        # Mid warning red maritime band
        parts.append(add_cylinder(f"SignalBand_L{lod}", (0.0, 0.0, 7.60), 2.15, 1.95, 2.00, segs, mat_stripe))
        # Upper shaft
        parts.append(add_cylinder(f"UpperShaft_L{lod}", (0.0, 0.0, 9.50), 1.95, 1.80, 1.80, segs, mat_masonry))
        # Catwalk gallery deck & railing ring
        parts.append(add_cylinder(f"GalleryDeck_L{lod}", (0.0, 0.0, 10.50), 2.38, 2.38, 0.24, segs, mat_steel))
        # Glass lantern housing & Fresnel beacon core
        parts.append(add_cylinder(f"LanternCore_L{lod}", (0.0, 0.0, 11.35), 1.22, 1.22, 1.45, segs, mat_beacon))
        # Conical steel cupola roof + lightning spire
        parts.append(add_cylinder(f"Cupola_L{lod}", (0.0, 0.0, 12.55), 1.65, 0.18, 1.10, segs, mat_steel))
        parts.append(add_cylinder(f"Spire_L{lod}", (0.0, 0.0, 13.45), 0.08, 0.02, 0.90, 6, mat_steel))

        if lod == 0:
            # Gallery posts + doorway frame at plinth level
            for p_idx in range(8):
                ang = (math.tau * p_idx) / 8.0
                parts.append(
                    arch_lib.add_box(
                        f"RailPost_{p_idx}",
                        (math.cos(ang) * 2.24, math.sin(ang) * 2.24, 11.05),
                        (0.08, 0.08, 0.90),
                        mat_steel,
                    )
                )
            parts.append(arch_lib.add_box("DoorRecess", (0.0, -2.55, 2.95), (1.05, 0.45, 2.05), mat_steel))

        arch_lib.join_parts(parts, f"HarborLighthouse_LOD{lod}", uv=True)

    col = arch_lib.join_parts(
        [
            add_cylinder("ColPlinth", (0.0, 0.0, 1.10), 3.20, 2.95, 2.20, 8, None),
            add_cylinder("ColTower", (0.0, 0.0, 7.20), 2.50, 1.85, 10.40, 8, None),
        ],
        "HarborLighthouse_COL",
        uv=False,
    )
    assert col is not None
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


def build_shipping_container(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_hull = arch_lib.make_pbr_material("MAT_Cargo_NavySteel", (0.16, 0.26, 0.34), 0.55, 0.58)
    mat_trim = arch_lib.make_pbr_material("MAT_Cargo_RustTrim", (0.28, 0.22, 0.18), 0.72, 0.52)

    # ISO 20-ft cargo container: 2.44m (X) x 6.06m (Y) x 2.59m (Z), sitting flush on Z = 0
    for lod in (0, 1, 2):
        parts: list[bpy.types.Object] = []
        parts.append(arch_lib.add_box(f"MainBody_L{lod}", (0.0, 0.0, 1.295), (2.40, 6.02, 2.55), mat_hull))
        # Structural perimeter corner rails
        for sx in (-1.18, 1.18):
            parts.append(arch_lib.add_box(f"TopRail_{sx}_L{lod}", (sx, 0.0, 2.52), (0.10, 6.06, 0.14), mat_trim))
            parts.append(arch_lib.add_box(f"BotRail_{sx}_L{lod}", (sx, 0.0, 0.08), (0.10, 6.06, 0.16), mat_trim))
            for sy in (-2.96, 2.96):
                parts.append(arch_lib.add_box(f"CornerPost_{sx}_{sy}_L{lod}", (sx, sy, 1.295), (0.14, 0.14, 2.59), mat_trim))

        if lod == 0:
            # Exterior corrugated side ribs along both long walls
            for r_idx in range(13):
                ry = -2.60 + r_idx * (5.20 / 12.0)
                parts.append(arch_lib.add_box(f"RibL_{r_idx}", (-1.22, ry, 1.30), (0.06, 0.14, 2.22), mat_hull))
                parts.append(arch_lib.add_box(f"RibR_{r_idx}", (1.22, ry, 1.30), (0.06, 0.14, 2.22), mat_hull))
            # Front end locking bars
            for lx in (-0.42, 0.42):
                parts.append(arch_lib.add_box(f"LockBar_{lx}", (lx, -3.03, 1.30), (0.05, 0.06, 2.26), mat_trim))

        arch_lib.join_parts(parts, f"ShippingContainer_LOD{lod}", uv=True)

    col = arch_lib.add_box("ShippingContainer_COL", (0.0, 0.0, 1.295), (2.44, 6.06, 2.59), None)
    bpy.ops.object.select_all(action="DESELECT")
    col.select_set(True)
    bpy.context.view_layer.objects.active = col
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


if __name__ == "__main__":
    args = parse_args()
    out = Path(args.out).resolve()
    if args.kind == "pier":
        build_coastal_pier(out)
    elif args.kind == "lighthouse":
        build_harbor_lighthouse(out)
    else:
        build_shipping_container(out)
