# Zero Line — Unified Stage 0 Foundation Sign-Off Gate
$ErrorActionPreference = "Stop"
Set-Location "h:\sniper"

Write-Output "=== [1/4] Repository Structure, Docs & Antigravity Config Validator ==="
python tools/validate_repo.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [2/4] Security, Secret-Scan, License & Workflow Auditor ==="
python tools/audit_security_licenses.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [3/4] 3D Asset Pipeline, Provenance & Godot GLB Import Suite ==="
python tests/asset/test_asset_pipeline.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== [4/4] Godot 4.7.2-stable Headless Ballistics Unit Tests ==="
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path "h:\sniper\poc\godot4-sniper-slice" -- --run-tests
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== STAGE 0 FOUNDATION GATE: ALL 4 SUITES PASSED ==="
