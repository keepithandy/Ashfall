param(
    [string]$GodotExe = $env:GODOT_EXE,
    [string]$OutputRoot = "$env:LOCALAPPDATA\Ashfall\Builds",
    [switch]$Release
)
$ErrorActionPreference = 'Stop'
$Project = Split-Path -Parent $PSScriptRoot
if (!(Test-Path -LiteralPath (Join-Path $Project 'project.godot'))) { throw 'Missing project.godot.' }
if (!(Test-Path -LiteralPath (Join-Path $Project '.git'))) { throw 'Package a versioned Git checkout.' }
$Revision = & git -C $Project rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or "$Revision" -notmatch '^[a-f0-9]{40}$') { throw 'Unable to identify revision.' }

function Assert-CleanBuildSource {
    $Changes = & git -C $Project status --porcelain --untracked-files=all
    if ($LASTEXITCODE -ne 0) { throw 'Unable to check source files before export.' }
    if (!$Changes) { return }

    # Godot can rewrite line endings on import. Only ignore those rewrites
    # on unstaged, tracked .import sidecars. New resources also enter the PCK.
    $Reason = 'Commit or move untracked and modified files before packaging. Check git status.'
    if ($Changes -cnotmatch '^ M .+\.import$') { throw $Reason }
    & git -C $Project diff --quiet --ignore-cr-at-eol -- '*.import'
    if ($LASTEXITCODE -ne 0) { throw $Reason }
}

Assert-CleanBuildSource
if (!$GodotExe) { $GodotExe = (Read-Host 'Full path to Godot 4.7.2 executable').Trim('"') }
if (!(Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw 'Godot executable not found.' }
if (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) { throw 'Close running Godot instances first.' }

$Mode = if ($Release) { 'release' } else { 'debug' }
$Flag = if ($Release) { '--export-release' } else { '--export-debug' }
$Root = [System.IO.Path]::GetFullPath($OutputRoot)
$Directory = Join-Path $Root ("{0}-{1}" -f $Revision.Substring(0,12), $Mode)
$Receipts = "$Directory-receipts"
foreach ($Destination in @($Directory, $Receipts)) {
    if (Test-Path -LiteralPath $Destination) { throw "Build directory already exists: $Destination" }
}
New-Item -ItemType Directory -Force -Path $Directory, $Receipts | Out-Null
$ImportLog = Join-Path $Receipts 'import.log'
$ExportLog = Join-Path $Receipts 'export.log'
$Exe = Join-Path $Directory 'Ashfall.exe'
$Pck = Join-Path $Directory 'Ashfall.pck'

# Require the pinned editor version. A console sibling is preferred for version output.
$VersionExe = [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($GodotExe), ([System.IO.Path]::GetFileNameWithoutExtension($GodotExe) + '_console.exe'))
if (!(Test-Path -LiteralPath $VersionExe -PathType Leaf)) { $VersionExe = $GodotExe }
$VersionLog = Join-Path $Receipts 'engine-version.txt'
$VersionErr = Join-Path $Receipts 'engine-version-error.txt'
$VersionProcess = Start-Process -FilePath $VersionExe -ArgumentList '--version' -RedirectStandardOutput $VersionLog -RedirectStandardError $VersionErr -Wait -PassThru -NoNewWindow
$Version = (Get-Content -LiteralPath $VersionLog -Raw).Trim()
if ($VersionProcess.ExitCode -ne 0 -or $Version -cnotmatch '^4\.7\.2\.stable\.official(?:\.[0-9A-Za-z]+)*$') { throw "Expected official Godot 4.7.2 stable. Found: $Version" }

function Invoke-GodotChecked([string]$Arguments,[string]$Receipt) {
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $Arguments -WindowStyle Hidden -Wait -PassThru
    if ($proc.ExitCode -ne 0) { throw "Godot failed ($($proc.ExitCode)): $Receipt" }
    if (!(Test-Path -LiteralPath $Receipt -PathType Leaf)) { throw "Missing log: $Receipt" }
    if (Select-String -LiteralPath $Receipt -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet) { throw "Godot logged errors: $Receipt" }
}

Write-Host "Packaging $Revision ($Mode)"
Write-Host 'This local review package intentionally excludes optional third-party recorded audio pending redistribution review.'
Invoke-GodotChecked "--headless --rendering-method gl_compatibility --editor --import --path `"$Project`" --log-file `"$ImportLog`"" $ImportLog
Assert-CleanBuildSource
Invoke-GodotChecked "--headless --rendering-method gl_compatibility --path `"$Project`" $Flag `"Windows Development`" `"$Exe`" --log-file `"$ExportLog`"" $ExportLog

foreach ($File in @($Exe,$Pck)) {
    if (!(Test-Path -LiteralPath $File -PathType Leaf) -or (Get-Item -LiteralPath $File).Length -le 0) {
        throw "Expected exported file missing or empty: $File"
    }
}
$Unexpected = Get-ChildItem -LiteralPath $Directory -Force | Where-Object { $_.FullName -notin @($Exe, $Pck) }
if ($Unexpected) { throw "Unexpected files in Windows package: $($Unexpected.Name -join ', ')" }
$PackCheck = Join-Path $PSScriptRoot 'check_release_pack.gd'
$PackLog = Join-Path $Receipts 'pack-check.log'
Invoke-GodotChecked "--headless --path `"$Directory`" --main-pack `"$Pck`" --script `"$PackCheck`" --log-file `"$PackLog`"" $PackLog
if (!(Select-String -LiteralPath $PackLog -Pattern '^AF03_D152_EXPORT_EXCLUSION: PASS$' -Quiet)) {
    throw "Package content check did not pass. See $PackLog"
}
$AudioCredits = Join-Path $Directory 'FIELD-FOLEY-CREDITS.txt'
Copy-Item -LiteralPath (Join-Path $Project 'assets/audio/field_foley/CREDITS.txt') -Destination $AudioCredits
$Manifest = [ordered]@{
    project = 'Ashfall'
    revision = "$Revision"
    engine = $Version
    mode = $Mode
    platform = 'Windows x86_64'
    buildHost = 'Windows'
    releaseApproved = $false
    windowsLaunchVerified = $false
    audioPackIncluded = $false
    files = @(
        foreach ($File in @($Exe,$Pck,$AudioCredits)) {
            [ordered]@{ name = [IO.Path]::GetFileName($File); bytes = (Get-Item -LiteralPath $File).Length; sha256 = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant() }
        }
    )
}
$Json = $Manifest | ConvertTo-Json -Depth 5
[IO.File]::WriteAllText((Join-Path $Directory 'build-manifest.json'), $Json, [Text.UTF8Encoding]::new($false))
Write-Host "Local candidate exported: $Directory"
Write-Host "Build receipts: $Receipts"
Write-Host 'Not release-approved. Validate on Windows before redistribution.'
