param(
    [string]$GodotExe = $env:GODOT_EXE,
    [switch]$Update,
    [switch]$Editor,
    [switch]$PlaytestProfile,
    [switch]$ResidentialV2,
    [string]$LogDir
)
$ErrorActionPreference = 'Stop'
if ($ResidentialV2 -and $Editor) { throw 'Residential V2 preview is a game-session option; omit -Editor.' }
if ($ResidentialV2) { $PlaytestProfile = $true }
$PreviewArgs = if ($ResidentialV2) { ' -- --residential-v2' } else { '' }
$Project = Split-Path -Parent $PSScriptRoot
if (!(Test-Path (Join-Path $Project 'project.godot'))) { throw 'Missing project.godot' }
if ($Update) {
    if (!(Test-Path (Join-Path $Project '.git'))) { throw 'Use a Git clone, not an extracted ZIP, for -Update.' }
    $branch = & git -C $Project branch --show-current
    if ($LASTEXITCODE -ne 0 -or $branch -ne 'main') { throw 'Switch to main before using -Update.' }
    $dirty = & git -C $Project status --porcelain
    if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Save your local changes before updating.' }
    & git -C $Project pull --ff-only origin main
    if ($LASTEXITCODE -ne 0) { throw 'Git update failed.' }
}
if (!$GodotExe) {
    $cmd = Get-Command godot.exe, godot4.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $GodotExe = $cmd.Source }
}
if (!$GodotExe) { $GodotExe = (Read-Host 'Enter full path to Godot executable').Trim('"') }
if (!(Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw 'Godot executable not found.' }
if (!$LogDir) { $LogDir = Join-Path $env:LOCALAPPDATA 'Ashfall\Logs' }
if ($PlaytestProfile) {
    $env:ASHFALL_PLAYTEST_PROFILE = '1'
    Remove-Item Env:ASHFALL_EPHEMERAL_PROFILE -ErrorAction SilentlyContinue
    Remove-Item Env:ASHFALL_DISABLE_THREAT -ErrorAction SilentlyContinue
    Write-Host 'Using separate persistent Crossroads playtest profile.'
}
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$ImportLog = Join-Path $LogDir 'import.log'
$GameLog = Join-Path $LogDir 'playtest.log'
Write-Host "Project: $Project"
$VersionLine = Get-Content -LiteralPath (Join-Path $Project 'project.godot') | Where-Object { $_ -match '^config/version=' } | Select-Object -First 1
Write-Host $VersionLine
if (Test-Path (Join-Path $Project '.git')) { & git -C $Project log -1 --oneline }
Write-Host 'Importing project assets...'
# A new import must not be confused with a previous failed receipt.
if (Test-Path -LiteralPath $ImportLog) { Remove-Item -LiteralPath $ImportLog -Force }
$import = Start-Process -FilePath $GodotExe -ArgumentList "--headless --editor --import --path `"$Project`" --rendering-method gl_compatibility --log-file `"$ImportLog`"" -WindowStyle Hidden -Wait -PassThru
if ($import.ExitCode -ne 0) { throw "Import failed. See $ImportLog" }
if (!(Test-Path -LiteralPath $ImportLog -PathType Leaf)) { throw 'Missing import receipt.' }
if (Test-Path $ImportLog) {
    if (Select-String -Path $ImportLog -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet) { throw "Import logged errors. See $ImportLog" }
}
if ($Editor) {
    Start-Process -FilePath $GodotExe -ArgumentList "--editor --path `"$Project`" --rendering-method gl_compatibility"
    Write-Host 'Editor launched. Press F5 to play.'
} else {
    Write-Host "Opening Ashfall startup screen. Log: $GameLog"
    if ($ResidentialV2) { Write-Host "Worn White House V2 preview enabled; normal world unchanged." }
    $game = Start-Process -FilePath $GodotExe -ArgumentList "--path `"$Project`" --rendering-method gl_compatibility --log-file `"$GameLog`"$PreviewArgs" -Wait -PassThru
    if ($game.ExitCode -ne 0) { throw "Game exited with code $($game.ExitCode). See $GameLog" }
    if (!(Test-Path -LiteralPath $GameLog -PathType Leaf)) { throw "Missing game receipt: $GameLog" }
    if (Select-String -LiteralPath $GameLog -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet) { throw "Game logged errors. See $GameLog" }
}
