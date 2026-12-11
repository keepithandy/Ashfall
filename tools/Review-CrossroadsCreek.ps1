param(
    [string]$GodotExe = $env:GODOT_EXE,
    [string]$OutputRoot
)
$ErrorActionPreference = 'Stop'
$Project = Split-Path -Parent $PSScriptRoot
if (!$GodotExe) {
    $cmd = Get-Command godot.exe, godot4.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $GodotExe = $cmd.Source }
}
if (!$GodotExe) { $GodotExe = (Read-Host 'Enter full path to Godot executable').Trim('"') }
if (!(Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw 'Godot executable not found.' }
$GodotExe = (Resolve-Path -LiteralPath $GodotExe).Path
$revision = & git -C $Project rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or !$revision) { throw 'Cannot identify repository revision.' }
$dirty = & git -C $Project status --porcelain
if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Use a clean checkout so screenshots identify an exact revision.' }
if (!$OutputRoot) { $OutputRoot = Join-Path $env:LOCALAPPDATA 'Ashfall\MasterplanReview' }
$Output = Join-Path $OutputRoot ($revision.Substring(0,12)+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
if (Test-Path -LiteralPath $Output) { throw 'Review directory already exists.' }
New-Item -ItemType Directory -Force -Path $Output | Out-Null
$Output = (Resolve-Path -LiteralPath $Output).Path
$old = @{}
foreach ($key in @('ASHFALL_SCREENSHOT_DIR','ASHFALL_REVIEW_REVISION','ASHFALL_EPHEMERAL_PROFILE','ASHFALL_DISABLE_THREAT')) { $old[$key] = [Environment]::GetEnvironmentVariable($key,'Process') }
function Invoke-ReviewStep([string]$Name,[string]$Arguments,[string]$Marker) {
    $log = Join-Path $Output ($Name+'.log')
    $args = "--path `"$Project`" --rendering-method gl_compatibility --log-file `"$log`" $Arguments"
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $args -Wait -PassThru
    if ($proc.ExitCode -ne 0) { throw "$Name failed ($($proc.ExitCode)). See $log" }
    if (!(Test-Path -LiteralPath $log)) { throw "Missing log: $log" }
    if (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet) { throw "$Name logged errors. See $log" }
    if ($Marker -and !(Select-String -LiteralPath $log -SimpleMatch $Marker -Quiet)) { throw "$Name missing acceptance marker. See $log" }
}
try {
    $env:ASHFALL_SCREENSHOT_DIR = $Output
    $env:ASHFALL_REVIEW_REVISION = $revision
    $env:ASHFALL_EPHEMERAL_PROFILE = '1'
    $env:ASHFALL_DISABLE_THREAT = '1'
    Invoke-ReviewStep 'import' '--headless --editor --import' ''
    Invoke-ReviewStep 'creek-smoke' '--headless --script res://tests/smoke_crossroads_creek.gd' 'CROSSROADS_CREEK_SMOKE: PASS'
    Invoke-ReviewStep 'masterplan-smoke' '--headless --script res://tests/smoke_crossroads_masterplan.gd' 'CROSSROADS_MP01: failures=0'
    Invoke-ReviewStep 'capture' '--resolution 1280x720 --audio-driver Dummy --script res://tests/capture_mp01_2_creek.gd' 'MP01_2_CAPTURE: PASS views=16'
    $manifest = Join-Path $Output 'mp01_2_review.json'
    if (!(Test-Path -LiteralPath $manifest)) { throw 'Missing capture manifest.' }
    Write-Host "Review complete: $Output"
    Invoke-Item -LiteralPath $Output
} finally {
    foreach ($key in $old.Keys) { [Environment]::SetEnvironmentVariable($key,$old[$key],'Process') }
}
