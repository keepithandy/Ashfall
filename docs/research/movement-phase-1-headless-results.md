# Movement Phase 1 — headless test results

Tested source revision: `df07e19351ea507ca21706314ac18126f0e0df4d`, clean Git checkout before import. Environment: Linux, Godot 4.8 stable, headless compatibility renderer, fixed 60 FPS. Godot 4.8 is not the project's 4.7.2 target; repeat on the target version.

- `python3 scripts/movement_phase1_baseline.py`: completed, reported the correct revision, a clean working tree, and 62 candidate declarations. This remains a static inventory.
- `ASHFALL_HEADLESS_ACCEPTANCE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_player_movement.gd`: output `AF03_D10_MOVEMENT: PASS` and `ASHFALL_MOVEMENT_ACCEPTANCE: 82/82 passed`.

The test ran while the editor's asset import was still in progress. These results cover the existing scripted movement fixture only; they do not establish visual quality, real foot placement, human comfort, actual Windows performance, or complete Phase 1. Repeat after import and test with Godot 4.7.2. Windows playtest, video, equipment and traversal capture remain pending.
