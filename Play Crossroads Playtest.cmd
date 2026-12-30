@echo off
setlocal
cd /d "%~dp0"
if not exist "%GODOT_EXE%" set "GODOT_EXE=C:\Program Files (x86)\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    echo Set GODOT_EXE to the full path of Godot 4.7.2 and run this playtest launcher again.
    pause
    exit /b 1
)
rem The Crossroads playtest shares the main scene and keeps separate saves.
set "ASHFALL_EPHEMERAL_PROFILE="
set "ASHFALL_PLAYTEST_PROFILE=1"
set "ASHFALL_DISABLE_THREAT="
set "ASHFALL_LEGACY_RESIDENTIAL_TEST="
set "ASHFALL_HEADLESS_ACCEPTANCE="
set "NEEDS_IMPORT="
if not exist ".godot\imported\c07_contact.png-*.ctex" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\dead_air.ogg-*.oggvorbisstr" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\wicker_basket_01.gltf-*.scn" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\Diffuse.jpg-f06fe007d12a016a0ed5a16d8c7e96f7*.ctex" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\can_rusted.gltf-*.scn" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\wooden_stool_01.gltf-*.scn" set "NEEDS_IMPORT=1"
if not exist ".godot\imported\Diffuse.jpg-96b26b142658d1e79a0aa2cdfb2f03e1*.ctex" set "NEEDS_IMPORT=1"
rem Check the runtime paths as a previous lab import can have the same file names.
for %%A in (
    ".godot\imported\double.glb-cfa938e0f8d5212bb0e8935c6a9065a9.scn"
    ".godot\imported\pistol.glb-6ee76e02c4a95bc6657963d87a2b778e.scn"
    ".godot\imported\pistol_grip.glb-6a144322fe56bab15562ac869ee5f198.scn"
    ".godot\imported\rifle.glb-4d6cec60d8f977566ae5fa269746a753.scn"
    ".godot\imported\glove_beans.glb-231b949d7cd306aee96e72a0a6804ab3.scn"
    ".godot\imported\glove_flashlight.glb-d22bf1c80c6f7bc07e3d19707f85af3e.scn"
    ".godot\imported\brass.wav-9de4a7c9f4692620eb010cb04c00cb9b.sample"
    ".godot\imported\double.wav-026eb710e6dec10f7a8ceafb0af3d6a1.sample"
    ".godot\imported\dry.wav-c3166e761d915585aefde6b3207b3f8c.sample"
    ".godot\imported\pistol.wav-d9e554d787798081dfb636c8500bb951.sample"
    ".godot\imported\plate.wav-ed79260f98c5a730a71d74154a4e2f53.sample"
    ".godot\imported\rack.wav-8dbe8528b4bd0333facd5143061ee572.sample"
    ".godot\imported\rifle.wav-eca88d6df7cc59ad2c1a1b607f6e35f0.sample"
    ".godot\imported\seat.wav-8dd3526c07ef0b06c8ae3b35fddae7c5.sample"
) do if not exist "%%~A" set "NEEDS_IMPORT=1"
if defined NEEDS_IMPORT (
    echo Importing Ashfall assets...
    start "" /wait "%GODOT_EXE%" --headless --editor --import --path .
    if errorlevel 1 (
        echo Could not import the project. Open project.godot to review the import log.
        pause
        exit /b 1
    )
)
start "" "%GODOT_EXE%" --path . -- --desk-playtest
exit /b %errorlevel%
