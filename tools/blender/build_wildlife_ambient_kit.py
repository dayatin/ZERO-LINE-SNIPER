"""Zero Line — GPU-Instanced Ambient Wildlife Kit Builder.

Creates 2 editable Blender 4.5.10 LTS sources under art-source/props/:
  1. prop_wildlife_insect_v1.blend (Boreal Fritillary Butterfly / Dragonfly meadow cards)
  2. prop_wildlife_trout_v1.blend  (Streamlined Arctic Char / Brook Trout for Tarn schooling)
Each passes validate_asset.py with LOD0/LOD1 + Smart UVs + _COL proxy.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_humanoid_rig_spec as rig_lib  # noqa: E402
import build_wildlife_deer_asset as deer_lib  # noqa: E402


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build GPU-instanced ambient butterfly & trout kits.")
    parser.add_argument("--kind", required=True, choices=["insect", "trout"])
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def _add_wing_pair(bm: bmesh.types.BMesh, uv_layer, col_layer, lod: int) -> None:
    segs = 3 if lod == 0 else 1
    for sgn in (-1.0, 1.0):
        # Forewing + Hindwing butterfly silhouette
        pts_fore = [(0.008 * sgn, 0.02, 0.015), (0.045 * sgn, 0.05, 0.032), (0.088 * sgn, 0.04, 0.044), (0.072 * sgn, -0.02, 0.030)]
        pts_hind = [(0.008 * sgn, -0.01, 0.015), (0.068 * sgn, -0.02, 0.028), (0.055 * sgn, -0.07, 0.022), (0.012 * sgn, -0.06, 0.014)]
        for loop_pts in ([pts_fore, pts_hind] if lod == 0 or segs == 1 else [pts_fore]):
            vs = [bm.verts.new(Vector(p)) for p in loop_pts]
            f = bm.faces.new(vs if sgn > 0 else list(reversed(vs)))
            f.material_index = 1
            f.smooth = True
            for i, lp in enumerate(f.loops):
                lp[uv_layer].uv = [(0.0, 0.0), (1.0, 0.2), (1.0, 0.9), (0.0, 0.8)][i]
                lp[col_layer] = (0.96, 0.96, 0.96, 1.0)


def build_insect_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_body = rig_lib.make_pbr_material("MAT_Insect_ThoraxDark", (0.04, 0.035, 0.035), 0.0, 0.65)
    mat_wing = rig_lib.make_pbr_material("MAT_Insect_FritillaryAmber", (0.62, 0.22, 0.03), 0.0, 0.54)

    for lod in (0, 1):
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        col_layer = bm.loops.layers.color.new("Col")
        # Slim thorax + abdomen spine
        b0 = bm.verts.new(Vector((-0.006, -0.05, 0.012)))
        b1 = bm.verts.new(Vector((0.006, -0.05, 0.012)))
        b2 = bm.verts.new(Vector((0.007, 0.04, 0.016)))
        b3 = bm.verts.new(Vector((-0.007, 0.04, 0.016)))
        fb = bm.faces.new((b0, b1, b2, b3))
        fb.material_index = 0
        for i, lp in enumerate(fb.loops):
            lp[uv_layer].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][i]
            lp[col_layer] = (0.9, 0.9, 0.9, 1.0)
        _add_wing_pair(bm, uv_layer, col_layer, lod)
        bm.normal_update()
        mesh = bpy.data.meshes.new(f"WildlifeInsect_LOD{lod}_Mesh")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"WildlifeInsect_LOD{lod}", mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.data.materials.append(mat_body)
        obj.data.materials.append(mat_wing)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.02))
    col = bpy.context.active_object
    col.name = "WildlifeInsect_COL"
    col.scale = (0.14, 0.12, 0.04)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WILDLIFE INSECT: {out_path}")


def build_trout_kit(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat_scale = rig_lib.make_pbr_material("MAT_Trout_OliveSilver", (0.20, 0.28, 0.22), 0.18, 0.28)
    mat_fin = rig_lib.make_pbr_material("MAT_Trout_CoralFin", (0.42, 0.22, 0.14), 0.0, 0.45)

    for lod, seg in ((0, 10), (1, 6)):
        # Streamlined salmonid body
        rings = [
            (Vector((0.0, -0.22, 0.0)), 0.008, 0.016, "Root"),
            (Vector((0.0, -0.10, 0.0)), 0.024, 0.040, "Root"),
            (Vector((0.0, 0.04, 0.004)), 0.036, 0.056, "Root"),
            (Vector((0.0, 0.15, 0.002)), 0.028, 0.042, "Root"),
            (Vector((0.0, 0.24, -0.002)), 0.009, 0.015, "Root"),
        ]
        body = deer_lib._add_lofted_tube(f"TroutBody_L{lod}", rings, seg, mat_scale)
        body.vertex_groups.clear()

        bm_fins = bmesh.new()
        uv_l = bm_fins.loops.layers.uv.new("UVMap")
        col_l = bm_fins.loops.layers.color.new("Col")
        # Caudal tail fin + dorsal fin + pectoral fins
        caudal = bm_fins.faces.new([
            bm_fins.verts.new(Vector((0.0, -0.21, 0.012))),
            bm_fins.verts.new(Vector((0.0, -0.29, 0.052))),
            bm_fins.verts.new(Vector((0.0, -0.26, 0.0))),
            bm_fins.verts.new(Vector((0.0, -0.29, -0.052))),
        ])
        dorsal = bm_fins.faces.new([
            bm_fins.verts.new(Vector((0.0, -0.02, 0.045))),
            bm_fins.verts.new(Vector((0.0, -0.08, 0.095))),
            bm_fins.verts.new(Vector((0.0, 0.04, 0.092))),
            bm_fins.verts.new(Vector((0.0, 0.06, 0.048))),
        ])
        for f in (caudal, dorsal):
            for i, lp in enumerate(f.loops):
                lp[uv_l].uv = [(0, 0), (1, 0), (1, 1), (0, 1)][i]
                lp[col_l] = (0.95, 0.95, 0.95, 1.0)
        bm_fins.normal_update()
        fmesh = bpy.data.meshes.new(f"TroutFins_L{lod}_Mesh")
        bm_fins.to_mesh(fmesh)
        bm_fins.free()
        fin_obj = bpy.data.objects.new(f"TroutFins_L{lod}", fmesh)
        bpy.context.scene.collection.objects.link(fin_obj)
        fin_obj.data.materials.append(mat_fin)

        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        fin_obj.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.join()
        joined = bpy.context.active_object
        joined.name = f"WildlifeTrout_LOD{lod}"

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.0))
    col = bpy.context.active_object
    col.name = "WildlifeTrout_COL"
    col.scale = (0.08, 0.52, 0.12)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED WILDLIFE TROUT: {out_path}")


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    if args.kind == "insect":
        build_insect_kit(out_path)
    else:
        build_trout_kit(out_path)


if __name__ == "__main__":
    main()
