@echo off
setlocal
set "PROJECT=%~dp0."
if defined GODOT_EXE goto run
for %%G in (godot.exe godot4.exe Godot_v4.7.2-stable_win64.exe) do (
    if not "%%~$PATH:G"=="" (
        set "GODOT_EXE=%%~$PATH:G"
        goto run
    )
)
:run
if not exist "%GODOT_EXE%" (
    echo Set GODOT_EXE to Godot 4.7.2 or open dev/labs.tscn in Godot and press F6.
    pause
    exit /b 1
)
if not exist "%PROJECT%\.godot\imported\intro_ashfall_wordmark.png-*.ctex" (
    echo Importing Ashfall for the first launch...
    start "" /wait "%GODOT_EXE%" --headless --editor --import --path "%PROJECT%"
    if errorlevel 1 (
        echo Import failed. Open project.godot in the editor to review the import log.
        pause
        exit /b 1
    )
)
start "" "%GODOT_EXE%" --path "%PROJECT%" res://dev/labs.tscn
