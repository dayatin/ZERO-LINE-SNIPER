#!/usr/bin/env python3
"""Zero Line — Security, Secrets, License & Workflow Auditor.

Runs locally and in GitHub Actions CI to enforce:
1. Zero leaked secrets, private keys, or credential tokens in tracked files.
2. Allowed permissive licenses in LICENSE and assets/PROVENANCE.json.
3. Structural integrity of .github/workflows/*.yml files.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SECRET_PATTERNS = [
    ("AWS Access Key", re.compile(r"AKIA[0-9A-Z]{16}")),
    ("GitHub Personal Token", re.compile(r"gh[pousr]_[A-Za-z0-9_]{36,}")),
    ("Private Key Block", re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----")),
    ("Generic Hardcoded Secret", re.compile(r"(?i)(?:api_key|secret_key|password|signing_password)\s*[:=]\s*['\"][A-Za-z0-9+/=_\-]{12,}['\"]")),
]

ALLOWED_LICENSES = {
    "Project-Original",
    "CC0-1.0",
    "CC-BY-4.0",
    "MIT",
    "Apache-2.0",
    "BSD-2-Clause",
    "BSD-3-Clause",
    "Zlib",
    "SIL-OFL-1.1",
}


def scan_text_for_secrets(text: str, label: str) -> list[str]:
    hits: list[str] = []
    for name, rx in SECRET_PATTERNS:
        if rx.search(text):
            hits.append(f"Potential secret ({name}) detected in {label}")
    return hits


def get_tracked_files() -> list[Path]:
    res = subprocess.run(
        ["git", "ls-files"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode != 0:
        return []
    return [ROOT / line.strip() for line in res.stdout.splitlines() if line.strip()]


def audit_workflows() -> list[str]:
    errors: list[str] = []
    wf_dir = ROOT / ".github/workflows"
    expected = ["ci.yml", "build-multiplatform.yml"]
    for name in expected:
        p = wf_dir / name
        if not p.is_file() or p.stat().st_size == 0:
            errors.append(f"Missing or empty GitHub workflow: .github/workflows/{name}")
            continue
        text = p.read_text(encoding="utf-8")
        if "\t" in text:
            errors.append(f"Tab character found in YAML workflow: .github/workflows/{name}")
        for required_key in ("name:", "on:", "jobs:"):
            if required_key not in text:
                errors.append(f"Workflow {name} missing top-level key '{required_key}'")
    bm = wf_dir / "build-multiplatform.yml"
    if bm.is_file():
        bm_text = bm.read_text(encoding="utf-8")
        for token in ("workflow_dispatch:", "windows", "linux", "macos", "android", "ios", "unsigned-validation"):
            if token not in bm_text:
                errors.append(f"build-multiplatform.yml missing required token: {token}")
    return errors


def audit_licenses() -> list[str]:
    errors: list[str] = []
    lic = ROOT / "LICENSE"
    if not lic.is_file() or "MIT License" not in lic.read_text(encoding="utf-8"):
        errors.append("Root LICENSE file missing or not MIT License")

    prov_path = ROOT / "assets/PROVENANCE.json"
    if prov_path.is_file():
        prov = json.loads(prov_path.read_text(encoding="utf-8"))
        for entry in prov.get("assets", []):
            lic_id = entry.get("license", "")
            if lic_id not in ALLOWED_LICENSES:
                errors.append(f"Disallowed or missing license '{lic_id}' for asset {entry.get('path')}")
    else:
        errors.append("Missing assets/PROVENANCE.json")
    return errors


FORBIDDEN_TRACKED_FILES = (
    ".env",
    "export_credentials.cfg",
)
FORBIDDEN_TRACKED_SUFFIXES = (".keystore", ".jks", ".p12", ".mobileprovision", ".pem")

UNSAFE_GDSCRIPT_PATTERNS = [
    ("OS.execute / create_process", re.compile(r"\bOS\.(?:execute|create_process|create_instance|kill)\s*\(")),
    ("Object deserialization str_to_var/bytes_to_var_with_objects", re.compile(r"\b(?:str_to_var|bytes_to_var_with_objects)\s*\(")),
    ("Unencrypted HTTP URL in game runtime", re.compile(r"['\"]http://(?!(?:localhost|127\.0\.0\.1))[^'\"]+['\"]")),
]


def audit_gdscript_and_forbidden_files(tracked_paths: list[Path]) -> list[str]:
    errors: list[str] = []
    for path in tracked_paths:
        rel = path.relative_to(ROOT).as_posix()
        name_l = path.name.lower()
        if name_l in FORBIDDEN_TRACKED_FILES or path.suffix.lower() in FORBIDDEN_TRACKED_SUFFIXES:
            errors.append(f"Forbidden secret/signing artifact tracked in Git: {rel}")
            continue
        if rel.startswith("game/") and path.suffix.lower() == ".gd" and path.is_file():
            text = path.read_text(encoding="utf-8", errors="ignore")
            for label, rx in UNSAFE_GDSCRIPT_PATTERNS:
                if rx.search(text):
                    errors.append(f"Security audit ({label}) triggered in {rel}")
    return errors


def main() -> int:
    errors: list[str] = []
    tracked = get_tracked_files()

    # 1. Secret scan across tracked text files
    scanned = 0
    for path in tracked:
        if not path.is_file() or path.name == "audit_security_licenses.py":
            continue
        if path.suffix.lower() in (".png", ".jpg", ".glb", ".blend", ".wav", ".ogg", ".bin", ".exe", ".zip"):
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        scanned += 1
        errors.extend(scan_text_for_secrets(text, path.relative_to(ROOT).as_posix()))

    # 2. License compliance audit
    errors.extend(audit_licenses())

    # 3. GitHub workflow integrity audit
    errors.extend(audit_workflows())

    # 4. Runtime GDScript security & forbidden credential artifact audit
    errors.extend(audit_gdscript_and_forbidden_files(tracked))

    if errors:
        print("SECURITY & LICENSE AUDIT FAILED:")
        for e in errors:
            print(f"  - {e}")
        return 1

    print(
        f"SECURITY & LICENSE AUDIT PASSED: {scanned} tracked text files scanned (0 secrets), "
        f"licenses verified, runtime GDScript security clean, and GitHub Actions workflows validated."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
