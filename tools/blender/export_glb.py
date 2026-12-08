"""Zero Line — Standardized Headless Blender glTF 2.0 (.glb) Exporter."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Export production .glb from editable .blend.")
    parser.add_argument("--out", required=True, help="Output .glb path")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)

    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
        export_morph=True,
        export_skins=True,
        export_all_influences=False,
        export_animations=True,
        use_selection=False,
    )
    print(f"EXPORTED GLB: {out_path} ({out_path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
