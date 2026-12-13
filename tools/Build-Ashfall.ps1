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
$Dirty = & git -C $Project status --porcelain --untracked-files=no
if ($LASTEXITCODE -ne 0 -or $Dirty) { throw 'Commit or preserve tracked changes before packaging.' }
if (!$GodotExe) { $GodotExe = (Read-Host 'Full path to Godot 4.7.2 executable').Trim('"') }
if (!(Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw 'Godot executable not found.' }
if (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) { throw 'Close running Godot instances first.' }

$Mode = if ($Release) { 'release' } else { 'debug' }
$Flag = if ($Release) { '--export-release' } else { '--export-debug' }
$Root = [System.IO.Path]::GetFullPath($OutputRoot)
$Directory = Join-Path $Root ("{0}-{1}" -f $Revision.Substring(0,12), $Mode)
if (Test-Path -LiteralPath $Directory) { throw "Build directory already exists: $Directory" }
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
$ImportLog = Join-Path $Directory 'import.log'
$ExportLog = Join-Path $Directory 'export.log'
$Exe = Join-Path $Directory 'Ashfall.exe'
$Pck = Join-Path $Directory 'Ashfall.pck'

# Require the pinned editor version. A console sibling is preferred for version output.
$VersionExe = [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($GodotExe), ([System.IO.Path]::GetFileNameWithoutExtension($GodotExe) + '_console.exe'))
if (!(Test-Path -LiteralPath $VersionExe -PathType Leaf)) { $VersionExe = $GodotExe }
$VersionLog = Join-Path $Directory 'engine-version.txt'
$VersionErr = Join-Path $Directory 'engine-version-error.txt'
$VersionProcess = Start-Process -FilePath $VersionExe -ArgumentList '--version' -RedirectStandardOutput $VersionLog -RedirectStandardError $VersionErr -Wait -PassThru -NoNewWindow
$Version = (Get-Content -LiteralPath $VersionLog -Raw).Trim()
if ($VersionProcess.ExitCode -ne 0 -or $Version -notmatch '^4\.7\.2\.stable') { throw "Expected Godot 4.7.2 stable. Found: $Version" }

function Invoke-GodotChecked([string]$Arguments,[string]$Receipt) {
    $proc = Start-Process -FilePath $GodotExe -ArgumentList $Arguments -Wait -PassThru
    if ($proc.ExitCode -ne 0) { throw "Godot failed ($($proc.ExitCode)): $Receipt" }
    if (!(Test-Path -LiteralPath $Receipt -PathType Leaf)) { throw "Missing log: $Receipt" }
    if (Select-String -LiteralPath $Receipt -Pattern 'SCRIPT ERROR:|ERROR:' -Quiet) { throw "Godot logged errors: $Receipt" }
}

Write-Host "Packaging $Revision ($Mode)"
Write-Host 'This local review package intentionally excludes optional third-party recorded audio pending redistribution review.'
Invoke-GodotChecked "--headless --rendering-method gl_compatibility --editor --import --path `"$Project`" --log-file `"$ImportLog`"" $ImportLog
Invoke-GodotChecked "--headless --rendering-method gl_compatibility --path `"$Project`" $Flag `"Windows Development`" `"$Exe`" --log-file `"$ExportLog`"" $ExportLog

foreach ($File in @($Exe,$Pck)) {
    if (!(Test-Path -LiteralPath $File -PathType Leaf) -or (Get-Item -LiteralPath $File).Length -le 0) {
        throw "Expected exported file missing or empty: $File"
    }
}
$AudioCredits = Join-Path $Directory 'FIELD-FOLEY-CREDITS.txt'
Copy-Item -LiteralPath (Join-Path $Project 'assets/audio/field_foley/CREDITS.txt') -Destination $AudioCredits
$Manifest = [ordered]@{
    project = 'Ashfall'
    revision = "$Revision"
    engine = $Version
    mode = $Mode
    createdUtc = [DateTime]::UtcNow.ToString('o')
    releaseApproved = $false
    audioPackIncluded = $false
    files = @(
        foreach ($File in @($Exe,$Pck,$AudioCredits)) {
            [ordered]@{ name = [IO.Path]::GetFileName($File); bytes = (Get-Item -LiteralPath $File).Length; sha256 = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant() }
        }
    )
}
$Manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Directory 'build-manifest.json') -Encoding UTF8
Write-Host "Local candidate exported: $Directory"
Write-Host 'Not release-approved. Validate on Windows before redistribution.'
