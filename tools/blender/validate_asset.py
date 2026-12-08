"""Zero Line — Automated Headless Blender 3D Asset QA Validator.

Usage:
    blender -b art-source/props/foo.blend -P tools/blender/validate_asset.py -- \
        --max-lod0-tris 3500 --out art-source/props/previews/foo_qa.json
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Validate Blender asset against Art Bible rules.")
    parser.add_argument("--max-lod0-tris", type=int, default=3500, help="Max allowed LOD0 triangle count")
    parser.add_argument("--out", default="", help="Optional JSON QA report output path")
    return parser.parse_args(argv)


def count_tris(obj: bpy.types.Object) -> int:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    mesh.calc_loop_triangles()
    tri_count = len(mesh.loop_triangles)
    eval_obj.to_mesh_clear()
    return tri_count


def main() -> None:
    args = parse_args()
    errors: list[str] = []
    warnings: list[str] = []

    mesh_objs = [o for o in bpy.data.objects if o.type == "MESH"]
    if not mesh_objs:
        errors.append("No mesh objects found in .blend file")

    lod0_tris = 0
    lod_buckets: dict[str, int] = {"LOD0": 0, "LOD1": 0, "LOD2": 0, "COLLISION": 0, "OTHER": 0}
    materials_checked: set[str] = set()

    for obj in mesh_objs:
        # 1. Applied scale check
        sx, sy, sz = obj.scale
        if abs(sx - 1.0) > 1e-3 or abs(sy - 1.0) > 1e-3 or abs(sz - 1.0) > 1e-3:
            errors.append(f"Unapplied scale on '{obj.name}': ({sx:.3f}, {sy:.3f}, {sz:.3f})")

        tris = count_tris(obj)
        upper = obj.name.upper()
        if "COL" in upper:
            lod_buckets["COLLISION"] += tris
            continue
        elif "LOD1" in upper:
            lod_buckets["LOD1"] += tris
        elif "LOD2" in upper:
            lod_buckets["LOD2"] += tris
        else:
            lod_buckets["LOD0"] += tris
            lod0_tris += tris

        # 2. UV map check (non-collision meshes must have UVs)
        if not obj.data.uv_layers:
            errors.append(f"Missing UV map on renderable mesh '{obj.name}'")

        # 3. PBR material check
        if not obj.data.materials:
            errors.append(f"Missing material on renderable mesh '{obj.name}'")
        for mat in obj.data.materials:
            if mat is None or mat.name in materials_checked:
                continue
            materials_checked.add(mat.name)
            if not mat.use_nodes:
                errors.append(f"Material '{mat.name}' does not use shader nodes")
                continue
            bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf is None:
                errors.append(f"Material '{mat.name}' missing Principled BSDF node")
                continue
            base_col = bsdf.inputs["Base Color"].default_value
            metallic = bsdf.inputs["Metallic"].default_value
            if metallic < 0.5:
                # Dielectric albedo luminance check (avoid pure 0.0 black or clipped 1.0 white)
                lum = 0.2126 * base_col[0] + 0.7152 * base_col[1] + 0.0722 * base_col[2]
                if lum < 0.015 or lum > 0.90:
                    warnings.append(f"Dielectric material '{mat.name}' base luminance {lum:.3f} near extreme")

    if lod0_tris == 0:
        errors.append("LOD0 triangle count is 0")
    elif lod0_tris > args.max_lod0_tris:
        errors.append(f"LOD0 triangle count {lod0_tris} exceeds Art Bible budget {args.max_lod0_tris}")

    if lod_buckets["COLLISION"] == 0:
        warnings.append("No dedicated collision mesh (*_COL) found")

    report = {
        "blend_file": bpy.data.filepath,
        "blender_version": bpy.app.version_string,
        "mesh_objects": len(mesh_objs),
        "materials_checked": sorted(materials_checked),
        "triangles": lod_buckets,
        "max_lod0_tris": args.max_lod0_tris,
        "status": "PASS" if not errors else "FAIL",
        "errors": errors,
        "warnings": warnings,
    }

    if args.out:
        out_path = Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    print(json.dumps(report, indent=2))
    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
