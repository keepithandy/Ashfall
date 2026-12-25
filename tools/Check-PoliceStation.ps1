param(
    [string]$GodotExe = $env:GODOT_EXE,
    [ValidateRange(10,3600)][int]$TimeoutSeconds = 300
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
    # GUI executables may return immediately when invoked with & on Windows.
    # Explicitly wait for the process, with a bounded timeout.
    $quotedArgs = ($argsForGodot | ForEach-Object { '"' + $_ + '"' }) -join ' '
    $process = Start-Process -FilePath $GodotExe -ArgumentList $quotedArgs -WindowStyle Hidden -PassThru
    try {
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill()
            $process.WaitForExit()
            throw "PS CHECK TIMED OUT: $name. See $log"
        }
        $exitCode = $process.ExitCode
    } finally {
        $process.Dispose()
    }
    if (-not (Test-Path -LiteralPath $log -PathType Leaf)) {
        throw "Godot did not create the $name log: $log"
    }
    $errors = Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:|ObjectDB instances were leaked|Leaked instance:'
    if ($exitCode -ne 0 -or $errors) {
        Get-Content -LiteralPath $log -Tail 35 | Write-Host
        throw "PS CHECK FAILED: $name (exit $exitCode). See $log"
    }
    $markers = @{
        'station-smoke' = 'POLICE_STATION_SMOKE_PASS'
        'station-access' = 'ASHFALL_SAFEHOUSE_V7: PASS'
    }
    if ($markers.ContainsKey($name) -and -not (Select-String -LiteralPath $log -SimpleMatch $markers[$name] -Quiet)) {
        throw "PS CHECK FAILED: smoke did not reach successful completion. See $log"
    }
    Write-Host "PS CHECK PASSED: $name" -ForegroundColor Green
}

Invoke-StationGate 'import' @('--editor', '--import')
Invoke-StationGate 'preview-parse' @('--check-only', '--script',
    'res://dev/reviews/station/police_station_review.gd')
Invoke-StationGate 'smoke-parse' @('--check-only', '--script',
    'res://tests/smoke_police_station_asset.gd')
Invoke-StationGate 'station-smoke' @('--script',
    'res://tests/smoke_police_station_asset.gd')
Invoke-StationGate 'station-access' @('--script',
    'res://tests/smoke_safehouse_scene.gd')
Write-Host 'POLICE STATION RELEASE GATES: PASS' -ForegroundColor Green
