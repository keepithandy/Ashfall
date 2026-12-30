# Why walking can feel uneven

[Movement studies](player.md) · [Stopping distances](measurements.md) · [Movement Lab](../../player_labs.md#movement)

**First playtest goal** — Walk past a door frame while looking at the handle, turn into the room and stop close enough to touch it. The handle should move steadily across the screen. The first sideways input should start the turn. Sprinting with a full pack should take more effort to bring under control.

## What the Lab showed

The previous stair pass changed contact and vertical eye follow. I compared the controller at `509c86b` with the working copy in the same [Movement Lab](../../../dev/labs/movement/movement.tscn). The two players shared the same starting position, input and floor. Their collision masks excluded each other. Over 450 flat-ground physics samples, the largest difference was **0.84 mm** for both the body and camera, rounded. That explains why walking across the start area could feel unchanged.

### Steady travel

The [controller](../../../scripts/levels/exploration_player.gd) moves the body at 60 ticks per second. The camera inherits its position and adds head motion on each display update. Physics interpolation was disabled. At the default 3.40 m/s, each physics tick advances the player 5.67 cm.

| Simulated frames per second | Frames with no forward body travel in one second | Camera travel per frame with bob, roll and breathing off | Even spacing at the same speed |
| ---: | ---: | ---: | ---: |
| 60 | 0 of 60 | 5.67 cm | 5.67 cm |
| 120 | 60 of 120 | 0 or 5.67 cm | 2.83 cm |
| 144 | 84 of 144 | 0 or 5.67 cm | 2.36 cm |

The repeat counts were the same with the default effects on and at the slower approach speed. This can make nearby objects appear to hitch, especially when turning the mouse while moving. The last column is a reference calculation. These were headless transform samples, so the playtester’s actual frame rate and perceived severity remain unknown.

### Rhythm and direction

- **Walking.** Full forward input gives 12.24 km/h. At 0.91 m per vertical camera cycle the view bobs 224 times a minute. A controlled 1.80 m/s approach gave 119 cycles a minute. These are camera cycles. The Lab lacks the full game's footstep playback and arms.
- **Releasing sprint.** With forward held, speed fell from 5.60 to 5.33 m/s on the first tick after releasing Shift. Camera rhythm jumped from 4.59 to 5.86 cycles/s because the distance per cycle switched immediately from 1.22 to 0.91 m. The view speeds up just as the player slows down.
- **Turning.** From full forward speed, switching to A gave sideways velocity on tick one. Switching to S+A forced the entire movement vector to zero on tick eight. Sideways and backward travel both started on tick nine. At 60 Hz that is about 133 ms of braking before any lateral response. The controller applies the same rule to every requested turn beyond 90°.
- **Stopping.** Releasing W gave 23.5 cm of coast in ten ticks. The [earlier approach test](measurements.md#where-the-player-stops) gave 5.9 cm in five ticks at 1.80 m/s. A speed cut alone could make stopping feel abrupt.

## What to borrow

| Reference | Evidence | Ashfall trial |
| --- | --- | --- |
| [Human gaze during walking](https://pubmed.ncbi.nlm.nih.gov/11710456/) and [35 outdoor walking studies](https://pubmed.ncbi.nlm.nih.gov/33030707/) | At about 1.67 m/s, vertical head motion was near 2 Hz and gaze compensated for head motion. Mean fast outdoor walking speed was 1.72 m/s, with about 127 steps/min. | Try 1.7–1.8 m/s for a purposeful walk. Keep 3.4 m/s available as a travel jog. Treat human cadence as a reference for timing, with much less motion reaching the eyes. |
| [Mirror’s Edge animator Tobias Dahl](https://www.awn.com/vfxworld/mirrors-edge-leap-faith) | The team filmed runs and used what the runner perceived to guide the view. | Give the eyes a stable horizon. Let hand movement, gear and foot contacts carry more of the weight. |
| [Arma Reforger animation variables](https://community.bohemia.net/wiki/Arma_Reforger%3AAnimation_Editor%3A_Human_Variables?useskin=vector) | Gait, measured speed, movement direction and input are available separately. | Blend step timing and amplitude using achieved speed. Keep the rhythm continuous across Shift release. |
| [DayZ movement design](https://dayz.com/article/game-update/1-19-Experimental-Release) | Bohemia deliberately increased inertia for sprint starts, stops and turns. | At walking pace, start steering sideways while braking forward motion. Preserve stronger momentum at sprint speed. |
| [Godot first-person camera guidance](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/advanced_physics_interpolation.html) | Camera position can follow interpolated player motion while mouse rotation stays immediate. | Interpolate the visual position between physics samples. Keep the collision body authoritative and reset both samples on respawn. |

## Next Lab comparison

Change one thing at a time. Alternate the current build and each candidate on the same 5 m approach. Track a nearby vertical edge, turn, stop on the line, then repeat with a sprint release and a backward diagonal. Record which version feels more continuous and which makes it easier to keep the target in view.

1. **Frame pacing.** Keep speed, camera effects and physics identical. Compare interpolated camera position at 60, 120 and 144 FPS. Check for extra lag at starts and stops, stale transforms on reset and drift between aim and interaction focus.
2. **Gaze.** Hold travel speed constant. Compare a quiet view with minimal vertical rhythm that blends through gait changes. Leave mouse response direct. Check that the step frequency falls as the player slows.
3. **Steering.** Compare the current full stop with independent braking and sideways acceleration at a walk. Keep a real stop on a direct reversal. Recheck diagonal speed, braking distance and sprint control.
4. **Pace.** Compare deliberate walking with the travel jog, then repeat the shelf approach with 0, 4 and 8 kg. Count corrective taps and measure first-stop error. Recheck the stairs and slopes with the preferred view.

Before changing Crossroads, verify route time, stamina, hand and flashlight alignment, and detection on the same patrol route. [Crossroads audio](../../../scripts/levels/crossroads_audio.gd) emits a gameplay noise event at each step threshold, even without a sound clip. Keep those thresholds fixed during camera experiments.

### Reproduction

Godot 4.7.2, headless, empty pack, default braking lane. Use 60 physics ticks/s and `--fixed-fps` at each rate above. After 18 settle ticks, hold forward for 36 ticks before sampling one second of process frames. Record body Z, camera transform and bob phase. Use action strengths 1.0 and 0.623529 for full speed and the approach. Repeat full input with head bob, roll and breathing set to zero in memory. For the controller comparison, run five 90-tick trials at 60 FPS. After 60 ticks of forward travel, test release, A, S, S+A, and releasing Shift after sprinting while keeping W held. Reset between trials.
