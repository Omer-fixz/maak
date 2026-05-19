# Deep clean Flutter + Android Gradle outputs (Windows).
# Run from repo root: powershell -ExecutionPolicy Bypass -File scripts/deep_clean.ps1

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $root

Write-Host ">> flutter clean" -ForegroundColor Cyan
flutter clean

if (Test-Path (Join-Path $root "android\gradlew.bat")) {
    Write-Host ">> gradlew clean (android)" -ForegroundColor Cyan
    Push-Location (Join-Path $root "android")
    if ($env:JAVA_HOME) {
        & .\gradlew.bat clean --no-daemon
    } else {
        Write-Host "JAVA_HOME not set; attempting gradlew clean anyway..." -ForegroundColor Yellow
        & .\gradlew.bat clean --no-daemon
    }
    Pop-Location
}

Write-Host ">> Done. Rebuild with: flutter pub get && flutter run" -ForegroundColor Green
