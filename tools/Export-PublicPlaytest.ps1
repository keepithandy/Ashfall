param(
    [Parameter(Mandatory=$true)][string]$Godot
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Godot = (Get-Command $Godot -ErrorAction Stop).Source
$Output = Join-Path $Root 'builds/Ashfall'
$Exe = Join-Path $Output 'Ashfall.exe'
$Zip = Join-Path $Root 'builds/Ashfall-Crossroads-v0.1-Windows.zip'
New-Item -ItemType Directory -Force -Path $Output | Out-Null
if (Test-Path $Exe) { Remove-Item -LiteralPath $Exe }
& $Godot --headless --path $Root --editor --import
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed.' }
& $Godot --headless --path $Root --export-release 'Windows Public Playtest' $Exe
if ($LASTEXITCODE -ne 0 -or !(Test-Path $Exe)) { throw 'Windows export failed.' }
$Readme = Join-Path $Output 'README.txt'
@'
ASHFALL - Crossroads Public Playtest v0.1
Northline

Extract the ZIP and run Ashfall.exe on Windows x64.
This is an unfinished development playtest. Bugs, performance issues,
and changes to saved progress are possible.

WASD: Move | F: Flashlight | E: Interact | TAB: Pack | ESC: Menu
Explore Crossroads, recover supplies and discover the police station.
'@ | Set-Content -LiteralPath $Readme -Encoding UTF8
$Files = @($Exe, $Readme)
$Credits = Join-Path $Root 'assets/audio/field_foley/CREDITS.txt'
if (Test-Path $Credits) { $Files += $Credits }
Compress-Archive -LiteralPath $Files -DestinationPath $Zip -Force
Get-FileHash -LiteralPath $Zip -Algorithm SHA256
Write-Host "Package created: $Zip"
