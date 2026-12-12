# AF01 EXTRACT / E01 — continuous expedition

Draft, 12 December 2026. Based on the ANCHOR candidate `ae00c50` and the local Windows follow-up `efdbc60`. This route has not passed.

The new fixture starts at the F5 intro, enters the current police station, opens the reception briefing and accepts the mission using the current controller. It then attempts to walk continuously to the utility records and back to the desk. It records each waypoint and requires the records and exactly one settlement. It uses an ephemeral profile, disables the threat and streams no grass for this physics fixture. The full human and normal-threat playtest remain open.

## First observation

On Windows Godot 4.7.2 headless, the desk ray and briefing succeeded. The first direct waypoint from `(8.0, 1.039695, 184.75)` toward `(8.0, 181.0)` stopped near `(8.0, 1.038617, 182.1995)`. The player had active forward input and no modal dialog. A later trace captured every slide contact before releasing movement. The front east door leaf had a horizontal collision normal, and the foundation was floor contact. The route steered into the open door leaf. A test from the aisle attempted to interact with that leaf but its ray did not reach it. A second approach toward the counter also stopped. These waypoint attempts do not establish that the lobby is impassable. Inspect the door geometry and try a reachable approach.

The previous field-board route is retained in `tests/smoke_crossroads.gd`. That historical suite currently fails to parse on Godot 4.7.2 because it indexes the now empty legacy homes array. It needs a current-map fixture before either exit can be accepted. The new fixture is classified as needing replacement in the test disposition and is not a CI gate while the route fails.

## Reproduce

After importing with Godot 4.7.2, run `godot --headless --path . --script res://tests/smoke_extract_e01.gd`. A successful run must emit `E01_RESULT` with `passed: true`. Save the full trace and investigate any warnings. The current fixture reports two ObjectDB instances on early exit and needs teardown work before CI acceptance. It invokes UI callbacks after a physical desk or case ray, so an unassisted player run and full UI input verification remain separate.
