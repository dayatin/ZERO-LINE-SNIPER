# Zero Line — Reproducible Five-Platform Release & Acceptance Pipeline
param(
    [string]$ReleaseVersion = "3.2.0",
    [int]$ExpectedTestCount = 1100
)
$ErrorActionPreference = "Stop"
Set-Location "h:\sniper"

$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
$proj = "h:\sniper\game"
$distRoot = "h:\sniper\dist\release-v$ReleaseVersion"
$perfDir = "h:\sniper\tests\performance"
$platforms = @("windows", "linux", "macos", "android", "ios")

foreach ($p in $platforms) {
    New-Item -ItemType Directory -Force -Path "$distRoot\$p" | Out-Null
}

Write-Output "=== [1/7] Pre-Flight Sync & Governance / Provenance / Security / Asset Audits ==="
python scripts/sync_assets_to_game.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_enhancement_tracker.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_repo.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/audit_security_licenses.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/audit_provenance_and_deps.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tests/asset/test_asset_pipeline.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_mod_scenario.py game/data/mods/sample_night_overwatch.json
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [2/7] Godot 4.7.2-stable Import & Consecutive Full Automated Test Runs ($ExpectedTestCount Tests x2) ==="
& $godot --headless --import --path $proj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [3/7] Five-Platform Standalone Release Exports ==="
& $godot --headless --path $proj --export-release "Windows Desktop" "$distRoot\windows\ZeroLine.exe"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-release "Linux" "$distRoot\linux\ZeroLine.x86_64"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-release "macOS" "$distRoot\macos\ZeroLine-macOS-universal.zip"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-pack "Android" "$distRoot\android\ZeroLine-arm64.pck"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-pack "iOS" "$distRoot\ios\ZeroLine-ios.pck"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [4/7] Bundle LICENSE & THIRD_PARTY_NOTICES.md into Every Platform Directory ==="
foreach ($p in $platforms) {
    Copy-Item "LICENSE" "$distRoot\$p\LICENSE" -Force
    Copy-Item "THIRD_PARTY_NOTICES.md" "$distRoot\$p\THIRD_PARTY_NOTICES.md" -Force
}

Write-Output "=== [5/7] Real Standalone Binary Execution (Windows GPU + Linux WSL2 ELF) ==="
$winExe = "$distRoot\windows\ZeroLine.exe"
$pw1 = Start-Process -FilePath $winExe -ArgumentList "--", "--smoke-boot" -Wait -PassThru
if ($pw1.ExitCode -ne 0) { exit $pw1.ExitCode }
$pw2 = Start-Process -FilePath $winExe -ArgumentList "--rendering-method", "mobile", "--", "--smoke-boot" -Wait -PassThru
if ($pw2.ExitCode -ne 0) { exit $pw2.ExitCode }
$pw3 = Start-Process -FilePath $winExe -ArgumentList "--headless", "--", "--run-tests", "--tests-root=h:/sniper" -Wait -PassThru
if ($pw3.ExitCode -ne 0) { exit $pw3.ExitCode }

podman run --rm -v "h:/sniper:/workspace:Z" debian:bookworm-slim sh -c "chmod +x /workspace/dist/release-v$ReleaseVersion/linux/ZeroLine.x86_64 && /workspace/dist/release-v$ReleaseVersion/linux/ZeroLine.x86_64 --headless -- --run-tests --tests-root=/workspace"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [6/7] Generate Per-Platform SHA256SUMS, build-metadata.json & release-manifest.json ==="
python scripts/package_artifact.py --artifact-dir "$distRoot\windows" --platform windows --arch x86_64 --config release --signing-status unsigned-validation --validation-status "release-v$ReleaseVersion-win-gpu-and-${ExpectedTestCount}-tests-passed"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\linux" --platform linux --arch x86_64 --config release --signing-status unsigned-validation --validation-status "release-v$ReleaseVersion-linux-wsl2-elf-${ExpectedTestCount}-tests-passed-gui-pending"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\macos" --platform macos --arch universal --config release --signing-status unsigned-validation --validation-status "release-v$ReleaseVersion-macos-zip-exported-ci-runtime-pending"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\android" --platform android --arch arm64-v8a --config release --signing-status unsigned-validation --validation-status "release-v$ReleaseVersion-android-pck-exported-sdk-device-pending"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\ios" --platform ios --arch arm64 --config release --signing-status unsigned-validation --validation-status "release-v$ReleaseVersion-ios-pck-exported-xcode-device-pending"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

@"
import json
from datetime import datetime, timezone
from pathlib import Path

root = Path(r"$distRoot")
summary = {
    "project": "Zero Line",
    "release_version": "$ReleaseVersion",
    "generated_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "platforms": {},
}
for plat in ("windows", "linux", "macos", "android", "ios"):
    meta = json.loads((root / plat / "build-metadata.json").read_text(encoding="utf-8"))
    summary["platforms"][plat] = {
        "architecture": meta["architecture"],
        "signing_status": meta["signing_status"],
        "validation_status": meta["validation_status"],
        "file_count": len(meta["files"]),
    }
(root / "release-manifest.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
"@ | python -
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [7/7] Cryptographic Release Manifest Verification ==="
python tools/verify_release_manifest.py "$distRoot"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== ZERO LINE v$ReleaseVersion RELEASE PIPELINE PASSED ==="
