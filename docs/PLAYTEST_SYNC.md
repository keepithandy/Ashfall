# Playtest checkout

Use a Git clone rather than a downloaded ZIP for repeatable playtests.

From the clean playtest checkout, run:

```powershell
git pull --ff-only origin main
git status
git log -1 --oneline
```

Open project.godot from that checkout after updating. A clean Git status confirms repository synchronization, not gameplay acceptance.
