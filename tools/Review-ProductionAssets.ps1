param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[a-zA-Z0-9-]+$')][string]$Stage,
    [Parameter(Mandatory=$true)][string]$GodotExe,
    [switch]$InspectionDay,
    [switch]$Measure,
    [switch]$Architecture,
    [switch]$Vehicles,
    [switch]$PublicPlaces,
    [string]$ProjectRoot,
    [ValidatePattern('^[a-fA-F0-9]{7,40}$')][string]$SourceRevision
)
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$project = if ($ProjectRoot) { (Resolve-Path -LiteralPath $ProjectRoot).Path } else { $workspace }
$output = Join-Path $workspace "receipts\overhaul\$Stage"
New-Item -ItemType Directory -Force -Path $output | Out-Null
$env:ASHFALL_SCREENSHOT_DIR = $output
$env:ASHFALL_REVIEW_DAY = if ($InspectionDay) { '1' } else { '0' }
$env:ASHFALL_REVIEW_MEASURE = if ($Measure) { '1' } else { '0' }
$env:ASHFALL_REVIEW_ARCHITECTURE = if ($Architecture) { '1' } else { '0' }
$env:ASHFALL_REVIEW_VEHICLES = if ($Vehicles) { '1' } else { '0' }
$env:ASHFALL_REVIEW_PUBLIC = if ($PublicPlaces) { '1' } else { '0' }
$env:ASHFALL_REVIEW_REVISION = if ($SourceRevision) { $SourceRevision } else { (& git -C $project rev-parse HEAD).Trim() }
$log = Join-Path $workspace "receipts\overhaul\$Stage.log"
$arguments = "--path `"$project`" --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 --script res://tests/capture_production_assets.gd --quit-after 3600 --log-file `"$log`""
$review = Start-Process -FilePath $GodotExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
if (!$review.WaitForExit(240000)) { throw "Godot review still running (PID $($review.Id)); inspect it before retrying." }
if ($review.ExitCode -ne 0) { throw "Review failed: $log" }
if (!(Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet)) { throw "Missing or failed review receipt: $log" }
if (!(Select-String -LiteralPath $log -SimpleMatch 'ASHFALL_ASSET_REVIEW: PASS' -Quiet)) { throw "Review did not complete: $log" }
Write-Output "Review captured: $output"
