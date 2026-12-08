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
    "AGENTS.md",
    "SUBPHASE_TRACKER.md",
    "TODO.md",
    "CHANGELOG.md",
    "docs/REQUIREMENTS.md",
    "docs/ARCHITECTURE.md",
    "docs/GAME_DESIGN_DOCUMENT.md",
    "docs/ART_BIBLE.md",
    "docs/CHARACTER_PIPELINE.md",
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

REQUIRED_AGENT_RULES = [
    "AGENTS.md",
    ".agent/rules/engineering-standards.md",
    ".agent/rules/asset-pipeline-qa.md",
    ".agent/rules/cross-platform-governance.md",
    ".agent/rules/subphase-gate-protocol.md",
]

REQUIRED_SPECIALIST_AGENTS = [
    "ROSTER.md",
    "chief-orchestrator.md",
    "gameplay-engine-engineer.md",
    "graphics-rendering-engineer.md",
    "character-artist-3d.md",
    "environment-artist.md",
    "material-texture-artist.md",
    "rigging-animation-specialist.md",
    "cinematic-camera-director.md",
    "npc-ai-simulation-engineer.md",
    "ui-ux-designer.md",
    "audio-vfx-specialist.md",
    "technical-artist-pipeline.md",
    "build-release-engineer.md",
    "qa-performance-engineer.md",
    "security-licensing-engineer.md",
    "documentation-agent.md",
]

REQUIRED_SKILLS = [
    "subphase-execution",
    "blender-asset-pipeline",
    "godot-test-and-benchmark",
    "multiplatform-export-qa",
]

REQUIRED_WORKFLOWS = [
    ".agent/workflows/TASK_CONTRACT_TEMPLATE.md",
    ".agent/workflows/PARALLEL_DELEGATION_PROTOCOL.md",
    ".github/workflows/ci.yml",
    ".github/workflows/build-multiplatform.yml",
    ".github/PULL_REQUEST_TEMPLATE.md",
    ".github/CODEOWNERS",
    "scripts/package_artifact.py",
    "scripts/sync_assets_to_game.py",
    "scripts/validate_stage0.ps1",
    "scripts/validate_stage1.ps1",
    "scripts/validate_stage2.ps1",
    "scripts/validate_stage3.ps1",
    "scripts/validate_stage4.ps1",
    "tools/audit_security_licenses.py",
    "tools/blender/validate_asset.py",
    "tools/blender/validate_rig_rom.py",
    "tools/blender/render_preview.py",
    "tools/blender/export_glb.py",
    "tools/blender/build_watchtower_asset.py",
    "tools/blender/build_concrete_barrier_prop.py",
    "tools/blender/build_range_bench_prop.py",
    "tools/blender/build_mr762_talon_weapon.py",
    "tools/blender/build_p9c_kestrel_weapon.py",
    "tools/blender/build_humanoid_rig_spec.py",
    "tools/blender/build_operator_sniper_character.py",
    "tools/blender/build_enemy_rifleman_character.py",
    "tools/blender/build_humanoid_locomotion_anims.py",
    "tools/blender/build_boulder_cluster_asset.py",
    "tools/blender/build_cliff_modular_asset.py",
    "tools/blender/build_field_outpost_asset.py",
    "tools/blender/build_radar_dish_asset.py",
    "tools/blender/build_pine_tree_asset.py",
    "tools/blender/build_pbr_material_library.py",
    "tools/blender/build_grass_clump_asset.py",
    "tools/blender/build_wildlife_crow_asset.py",
    "tests/asset/test_asset_pipeline.py",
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

    # 3b. Validate Antigravity native customizations (.agent/ & AGENTS.md)
    for rel in REQUIRED_AGENT_RULES:
        p = ROOT / rel
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty rule file: {rel}")
        elif p.stat().st_size > 24000:
            errors.append(f"Rule file exceeds 24 KB Antigravity cap: {rel} ({p.stat().st_size} bytes)")

    for fname in REQUIRED_SPECIALIST_AGENTS:
        p = ROOT / ".agent/agents" / fname
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty specialist agent file: .agent/agents/{fname}")

    for skill in REQUIRED_SKILLS:
        p = ROOT / ".agent/skills" / skill / "SKILL.md"
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty skill: .agent/skills/{skill}/SKILL.md")
            continue
        txt = p.read_text(encoding="utf-8")
        if not txt.startswith("---\n") or f"name: {skill}" not in txt or "description:" not in txt:
            errors.append(f"Invalid YAML frontmatter in skill: .agent/skills/{skill}/SKILL.md")

    for rel in REQUIRED_WORKFLOWS:
        p = ROOT / rel
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty workflow file: {rel}")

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
        f"{len(REQUIRED_DOCS)} documents, {len(REQUIRED_AGENT_RULES)} rules, "
        f"{len(REQUIRED_SPECIALIST_AGENTS) - 1} specialist agents, {len(REQUIRED_SKILLS)} skills, "
        f"PROVENANCE.json, and Git hygiene verified."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
