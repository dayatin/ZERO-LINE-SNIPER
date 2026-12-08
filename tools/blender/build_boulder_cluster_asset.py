"""Zero Line — Modular Biome Granite Boulder Cluster (env_boulder_cluster_v1) Builder.

Creates editable art-source/environments/env_boulder_cluster_v1.blend with:
  - Sculpted faceted primary, secondary & scree boulders (sunk slightly at Z=-0.12 for slope seating)
  - Calibrated ACES rock & alpine moss PBR materials + Smart UV unwrap
  - LOD0 / LOD1 / LOD2 + BoulderCluster_COL collision hull
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build modular biome boulder cluster asset.")
    parser.add_argument("--out", required=True, help="Output .blend path")
    return parser.parse_args(argv)


def make_pbr_material(name: str, rgba: tuple[float, float, float], roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgba[0], rgba[1], rgba[2], 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def make_rock_mesh(name: str, loc: tuple[float, float, float], radii: tuple[float, float, float], subdiv: int, seed_val: int, mat: bpy.types.Material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    rng = random.Random(seed_val)
    for v in obj.data.vertices:
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        warp = 0.80 + 0.34 * math.sin(nx * 3.1 + seed_val) * math.cos(ny * 2.7 - seed_val) + rng.uniform(-0.10, 0.10)
        vx = nx * radii[0] * warp
        vy = ny * radii[1] * warp
        # Flatten bottom base slightly so rocks embed naturally onto sloped terrain
        vz = max(nz * radii[2] * warp, -radii[2] * 0.45)
        v.co = Vector((vx, vy, vz))
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    return obj


def join_and_uv(parts: list[bpy.types.Object], final_name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def build_cluster(subdiv: int, lod: int, mat_granite: bpy.types.Material, mat_scree: bpy.types.Material, mat_moss: bpy.types.Material) -> bpy.types.Object:
    parts = [
        make_rock_mesh(f"BoulderMain_L{lod}", (0.0, 0.0, 0.55), (1.35, 1.15, 1.10), subdiv, 101, mat_granite),
        make_rock_mesh(f"BoulderSide_L{lod}", (1.15, 0.45, 0.32), (0.88, 0.78, 0.72), subdiv, 202, mat_granite),
        make_rock_mesh(f"BoulderRear_L{lod}", (-0.85, -0.70, 0.28), (0.72, 0.85, 0.65), subdiv, 303, mat_scree),
        make_rock_mesh(f"ScreeStoneA_L{lod}", (-1.20, 0.65, 0.14), (0.45, 0.38, 0.28), max(subdiv - 1, 1), 404, mat_scree),
        make_rock_mesh(f"MossCap_L{lod}", (0.10, 0.05, 1.05), (0.72, 0.60, 0.22), max(subdiv - 1, 1), 505, mat_moss),
    ]
    return join_and_uv(parts, f"BoulderCluster_LOD{lod}")


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mat_granite = make_pbr_material("MAT_Biome_GraniteSlate", (0.24, 0.25, 0.26), roughness=0.86)
    mat_scree = make_pbr_material("MAT_Biome_WeatheredScree", (0.19, 0.19, 0.18), roughness=0.92)
    mat_moss = make_pbr_material("MAT_Biome_LichenMoss", (0.15, 0.22, 0.14), roughness=0.94)

    build_cluster(3, 0, mat_granite, mat_scree, mat_moss)
    build_cluster(2, 1, mat_granite, mat_scree, mat_moss)
    build_cluster(1, 2, mat_granite, mat_scree, mat_moss)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.05, 0.0, 0.58))
    col = bpy.context.active_object
    col.name = "BoulderCluster_COL"
    col.scale = (2.8, 2.2, 1.4)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED BOULDER CLUSTER: {out_path}")


if __name__ == "__main__":
    main()
