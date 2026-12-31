# DEBUG-01 engine checks

Run from a Git checkout with Python 3.10+ and the standard Godot 4.7.2 stable editor.
Set GODOT_EXE to the editor executable or pass --godot with its path.

    python tools/debug_01.py --import

Omit --import when the checkout has already been imported. Stage new files before
running so the Git resource list includes them. The Development labs workflow
runs the same checks after importing the project and running the lab tests.

The runner first audits literal references and the reviewed test inventory.
It loads tracked GDScript, scenes, resources, shaders and shader includes, then
checks every scene selected by the ground clutter exporter without exporting.
The geometry, Verbove startup and gameplay, Crossroads registry and physics
tests run in separate headless processes at 60 fixed ticks per second.
The resource probe verifies the temporary user data directory before any
gameplay checks run. Test saves are discarded at the end.

Check receipts/debug-01/ for per-run console output and engine logs. A missing
completion marker, nonzero exit, timeout, engine error or warning fails the
runner. Address the first diagnostic and rerun. If an intentional test change
fails the inventory, review its coverage and update its scope and Git blob in
tests/test_disposition.json.

Loading a scene does not exercise every signal or gameplay path. Headless
checks also leave GPU shader compilation, rendered frames, editor-only
warnings and exported builds for separate testing.
