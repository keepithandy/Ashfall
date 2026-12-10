param([string]$GodotExe = $env:GODOT_EXE)
$ErrorActionPreference = 'Stop'
if (!$GodotExe) { $GodotExe = (Get-Command godot.exe -ErrorAction Stop).Source }
$project = Split-Path -Parent $PSScriptRoot
& $GodotExe --path $project res://scenes/ui/field_showcase.tscn
