# Script to download WASM files for Drift web support
# Run this script from the Workout_Tracker directory

Write-Host "Downloading WASM files for Drift web support..." -ForegroundColor Green

$webDir = Join-Path $PSScriptRoot "web"

# Create web directory if it doesn't exist
if (-not (Test-Path $webDir)) {
    New-Item -ItemType Directory -Path $webDir | Out-Null
}

# Download sqlite3.wasm from sqlite3 package
Write-Host "Downloading sqlite3.wasm..." -ForegroundColor Yellow
$sqlite3WasmUrl = "https://github.com/simolus3/sqlite3.dart/releases/latest/download/sqlite3.wasm"
$sqlite3WasmPath = Join-Path $webDir "sqlite3.wasm"

try {
    Invoke-WebRequest -Uri $sqlite3WasmUrl -OutFile $sqlite3WasmPath -ErrorAction Stop
    Write-Host "✓ Downloaded sqlite3.wasm" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to download sqlite3.wasm: $_" -ForegroundColor Red
    Write-Host "Please download manually from: https://github.com/simolus3/sqlite3.dart/releases" -ForegroundColor Yellow
}

# Download drift_worker.dart.js from Drift releases
Write-Host "Downloading drift_worker.dart.js..." -ForegroundColor Yellow
$driftWorkerUrl = "https://github.com/simolus3/drift/releases/latest/download/drift_worker.dart.js"
$driftWorkerPath = Join-Path $webDir "drift_worker.dart.js"

try {
    Invoke-WebRequest -Uri $driftWorkerUrl -OutFile $driftWorkerPath -ErrorAction Stop
    Write-Host "✓ Downloaded drift_worker.dart.js" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to download drift_worker.dart.js: $_" -ForegroundColor Red
    Write-Host "Please download manually from: https://github.com/simolus3/drift/releases" -ForegroundColor Yellow
}

Write-Host "`nDone! You can now run: flutter run -d chrome" -ForegroundColor Green
