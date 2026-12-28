@echo off
setlocal
cd /d "%~dp0"
if not exist "%GODOT_EXE%" set "GODOT_EXE=C:\Program Files (x86)\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    echo Set GODOT_EXE to the full path of Godot 4.7.2 or open project.godot and press F5.
    pause
    exit /b 1
)
rem Use the standard startup scene, saved settings and campaign.
set "ASHFALL_EPHEMERAL_PROFILE="
set "ASHFALL_PLAYTEST_PROFILE="
set "ASHFALL_DISABLE_THREAT="
set "ASHFALL_LEGACY_RESIDENTIAL_TEST="
set "ASHFALL_HEADLESS_ACCEPTANCE="
set "NEEDS_IMPORT="
if not exist ".godot\imported\c07_contact.png-*.ctex" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\dead_air.ogg-*.oggvorbisstr" set "NEEDS_IMPORT=1"
if defined NEEDS_IMPORT (
    echo Importing Ashfall assets...
    start "" /wait "%GODOT_EXE%" --headless --editor --import --path .
    if errorlevel 1 (
        echo Could not import the project. Open project.godot to review the import log.
        pause
        exit /b 1
    )
)
start "" "%GODOT_EXE%" --path .
exit /b %errorlevel%
