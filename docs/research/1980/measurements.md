# Crossroads measurements

[Back to the plan](README.md) · [Character studies](player.md) · [Rendering studies](engine.md)

These are observations from the Windows working copy during playtest preparation, based on `8bde1b3` with the integrated field kit and day cycle. The editor snapshot included local material and countryside edits. Tests used Godot 4.7.2 stable. Trials with scripted input identify reproducible behaviour. They cannot establish comfort or player preference.

## Where the player stops

The fixture from `tests/smoke_player_movement.gd` used 60 physics ticks/s and fixed 60 FPS. For each cell we ran three repeats, accelerated for 60 ticks, sampled 120 ticks of steady movement and released input until planar speed fell below 0.01 m/s. Each row gives medians. The approach used analog action strength 0.623529 with the existing dead zone. It is a diagnostic condition. The game controls are unchanged.

| kg | Mode | m/s | Ticks to 95% | Brake ticks | Coast cm | Camera steps/min | Lab steps/min |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | approach | 1.800 | 6 | 5 | 5.9 | 118.7 | 174.2 |
| 0 | walk | 3.400 | 11 | 10 | 23.5 | 224.2 | 329.0 |
| 0 | sprint | 5.600 | 23 | 16 | 66.7 | 275.4 | 373.3 |
| 0 | crouch | 1.650 | 6 | 5 | 4.9 | 154.7 | 260.5 |
| 4 | approach | 1.638 | 7 | 6 | 6.1 | 108.0 | 158.5 |
| 4 | walk | 3.094 | 12 | 11 | 23.8 | 204.0 | 299.4 |
| 4 | sprint | 5.096 | 25 | 17 | 67.3 | 250.6 | 339.7 |
| 4 | crouch | 1.502 | 6 | 5 | 5.0 | 140.8 | 237.1 |
| 8 | approach | 1.476 | 8 | 7 | 6.4 | 97.3 | 142.8 |
| 8 | walk | 2.788 | 14 | 12 | 24.9 | 183.8 | 269.8 |
| 8 | sprint | 4.592 | 28 | 20 | 69.9 | 225.8 | 306.1 |
| 8 | crouch | 1.353 | 7 | 6 | 5.3 | 126.8 | 213.6 |

The camera figure comes from the live bob phase. The lab figure comes from feeding the same post-slide velocity and stance into `player_locomotion.gd`. Neither counts audible samples or human footfalls. Reducing speed globally would add roughly 71 seconds to a level 270 m approach without sprinting or load. Try a deliberate approach only near the shelf. Measure overshoots and route time independently.

## What blocks a climb

These results describe the original controller. See the [stair and slope checks](player.md#stair-and-slope-checks) for the current controller.

The same capsule approached isolated boxes, ceiling slabs, slope colliders and five-step flights straight on. The 55 first checks covered headroom, curbs, descent and lintels. The next 99 covered nine slopes and twelve stair profiles at three weights. A further 72 substituted one planar collider for each five-step flight.

- **Clearance.** From crouched, standing failed at 1.82 m and passed at 1.83 m. The standing body is 1.78 m. A 20 cm step blocked movement under a 2.05 m lintel and passed under 2.08 m measured from the lower floor.
- **Edges.** A single 29 cm curb passed. A 30 cm curb blocked. Unloaded descent from 28 cm registered eight airborne ticks. The ascent succeeded at 52° and failed at 53° at all three weights.
- **Flights.** Rises were 14, 16, 20 and 28 cm, treads 32, 45 and 60 cm. Six of 72 traversals stalled. Every stall was uphill with 32 cm treads and a 20 or 28 cm rise. The separate steps registered 25 landing noise signals across 16 trials. The largest one-tick head displacement was 9.67 cm.
- **Ramp comparison.** All 72 passed, with zero airborne ticks, zero landing noise signals and a maximum head displacement of 4.33 cm. For the ramp, horizontal span was five tread lengths. The stepped case placed its first vertical face at the foot of that span. These are different support surfaces with the same total rise. This is a candidate for regular stair flights. Keep independent foot placement on the visible treads and keep deliberate drops.

## Flashlight and hands

We swept nine distances from 0.325 to 1 m, three FOVs, two poses and eight hand states against a flat wall. The 432 samples included the torch on and off and six foods. With the light on, we compared the beam axis against the housing axis through the diode on planes 1 and 3 m away. Before alignment, maximum open-space separation was 80.1 mm. After alignment all 36 visible settled lit samples agreed to the recorded precision. All 288 visible glove and prop samples cleared the wall. Remaining samples tucked out of view. This omits the sleeve and transient door contact.

The exported detection check sampled exposure directly. The player at the board had 0.9 base exposure. A point 5 m ahead of the lit torch read 1.0. Behind, beyond range and with the light off it read 0.9. The 550 source threat assertions use lab fixtures deliberately outside the PCK.

## Local rendering sample

The stationary board view used Windows Compatibility, RTX 4080 SUPER, driver 610.60, i9-14900KF, 1920 × 1080, 4× MSAA, a fixed 09:15 sky, disabled VSync, no FPS cap, dummy audio, threat disabled and the field test’s grass updates paused. Each mode ran for 240 post-draw intervals per launch. Three launches included one reversed order. Reported values are medians of run medians or of nearest-rank p95. A hidden window and static scene make this a comparison only. These are neither GPU timings nor a shipping frame rate.

| Pose | Median ms | p95 ms | Draw calls | Primitives |
| --- | --- | --- | --- | --- |
| stowed | 2.47 | 3.03 | 2,513 | 2,475,440 |
| carry | 2.53 | 3.06 | 2,545 | 2,511,996 |
| light | 2.77 | 3.27 | 2,600 | 2,618,780 |
| watch | 2.57 | 3.13 | 2,573 | 2,538,542 |
| pack | 2.59 | 3.09 | 2,567 | 2,479,444 |

On two more launches we opened the stocked pack 12 times per launch, alternating grid-first and list-first sequences. Time from Tab injection to the first grid draw was 90.4 and 76.5 ms. Subsequent grid opens took 20.0–25.3 ms. Four preview viewports were present. A first-use cost is visible. Isolating its cause requires separate profiling.

## Station entrance comparison

In the existing station review at 1280 × 720 and 78° vertical FOV, we compared four placements from four cameras in daylight and night with a torch. The front eye was (0, 1.71, 8.5), sides (±5, 1.66, 12), street (0, 1.66, 15). The current placement and the revised lettering on the same wall both hit `FrontCanopy` on every centre ray. Both canopy-edge placements cleared every ray.

| Mock-up | Backing | Pixel size | Projected em at street |
| --- | --- | --- | --- |
| Small | 1.10 × 0.22 m | 0.0035 | 7.95 px |
| Wide | 1.80 × 0.34 m | 0.0060 | 13.63 px |

Try the wide plate at (0, 2.515, 6.353) with text at Z 6.387. Readability still needs people. This was a temporary change to an instantiated review scene. No sign, prop or station edit was saved. See [period language](place.md#study-19) for the limits of the evidence.
