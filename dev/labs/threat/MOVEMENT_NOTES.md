# Patrol movement in NPC model Walks

The lab layers gaze, posture and the human rig over the flat-ground motor. Run the [walking scene](threat.tscn) and use **1** to stand, **5** to run, **6** to sprint, **C** to switch carry and **R** for corners and a reversal. **Q** and **E** make a quick comparison possible in the **B** face camera. **H** gives him an actual sound position to follow.

## Running

[Patrol steps](patrol_steps.gd) keeps the same support phase when speed changes. The planted toe or heel stays fixed. The moving ankle rounds the transition through a level sole and travels back with the ground at landing. The pelvis is solved against both legs. If they disagree during flight the solver can lower an airborne heel slightly. A standing start with weight on one side uses that leg for support.

[Patrol skin](patrol_skin.gd) times the upper arms, elbows and shoulder rotation against the same stride phase. We measured the forward travel of the wrist relative to its shoulder over a full stride. With the rifle slung the 4.2 m/s run changed from about 47 cm to 22 cm. [CMU subject 16, trial 45](https://mocap.cs.cmu.edu/search.php?subjectnumber=16) gave about 20 cm when scaled to the rig's 88 cm leg length. The patrol has different equipment and proportions.

With both hands occupied the rifle comes closer to the ribs, the shoulders rotate a little more and the shared grips keep the wrists attached. This is an animation choice informed by [Arellano and Kram's running experiment](https://pubmed.ncbi.nlm.nih.gov/25031455/). That study examined restricted arm swing and did not measure rifle carry.

## Running turns

[Patrol turn](patrol_turn.gd) controls the travel direction and the speed separately. At hurry or faster, a committed cut gets a preparation step, limited rotation, a wider landing and a slower push out. Changing direction again can waste that step. The torso stays engaged through the short grounded contacts. Stopping on command, releasing the arrows, the **H** hearing reaction and the two slower pivot exercises still allow complete stops.

Larger running cuts require more braking on approach in the 45° and 90° trials reported by Havens and Sigward. [Whole body mechanics during running and cutting](https://pubmed.ncbi.nlm.nih.gov/25149902/). The timing, speed penalties and full reversals here are gameplay choices. A player changing direction should gain ground while the patrol is committed.

The free steering test runs straight, takes a right angle, then doubles back. These are measurements at 60 Hz for both carries. Overshoot measures additional travel along the old direction after the new command. Turn time ends when the direction of travel is within 18.2° of the new direction. Recovery time runs from the same command to 93% of the selected pace on the return.

| Pace | 90° minimum | 90° overshoot | 180° minimum | 180° overshoot | Turn time, 180° | Recovery, 180° |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Run, 4.20 m/s | 2.34 m/s | 1.20 m | 1.51 m/s | 1.08 m | 0.87 s | 1.65 s |
| Sprint, 5.55 m/s | 3.09 m/s | 1.96 m | 2.00 m/s | 1.77 m | 0.97 s | 1.90 s |

These are open-floor movement tests. The walking scene does not run pursuit AI, collision avoidance or detection.

## Standing balance

[Patrol presence](patrol_presence.gd) waits for the feet to settle. It runs slow weight transfers, smaller fore-aft corrections and breathing on separate clocks. Exertion climbs with pace and falls gradually after stopping. This separation draws on [Egges, Visser and Magnenat-Thalmann's idle animation work](https://dspace.library.uu.nl/bitstream/1874/31246/1/egges_04_Example-Based%20Idle%20Motion.pdf).

We checked the scale against [ReActIdle by Atxa Landa and colleagues](https://onlinelibrary.wiley.com/doi/10.1002/cav.70116). The [ten genuine recordings](https://github.com/Enekoassets/ReActIdle/tree/0a45b9318ea5adc64967a3ae178cfa0edbb2c22e/genuine) contain 27,273 frames. For standing comparisons we set aside 000 because its feet moved substantially. We scaled each skeleton to the patrol's leg length and measured the pelvis relative to the midpoint of the ankles along and across the hip line.

| 5th to 95th percentile of displacement | Sideways | Forward and back |
| --- | ---: | ---: |
| Median of nine reference clips | 35 mm | 30 mm |
| Quiet stance with optional actions off, 126 seconds at 60 Hz | 38 mm | 32 mm |

These are local measurements for tuning one character. The recording headers indicate 24 Hz while the authors report 30 fps and 15.15 minutes. The comparison uses spatial ranges with light smoothing at the reported capture rate. The game contains no recording data.

## Watch duty

[Idle actions](patrol_idle.gd) use a seeded clock that counts settled standing time. A foot adjustment (**I**) transfers weight to the support boot, lifts the other one and preserves its new position. The support hand loosens, slides and closes during a grip reset (**K**). With the rifle on his back, the right hand catches the sling and pulls on the webbing instead. Only one of these larger actions runs at a time. A standing study found fewer postural movements during a manual task. [Glinka and colleagues](https://pubmed.ncbi.nlm.nih.gov/29477322/).

A break (**X**) waits for the rifle to be slung. The [hands](patrol_hands.gd) retrieve a cigarette and lighter from separate pouches. A finger contact, the filter, the wick and a head-relative mouth point guide the light. He takes two further drags between checks of the area. The [cigarette](patrol_smoke.gd) leaves the fingers 20 simulation seconds after ignition. Gravity brings it down to the right boot's target. The cigarette, ember and remaining particles disappear on the tick of sole contact. The boot then steps back. The rifle returns to the selected carry.

A second **X** asks for a discard between drags. Walking, switching carry or a noise interrupts the gesture and clears the props immediately, even during the throw. **Z** is a separate inspection view. **F** enables contact and equipment sounds. The simulation clock drives the animation, embers and smoke so pausing or stepping a frame also works during the break.

## Attention

[Patrol gaze](patrol_gaze.gd) prioritizes a sound, a held look, hand contacts and a route turn over spontaneous glances. At a post, six points at different heights and ranges give him places to return to. He checks the equipment before contact and looks down before the throw. The design draws on work on [refixations in free viewing](https://pmc.ncbi.nlm.nih.gov/articles/PMC6295528/) and [eye and hand coordination during object manipulation](https://pubmed.ncbi.nlm.nih.gov/11517279/). Both eyes aim at the same point. A delayed head turn and a smaller chest rotation share the effort. A blink closes more quickly than it opens. The face camera samples these same poses without advancing time.

- [Andrist and colleagues](https://pages.cs.wisc.edu/~bilge/pubs/2012/ICMI12-W-Andrist.pdf) informed the relative timing of eyes and head. [Pejsa and colleagues](https://graphics.cs.wisc.edu/Papers/2016/PRMG16/) informed the use of world targets over existing motion.
- [Cafaro and colleagues](https://secom.ru.is/publications/IVA2009b.pdf) informed variable holds and target selection. The lab uses generated points for routine checks because the stage is empty. The sound reaction follows the position of the audio player. If the patrol stays there he checks it again once.
- [Grasso and colleagues](https://pubmed.ncbi.nlm.nih.gov/9774163/) informed the look into a bend. The lab previews known routes and uses current steering in free walk. [Disney Research](https://la.disneyresearch.com/publication/modeling-and-animating-eye-blinks/) informed eyelid timing.

## Reuse and verification

Update the motion state once per simulation tick. Pass world positions in metres, the actual heading change in radians and the next route direction. Set **Motion Seed** on the walking scene and restart or reset the route. Zero repeats the reference take. Other values vary the initial breathing phase, settling time and first glance. Pass a stable actor identifier to the gaze, presence and idle reset methods. Each keeps its own random stream. A new mesh needs its eye centres, blink shape, limb lengths and equipment contacts fitted. Only this lab binds the field patrol.

From the project root, run the following with the Godot executable on the path.

```sh
godot --headless --script res://tests/smoke_patrol_cuts.gd
godot --headless --script res://tests/smoke_patrol_idle.gd
godot --headless --script res://tests/smoke_patrol_motion.gd
godot --headless --script res://tests/smoke_npc_walks.gd
godot --headless --script res://tests/smoke_npc_contacts.gd
godot --headless --script res://tests/smoke_npc_sling.gd
godot --headless --script res://tests/smoke_hand_grips.gd
```
