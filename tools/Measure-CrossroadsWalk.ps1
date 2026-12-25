param(
    [Parameter(Mandatory=$true)][string]$GodotExe,
    [ValidatePattern('^[a-z0-9-]+$')][string]$ReceiptName = 'walk-timing',
    [ValidateRange(1,5)][int]$Runs = 3,
    [ValidateSet('0.5','0.75','1.0')][string]$Grass = '1.0',
    [ValidateRange(0,3)][int]$Msaa = 0,
    [ValidateSet('1280x720','1920x1080')][string]$Resolution = '1280x720',
    [ValidateRange(5,60)][int]$SweepSeconds = 5,
    [switch]$NormalAudio,
    [switch]$Guided,
    [switch]$WoodlandApproach
)
$ErrorActionPreference = 'Stop'
if ($Guided -and $WoodlandApproach) { throw 'Choose guided play or the scripted woodland approach, not both' }
$project = Split-Path -Parent $PSScriptRoot
$revision = git -C $project rev-parse HEAD
if ($LASTEXITCODE -ne 0) { throw 'Cannot identify benchmark revision' }
$dirty = @(git -C $project status --porcelain --untracked-files=all)
if ($LASTEXITCODE -ne 0 -or $dirty.Count -ne 0) { throw 'Benchmark requires a clean checkout (including untracked source files)' }
$dimensions = $Resolution.Split('x')
$audio = if ($NormalAudio) { '' } else { ' --audio-driver Dummy' }
$receipt = Join-Path $project "receipts\overhaul\$ReceiptName"
New-Item -ItemType Directory -Force -Path $receipt | Out-Null
$prior = @{}
foreach ($key in @('ASHFALL_WALK_PROFILE','ASHFALL_PROFILE_GRASS','ASHFALL_PROFILE_MSAA','ASHFALL_PROFILE_WIDTH','ASHFALL_PROFILE_HEIGHT','ASHFALL_PROFILE_SWEEP_SECONDS','ASHFALL_PROFILE_GUIDED','ASHFALL_PROFILE_WOODLAND_APPROACH')) {
    $prior[$key] = [Environment]::GetEnvironmentVariable($key,'Process')
}
try {
    $env:ASHFALL_PROFILE_GRASS = $Grass
    $env:ASHFALL_PROFILE_MSAA = [string]$Msaa
    $env:ASHFALL_PROFILE_WIDTH = $dimensions[0]
    $env:ASHFALL_PROFILE_HEIGHT = $dimensions[1]
    $env:ASHFALL_PROFILE_SWEEP_SECONDS = [string]$SweepSeconds
    $env:ASHFALL_PROFILE_GUIDED = if ($Guided) { '1' } else { '0' }
    $env:ASHFALL_PROFILE_WOODLAND_APPROACH = if ($WoodlandApproach) { '1' } else { '0' }
    @{revision=$revision; tracked_changes=$dirty; grass=$Grass; msaa_index=$Msaa; runs=$Runs; resolution=$Resolution; sweep_seconds=$SweepSeconds; normal_audio=[bool]$NormalAudio; guided=[bool]$Guided; woodland_approach=[bool]$WoodlandApproach; recorded_at=(Get-Date -Format o)} |
        ConvertTo-Json -Depth 4 | Set-Content -Encoding UTF8 (Join-Path $receipt 'manifest.json')
    for ($run = 1; $run -le $Runs; $run++) {
        $env:ASHFALL_WALK_PROFILE = Join-Path $receipt "run-$run.json"
        $log = Join-Path $receipt "run-$run.log"
        foreach ($file in @($env:ASHFALL_WALK_PROFILE,$log)) {
            if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
        }
        $arguments = '--path "' + $project + '" --rendering-method gl_compatibility' + $audio + ' --resolution ' + $Resolution + ' --disable-vsync --script res://tests/profile_crossroads_walk.gd --log-file "' + $log + '"'
        $engine = Start-Process -FilePath $GodotExe -ArgumentList $arguments -PassThru
        $timeoutMs = if ($Guided) { 3600000 } else { 300000 }
        if (!$engine.WaitForExit($timeoutMs)) {
            Stop-Process -Id $engine.Id -ErrorAction SilentlyContinue
            throw "Crossroads timer exceeded timeout (PID $($engine.Id))"
        }
        if ($engine.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or !(Test-Path -LiteralPath $env:ASHFALL_WALK_PROFILE) -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet) -or !(Select-String -LiteralPath $log -SimpleMatch 'CROSSROADS_WALK_PROFILE: PASS' -Quiet)) {
            if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log | Select-Object -Last 16 }
            throw "Crossroads timing run $run failed with exit code $($engine.ExitCode)"
        }
        Get-Content -Raw -LiteralPath $env:ASHFALL_WALK_PROFILE | ConvertFrom-Json |
            Select-Object -ExpandProperty segments | Format-Table section,frames,median_ms,p95_ms,p99_ms,max_ms,one_percent_low_fps,hitches_over_50ms
    }
} finally {
    foreach ($key in $prior.Keys) {
        [Environment]::SetEnvironmentVariable($key,$prior[$key],'Process')
    }
}
