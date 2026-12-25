# Set GODOT_EXE or pass -GodotExe. Add -Import once on a clean checkout.
# Use -Only character, -Only 'fo*' or -Only lab_grips to run a subset.
param(
    [string]$GodotExe = $env:GODOT_EXE,
    [switch]$Import,
    [string]$Only = '*',
    [ValidateRange(1,3600)][int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
if (!$GodotExe -or !(Test-Path -LiteralPath $GodotExe -PathType Leaf)) {
    throw 'Set GODOT_EXE or pass -GodotExe with the path to Godot 4.7.2 stable.'
}
$GodotExe = (Get-Item -LiteralPath $GodotExe).FullName
# Run the engine directly so timeout handling also stops the game on Windows.
$native = $GodotExe -replace '_console\.exe$', '.exe'
if (Test-Path -LiteralPath $native -PathType Leaf) { $GodotExe = $native }
$tests = @(Get-ChildItem -LiteralPath (Join-Path $project 'tests/dev') -File -Filter 'check_*.gd')
if (!$tests.Count) { throw 'No checks found in tests/dev.' }
$tests += Get-Item -LiteralPath (Join-Path $PSScriptRoot 'check_lab_grips.gd')
$tests = @($tests | Where-Object { $_.BaseName.Substring(6) -like $Only } | Sort-Object Name)
if (!$tests.Count) { throw "No lab checks matched '$Only'." }
if (!$Import -and !(Test-Path -LiteralPath (Join-Path $project '.godot/imported') -PathType Container)) {
    throw 'Missing imported assets. Run Check-Labs.ps1 -Import once or import the project in Godot.'
}

$receipts = Join-Path $project ('receipts/labs/checks/' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $receipts -Force | Out-Null
Write-Host "Lab check logs in $receipts"

function Invoke-LabCheck([string]$Name, [string]$Arguments, [int]$Seconds, [string]$Marker) {
    $log = Join-Path $receipts "$Name.log"
    if ($Name -ne 'version') {
        $Arguments = "--headless --path `"$project`" --log-file `"$log`" $Arguments"
    }
    # Retain the native handle for a reliable exit code in Windows PowerShell 5.1.
    $info = [Diagnostics.ProcessStartInfo]::new($GodotExe, $Arguments)
    $info.WorkingDirectory = $project
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    if ($env:OS -eq 'Windows_NT') { $info.WindowStyle = 'Hidden' }
    $info.RedirectStandardOutput = $info.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $timedOut = !$process.WaitForExit($Seconds * 1000)
        if ($timedOut) { $process.Kill() }
        $process.WaitForExit()
        [IO.File]::WriteAllText("$log.out", $stdout.Result)
        [IO.File]::WriteAllText("$log.err", $stderr.Result)
        if ($timedOut) { throw "$Name timed out after $Seconds seconds. See $log*" }
        $output = @($stdout.Result -split '\r?\n') + @($stderr.Result -split '\r?\n')
        if ($Name -ne 'version') { $output += Get-Content -LiteralPath $log }
        $errors = $output -match '\bERROR\b|\bFAIL(?:ED)?\b|ObjectDB instances were leaked|Leaked instance:'
        if ($process.ExitCode -ne 0 -or $errors -or !($output -match $Marker)) {
            $output | Select-Object -Last 12 -Unique | Write-Host
            if ($Name -eq 'version') { throw "Expected Godot 4.7.2 stable. Check $GodotExe." }
            throw "$Name failed or did not report completion (exit $($process.ExitCode)). See $log*"
        }
        Write-Host "$Name passed."
    } finally {
        $process.Dispose()
    }
}

Invoke-LabCheck 'version' '--version' 15 '^4\.7\.2\.stable\b'
if ($Import) { Invoke-LabCheck 'import' '--editor --import' 600 '^Godot Engine v4\.7\.2\.stable\b' }

$failed = @()
foreach ($test in $tests) {
    $path = $test.FullName.Substring($project.Length + 1).Replace('\','/')
    try {
        Invoke-LabCheck $test.BaseName "--fixed-fps 60 --script `"res://$path`"" $TimeoutSeconds `
            '^(?:[A-Z0-9_]+: PASS\b|PROP_STUDIO_OK\b|Grip checks: [1-9]\d*, failures: 0\b)'
    } catch {
        Write-Warning $_.Exception.Message
        $failed += $test.BaseName
    }
}
if ($failed.Count) { throw "$($failed.Count) of $($tests.Count) lab checks failed. $($failed -join ', ')" }
Write-Host "ASHFALL_LABS: PASS ($($tests.Count) checks)"
