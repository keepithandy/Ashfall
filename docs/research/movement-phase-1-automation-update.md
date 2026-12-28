# Movement Phase 1 — automated continuation

Tested source was PR #120 `da5ae6424716953cfef31cf3e3e773045f2644ee` plus the documented in-progress test changes. Environment: Linux, Godot `4.8.stable.official.6b1d9928d`, headless `gl_compatibility`, fixed 60 FPS, with headless acceptance and ephemeral profile enabled. The project had been imported using this engine. Godot 4.7.2 was not installed; an isolated source build from its official tag was started but stopped before producing an executable. No 4.7.2 rerun is claimed here.

| Check | Result | Scope |
| --- | --- | --- |
| `smoke_player_movement.gd` | 82/82, exit 0 (preceding pass) | Isolated controller baseline. |
| `smoke_interaction_motion.gd` | 37 checks, exit 0 | Scripted interaction motion, not visual door review. |
| `smoke_settings.gd` | PASS, exit 0 | Settings acceptance. |
| `smoke_anchor_surface_routing.gd` | PASS, exit 0 | Surface routing fixture. |
| `smoke_anchor_physics.gd` | 738 checks, zero failures, exit 0 | Scripted current-map physics and anchor checks. |
| `smoke_police_reception.gd` | 31 checks, zero failures, exit 0 | Current approach, foundation and landing support, barrier and missing-foundation controls; see `movement-phase-1-police-reception.md`. |
| `smoke_extract_e01.gd -- desk` | PASS, exit 0; 92 checkpoints, 883.505 m, max physics-tick displacement 0.06995 m, zero arrival resets | F5/new-game scripted expedition to police reception, cancellation and retry, and completed desk settlement. |
| `smoke_extract_e01.gd -- board` | PASS, exit 0; 53 checkpoints, 563.367 m, max physics-tick displacement 0.06489 m, zero arrival resets | Direct Crossroads scripted expedition, cancellation and retry, and completed board settlement. |

Both E01 runs reported one settlement, 60 credits and one service-record delivery. The counters and scripted input are not human comfort, audio listening, visual review, or target-hardware performance evidence. The desk variant covers F5 startup; the board variant instantiates Crossroads directly. Each route checks cancellation, focus loss, no early settlement, and retry. These results do not change the old mixed `smoke_crossroads.gd` replacement disposition.

The focused stair characterization and its limits are in `movement-phase-1-stair-diagnostic.md`. It reproduced first-riser stalls in six synthetic 0.20/0.32 m and 0.28/0.32 m trials. The automated renderer-dependent startup gate remained unavailable locally: no active display or Xvfb was present, and the installed dummy Xorg could not create its local listener. No claim is made for that gate. Windows captures, manual playtesting and actual target-hardware performance are still outstanding.

After import, repeat either extraction path with a selected engine; `board` and `desk` are different scenarios:

```sh
ASHFALL_HEADLESS_ACCEPTANCE=1 ASHFALL_EPHEMERAL_PROFILE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_extract_e01.gd -- desk
ASHFALL_HEADLESS_ACCEPTANCE=1 ASHFALL_EPHEMERAL_PROFILE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_extract_e01.gd -- board
```
