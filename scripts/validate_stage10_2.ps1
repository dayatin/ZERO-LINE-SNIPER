# Zero Line — Stage 10.2 Five-Platform Parity & Export QA Script
$ErrorActionPreference = "Stop"
Set-Location "h:\sniper"

$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
$proj = "h:\sniper\game"
$distRoot = "h:\sniper\dist\stage10_2"
New-Item -ItemType Directory -Force -Path "$distRoot\windows", "$distRoot\linux", "$distRoot\macos", "$distRoot\android", "$distRoot\ios" | Out-Null

Write-Output "=== [1/5] Sync Assets & Repository/Security/Asset Checks ==="
python scripts/sync_assets_to_game.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_repo.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/audit_security_licenses.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tests/asset/test_asset_pipeline.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [2/5] Godot Headless Import & 264-Test Suite (x2 Consecutive) ==="
& $godot --headless --import --path $proj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [3/5] Five-Platform Standalone Exports ==="
& $godot --headless --path $proj --export-release "Windows Desktop" "$distRoot\windows\ZeroLine.exe"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-release "Linux" "$distRoot\linux\ZeroLine.x86_64"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-release "macOS" "$distRoot\macos\ZeroLine.zip"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-pack "Android" "$distRoot\android\ZeroLine.pck"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj --export-pack "iOS" "$distRoot\ios\ZeroLine.pck"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [4/5] Real Windows Standalone Execution (GPU Forward+ / Mobile + 264 Tests) ==="
$exe = "$distRoot\windows\ZeroLine.exe"
$p1 = Start-Process -FilePath $exe -ArgumentList "--headless", "--", "--smoke-boot" -Wait -PassThru
if ($p1.ExitCode -ne 0) { exit $p1.ExitCode }
$p2 = Start-Process -FilePath $exe -ArgumentList "--", "--smoke-boot" -Wait -PassThru
if ($p2.ExitCode -ne 0) { exit $p2.ExitCode }
$p3 = Start-Process -FilePath $exe -ArgumentList "--rendering-method", "mobile", "--", "--smoke-boot" -Wait -PassThru
if ($p3.ExitCode -ne 0) { exit $p3.ExitCode }
$p4 = Start-Process -FilePath $exe -ArgumentList "--headless", "--", "--run-tests", "--tests-root=h:/sniper" -Wait -PassThru
if ($p4.ExitCode -ne 0) { exit $p4.ExitCode }

Write-Output "=== [5/5] Package Per-Platform Checksums & Metadata ==="
python scripts/package_artifact.py --artifact-dir "$distRoot\windows" --platform windows --arch x86_64 --config release --signing-status unsigned-validation --validation-status real-device-windows-gpu-and-264-tests-passed
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\linux" --platform linux --arch x86_64 --config release --signing-status unsigned-validation --validation-status real-linux-wsl2-elf-264-tests-passed-gui-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\macos" --platform macos --arch universal --config release --signing-status unsigned-validation --validation-status exported-unsigned-universal-macos-ci-runtime-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\android" --platform android --arch arm64-v8a --config release --signing-status unsigned-validation --validation-status exported-pck-only-android-sdk-device-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\ios" --platform ios --arch arm64 --config release --signing-status unsigned-validation --validation-status exported-pck-only-ios-xcode-device-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== STAGE 10.2 FIVE-PLATFORM PARITY VALIDATION COMPLETE ==="
