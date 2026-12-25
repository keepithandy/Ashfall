param(
    [Parameter(Mandatory=$true)][string]$GodotExe,
    [ValidateSet('import','parse','geometry','library','startup','physics','ledger','progress','threat','sky','editor')][string[]]$Gates = @('import','parse','geometry','ledger','progress','threat','physics','library','startup','sky'),
    [string]$ReceiptName = 'validation',
    [string]$ProjectRoot,
    [switch]$SkipScreenshots
)
$ErrorActionPreference = 'Stop'
$workspace = Split-Path -Parent $PSScriptRoot
$project = if ($ProjectRoot) { (Resolve-Path -LiteralPath $ProjectRoot).Path } else { $workspace }
$receipt = Join-Path $workspace "receipts\overhaul\$ReceiptName"
New-Item -ItemType Directory -Force -Path $receipt | Out-Null
$env:ASHFALL_SCREENSHOT_DIR = if ($SkipScreenshots) { '' } else { $receipt }
$env:ASHFALL_EPHEMERAL_PROFILE = '1'
function Invoke-Gate([string]$label,[string]$arguments) {
    $log = Join-Path $receipt "$label.log"
    $args = "--path `"$project`" --rendering-method gl_compatibility --audio-driver Dummy --log-file `"$log`" $arguments"
    $engine = Start-Process -FilePath $GodotExe -ArgumentList $args -WindowStyle Hidden -PassThru
    if (!$engine.WaitForExit(360000)) { throw "Gate $label still running (PID $($engine.Id)); inspect before retrying." }
    if (!(Test-Path -LiteralPath $log)) { throw "Missing receipt: $log" }
    Get-Content -LiteralPath $log | Select-Object -Last 10 | Write-Output
    if ($engine.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet)) { throw "Gate $label failed: $log" }
    Write-Output "ASHFALL_GATE: PASS $label"
}
foreach ($gate in $Gates) {
    switch ($gate) {
        'import' { Invoke-Gate 'import' '--headless --editor --import' }
        'editor' { Invoke-Gate 'editor-import' '--editor --import' }
        'parse' {
            $scripts = Get-ChildItem (Join-Path $project 'scripts') -Recurse -Filter '*.gd'
            $scripts += Get-ChildItem (Join-Path $project 'tests') -Filter '*.gd'
            foreach ($script in $scripts) {
                $relative = $script.FullName.Substring($project.Length+1).Replace('\','/')
                Invoke-Gate "parse-$($script.BaseName)" "--headless --check-only --script res://$relative"
            }
        }
        'library' { Invoke-Gate 'library' '--script res://tests/smoke_environment.gd' }
        'geometry' { Invoke-Gate 'geometry' '--headless --quit-after 600 --script res://tests/smoke_production_geometry.gd' }
        'startup' { Invoke-Gate 'startup' '--resolution 1280x720 --script res://tests/smoke_anchor_startup.gd' }
        'sky' { Invoke-Gate 'sky' '--resolution 640x360 --script res://tests/smoke_crossroads_sky.gd' }
        'physics' { Invoke-Gate 'physics' '--headless --fixed-fps 60 --script res://tests/smoke_anchor_physics.gd' }
        'ledger' { Invoke-Gate 'ledger' '--headless --script res://tests/smoke_expedition_state.gd' }
        'progress' { Invoke-Gate 'progress' '--headless --script res://tests/smoke_crossroads_progress.gd' }
        'threat' { Invoke-Gate 'threat' '--headless --script res://tests/smoke_crossroads_threat.gd' }
    }
}
