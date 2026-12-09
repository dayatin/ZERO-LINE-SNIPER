"""Zero Line — Tactical Rangefinder Binoculars Generator (prop_tactical_binoculars_v1).

Generates editable art-source/props/prop_tactical_binoculars_v1.blend (metric 1u=1m):
  - Twin optical housings with bevelled armor shrouds, objective collars & rubber eyecups
  - Articulated center hinge bridge, knurled focus wheel, LRF emitter window
  - Coated emerald/cyan objective lenses + matte rubberized polymer armor PBR materials
  - Binoculars_LOD0, Binoculars_LOD1 + Binoculars_COL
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
    parser = argparse.ArgumentParser(description="Build tactical laser rangefinder binoculars .blend asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def add_bevel_box(
    name: str,
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    mat: bpy.types.Material,
    offset: float = 0.004,
) -> bpy.types.Object:
    obj = arch_lib.add_box(name, loc, dims, mat)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=offset, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def build_binoculars(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Dark linear sRGB values (~0.23-0.28 perceived) so AgX studio key light renders realistic tactical armor
    mat_armor = arch_lib.make_pbr_material("MAT_Bino_RubberArmor", (0.045, 0.052, 0.042), 0.04, 0.78)
    mat_chassis = arch_lib.make_pbr_material("MAT_Bino_ChassisAlloy", (0.055, 0.060, 0.068), 0.82, 0.36)
    mat_brass = arch_lib.make_pbr_material("MAT_Bino_TurretRing", (0.42, 0.32, 0.11), 0.88, 0.30)
    mat_lens = arch_lib.make_pbr_material("MAT_Bino_CoatedLens", (0.015, 0.24, 0.20), 0.35, 0.05)

    for lod in (0, 1):
        segs = 24 if lod == 0 else 10
        parts: list[bpy.types.Object] = []

        # Twin main optical barrels along Y axis (+Y = forward objective, -Y = ocular)
        for side_x in (-0.042, 0.042):
            parts.append(arch_lib.add_cyl(f"MainTube_{side_x}_L{lod}", (side_x, 0.0, 0.04), 0.025, 0.145, segs, mat_armor, (90.0, 0.0, 0.0)))
            parts.append(arch_lib.add_cyl(f"ObjBell_{side_x}_L{lod}", (side_x, 0.060, 0.04), 0.030, 0.050, segs, mat_armor, (90.0, 0.0, 0.0)))
            parts.append(arch_lib.add_cyl(f"Eyecup_{side_x}_L{lod}", (side_x, -0.080, 0.04), 0.021, 0.030, segs, mat_armor, (90.0, 0.0, 0.0)))
            # Proud objective collar + emerald coated glass lens visible at +Y face and ocular glass at -Y
            parts.append(arch_lib.add_cyl(f"LensObj_{side_x}_L{lod}", (side_x, 0.085, 0.04), 0.024, 0.008, segs, mat_lens, (90.0, 0.0, 0.0)))
            parts.append(arch_lib.add_cyl(f"LensEye_{side_x}_L{lod}", (side_x, -0.093, 0.04), 0.015, 0.006, segs, mat_lens, (90.0, 0.0, 0.0)))
            if lod == 0:
                parts.append(arch_lib.add_cyl(f"DiopterRing_{side_x}", (side_x, -0.060, 0.04), 0.0235, 0.014, segs, mat_brass, (90.0, 0.0, 0.0)))
                parts.append(arch_lib.add_cyl(f"ObjTrimRing_{side_x}", (side_x, 0.081, 0.04), 0.0285, 0.010, segs, mat_chassis, (90.0, 0.0, 0.0)))
                parts.append(add_bevel_box(f"SideGripRib_{side_x}", (side_x * 1.62, 0.0, 0.04), (0.012, 0.088, 0.022), mat_chassis, 0.002))

        # Center structural dual-bridge + LRF emitter block + focus dial
        parts.append(add_bevel_box(f"CenterBridge_L{lod}", (0.0, 0.015, 0.044), (0.056, 0.068, 0.030), mat_chassis, 0.003))
        parts.append(arch_lib.add_cyl(f"FocusWheel_L{lod}", (0.0, -0.018, 0.056), 0.016, 0.026, segs, mat_brass if lod == 0 else mat_chassis, (90.0, 0.0, 0.0)))
        if lod == 0:
            parts.append(arch_lib.add_cyl("LaserWindow", (0.0, 0.055, 0.062), 0.011, 0.010, 12, mat_lens, (90.0, 0.0, 0.0)))
            parts.append(add_bevel_box("RangefinderPod", (0.0, 0.028, 0.062), (0.032, 0.052, 0.018), mat_armor, 0.002))

        joined = arch_lib.join_parts(parts, f"Binoculars_LOD{lod}", uv=True)
        for poly in joined.data.polygons:
            poly.use_smooth = True

    col = arch_lib.add_box("Binoculars_COL", (0.0, 0.0, 0.042), (0.155, 0.190, 0.080), None)
    bpy.ops.object.select_all(action="DESELECT")
    col.select_set(True)
    bpy.context.view_layer.objects.active = col
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))


if __name__ == "__main__":
    args = parse_args()
    build_binoculars(Path(args.out).resolve())
