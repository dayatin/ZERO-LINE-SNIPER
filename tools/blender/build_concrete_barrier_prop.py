"""Zero Line — Tactical Jersey Concrete Cover Barrier Generator (prop_concrete_barrier_v1).

Dimensions: 2.40 m wide x 0.95 m tall x 0.56 m base thickness (tapered to 0.24 m top),
tuned for TraversalProbe vaulting and cover peeking.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
import bmesh


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate prop_concrete_barrier_v1.blend.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, color: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def apply_transforms(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def add_uvs(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def build_barrier(name: str, mat_concrete: bpy.types.Material, mat_stripe: bpy.types.Material, bevel_segs: int) -> bpy.types.Object:
    bm = bmesh.new()
    # Jersey barrier cross-section in YZ plane, extruded along X (-1.20 to +1.20)
    profile_yz = [
        (-0.28, 0.0),
        (0.28, 0.0),
        (0.28, 0.14),
        (0.16, 0.36),
        (0.12, 0.95),
        (-0.12, 0.95),
        (-0.16, 0.36),
        (-0.28, 0.14),
    ]
    verts_l = [bm.verts.new((-1.20, y, z)) for (y, z) in profile_yz]
    face = bm.faces.new(verts_l)
    bm.normal_update()
    res = bmesh.ops.extrude_face_region(bm, geom=[face])
    ext_verts = [e for e in res["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=ext_verts, vec=(2.40, 0.0, 0.0))
    if bevel_segs > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.014, segments=bevel_segs, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    barrier = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(barrier)
    barrier.data.materials.append(mat_concrete)

    # Add tactical stencil hazard band + forklift drainage slots + rebar lifting loops on LOD0
    if bevel_segs > 0:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.90))
        band = bpy.context.active_object
        band.scale = (0.36, 0.256, 0.07)
        band.data.materials.append(mat_stripe)

        # Drainage / forklift recess chocks + forged steel lifting eyes at top bevel
        extras: list[bpy.types.Object] = [barrier, band]
        mat_steel = make_pbr_material("MAT_Barrier_RebarSteel", (0.16, 0.17, 0.18), 0.78, 0.52)
        for lx in (-0.72, 0.72):
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(lx, 0.0, 0.975))
            loop_bar = bpy.context.active_object
            loop_bar.scale = (0.14, 0.04, 0.05)
            loop_bar.data.materials.append(mat_steel)
            extras.append(loop_bar)
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(lx * 0.75, 0.0, 0.05))
            notch_frame = bpy.context.active_object
            notch_frame.scale = (0.28, 0.57, 0.09)
            notch_frame.data.materials.append(mat_concrete)
            extras.append(notch_frame)

        bpy.ops.object.select_all(action="DESELECT")
        for ex in extras:
            ex.select_set(True)
        bpy.context.view_layer.objects.active = barrier
        bpy.ops.object.join()

    apply_transforms(barrier)
    add_uvs(barrier)
    return barrier


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_concrete = make_pbr_material("MAT_Barrier_WeatheredConcrete", (0.44, 0.43, 0.41), metallic=0.0, roughness=0.88)
    mat_stripe = make_pbr_material("MAT_Barrier_TacticalYellow", (0.58, 0.42, 0.11), metallic=0.0, roughness=0.65)

    build_barrier("ConcreteBarrier_LOD0", mat_concrete, mat_stripe, bevel_segs=2)
    build_barrier("ConcreteBarrier_LOD1", mat_concrete, mat_stripe, bevel_segs=0)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.475))
    col = bpy.context.active_object
    col.name = "ConcreteBarrier_COL"
    col.scale = (2.40, 0.52, 0.95)
    apply_transforms(col)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED EDITABLE SOURCE: {out_path}")


if __name__ == "__main__":
    main()
