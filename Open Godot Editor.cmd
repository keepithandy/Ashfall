@echo off
setlocal
set "PROJECT=%~dp0."
if defined GODOT_EXE (
    if exist "%GODOT_EXE%" (
        start "" "%GODOT_EXE%" --editor --path "%PROJECT%"
        exit /b 0
    )
    echo GODOT_EXE does not point to a valid executable.
    exit /b 1
)
for %%G in (godot.exe godot4.exe Godot_v4.7.2-stable_win64.exe) do (
    where %%G >nul 2>&1
    if not errorlevel 1 (
        start "" %%G --editor --path "%PROJECT%"
        exit /b 0
    )
)
echo Godot was not found. Open project.godot in Godot or set GODOT_EXE to its executable path.
exit /b 1
