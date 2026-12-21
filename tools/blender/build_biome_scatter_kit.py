"""Zero Line — Biome Environmental Scatter Kit Builder (Subphase P30.5).

Generates 3 editable .blend assets under art-source/props/:
  1. prop_coastal_basalt_boulder_v1.blend  (columnar coastal basalt boulder cluster)
  2. prop_arid_scrub_v1.blend              (woody desert sagebrush/scrub cluster)
  3. prop_snowdrift_berm_v1.blend          (wind-sculpted sastrugi arctic snowdrift berm)

Each asset includes LOD0, LOD1, LOD2, and _COL meshes with PBR materials,
Smart UVs, applied transforms, and metric scale (1 unit = 1 m).
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Build P30.5 biome environmental scatter kit.")
    parser.add_argument("--out-dir", required=True, help="Output directory for .blend files (e.g. art-source/props)")
    return parser.parse_args(argv)


def make_pbr_mat(name: str, color: tuple[float, float, float], metallic: float = 0.0, roughness: float = 0.7) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def join_and_uv(objs: list[bpy.types.Object], final_name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    merged = bpy.context.active_object
    merged.name = final_name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return merged


def build_decimated_lods(lod0: bpy.types.Object, prefix: str, r1: float = 0.50, r2: float = 0.25) -> None:
    for suffix, ratio in (("_LOD1", r1), ("_LOD2", r2)):
        dup = lod0.copy()
        dup.data = lod0.data.copy()
        dup.name = f"{prefix}{suffix}"
        bpy.context.scene.collection.objects.link(dup)
        mod = dup.modifiers.new(name="Decimate", type="DECIMATE")
        mod.ratio = ratio
        bpy.ops.object.select_all(action="DESELECT")
        dup.select_set(True)
        bpy.context.view_layer.objects.active = dup
        bpy.ops.object.modifier_apply(modifier=mod.name)
        dup.data.validate(verbose=False)
        bm = bmesh.new()
        bm.from_mesh(dup.data)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(dup.data)
        bm.free()
        dup.data.validate(verbose=False)


def add_col_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float]) -> None:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    col = bpy.context.active_object
    col.name = name
    col.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def build_coastal_basalt_boulder(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_basalt = make_pbr_mat("MAT_Coastal_WetBasalt", (0.14, 0.16, 0.18), metallic=0.04, roughness=0.46)
    m_lichen = make_pbr_mat("MAT_Coastal_SeaLichen", (0.24, 0.27, 0.22), metallic=0.0, roughness=0.84)

    rng = random.Random(30051)
    parts: list[bpy.types.Object] = []
    # 7 interlocking columnar hexagonal basalt prisms with slight tilt & chipped tops
    col_specs = [
        (0.0, 0.0, 0.72, 1.45, 4.0, -3.0),
        (0.68, 0.22, 0.54, 1.05, 8.0, 6.0),
        (-0.62, 0.30, 0.50, 0.92, -7.0, 5.0),
        (0.28, -0.58, 0.48, 0.85, 5.0, -9.0),
        (-0.44, -0.50, 0.44, 0.74, -6.0, -8.0),
        (1.05, -0.25, 0.36, 0.56, 12.0, -4.0),
        (-0.98, -0.10, 0.38, 0.62, -10.0, 7.0),
    ]
    for i, (cx, cy, rad, h, rx, ry) in enumerate(col_specs):
        bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=rad, depth=h, location=(cx, cy, h * 0.45))
        obj = bpy.context.active_object
        obj.name = f"BasaltCol_{i}"
        obj.rotation_euler = (math.radians(rx), math.radians(ry), rng.uniform(0.0, math.tau))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.04, segments=2, affect="EDGES", clamp_overlap=True)
        for v in bm.verts:
            if v.co.z > 0.15:
                v.co.x += rng.uniform(-0.04, 0.04)
                v.co.y += rng.uniform(-0.04, 0.04)
                v.co.z += rng.uniform(-0.05, 0.06)
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.materials.append(m_basalt if i % 3 != 2 else m_lichen)
        parts.append(obj)

    lod0 = join_and_uv(parts, "CoastalBasaltBoulder_LOD0")
    build_decimated_lods(lod0, "CoastalBasaltBoulder", 0.52, 0.28)
    add_col_box("CoastalBasaltBoulder_COL", (0.0, 0.0, 0.65), (2.4, 1.8, 1.3))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED COASTAL BASALT BOULDER: {out_path}")


def build_arid_scrub(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_wood = make_pbr_mat("MAT_AridScrub_DryWood", (0.30, 0.23, 0.16), metallic=0.0, roughness=0.92)
    m_sage = make_pbr_mat("MAT_AridScrub_SageFoliage", (0.34, 0.37, 0.25), metallic=0.0, roughness=0.86)

    rng = random.Random(30052)
    parts: list[bpy.types.Object] = []
    # Radiating woody desert branches + sage foliage crowns
    for i in range(9):
        ang = (i / 9.0) * math.tau + rng.uniform(-0.2, 0.2)
        tilt = rng.uniform(0.32, 0.68)
        length = rng.uniform(0.55, 0.92)
        dx = math.cos(ang) * math.sin(tilt) * length * 0.5
        dy = math.sin(ang) * math.sin(tilt) * length * 0.5
        dz = math.cos(tilt) * length * 0.5
        bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.024, depth=length, location=(dx, dy, dz))
        stem = bpy.context.active_object
        stem.name = f"Stem_{i}"
        stem.rotation_euler = (-math.sin(ang) * tilt, math.cos(ang) * tilt, 0.0)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        stem.data.materials.append(m_wood)
        parts.append(stem)

        # Sagebrush foliage tuft at branch tip
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=rng.uniform(0.18, 0.28), location=(dx * 1.9, dy * 1.9, dz * 1.85))
        tuft = bpy.context.active_object
        tuft.name = f"Tuft_{i}"
        tuft.scale = (1.15, 1.05, 0.72)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bm = bmesh.new()
        bm.from_mesh(tuft.data)
        for v in bm.verts:
            v.co += Vector((rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), rng.uniform(-0.03, 0.03)))
        bm.to_mesh(tuft.data)
        bm.free()
        tuft.data.materials.append(m_sage)
        parts.append(tuft)

    lod0 = join_and_uv(parts, "AridScrub_LOD0")
    build_decimated_lods(lod0, "AridScrub", 0.50, 0.26)
    add_col_box("AridScrub_COL", (0.0, 0.0, 0.42), (1.35, 1.35, 0.85))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED ARID SCRUB: {out_path}")


def build_snowdrift_berm(out_path: Path) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m_snow = make_pbr_mat("MAT_Snowdrift_WindPackedSnow", (0.78, 0.82, 0.86), metallic=0.0, roughness=0.68)
    m_ice = make_pbr_mat("MAT_Snowdrift_FrostRock", (0.28, 0.32, 0.36), metallic=0.02, roughness=0.78)

    parts: list[bpy.types.Object] = []
    # Wind-sculpted sastrugi snowdrift ridge
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1.0, location=(0.0, 0.0, 0.0))
    berm = bpy.context.active_object
    berm.name = "SnowBerm"
    bm = bmesh.new()
    bm.from_mesh(berm.data)
    for v in bm.verts:
        if v.co.z < 0.0:
            v.co.z = 0.0
        else:
            # Elongated wind-swept crescent crest along X, steep leeward face on +Y
            crest = math.sin((v.co.x + 1.0) * math.pi * 0.5)
            sastrugi = 0.06 * math.sin(v.co.x * 7.5 + v.co.y * 3.0)
            v.co.x *= 2.35
            v.co.y = v.co.y * 1.15 + 0.18 * v.co.z * crest
            v.co.z = max(0.0, v.co.z * 0.88 * (0.7 + 0.3 * crest) + sastrugi)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(berm.data)
    bm.free()
    berm.data.materials.append(m_snow)
    parts.append(berm)

    # Embedded wind-scoured frost granite protrusion
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.42, location=(-0.85, -0.35, 0.28))
    rock = bpy.context.active_object
    rock.name = "FrostRockCore"
    rock.scale = (1.35, 0.95, 0.72)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    rock.data.materials.append(m_ice)
    parts.append(rock)

    lod0 = join_and_uv(parts, "SnowdriftBerm_LOD0")
    build_decimated_lods(lod0, "SnowdriftBerm", 0.50, 0.25)
    add_col_box("SnowdriftBerm_COL", (0.0, 0.0, 0.42), (4.4, 2.2, 0.84))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out_path))
    print(f"SAVED SNOWDRIFT BERM: {out_path}")


def main() -> None:
    args = parse_args()
    out_dir = Path(args.out_dir).resolve()
    build_coastal_basalt_boulder(out_dir / "prop_coastal_basalt_boulder_v1.blend")
    build_arid_scrub(out_dir / "prop_arid_scrub_v1.blend")
    build_snowdrift_berm(out_dir / "prop_snowdrift_berm_v1.blend")


if __name__ == "__main__":
    main()
