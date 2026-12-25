param([string]$GodotExe = $env:GODOT_EXE)
$ErrorActionPreference = 'Stop'
if (!$GodotExe) {
    $cmd = Get-Command godot.exe, godot4.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $GodotExe = $cmd.Source }
}
if (!$GodotExe) { throw 'Pass -GodotExe with the path to Godot 4.7.2 or set GODOT_EXE.' }
$project = Split-Path -Parent $PSScriptRoot
$console = Join-Path (Split-Path $GodotExe) ([IO.Path]::GetFileNameWithoutExtension($GodotExe) + '_console.exe')
if (!(Test-Path -LiteralPath $console)) { $console = $GodotExe }
& $console --headless --path $project --import
if ($LASTEXITCODE -ne 0) { throw 'Godot resource import failed.' }
& $GodotExe --path $project res://dev/reviews/ui/field_showcase.tscn
