# Windows playtest log guide

The Windows launcher writes import and game logs to `%LOCALAPPDATA%\Ashfall\Logs` by default. Run it from the project root:

```powershell
.\tools\Play-Ashfall.ps1 -PlaytestProfile
```

Set `GODOT_EXE` to the full Godot executable path or supply `-GodotExe`. Use `-LogDir` to choose a different log folder. The launcher replaces each log when that stage runs, so copy logs you want to keep before launching again.

## Inspect the latest logs

```powershell
$logDir = Join-Path $env:LOCALAPPDATA 'Ashfall\Logs'
Get-ChildItem -LiteralPath $logDir -Filter '*.log'
Select-String -LiteralPath (Join-Path $logDir 'import.log') -Pattern 'SCRIPT ERROR:|ERROR:'
Select-String -LiteralPath (Join-Path $logDir 'playtest.log') -Pattern 'SCRIPT ERROR:|ERROR:|ASHFALL_LIVE_BUILD:'
```

If a file is missing, check the launcher output for the stage that stopped. An import failure can prevent the game log from being created. The game readiness marker is a useful clue, but its absence alone does not establish a gameplay failure.

## Report a problem

Include the revision and branch printed by the launcher, the command used, what happened immediately before the problem, and the relevant log lines with surrounding context. Remove personal paths or other private information before sharing logs. Note whether the issue occurred in the editor or the standalone launcher.
