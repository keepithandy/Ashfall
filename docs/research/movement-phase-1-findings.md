# Movement Phase 1 — initial findings

Source examined: PR #120 baseline branch at c93895750bbb08787a46b4034a01df98131cf589, controller `scripts/levels/exploration_player.gd`. The inventory script was executed with the fetched controller in a scratch directory, not a Git checkout; it returned JSON and correctly reported null revision and dirty state. Its matching also includes function-local variables, so its output is a candidate inventory, not solely exported settings. No full Godot project was available for a runtime test.

## Static observations

- Controller constants specify walk 3.4, sprint 5.6, crouch 1.65, standing height 1.78, crouched height 1.14 and step height 0.29. Actual speed is scaled by mobility and can be affected by exhaustion or stagger.
- Acceleration, braking, sprint stamina, floor checks, a step probe, head height following and camera motion are present. The camera applies separate preference factors to bob, roll, landing dip and breathing; sprint FOV also has a breathing term.
- Light movement is controlled separately from the camera by look lag and light sway. This is a source reading, not a visual acceptance test.

## Earlier evidence, not newly reproduced

`docs/research/1980/measurements.md` records earlier Windows trials based on 8bde1b3, with local edits. The 20 cm and 28 cm stair stalls occurred specifically on 32 cm treads uphill in six of 72 flight trials; it does not establish failure on every stair of those heights. The earlier frame times are a stationary rendering comparison, not a current shipping FPS result. Its phase-derived camera and lab figures are not audible footstep counts.

## Remaining

Obtain a full project checkout to run the existing movement smoke fixture and verify baseline tooling in a Git checkout. Capture current stairs, feet, camera, interaction and performance evidence in a playable build. Record environment and revision; assess comfort with a human playtest. No movement change or runtime acceptance is claimed here.
