# Movement Phase 1 — repeatable stair diagnostic

The isolated script `scripts/movement_phase1_stairs.gd` constructs a flat floor, five contiguous box treads and a top landing, then drives the actual exploration controller straight uphill. It uses the production-sized capsule (radius 0.32 m, height 1.78 m), floor snap 0.4 m, 60 physics ticks/s and a fixed 60 FPS run. The three profiles are 0.14 m rise / 0.60 m tread, 0.20 / 0.32 and 0.28 / 0.32. Each is run once at mobility scales 1.0, 0.91 and 0.82; these are controller inputs, not measured carried weights. A flat-travel control and a 2 m wall control verify that input and collision are active.

For each trial the script prints JSON containing starting profile, movement scale, ticks, release and settled positions, whether the player crossed the target under input and stood on the top landing after settling, opposing slide contacts sampled while moving, airborne ticks, controller landing/noise signals and maximum one-tick Head-node height change during input. Those signals cover controller impact events, not every landing or audible footstep; Head-node motion is not the final camera view or a comfort measure. The wall control must identify a collision with its named wall. In the original diagnostic mode, the process exits nonzero on a failed control or invalid start. The recorded outcomes show which stairs were climbed.

## Result on available engine

At PR base `da5ae6424716953cfef31cf3e3e773045f2644ee` with this diagnostic added, Linux Godot `4.8.stable.official.6b1d9928d`, headless compatibility, fixed 60 FPS, after import: the controls passed and nine trials ran. The 0.14 / 0.60 reference flight reached the top in 3/3 trials (95, 107 and 117 input ticks for mobility scales 1.0, 0.91 and 0.82). Neither narrow-tread flight reached the top in any of its three trials. All six stopped on the lower floor at the first step after 240 input ticks, with opposing collision samples at the first tread. This agrees in pattern with the earlier Windows 4.7.2 research but is a separate, smaller synthetic experiment; it does not establish the behavior of every staircase, direction, loading, frame rate or map. The script's mobility scales are not a measurement of inventory mass. It is not a comfort or visual test.

The currently installed engine is 4.8. An official-tag 4.7.2 source build was attempted in an isolated directory but was stopped before an executable existed, so the new diagnostic and reception fixture have not been rerun on 4.7.2 in this pass. No controller change was made. Investigate the narrow-tread behavior separately before accepting or rejecting a controller change.

After project import, repeat with a Godot executable of the desired version:

```sh
ASHFALL_HEADLESS_ACCEPTANCE=1 godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://scripts/movement_phase1_stairs.gd > stair-results.log 2>&1
```

The [December 28 rerun on 4.7.2](movement-phase-1-godot-472-results.md#december-28-rerun--complete-six-fixture-subset) repeated the three reference climbs and the six narrow-tread stalls.

Retain the full log, engine build, revision, and command. The fixed 60 FPS option is part of the protocol and is not enforced by the script. A new engine or a different physics tick rate can produce different results. Windows visual observation, comfort and target-hardware performance remain separate.

## December 28 stair correction

Godot `4.7.2.stable.official.ed1daf0bf`, Linux headless Compatibility, fixed 60 FPS. The starting PR revision was `bd05617b2508b4e74264fa7d70a16325c47ba5e2`.

- With a 0.32 m capsule radius, the raised forward look-ahead was 0.36 m. At the foot of the 0.28 m rise / 0.32 m tread flight the first lip was at Z=0 and the raised sweep hit the second riser at Z=-0.32 m, Y=0.56 m. The first valid tread was within the configured 0.29 m step height.
- At the foot of the 0.20 m rise / 0.32 m tread flight the forward sweep cleared and the downward capsule sweep hit the edge of the second riser at Z=-0.32 m, Y=0.40 m. The contact normal's Y component was 0.480 on initial approach, below the walkable threshold of about 0.622. The controller rejected the landing before checking the nearer tread.
- Probe the nearest blocking lip first, with margin and enough forward room for the current tick, then retain the longer probe for other geometry. Both probes still require raised clearance, a walkable contact and a rise within the existing limit. The shorter probe alone left the 0.82 mobility trial on the 0.28 m flight repeating lifts at the fourth riser. Keeping grounded horizontal acceleration through the existing brief step transition carried the capsule onto the tread. Gravity, floor state and landing checks still use actual physics contact.

Use `--require-climb` to fail when a flight stalls or emits a landing or landing-noise signal. The flat travel and tall wall controls still apply in either mode.

```sh
godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://scripts/movement_phase1_stairs.gd -- --require-climb
```

| Riser × tread | Starting controller | Corrected controller | Corrected ticks at mobility 1.00 / 0.91 / 0.82 |
| --- | ---: | ---: | --- |
| 0.14 × 0.60 m | 3/3 | 3/3 | 95 / 107 / 117 |
| 0.20 × 0.32 m | 0/3 | 3/3 | 68 / 75 / 82 |
| 0.28 × 0.32 m | 0/3 | 3/3 | 67 / 74 / 90 |

Strict mode exited 1 against the starting controller and 0 against the corrected controller. The corrected standing runs recorded no landing or landing-noise signals. Maximum one-tick head-height change was 0.0434 m or less. The airborne samples remained nonzero on some trials. Two scratch variants, a 15° approach and crouched ascent, also passed all nine flights each. These are isolated controller checks. Rendered Windows animation, feel, audio and target-hardware performance remain open.

### Companion fixture rerun

The corrected controller passed all six Phase 1 fixtures on 4.7.2 after import. The move and interaction fixtures passed 82 and 37 checks. Settings and surface routing passed. World physics passed 738 checks and the reception route passed 31 checks. The movement fixture also verified that the 0.35 m step and the 2 m wall still block the player. The static resource audit passed for 695 resources and the test inventory passed for 85 files.

The two scripted extraction routes also passed on the corrected controller, with threat disabled. Reception covered 92 checkpoints and 883.505 m. The field board covered 53 checkpoints and 563.367 m. Each interrupted and retried, delivered one set of records and settled once for 60 credits, with zero arrival resets.

### Roadmap position

This is the movement and traversal work in Phase 1 of the Crossroads phase map. The master roadmap tracks it under [AF00 ANCHOR](../../ROADMAP.md#af00-anchor) verification and the movement review in the field card. The regression contributes to [AF03 DREAD](../../ROADMAP.md#af03-dread) D10 movement evidence and supports [AF04 ROUTES](../../ROADMAP.md#af04-routes) traversal work. Rendered startup, the Windows movement capture and the matched P01 hardware baseline are still needed for Phase 1 exit. AF01 E04/E05, AF02 R13 and the AF03 Windows/player gates retain their own acceptance evidence.
