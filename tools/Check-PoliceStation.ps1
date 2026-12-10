param(
    [string]$GodotExe = $env:GODOT_EXE
)

# Standalone PS release gate: validates with the real project-pinned engine.
# Run from any folder: & ".\tools\Check-PoliceStation.ps1" -GodotExe "C:\path\Godot.exe"
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath (Join-Path $project 'project.godot') -PathType Leaf)) {
    throw "Not an Ashfall project: $project"
}
if (-not $GodotExe) {
    $candidate = Get-Command godot.exe, godot4.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($candidate) { $GodotExe = $candidate.Source }
}
if (-not $GodotExe) {
    $candidate = Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -like 'Godot*' -and $_.Path } |
        Select-Object -First 1
    if ($candidate) { $GodotExe = $candidate.Path }
}
if (-not $GodotExe -or -not (Test-Path -LiteralPath $GodotExe -PathType Leaf)) {
    throw 'Godot executable not found. Open Godot or pass -GodotExe "C:\path\Godot.exe".'
}
if ([IO.Path]::GetExtension($GodotExe) -ne '.exe') {
    throw 'Expected a Windows Godot .exe, not a project directory.'
}
$logDir = Join-Path $env:LOCALAPPDATA 'Ashfall\Logs\PoliceStation'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

function Invoke-StationGate([string]$name, [string[]]$extraArgs) {
    $log = Join-Path $logDir ($name + '.log')
    if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force }
    $argsForGodot = @('--headless', '--rendering-method', 'gl_compatibility',
        '--path', $project, '--log-file', $log) + $extraArgs
    Write-Host "PS CHECK: $name" -ForegroundColor Cyan
    & $GodotExe @argsForGodot
    $exitCode = $LASTEXITCODE
    if (-not (Test-Path -LiteralPath $log -PathType Leaf)) {
        throw "Godot did not create the $name log: $log"
    }
    $errors = Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:'
    if ($exitCode -ne 0 -or $errors) {
        Get-Content -LiteralPath $log -Tail 35 | Write-Host
        throw "PS CHECK FAILED: $name (exit $exitCode). See $log"
    }
    Write-Host "PS CHECK PASSED: $name" -ForegroundColor Green
}

Invoke-StationGate 'import' @('--editor', '--import')
Invoke-StationGate 'preview-parse' @('--check-only', '--script',
    'res://scripts/levels/police_station_review.gd')
Invoke-StationGate 'station-smoke' @('--script',
    'res://tests/smoke_police_station_asset.gd', '--quit-after', '600')
Write-Host 'POLICE STATION RELEASE GATES: PASS' -ForegroundColor Green
