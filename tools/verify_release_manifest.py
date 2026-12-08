#!/usr/bin/env python3
"""Zero Line — Release Bundle & SHA-256 Manifest Cryptographic Verifier.

Validates single-platform CI artifacts or full five-platform release directories:
1. Confirms SHA256SUMS.txt and build-metadata.json exist and parse cleanly.
2. Recomputes SHA-256 for every packaged file and checks bit-exact match.
3. Confirms LICENSE and THIRD_PARTY_NOTICES.md are bundled alongside deliverables.
4. Enforces valid signing_status ('unsigned-validation' or 'signed-release') and zero secrets.
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

REQUIRED_NOTICES = ("LICENSE", "THIRD_PARTY_NOTICES.md")
FORBIDDEN_SUFFIXES = (".keystore", ".jks", ".p12", ".mobileprovision", ".pem", ".env")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def verify_platform_dir(plat_dir: Path, require_notices: bool = True) -> list[str]:
    errors: list[str] = []
    sums_path = plat_dir / "SHA256SUMS.txt"
    meta_path = plat_dir / "build-metadata.json"

    if not sums_path.is_file():
        return [f"{plat_dir.name}: Missing SHA256SUMS.txt"]
    if not meta_path.is_file():
        return [f"{plat_dir.name}: Missing build-metadata.json"]

    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    if meta.get("project") != "Zero Line":
        errors.append(f"{plat_dir.name}: Unexpected project in metadata: {meta.get('project')}")
    if meta.get("signing_status") not in ("unsigned-validation", "signed-release"):
        errors.append(f"{plat_dir.name}: Invalid signing_status '{meta.get('signing_status')}'")

    sum_map: dict[str, str] = {}
    for line in sums_path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        parts = line.split("  ", 1)
        if len(parts) != 2:
            errors.append(f"{plat_dir.name}: Malformed SHA256SUMS line: {line}")
            continue
        sum_map[parts[1]] = parts[0]

    meta_files = {f["path"]: f for f in meta.get("files", [])}
    if set(sum_map.keys()) != set(meta_files.keys()):
        errors.append(f"{plat_dir.name}: SHA256SUMS.txt file list mismatches build-metadata.json")

    for rel, expected_digest in sum_map.items():
        target = plat_dir / rel
        if target.suffix.lower() in FORBIDDEN_SUFFIXES or target.name == "export_credentials.cfg":
            errors.append(f"{plat_dir.name}: Forbidden credential/signing file packaged: {rel}")
            continue
        if not target.is_file():
            errors.append(f"{plat_dir.name}: Missing artifact file listed in manifest: {rel}")
            continue
        actual_digest = sha256_file(target)
        if actual_digest != expected_digest:
            errors.append(f"{plat_dir.name}: SHA-256 mismatch for {rel}: expected {expected_digest}, got {actual_digest}")
        if rel in meta_files:
            if meta_files[rel].get("sha256") != actual_digest:
                errors.append(f"{plat_dir.name}: metadata sha256 mismatch for {rel}")
            if meta_files[rel].get("size_bytes") != target.stat().st_size:
                errors.append(f"{plat_dir.name}: metadata size_bytes mismatch for {rel}")

    if require_notices:
        for notice in REQUIRED_NOTICES:
            if notice not in sum_map or not (plat_dir / notice).is_file():
                errors.append(f"{plat_dir.name}: Missing bundled notice/license file: {notice}")

    return errors


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python tools/verify_release_manifest.py <artifact_or_release_root_dir>", file=sys.stderr)
        return 1

    target_dir = Path(sys.argv[1]).resolve()
    if not target_dir.is_dir():
        print(f"ERROR: Directory not found: {target_dir}", file=sys.stderr)
        return 1

    errors: list[str] = []
    verified_dirs: list[str] = []

    if (target_dir / "build-metadata.json").is_file():
        errors.extend(verify_platform_dir(target_dir))
        verified_dirs.append(target_dir.name)
    else:
        for plat in ("windows", "linux", "macos", "android", "ios"):
            sub = target_dir / plat
            if not sub.is_dir():
                errors.append(f"Missing platform bundle directory: {plat}")
                continue
            errors.extend(verify_platform_dir(sub))
            verified_dirs.append(plat)

        rel_manifest = target_dir / "release-manifest.json"
        if not rel_manifest.is_file():
            errors.append("Missing top-level release-manifest.json")

    if errors:
        print("RELEASE MANIFEST VERIFICATION FAILED:")
        for e in errors:
            print(f"  - {e}")
        return 1

    print(f"RELEASE MANIFEST VERIFIED CLEANLY: {len(verified_dirs)} bundle(s) ({', '.join(verified_dirs)}) SHA-256 verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
