#!/usr/bin/env python3
"""Zero Line — Cross-Platform Artifact Metadata & SHA-256 Checksum Packager.

Generates build-metadata.json and SHA256SUMS.txt inside a standalone target
artifact directory so every platform build uploaded by CI or built locally is
independently verifiable, traceable, and explicitly labeled as unsigned-validation
or signed-release.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def get_git_sha() -> str:
    res = subprocess.run(
        ["git", "rev-parse", "--short=12", "HEAD"],
        capture_output=True,
        text=True,
        check=False,
    )
    return res.stdout.strip() if res.returncode == 0 and res.stdout.strip() else "unknown"


def main() -> int:
    parser = argparse.ArgumentParser(description="Package standalone build metadata and SHA-256 checksums.")
    parser.add_argument("--artifact-dir", required=True, help="Directory containing standalone build outputs")
    parser.add_argument("--platform", required=True, choices=["windows", "linux", "macos", "android", "ios"])
    parser.add_argument("--arch", required=True, help="Target architecture (e.g. x86_64, universal, arm64)")
    parser.add_argument("--config", required=True, choices=["development", "release"])
    parser.add_argument(
        "--signing-status",
        required=True,
        choices=["unsigned-validation", "signed-release"],
        help="Explicitly distinguish unsigned validation/simulator builds from signed releases",
    )
    parser.add_argument("--godot-version", default="4.7.2-stable")
    parser.add_argument("--validation-status", default="exported", help="e.g. runtime-smoke-passed, exported-unsigned")
    args = parser.parse_args()

    art_dir = Path(args.artifact_dir).resolve()
    if not art_dir.is_dir():
        print(f"ERROR: Artifact directory does not exist: {art_dir}", file=sys.stderr)
        return 1

    files = sorted(
        p for p in art_dir.rglob("*")
        if p.is_file() and p.name not in ("SHA256SUMS.txt", "build-metadata.json")
    )
    if not files:
        print(f"ERROR: No build artifact files found in {art_dir}", file=sys.stderr)
        return 1

    checksum_lines: list[str] = []
    file_entries: list[dict[str, object]] = []
    for f in files:
        rel = f.relative_to(art_dir).as_posix()
        digest = sha256_file(f)
        size = f.stat().st_size
        checksum_lines.append(f"{digest}  {rel}")
        file_entries.append({"path": rel, "size_bytes": size, "sha256": digest})

    (art_dir / "SHA256SUMS.txt").write_text("\n".join(checksum_lines) + "\n", encoding="utf-8")

    metadata = {
        "project": "Zero Line",
        "git_sha": get_git_sha(),
        "built_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "godot_version": args.godot_version,
        "platform": args.platform,
        "architecture": args.arch,
        "configuration": args.config,
        "signing_status": args.signing_status,
        "validation_status": args.validation_status,
        "files": file_entries,
    }
    (art_dir / "build-metadata.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")

    print(
        f"PACKAGED {args.platform}/{args.arch} ({args.config}, {args.signing_status}): "
        f"{len(file_entries)} file(s), SHA256SUMS.txt + build-metadata.json written."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
