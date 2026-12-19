[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Godot,
    [switch]$ExportOnly
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Godot = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
# Prefer Godot's console wrapper when installed alongside the GUI executable.
if (-not $Godot.EndsWith('_console.exe',[StringComparison]::OrdinalIgnoreCase)) {
    $Console = Join-Path (Split-Path -Parent $Godot) (([IO.Path]::GetFileNameWithoutExtension($Godot)) + '_console.exe')
    if (Test-Path -LiteralPath $Console -PathType Leaf) { $Godot = $Console }
}

function Invoke-GodotStep {
    param([string]$Step,[string]$Arguments)
    # Start-Process waits even when the supplied Godot binary is a GUI executable.
    $Process = Start-Process -FilePath $Godot -ArgumentList $Arguments -WorkingDirectory $Root -NoNewWindow -Wait -PassThru
    if ($Process.ExitCode -ne 0) { throw "Godot $Step failed (exit $($Process.ExitCode))." }
}

function Assert-WindowsX64Executable {
    param([string]$Path)
    $Stream = [IO.File]::OpenRead($Path)
    try {
        $Reader = [IO.BinaryReader]::new($Stream)
        if ($Stream.Length -lt 64 -or $Reader.ReadUInt16() -ne 0x5A4D) { throw 'Export is not a Windows executable.' }
        $Stream.Position = 0x3C
        $Offset = $Reader.ReadUInt32()
        if ($Offset -lt 64 -or $Offset -gt ($Stream.Length - 6)) { throw 'Export has an invalid Windows header.' }
        $Stream.Position = $Offset
        if ($Reader.ReadUInt32() -ne 0x00004550 -or $Reader.ReadUInt16() -ne 0x8664) { throw 'Export is not a Windows x64 executable.' }
    } finally {
        $Stream.Dispose()
    }
}

function Get-CleanSourceRevision {
    $Revision = & git -C $Root rev-parse --verify HEAD
    if ($LASTEXITCODE -ne 0 -or $Revision -cnotmatch '^[0-9a-f]{40}$') { throw 'Cannot pin the Git source revision.' }
    # Only exclude generated output; refuse local edits and untracked source files.
    $Changes = & git -C $Root status --porcelain=v1 --untracked-files=all -- . ':(exclude,top)builds/**'
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the Git worktree.' }
    if ($Changes) { throw 'Package from a clean Git checkout so the ZIP can name its exact source revision.' }
    return $Revision
}

$ReleaseVersion = '0.1'
$SourceRevision = if (-not $ExportOnly) { Get-CleanSourceRevision }
$Output = Join-Path $Root 'builds/Ashfall'
$Exe = Join-Path $Output 'Ashfall.exe'
$Zip = Join-Path $Root 'builds/Ashfall-Crossroads-v0.1-Windows.zip'
New-Item -ItemType Directory -Force -Path $Output | Out-Null
$Stage = Join-Path (Split-Path -Parent $Output) ('ashfall-export-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Stage | Out-Null
try {
    $StagedExe = Join-Path $Stage 'Ashfall.exe'
    Invoke-GodotStep -Step 'import' -Arguments ('--headless --path "{0}" --editor --import' -f $Root)
    Invoke-GodotStep -Step 'release export' -Arguments ('--headless --path "{0}" --export-release "Windows Public Playtest" "{1}"' -f $Root,$StagedExe)
    if (-not (Test-Path -LiteralPath $StagedExe -PathType Leaf)) { throw 'Godot did not produce Ashfall.exe.' }
    if (Get-ChildItem -LiteralPath $Stage -Filter '*.pck' -File) { throw 'Unexpected separate game pack. Enable Embed PCK on the Windows Public Playtest preset.' }
    Assert-WindowsX64Executable -Path $StagedExe
    if ($ExportOnly) {
        Copy-Item -LiteralPath $StagedExe -Destination $Exe -Force
        Write-Host "Standalone export created: $Exe"
        return
    }

    $Readme = Join-Path $Stage 'README.txt'
    @'
ASHFALL - Crossroads Public Playtest v0.1
Northline

Extract the ZIP and run Ashfall.exe on Windows x64.
This is an unfinished development playtest. Bugs, performance issues,
and changes to saved progress are possible.

WASD: Move | F: Flashlight | E: Interact | TAB: Pack | ESC: Menu
Explore Crossroads, recover supplies and discover the police station.
'@ | Set-Content -LiteralPath $Readme -Encoding UTF8

    $Credits = Join-Path $Root 'assets/audio/field_foley/CREDITS.txt'
    if (-not (Test-Path -LiteralPath $Credits -PathType Leaf)) { throw 'Required field audio credits are missing.' }
    $StagedCredits = Join-Path $Stage 'AUDIO-CREDITS.txt'
    Copy-Item -LiteralPath $Credits -Destination $StagedCredits
    if ((Get-CleanSourceRevision) -cne $SourceRevision) { throw 'The Git source revision changed during export.' }
    $Manifest = Join-Path $Stage 'BUILD-INFO.json'
    [ordered]@{
        version = $ReleaseVersion
        source_commit = $SourceRevision
        export_preset = 'Windows Public Playtest'
        platform = 'windows-x86_64'
        executable = 'Ashfall.exe'
        executable_sha256 = (Get-FileHash -LiteralPath $StagedExe -Algorithm SHA256).Hash.ToLowerInvariant()
    } | ConvertTo-Json | Set-Content -LiteralPath $Manifest -Encoding UTF8
    $Files = @($StagedExe, $Readme, $StagedCredits, $Manifest)
    Compress-Archive -LiteralPath $Files -DestinationPath $Zip -Force
    $Hash = (Get-FileHash -LiteralPath $Zip -Algorithm SHA256).Hash.ToLowerInvariant()
    "$Hash  $([IO.Path]::GetFileName($Zip))" | Set-Content -LiteralPath ($Zip + '.sha256') -Encoding ASCII
    Write-Host "Package created: $Zip"
} finally {
    Remove-Item -LiteralPath $Stage -Recurse -Force
}
