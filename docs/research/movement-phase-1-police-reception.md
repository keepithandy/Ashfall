# Movement Phase 1 — police reception investigation

Source: PR #120 base `c9e8dc1f365cd4d51742fd85212fad1c5108e853`, with the new fixture and test registration in this change. Tested on Linux with Godot `4.8.stable.official.6b1d9928d`, headless compatibility renderer, fixed 60 FPS, after a complete editor import (exit 0; no error or warning matches in its log). The target 4.7.2 binary was not available in this environment. These are 4.8 results, not a new 4.7.2 or Windows acceptance.

## Investigation

The old `smoke_crossroads.gd` drives straight from station-local `(0, 0, 4)` toward reception `(3.75, 0, 4)`. It samples `get_last_slide_collision()` only after releasing movement and waiting 14 physics frames. In the focused run, that direct leg stopped at `(7.869564, 1.03936, 181.4883)`, near the earlier `(7.887222, 1.039639, 181.4893)`. While forward was held, 535 sampled opposing contacts were with `PoliceStation/EntranceDetails/FrontEast/Leaf`, normal `(0, 0, -1)`. The last contact after the settle was `PoliceStation/BuildingShell/Foundation`, normal `(0, 1, 0)`: a floor-support contact in this reproduction, not evidence that the foundation blocked horizontal progress. The diagnostic records this route but does not require it to stay blocked if geometry changes.

Static inspection is consistent: the foundation top is at station floor height; the landing overlaps it and the terrain-following approach overlaps the landing and sidewalk. The east entrance leaf opens inward across the old lateral line. The controller uses a 0.32 m capsule radius and a 0.29 m step probe requiring clearance and a walkable landing; the observed opposing contact is the door leaf. This investigation does not establish a general controller-stepping defect.

## Focused regression

`tests/smoke_police_reception.gd` waits for the current map and ephemeral profile, checks both front leaves are open and still, starts at the sidewalk, and exercises the live controller. It records collisions while input is held and the last contact after settling. It verifies that a temporary barrier blocks movement and is identified, then tests a route around the open leaf from sidewalk to reception and back. It does not depend on retired residential expectations. The diagnostic retains the old direct leg for comparison. The fixture is registered in the test disposition and the Phase 1 smoke runner.

Final focused run: exit 0, `POLICE_RECEPTION: checks=19 failures=0`, including all ten route legs and the barrier control. The existing `smoke_player_movement.gd` also exited 0 with 82/82 checks. The test-disposition inventory check passed with 85 tests and no errors. The Phase 1 runner correctly rejected the available 4.8 binary (exit 2); its full six-fixture run on 4.7.2 remains outstanding.

After importing the project, run the targeted fixture with:

```sh
ASHFALL_HEADLESS_ACCEPTANCE=1 ASHFALL_EPHEMERAL_PROFILE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_police_reception.gd
```

Use Godot 4.7.2 to rerun the target-version gate and `python3 scripts/movement_phase1_smoke.py --godot /path/to/godot-4.7.2` for the full subset. No map or controller correction is justified by this reproduction; the correction is to the route and contact sampling in the current-map regression fixture. The old mixed fixture remains classified for replacement. Automated headless input does not validate visual clearance, door interaction in every state, human feel, Windows behavior, or actual playtest performance. No manual playtest was performed.

## Support-control follow-up

A later 4.8 probe disabled only the foundation collision and the original 19-check fixture still passed: terrain about 4 cm below the floor supported the player. The strengthened fixture checks that the intended landing or foundation supports the player at each station waypoint. It also disables the foundation in an isolated control, verifies Terrain support, restores the foundation and verifies floor-height Foundation support. On Godot 4.8 headless the revised fixture exited 0 with 31/31 checks. The disabled and restored support positions were y=1.000183 and y=1.039577 respectively. The December 28 target-version rerun passed all 31 checks on Godot 4.7.2 and reproduced the door and support diagnostics. See the [complete target-version receipt](movement-phase-1-godot-472-results.md#december-28-rerun--complete-six-fixture-subset).
