#!/usr/bin/env python3
"""Zero Line — Automated Repository, Documentation & Provenance Validator.

Verifies canonical directory structure, mandatory documentation completeness,
zero forbidden stub markers, valid assets/PROVENANCE.json schema, and zero
tracked secrets or build binaries.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED_DIRS = [
    ".agent/agents",
    ".agent/rules",
    ".agent/skills",
    ".agent/workflows",
    ".github/workflows",
    "docs",
    "game/core",
    "game/ballistics",
    "game/characters",
    "game/animation",
    "game/gameplay",
    "game/weapons",
    "game/ai",
    "game/world",
    "game/missions",
    "game/ui",
    "game/audio",
    "game/cinematics",
    "game/data",
    "game/platform/windows",
    "game/platform/linux",
    "game/platform/macos",
    "game/platform/android",
    "game/platform/ios",
    "assets/characters",
    "assets/environments",
    "assets/weapons",
    "assets/props",
    "assets/materials",
    "assets/textures",
    "assets/animations",
    "assets/audio",
    "assets/vfx",
    "art-source/characters",
    "art-source/environments",
    "art-source/weapons",
    "art-source/props",
    "art-source/materials",
    "art-source/audio",
    "tools",
    "tests/unit",
    "tests/integration",
    "tests/gameplay",
    "tests/asset",
    "tests/platform",
    "tests/performance",
    "scripts",
]

REQUIRED_DOCS = [
    "README.md",
    "LICENSE",
    "SUBPHASE_TRACKER.md",
    "TODO.md",
    "CHANGELOG.md",
    "docs/REQUIREMENTS.md",
    "docs/ARCHITECTURE.md",
    "docs/GAME_DESIGN_DOCUMENT.md",
    "docs/ART_BIBLE.md",
    "docs/TECH_STACK.md",
    "docs/ENGINE_EVALUATION.md",
    "docs/CODEBASE_GUIDE.md",
    "docs/USER_GUIDE.md",
    "docs/TEST_STRATEGY.md",
    "docs/PERFORMANCE.md",
    "docs/SECURITY.md",
    "docs/DECISIONS.md",
    "docs/RISKS.md",
    "docs/RELEASE_NOTES.md",
]

FORBIDDEN_SECRET_SUFFIXES = (
    ".keystore",
    ".jks",
    ".p12",
    ".mobileprovision",
    ".pem",
    ".key",
)


def main() -> int:
    errors: list[str] = []

    # 1. Verify canonical directories
    for rel in REQUIRED_DIRS:
        p = ROOT / rel
        if not p.is_dir():
            errors.append(f"Missing required directory: {rel}")

    # 2. Verify mandatory documentation & zero forbidden stub markers
    for rel in REQUIRED_DOCS:
        p = ROOT / rel
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty required document: {rel}")
            continue
        text = p.read_text(encoding="utf-8")
        forbidden = ["FIXME", "Lorem ipsum"]
        if rel != "SUBPHASE_TRACKER.md":
            forbidden.append("TBD")
        for marker in forbidden:
            if marker in text:
                errors.append(f"Forbidden marker '{marker}' found in {rel}")

    # 3. Validate assets/PROVENANCE.json
    prov_path = ROOT / "assets/PROVENANCE.json"
    if not prov_path.is_file():
        errors.append("Missing assets/PROVENANCE.json")
    else:
        try:
            prov = json.loads(prov_path.read_text(encoding="utf-8"))
            for key in ("schema_version", "project", "allowed_licenses", "assets"):
                if key not in prov:
                    errors.append(f"assets/PROVENANCE.json missing required key: {key}")
            if not isinstance(prov.get("assets"), list):
                errors.append("assets/PROVENANCE.json 'assets' must be a list")
        except json.JSONDecodeError as exc:
            errors.append(f"Invalid JSON in assets/PROVENANCE.json: {exc}")

    # 4. Verify Git hygiene (no secrets or large binaries staged/tracked)
    if (ROOT / ".git").exists():
        res = subprocess.run(
            ["git", "ls-files", "--cached", "--others", "--exclude-standard"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        if res.returncode == 0:
            for line in res.stdout.splitlines():
                rel_path = line.strip()
                if not rel_path:
                    continue
                lower = rel_path.lower()
                if lower.endswith(FORBIDDEN_SECRET_SUFFIXES) or os.path.basename(lower) in (
                    ".env",
                    "export_credentials.cfg",
                ):
                    errors.append(f"Forbidden secret file visible to Git: {rel_path}")
                full = ROOT / rel_path
                if full.is_file() and full.stat().st_size > 10 * 1024 * 1024:
                    errors.append(f"File > 10 MB visible to Git (should be ignored or LFS): {rel_path}")
    else:
        errors.append("Git repository is not initialized (.git missing)")

    if errors:
        print("REPO VALIDATION FAILED:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print(
        f"REPO VALIDATION PASSED: {len(REQUIRED_DIRS)} directories, "
        f"{len(REQUIRED_DOCS)} documents, PROVENANCE.json, and Git hygiene verified."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
