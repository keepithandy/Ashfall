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
    $LogRoot = Join-Path $Root 'builds'
    New-Item -ItemType Directory -Force -Path $LogRoot | Out-Null
    $LogName = ($Step -replace '[^a-zA-Z0-9]','-')
    $Stdout = Join-Path $LogRoot ($LogName + '.stdout.log')
    $Stderr = Join-Path $LogRoot ($LogName + '.stderr.log')
    $Process = Start-Process -FilePath $Godot -ArgumentList $Arguments -WorkingDirectory $Root -NoNewWindow -Wait -PassThru -RedirectStandardOutput $Stdout -RedirectStandardError $Stderr
    if (Select-String -LiteralPath $Stdout,$Stderr -Pattern 'ERROR:' -Quiet) { throw "Godot $Step logged errors. Inspect $Stdout and $Stderr before packaging." }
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
    $StagedPack = Join-Path $Stage 'Ashfall.pck'
    Invoke-GodotStep -Step 'import' -Arguments ('--headless --path "{0}" --editor --import' -f $Root)
    Invoke-GodotStep -Step 'release export' -Arguments ('--headless --path "{0}" --export-release "Windows Public Playtest" "{1}"' -f $Root,$StagedExe)
    if (-not (Test-Path -LiteralPath $StagedExe -PathType Leaf)) { throw 'Godot did not produce Ashfall.exe.' }
    if (-not (Test-Path -LiteralPath $StagedPack -PathType Leaf)) { throw 'Export did not produce Ashfall.pck.' }
    $PackStream = [IO.File]::OpenRead($StagedPack)
    try {
        $PackReader = [IO.BinaryReader]::new($PackStream)
        if ($PackStream.Length -lt 32 -or $PackReader.ReadUInt32() -ne 0x43504447) { throw 'Export has an invalid Godot pack header.' }
    } finally { $PackStream.Dispose() }
    Assert-WindowsX64Executable -Path $StagedExe
    if ($ExportOnly) {
        Copy-Item -LiteralPath $StagedExe -Destination $Exe -Force
        Copy-Item -LiteralPath $StagedPack -Destination (Join-Path $Output 'Ashfall.pck') -Force
        Write-Host "Standalone export created: $Exe"
        return
    }

    $Readme = Join-Path $Stage 'README.txt'
    @'
ASHFALL - Crossroads Public Playtest v0.1
Northline

Extract ALL files from the ZIP and run Ashfall.exe on Windows x64.
Keep Ashfall.pck beside Ashfall.exe. Both files are required.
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
        game_pack = 'Ashfall.pck'
        game_pack_sha256 = (Get-FileHash -LiteralPath $StagedPack -Algorithm SHA256).Hash.ToLowerInvariant()
        executable_sha256 = (Get-FileHash -LiteralPath $StagedExe -Algorithm SHA256).Hash.ToLowerInvariant()
    } | ConvertTo-Json | Set-Content -LiteralPath $Manifest -Encoding UTF8
    $Files = @($StagedExe, $StagedPack, $Readme, $StagedCredits, $Manifest)
    $StagedZip = Join-Path $Stage 'candidate.zip'
    Compress-Archive -LiteralPath $Files -DestinationPath $StagedZip
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Archive = [IO.Compression.ZipFile]::OpenRead($StagedZip)
    try {
        if ($Archive.Entries.Count -ne $Files.Count) { throw 'Unexpected file count in playtest ZIP.' }
        foreach ($File in $Files) {
            $Name = [IO.Path]::GetFileName($File)
            $MatchesInZip = @($Archive.Entries | Where-Object { $_.FullName -ceq $Name })
            if ($MatchesInZip.Count -ne 1) { throw "Missing or duplicate ZIP entry: $Name" }
            $EntryStream = $MatchesInZip[0].Open()
            try {
                $ArchivedHash = (Get-FileHash -InputStream $EntryStream -Algorithm SHA256).Hash
            } finally {
                $EntryStream.Dispose()
            }
            if ($ArchivedHash -ne (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash) {
                throw "ZIP entry does not match staged file: $Name"
            }
        }
    } finally {
        $Archive.Dispose()
    }

    $Hash = (Get-FileHash -LiteralPath $StagedZip -Algorithm SHA256).Hash.ToLowerInvariant()
    $StagedChecksum = Join-Path $Stage 'candidate.sha256'
    "$Hash  $([IO.Path]::GetFileName($Zip))" | Set-Content -LiteralPath $StagedChecksum -Encoding ASCII
    $Checksum = $Zip + '.sha256'
    # Keep the ZIP backup outside staging so it survives even if a rollback fails.
    $Backup = $Zip + '.previous-' + [Guid]::NewGuid().ToString('N')
    $HadZip = Test-Path -LiteralPath $Zip -PathType Leaf
    if ($HadZip) {
        [IO.File]::Replace($StagedZip,$Zip,$Backup)
    } else {
        [IO.File]::Move($StagedZip,$Zip)
    }
    try {
        if (Test-Path -LiteralPath $Checksum -PathType Leaf) {
            [IO.File]::Replace($StagedChecksum,$Checksum,(Join-Path $Stage 'previous.sha256'))
        } else {
            [IO.File]::Move($StagedChecksum,$Checksum)
        }
    } catch {
        $PublishError = $_
        try {
            if ($HadZip) {
                [IO.File]::Replace($Backup,$Zip,(Join-Path $Stage 'unpublished.zip'))
            } else {
                [IO.File]::Delete($Zip)
            }
        } catch {
            throw "Checksum publication and rollback failed. Prior ZIP backup, if any: $Backup. Rollback error: $_"
        }
        throw $PublishError
    }
    if ($HadZip) { Remove-Item -LiteralPath $Backup -Force -ErrorAction SilentlyContinue }
    Write-Host "Package created: $Zip"
} finally {
    Remove-Item -LiteralPath $Stage -Recurse -Force
}
