# Stage 0.2 — Five-Platform Export Feasibility Validation Script (Windows Host)
$ErrorActionPreference = "Continue"
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
$proj = "h:\sniper\poc\godot4-sniper-slice"
$buildRoot = "$proj\build"

New-Item -ItemType Directory -Force -Path "$buildRoot\windows", "$buildRoot\linux", "$buildRoot\macos", "$buildRoot\android", "$buildRoot\ios" | Out-Null

Write-Output "=== EXPORT 1/5: Windows Desktop (x86_64) ==="
& $godot --headless --path $proj --export-release "Windows Desktop" "$buildRoot\windows\ZeroLinePOC.exe"
Write-Output "WIN_EXPORT_RC: $LASTEXITCODE"

Write-Output "=== EXPORT 2/5: Linux (x86_64) ==="
& $godot --headless --path $proj --export-release "Linux" "$buildRoot\linux\ZeroLinePOC.x86_64"
Write-Output "LINUX_EXPORT_RC: $LASTEXITCODE"

Write-Output "=== EXPORT 3/5: macOS (universal) ==="
& $godot --headless --path $proj --export-release "macOS" "$buildRoot\macos\ZeroLinePOC.zip"
Write-Output "MACOS_EXPORT_RC: $LASTEXITCODE"

Write-Output "=== EXPORT 4/5: Android (PCK pack validation; APK requires JDK+Android SDK in 0.6/0.7) ==="
& $godot --headless --path $proj --export-pack "Android" "$buildRoot\android\ZeroLinePOC.pck"
Write-Output "ANDROID_PACK_RC: $LASTEXITCODE"

Write-Output "=== EXPORT 5/5: iOS (PCK pack validation; Xcode project/IPA requires macOS+Xcode in 0.6) ==="
& $godot --headless --path $proj --export-pack "iOS" "$buildRoot\ios\ZeroLinePOC.pck"
Write-Output "IOS_PACK_RC: $LASTEXITCODE"

Write-Output "=== ARTIFACT INVENTORY & SHA256 CHECKSUMS ==="
Get-ChildItem -Recurse -File $buildRoot | ForEach-Object {
    $hash = (Get-FileHash -Algorithm SHA256 $_.FullName).Hash
    Write-Output ("{0,-45} {1,12:N0} bytes  SHA256:{2}" -f $_.FullName.Substring($buildRoot.Length + 1), $_.Length, $hash.Substring(0, 16))
}
