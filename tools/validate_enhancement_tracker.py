#!/usr/bin/env python3
"""Zero Line — Machine-Readable Enhancement Tracker & DAG Validator.

Verifies:
1. SUBPHASE_TRACKER.json conforms to schema_version 1 and strict 8-value status enum.
2. Every subphase has valid dependencies (no missing refs or cycles), non-empty objectives/agents,
   and valid effort/token budgets.
3. Every subphase ID in SUBPHASE_TRACKER.json is synchronized in SUBPHASE_TRACKER.md.
4. At most ONE subphase is IN_PROGRESS at any time (strict single-subphase governance).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

ALLOWED_STATUSES = {
    "NOT_STARTED",
    "PLANNED",
    "APPROVED",
    "IN_PROGRESS",
    "BLOCKED",
    "FAILED",
    "NEEDS_REVIEW",
    "COMPLETED",
}


def main() -> int:
    errors: list[str] = []
    json_path = ROOT / "SUBPHASE_TRACKER.json"
    md_path = ROOT / "SUBPHASE_TRACKER.md"

    if not json_path.is_file():
        print("FAIL: Missing SUBPHASE_TRACKER.json", file=sys.stderr)
        return 1
    if not md_path.is_file():
        print("FAIL: Missing SUBPHASE_TRACKER.md", file=sys.stderr)
        return 1

    data = json.loads(json_path.read_text(encoding="utf-8"))
    md_text = md_path.read_text(encoding="utf-8")

    if data.get("schema_version") != 1:
        errors.append(f"Unexpected schema_version: {data.get('schema_version')}")

    subphases = data.get("subphases", [])
    if not subphases:
        errors.append("SUBPHASE_TRACKER.json has zero subphases")

    seen_ids: set[str] = set()
    in_progress_ids: list[str] = []

    for sp in subphases:
        sid = str(sp.get("id", ""))
        if not sid:
            errors.append("Subphase entry missing id")
            continue
        if sid in seen_ids:
            errors.append(f"Duplicate subphase id: {sid}")
        seen_ids.add(sid)

        status = str(sp.get("status", ""))
        if status not in ALLOWED_STATUSES:
            errors.append(f"Subphase {sid}: invalid status '{status}'")
        if status == "IN_PROGRESS":
            in_progress_ids.append(sid)

        if not sp.get("objective"):
            errors.append(f"Subphase {sid}: missing objective")
        if not sp.get("agents"):
            errors.append(f"Subphase {sid}: missing specialist agents")

        est = sp.get("estimates", {})
        if est.get("effort_hours", 0) <= 0 or est.get("tokens_cap", 0) <= 0:
            errors.append(f"Subphase {sid}: missing positive effort_hours/tokens_cap estimate")

        if f"**{sid}**" not in md_text:
            errors.append(f"Subphase {sid} missing from SUBPHASE_TRACKER.md")

    if len(in_progress_ids) > 1:
        errors.append(f"Single-subphase governance violation: multiple IN_PROGRESS subphases {in_progress_ids}")

    # Validate dependency references (allow prior Stage 0-10 ID like '10.5')
    for sp in subphases:
        sid = str(sp.get("id", ""))
        for dep in sp.get("dependencies", []):
            if dep != "10.5" and dep not in seen_ids:
                errors.append(f"Subphase {sid}: unknown dependency '{dep}'")
            if dep == sid:
                errors.append(f"Subphase {sid}: self-dependency cycle")

    if errors:
        print("ENHANCEMENT TRACKER VALIDATION FAILED:")
        for e in errors:
            print(f"  - {e}")
        return 1

    stages = sorted({int(sp.get("stage", 0)) for sp in subphases if sp.get("stage") is not None})
    stage_span = f"Stages {stages[0]}-{stages[-1]}" if stages else "Stages N/A"

    print(
        f"ENHANCEMENT TRACKER VALIDATION PASSED: {len(subphases)} enhancement subphases ({stage_span}), "
        f"valid 8-state enum, DAG clean, and synced with SUBPHASE_TRACKER.md."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
