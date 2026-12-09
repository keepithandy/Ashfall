param(
    [Parameter(Mandatory=$true)][string]$GodotExe,
    [ValidatePattern('^[a-z0-9-]+$')][string]$ReceiptName = 'walk-timing',
    [ValidateRange(1,5)][int]$Runs = 3
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$receipt = Join-Path $project "receipts\overhaul\$ReceiptName"
New-Item -ItemType Directory -Force -Path $receipt | Out-Null
for ($run = 1; $run -le $Runs; $run++) {
    $env:ASHFALL_WALK_PROFILE = Join-Path $receipt "run-$run.json"
    $log = Join-Path $receipt "run-$run.log"
    $arguments = "--path `"$project`" --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 --disable-vsync --quit-after 6000 --script res://tests/profile_crossroads_walk.gd --log-file `"$log`""
    $engine = Start-Process -FilePath $GodotExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
    if (!$engine.WaitForExit(120000)) { throw "Crossroads timer still running with PID $($engine.Id)" }
    if ($engine.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet) -or !(Select-String -LiteralPath $log -SimpleMatch 'CROSSROADS_WALK_PROFILE: PASS' -Quiet)) {
        if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log | Select-Object -Last 16 }
        throw "Crossroads timing run $run failed with exit code $($engine.ExitCode)"
    }
    Get-Content -Raw -LiteralPath $env:ASHFALL_WALK_PROFILE | ConvertFrom-Json |
        Select-Object -ExpandProperty segments | Format-Table section,frames,median_ms,p95_ms,median_draw_calls,median_primitives
}
