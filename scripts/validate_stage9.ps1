# Zero Line — Stage 9 Expansion E2E (Open-World, Challenges, Modding SDK & Async Ghosts) QA Gate
$ErrorActionPreference = "Stop"
Set-Location "h:\sniper"

$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
$proj = "h:\sniper\game"
$distRoot = "h:\sniper\dist\stage9"
$perfDir = "h:\sniper\tests\performance"
New-Item -ItemType Directory -Force -Path $perfDir, "$distRoot\windows", "$distRoot\linux", "$distRoot\macos", "$distRoot\android", "$distRoot\ios" | Out-Null

Write-Output "=== [1/6] Sync Production Assets & Validate Repo / Security / Assets / Modding SDK ==="
python scripts/sync_assets_to_game.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_repo.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/audit_security_licenses.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tests/asset/test_asset_pipeline.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python tools/validate_mod_scenario.py game/data/mods/sample_night_overwatch.json
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [2/6] Godot 4.7.2-stable Headless Import & Full Test Suite (Unit + Integration + Stage 1-9 E2E) ==="
& $godot --headless --import --path $proj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --headless --path $proj -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [3/6] Intel Arc 130T GPU Benchmark (Forward+ Balanced & Uncapped w/ Stage 9 Expansion Systems) ==="
& $godot --path $proj -- --benchmark-stage9 "--benchmark-out=$perfDir\stage9_benchmark_forward_plus.json"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $godot --path $proj -- --benchmark-stage9 --no-vsync "--benchmark-out=$perfDir\stage9_benchmark_uncapped.json"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [4/6] Intel Arc 130T GPU Benchmark (Forward Mobile Renderer w/ Stage 9 Expansion Systems) ==="
& $godot --rendering-method mobile --path $proj -- --benchmark-stage9 "--benchmark-out=$perfDir\stage9_benchmark_mobile.json"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [5/6] Five-Platform Standalone Exports ==="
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

Write-Output "=== [6/6] Standalone Windows Execution, Benchmark & Checksum Packaging ==="
$p = Start-Process -FilePath "$distRoot\windows\ZeroLine.exe" -ArgumentList "--", "--benchmark-stage9", "--benchmark-out=$perfDir\stage9_benchmark_standalone.json" -Wait -PassThru
if ($p.ExitCode -ne 0) { exit $p.ExitCode }

python scripts/package_artifact.py --artifact-dir "$distRoot\windows" --platform windows --arch x86_64 --config release --signing-status unsigned-validation --validation-status stage9-benchmark-passed
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\linux" --platform linux --arch x86_64 --config release --signing-status unsigned-validation --validation-status exported-linux-x64-ci-runtime-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python scripts/package_artifact.py --artifact-dir "$distRoot\macos" --platform macos --arch universal --config release --signing-status unsigned-validation --validation-status exported-macos-universal-ci-runtime-pending
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== STAGE 9 EXPANSION, MODDING SDK & ASYNC GHOST QA GATE PASSED ==="
