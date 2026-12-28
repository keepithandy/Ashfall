# Movement Phase 1 — repeatable stair diagnostic

The isolated script `scripts/movement_phase1_stairs.gd` constructs a flat floor, five contiguous box treads and a top landing, then drives the actual exploration controller straight uphill. It uses the production-sized capsule (radius 0.32 m, height 1.78 m), floor snap 0.4 m, 60 physics ticks/s and a fixed 60 FPS run. The three profiles are 0.14 m rise / 0.60 m tread, 0.20 / 0.32 and 0.28 / 0.32. Each is run once at mobility scales 1.0, 0.91 and 0.82; these are controller inputs, not measured carried weights. A flat-travel control and a 2 m wall control verify that input and collision are active.

For each trial the script prints JSON containing starting profile, movement scale, ticks, release and settled positions, whether the player crossed the target under input and stood on the top landing after settling, opposing slide contacts sampled while moving, airborne ticks, controller landing/noise signals and maximum one-tick Head-node height change during input. Those signals cover controller impact events, not every landing or audible footstep; Head-node motion is not the final camera view or a comfort measure. The wall control must identify a collision with its named wall. The process exits nonzero on a failed control or invalid start; a zero exit means the measurements were valid, **not** that the stairs were successfully climbed. It is a characterization tool, not a passing acceptance gate.

## Result on available engine

At PR base `da5ae6424716953cfef31cf3e3e773045f2644ee` with this diagnostic added, Linux Godot `4.8.stable.official.6b1d9928d`, headless compatibility, fixed 60 FPS, after import: the controls passed and nine trials ran. The 0.14 / 0.60 reference flight reached the top in 3/3 trials (95, 107 and 117 input ticks for mobility scales 1.0, 0.91 and 0.82). Neither narrow-tread flight reached the top in any of its three trials. All six stopped on the lower floor at the first step after 240 input ticks, with opposing collision samples at the first tread. This agrees in pattern with the earlier Windows 4.7.2 research but is a separate, smaller synthetic experiment; it does not establish the behavior of every staircase, direction, loading, frame rate or map. The script's mobility scales are not a measurement of inventory mass. It is not a comfort or visual test.

The currently installed engine is 4.8. An official-tag 4.7.2 source build was attempted in an isolated directory but was stopped before an executable existed, so the new diagnostic and reception fixture have not been rerun on 4.7.2 in this pass. No controller change was made. Investigate the narrow-tread behavior separately before accepting or rejecting a controller change.

After project import, repeat with a Godot executable of the desired version:

```sh
ASHFALL_HEADLESS_ACCEPTANCE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://scripts/movement_phase1_stairs.gd > stair-results.log 2>&1
```

The [December 28 rerun on 4.7.2](movement-phase-1-godot-472-results.md#december-28-rerun--complete-six-fixture-subset) repeated the three reference climbs and the six narrow-tread stalls.

Retain the full log, engine build, revision, and command. The fixed 60 FPS option is part of the protocol and is not enforced by the script. A new engine or a different physics tick rate can produce different results. Windows visual observation, comfort and target-hardware performance remain separate.
