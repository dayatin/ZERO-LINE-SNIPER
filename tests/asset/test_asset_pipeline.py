#!/usr/bin/env python3
"""Zero Line — Automated 3D Asset Pipeline & Godot 4 Import Verification Suite.

Validates:
1. Every exported asset under assets/ is registered in assets/PROVENANCE.json.
2. Every registered entry links to an existing editable source in art-source/,
   an existing Visual QA preview render, a passing QA JSON report, and an
   allowed license.
3. Every .glb asset has a valid glTF 2.0 binary header.
4. Godot 4.7.2-stable imports every .glb asset cleanly in headless mode.
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def find_godot_executable() -> Path | None:
    env_override = os.environ.get("GODOT_BIN")
    if env_override and Path(env_override).is_file():
        return Path(env_override)
    local_app = os.environ.get("LOCALAPPDATA", "")
    win_candidate = Path(local_app) / "Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"
    if win_candidate.is_file():
        return win_candidate
    which = shutil.which("godot") or shutil.which("godot4")
    return Path(which) if which else None


def verify_glb_header(path: Path) -> str | None:
    data = path.read_bytes()
    if len(data) < 12:
        return f"GLB file too small ({len(data)} bytes): {path}"
    magic, version, length = struct.unpack("<4sII", data[:12])
    if magic != b"glTF" or version != 2 or length != len(data):
        return f"Invalid glTF 2.0 header in {path} (magic={magic!r}, version={version}, len={length}/{len(data)})"
    return None


def verify_png_header(path: Path) -> str | None:
    data = path.read_bytes()
    if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n":
        return f"Invalid PNG header in {path}"
    return None


def verify_godot_import(godot_exe: Path, asset_paths: list[Path]) -> list[str]:
    errors: list[str] = []
    with tempfile.TemporaryDirectory(prefix="zeroline_glb_import_") as tmp:
        tmp_dir = Path(tmp)
        (tmp_dir / "project.godot").write_text(
            'config_version=5\n\n[application]\nconfig/name="AssetImportCheck"\n',
            encoding="utf-8",
        )
        for asset in asset_paths:
            shutil.copy2(asset, tmp_dir / asset.name)

        res = subprocess.run(
            [str(godot_exe), "--headless", "--import", "--path", str(tmp_dir)],
            capture_output=True,
            text=True,
            check=False,
        )
        combined = (res.stdout or "") + "\n" + (res.stderr or "")
        if res.returncode != 0:
            errors.append(f"Godot headless --import failed (rc={res.returncode}): {combined[-400:]}")
        for asset in asset_paths:
            if not (tmp_dir / f"{asset.name}.import").is_file():
                errors.append(f"Godot did not generate .import metadata for {asset.name}")
    return errors


def main() -> int:
    errors: list[str] = []
    prov_path = ROOT / "assets/PROVENANCE.json"
    if not prov_path.is_file():
        print("FAIL: Missing assets/PROVENANCE.json")
        return 1

    prov = json.loads(prov_path.read_text(encoding="utf-8"))
    allowed_licenses = set(prov.get("allowed_licenses", []))
    entries = prov.get("assets", [])

    if not entries:
        errors.append("assets/PROVENANCE.json has 0 registered assets (expected at least Stage 0.7 proof prop)")

    registered_paths: set[str] = set()
    glb_files: list[Path] = []
    png_files: list[Path] = []

    for entry in entries:
        rel_asset = entry.get("asset_path", "")
        registered_paths.add(rel_asset)
        asset_full = ROOT / rel_asset
        if not asset_full.is_file() or asset_full.stat().st_size == 0:
            errors.append(f"Registered asset missing or empty: {rel_asset}")
        elif asset_full.suffix.lower() == ".glb":
            hdr_err = verify_glb_header(asset_full)
            if hdr_err:
                errors.append(hdr_err)
            else:
                glb_files.append(asset_full)
        elif asset_full.suffix.lower() == ".png":
            png_err = verify_png_header(asset_full)
            if png_err:
                errors.append(png_err)
            else:
                png_files.append(asset_full)

        src = entry.get("source_file", "")
        if not src or not (ROOT / src).is_file():
            errors.append(f"Editable source missing for {rel_asset}: {src}")

        preview = entry.get("preview_render", "")
        if not preview or not (ROOT / preview).is_file():
            errors.append(f"Visual QA preview render missing for {rel_asset}: {preview}")

        qa_rel = entry.get("qa_report", "")
        qa_full = ROOT / qa_rel if qa_rel else None
        if not qa_full or not qa_full.is_file():
            errors.append(f"Automated QA report missing for {rel_asset}: {qa_rel}")
        else:
            qa = json.loads(qa_full.read_text(encoding="utf-8"))
            if qa.get("status") != "PASS":
                errors.append(f"Automated QA report did not PASS for {rel_asset}: {qa.get('errors')}")

        lic = entry.get("license", "")
        if lic not in allowed_licenses:
            errors.append(f"Disallowed license '{lic}' for {rel_asset}")

        expected_sha = entry.get("asset_sha256", "")
        if not expected_sha:
            errors.append(f"Missing required asset_sha256 digest in PROVENANCE.json for {rel_asset}")
        elif asset_full.is_file():
            actual_sha = hashlib.sha256(asset_full.read_bytes()).hexdigest()
            if actual_sha != expected_sha:
                errors.append(f"SHA-256 mismatch for {rel_asset}: expected {expected_sha}, got {actual_sha}")

            game_copy = ROOT / "game" / rel_asset
            if game_copy.is_file():
                copy_sha = hashlib.sha256(game_copy.read_bytes()).hexdigest()
                if copy_sha != actual_sha:
                    errors.append(f"Synced copy mismatch at game/{rel_asset}; run scripts/sync_assets_to_game.py")

    # Verify no unregistered asset files exist under assets/ or game/assets/
    for f in (ROOT / "assets").rglob("*"):
        if f.is_file() and f.name not in (".gitkeep", "PROVENANCE.json"):
            rel = f.relative_to(ROOT).as_posix()
            if rel not in registered_paths:
                errors.append(f"Unregistered asset file in assets/: {rel}")

    game_assets_dir = ROOT / "game/assets"
    if game_assets_dir.is_dir():
        for f in game_assets_dir.rglob("*"):
            if f.is_file() and f.suffix.lower() not in (".import", ".uid") and f.name != ".gitkeep":
                rel_canonical = "assets/" + f.relative_to(game_assets_dir).as_posix()
                if rel_canonical not in registered_paths:
                    errors.append(f"Unregistered asset file synced under game/assets/: {rel_canonical}")

    # Verify Godot 4.7.2-stable headless import of all .glb & .png assets
    godot_exe = find_godot_executable()
    import_targets = glb_files + png_files
    if import_targets:
        if godot_exe:
            errors.extend(verify_godot_import(godot_exe, import_targets))
        else:
            errors.append("Godot executable not found to verify .glb/.png import")

    if errors:
        print("ASSET PIPELINE TEST FAILED:")
        for e in errors:
            print(f"  - {e}")
        return 1

    print(
        f"ASSET PIPELINE TEST PASSED: {len(entries)} registered asset(s), "
        f"{len(glb_files)} glTF 2.0 .glb and {len(png_files)} PNG PBR texture(s) verified with Godot 4.7.2-stable import."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
