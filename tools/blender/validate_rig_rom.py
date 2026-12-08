"""Zero Line — Headless Blender Skeletal Range-of-Motion (ROM) Deformation QA.

Poses a rigged character armature across T_POSE, CROUCH_AIM, PRONE_AIM, and
VAULT_STRIDE, evaluates deformed meshes via depsgraph, checks edge-stretch
collapse/spike ratios (< 1.95x), and optionally renders a deformed crouch preview.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Validate character deformation across ROM poses.")
    parser.add_argument("--out", default="", help="Optional JSON ROM QA report path")
    parser.add_argument("--render-pose", default="", help="Optional PNG render path for CROUCH_AIM pose")
    return parser.parse_args(argv)


def reset_pose(arm: bpy.types.Object) -> None:
    for pb in arm.pose.bones:
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.scale = Vector((1.0, 1.0, 1.0))


def apply_pose(arm: bpy.types.Object, pose_name: str) -> None:
    reset_pose(arm)
    pb = arm.pose.bones

    def rot(name: str, deg: tuple[float, float, float]) -> None:
        if name in pb:
            pb[name].rotation_mode = "XYZ"
            pb[name].rotation_euler = Euler(tuple(math.radians(a) for a in deg), "XYZ")

    if pose_name == "CROUCH_AIM":
        if "Hips" in pb:
            pb["Hips"].location = Vector((0.0, 0.0, -0.34))
        rot("Spine", (16.0, 0.0, 0.0))
        rot("Chest", (10.0, 0.0, 0.0))
        rot("Head", (-18.0, 0.0, 0.0))
        rot("LeftUpperArm", (0.0, -45.0, 42.0))
        rot("LeftLowerArm", (0.0, 0.0, 58.0))
        rot("RightUpperArm", (0.0, 45.0, -35.0))
        rot("RightLowerArm", (0.0, 0.0, -68.0))
        rot("LeftUpperLeg", (-56.0, 0.0, 0.0))
        rot("LeftLowerLeg", (92.0, 0.0, 0.0))
        rot("RightUpperLeg", (-34.0, 0.0, 0.0))
        rot("RightLowerLeg", (78.0, 0.0, 0.0))
    elif pose_name == "PRONE_AIM":
        if "Hips" in pb:
            pb["Hips"].location = Vector((0.0, 0.0, -0.78))
        rot("Hips", (-82.0, 0.0, 0.0))
        rot("Spine", (18.0, 0.0, 0.0))
        rot("Chest", (16.0, 0.0, 0.0))
        rot("Head", (24.0, 0.0, 0.0))
        rot("LeftUpperArm", (0.0, -35.0, 48.0))
        rot("LeftLowerArm", (0.0, 0.0, 74.0))
        rot("RightUpperArm", (0.0, 35.0, -42.0))
        rot("RightLowerArm", (0.0, 0.0, -78.0))
    elif pose_name == "VAULT_STRIDE":
        if "Hips" in pb:
            pb["Hips"].location = Vector((0.0, 0.0, -0.14))
        rot("Spine", (20.0, 0.0, 0.0))
        rot("LeftUpperLeg", (-68.0, 0.0, 0.0))
        rot("LeftLowerLeg", (88.0, 0.0, 0.0))
        rot("RightUpperLeg", (24.0, 0.0, 0.0))
        rot("RightLowerLeg", (32.0, 0.0, 0.0))


def measure_lod0_deformation(arm: bpy.types.Object, lod0_obj: bpy.types.Object) -> dict[str, float]:
    rest_edges = []
    for e in lod0_obj.data.edges:
        v0 = lod0_obj.data.vertices[e.vertices[0]].co
        v1 = lod0_obj.data.vertices[e.vertices[1]].co
        rest_edges.append(max((v1 - v0).length, 1e-4))

    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = lod0_obj.evaluated_get(deps)
    mesh = eval_obj.to_mesh()
    max_stretch = 1.0
    min_compress = 1.0
    bad_verts = 0
    for v in mesh.vertices:
        if any(math.isnan(c) or math.isinf(c) for c in v.co):
            bad_verts += 1
    for idx, e in enumerate(mesh.edges):
        if idx >= len(rest_edges):
            break
        v0 = mesh.vertices[e.vertices[0]].co
        v1 = mesh.vertices[e.vertices[1]].co
        ratio = (v1 - v0).length / rest_edges[idx]
        max_stretch = max(max_stretch, ratio)
        min_compress = min(min_compress, ratio)
    eval_obj.to_mesh_clear()
    return {
        "max_edge_stretch": round(max_stretch, 3),
        "min_edge_compress": round(min_compress, 3),
        "invalid_vertices": bad_verts,
    }


def main() -> None:
    args = parse_args()
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    lod0s = [o for o in bpy.data.objects if o.type == "MESH" and "LOD0" in o.name.upper()]
    errors: list[str] = []
    if not arms or not lod0s:
        errors.append("Missing armature or LOD0 mesh for ROM validation")
        print(json.dumps({"status": "FAIL", "errors": errors}, indent=2))
        sys.exit(1)

    arm = arms[0]
    lod0 = lod0s[0]
    poses = ["T_POSE", "CROUCH_AIM", "PRONE_AIM", "VAULT_STRIDE"]
    pose_metrics: dict[str, dict[str, float]] = {}

    for pname in poses:
        apply_pose(arm, pname)
        bpy.context.view_layer.update()
        metrics = measure_lod0_deformation(arm, lod0)
        pose_metrics[pname] = metrics
        if metrics["invalid_vertices"] > 0:
            errors.append(f"Pose {pname} produced NaN/Inf vertices")
        if metrics["max_edge_stretch"] > 1.95:
            errors.append(f"Pose {pname} extreme polygon stretch ratio {metrics['max_edge_stretch']}")

    if args.render_pose:
        apply_pose(arm, "CROUCH_AIM")
        bpy.context.view_layer.update()
        out_img = Path(args.render_pose).resolve()
        out_img.parent.mkdir(parents=True, exist_ok=True)
        # Reuse render_preview helper in same folder
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import render_preview  # noqa: E402
        sys.argv = ["blender", "--", "--out", str(out_img), "--res", "768", "--samples", "20"]
        render_preview.main()

    reset_pose(arm)
    bpy.context.view_layer.update()

    report = {
        "blend_file": bpy.data.filepath,
        "lod0_mesh": lod0.name,
        "poses_tested": pose_metrics,
        "status": "PASS" if not errors else "FAIL",
        "errors": errors,
    }
    if args.out:
        out_p = Path(args.out)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
