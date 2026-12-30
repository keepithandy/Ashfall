# Player labs

Open the [lab directory](../dev/labs.tscn) or a scene below in Godot 4.7.2 and press **F6**. **F1** hides or restores the interface, **F4** reloads the current lab and **F9** returns to the directory. **F5** starts the game.

| What to check | Scene |
| --- | --- |
| Silhouette, garment seams, joint deformation or foot placement | [Character model](../dev/labs/character/character.tscn) |
| First-person framing, grip, beam, watch or wall clearance | [First-person equipment](../dev/labs/equipment/equipment.tscn) |
| Iron sights, recoil, reloading, shot groups and impact sounds | [Testing our guns](../dev/labs/guns/guns.tscn) |
| Slopes, stairs, braking, curbs and low ceilings | [Movement](../dev/labs/movement/movement.tscn) |

## Character model

The studio poses the existing proxy [player rig](../scripts/player/player_rig.gd) in place. Drag to orbit, right-drag to pan and scroll to zoom. Use **Front**, **Side** or **Back** for orthographic views. **F** restores perspective and reframes the selected joint.

1. Press **P** to cycle standing, walking, sprinting, crouching, crouch walking and bind pose. Use the speed button to slow playback. **Space** pauses and **Period** advances 1/60 second. Bind pose is static.
2. Use **1–5** for full body, shoulder, elbow, hand and boot. Press **X** to compare sides and **K** to show the skeleton. Check the seams at maximum bend and the soles at ground contact. Expect 52 bones and zero invalid transforms.
3. Change the lighting with **L** and the metric grid with **G**. Record the pose, view, side and lighting when reporting a defect.

The [locomotion solver](../scripts/player/player_locomotion.gd) samples the ground and briefly locks planted feet. Check for sliding visually. The studio uses a level floor, so it cannot establish slope alignment.

## First-person equipment

The lab starts with the flashlight in the right hand. Hold **V** to inspect or press **I** to lock inspection. **G** switches between flashlight and [bean tin](../scenes/food/canned_beans.tscn), **H** changes hands and **J** stows the item. Press **G** to restore it. This loadout is independent of campaign inventory.

- **Grip and clearance.** Press **K** for diagnostics. Use **2** at the wall and **3** at its edge. Swap hands and check for independent retraction. Return to the starting point with **1** and verify both clearance readings recover to 1.00. Look down and turn while crouched. Compare the body (**B**) and arm rig (**U**) under all three light presets (**L**).
- **[Flashlight](../scenes/equipment/flashlight.tscn).** Press **F** and verify the beam follows the emitter, then switch to the tin and check for stray light. The standalone prop starts unlit and points along local −Z. The held copy disables world collision.
- **[Watch](../scenes/equipment/wristwatch.tscn).** With the left hand free, hold **T** until the backlight comes on. Release or sprint to lower the wrist. An occupied left hand should block inspection. The clock starts at 23:47 and reaches midnight 13 seconds after reload. Edit `minutes_of_day` and `backlight` on the standalone asset.

The smooth 53 mm flashlight handle and 84 mm tin each use a fixed grip mesh. Only the glove mirrors when changing hands. The arm solver moves the prop with the wrist. To rebuild the grips, install the dependencies in [the grip builder](../tools/art/build_grip_gloves.py), run `python tools/art/build_grip_gloves.py` from the project root and reimport.

## Testing our guns

Open [the range](../dev/labs/guns/guns.tscn) and click to capture the mouse. Move with **WASD** and crouch with **C**. Use **Esc** to release the mouse. Hold the right mouse button to line up the sights, then click the left button to fire. Hold **V** to inspect the model. **G** shows or hides the shot plot. The range uses the exploration controller and keeps its own ammo. **R** reloads from an unlimited lab supply.

| Key | Gun | Try this |
| --- | --- | --- |
| **1** | 1911 | Reload after one shot, then after all seven. The left hand seats the magazine both times. Only an empty pistol needs the slide to come forward. |
| **2** | Side-by-side shotgun | Fire one shell, then reload. Repeat with both barrels empty. Each shot casts nine separate rays. |
| **3** | Bolt-action hunting rifle | Press **B** after each shot to cycle the bolt. The next shot is blocked until the bolt returns. **R** replenishes the five-round internal magazine and chambers a round. |

With the 1911, hold **RMB** through a reload to follow the left hand from the magazine back to a two-handed grip. Release **RMB** to let that hand drop away. The pistol turns around the wrist under recoil, with a shorter arc when supported. Both labs use the [same reload timing](../scripts/firearms/pistol_reload.gd) for the glove, magazine, slide and sounds.

Try five shots at 12 m from the starting position. **T** clears the group for another run. Compare aimed, crouched and moving groups. The plot shows up to 32 recent impacts on one paper target. Gold dots show the latest hits. Group size is the distance between the two furthest marks. A different paper target or a steel hit starts a new plot. The shot counter includes misses and counts a shell once. Switching guns clears the measurements and keeps each gun’s load. Holstering during a reload cancels it.

Tune capacity, spread, recoil, cadence and reload duration in [specs.gd](../scripts/firearms/specs.gd). The [Blender source](../dev/labs/guns/source/Ashfall%20Guns.blend) contains the three models laid out for comparison. The exported GLBs use a common grip origin and named moving parts. See [sound credits](../assets/audio/firearms/CREDITS.md) for the recordings. The lab uses instantaneous collision rays and visual impacts. Damage, penetration, inventory and saves are outside this scene.

## Movement

The Lab opens in **Natural**. Walk with **WASD**, toggle a travel jog with **J** and hold **Shift** to sprint forward. Release Shift to ease back into your selected pace. **F** raises the flashlight, **C** crouches, **Space** jumps and **R** retries. Press **Esc** to free the mouse and click to capture it again.

**V** switches between Natural and Classic, restarting the same lane with the same load. Classic uses the [original movement settings](../scripts/levels/exploration_player.gd). The [Natural controller](../scripts/levels/natural_player.gd) now runs in the main [Crossroads scene](../README.md#play-crossroads) and the movement lab. They share collision and stamina rules, continuous steering, a steadier view and local footsteps. Press **F**, jog with **J** and then hold **Shift**. The flashlight and beam swing with the stride, reach farther in a sprint and settle as you stop. For a comparison at the same 3.4 m/s, toggle **J** in Natural and walk normally in Classic. Press **F1** to hide the HUD.

**Optional 1911** — Press **E** at the table left of the 10 m start to take the pistol. Face the table and press **E** again to put it back. **F** switches between the pistol and light. With the pistol out, click **LMB** to fire, hold **RMB** for two-handed sights, use **R** to reload and **Backspace** to retry. Retry keeps your pistol and remaining rounds. **F4** resets the scene.

Try walking, jogging and sprinting down the braking lane. The crosshair widens with the actual shot spread and tightens as you slow down. During a jog or sprint, the pistol lifts beside the view and the index finger leaves the trigger guard. The wrist follows turns and braking. Hold **RMB** as you slow down to bring the pistol straight to the sights. Gold bars indicate that firing is blocked. After a run or a jump, let the pistol settle and click again. A blocked press never fires later. The [movement pistol check](../tests/dev/check_movement_pistol.gd) covers this sequence.

With the 1911 at hip height, sidestep with **A** and **D**, crouch, then stand and jump. Watch the wrist follow the direction change and draw in on takeoff. It absorbs the landing once. Hold **RMB** as you sidestep to check that the sights stay centered.

| Unloaded Natural pace | Speed | Steps per minute | Coast at 60 Hz |
| --- | ---: | ---: | ---: |
| Walk | 2.35 m/s | 135.5 | 19.1 cm |
| Jog | 3.4 m/s | 165 | 38.4 cm |
| Sprint | 5.6 m/s | 195 | 87.3 cm |

Select a station with **1–5** or click its header button with the cursor released. **Tab** or the same number advances to the next test. **P** cycles between 0, 4 and 8 kg and resets the current test. Use **[** and **]** while moving to remove or add 1 kg without restarting. Changing the pack during a coast cancels that braking measurement. **X** swaps ends on obstacle lanes and starts you on the landing for descents. The grid has one-metre squares.

The HUD displays the walk target for the current pack alongside actual speed. Natural starts empty and uses [Crossroads pack rules](../scripts/levels/crossroads_run_rules.gd) without the harness upgrade. The field controller applies the weight multiplier once. An empty pack gets a faster walk with a gentler first step, smoother steering and less camera sway. From the first gram of cargo, the existing loaded curve applies and reaches 1.80 m/s at 8 kg. Press **]** while walking to feel the first kilogram, then **[** to empty the pack.

| Pack | Natural walk | Jog | Sprint |
| ---: | ---: | ---: | ---: |
| 0 kg | 2.35 m/s | 3.40 m/s | 5.60 m/s |
| 1 kg | 2.15 m/s | 3.32 m/s | 5.47 m/s |
| 2 kg | 2.10 m/s | 3.25 m/s | 5.35 m/s |
| 4 kg | 2.00 m/s | 3.09 m/s | 5.10 m/s |
| 6 kg | 1.90 m/s | 2.94 m/s | 4.84 m/s |
| 8 kg | 1.80 m/s | 2.79 m/s | 4.59 m/s |

| Key | Station | What to try |
| --- | --- | --- |
| **1** | Slopes | Walk up the 15°, 30° and 52° ramps. The 53° lane checks that the player stops at the bottom. |
| **2** | Stairs | Climb five steps with 16 × 32, 20 × 45 or 20 × 32 cm rise × tread. Compare the last two to isolate tread depth. |
| **3** | Braking | Start 10, 5 or 15 m from the gold line. The lane has quarter-metre ticks and 5 m of runout. |
| **4** | Curbs | Natural steps onto the 14, 20, 28 and 35 cm curbs. Classic needs **Space** at 35 cm. |
| **5** | Low ceilings | Press **C** to crouch and walk underneath. Stay low at 1.30 m. Once crouched, try standing at 1.82 m (blocked) and 1.83 m (clear). |

**Footstep check.** Compare walking, jogging and sprinting on the flat lane. The Lab softens the initial heel impact and high frequencies of the concrete takes in memory. Small variations in gain and pitch affect only boots. In Natural, a landing replaces the nearest step with a heavier boot contact and a soft rustle. Use **P** to listen for the separate pack and cloth cues.

**Braking trial.** Walk, jog, sprint or crouch straight down the centre lane. Release movement and aim to stop on the stripe. The board shows metres remaining, then how far the first stop landed short of or past the line. The HUD reports speed at release, coast distance, elapsed seconds and physics ticks. **R** starts another run and keeps the previous coast distance for comparison. Use **Backspace** when the pistol is drawn. Jumping, leaving the lane, losing control or moving again during the coast cancels the attempt.

The [trial](../dev/labs/movement/braking_trial.gd) samples after each player physics update. It measures horizontal distance from the last driven position to the first tick below 0.01 m/s. Target error is signed along the lane, positive past the line. In Classic at 60 Hz, an unloaded steady walk coasts about 23.5 cm and a sprint about 66.7 cm. See the [reference measurements](research/1980/measurements.md) for the other loads.

**Climb and descend.** All three flights and the first three ramps should work without jumping. Try releasing movement halfway up the 20 × 32 cm stairs, then continuing at an angle. On the 52° ramp, compare your pace in both directions. The controller keeps speed along the slope, so the horizontal speed displayed on the HUD decreases as the grade increases.

The [course check](../tests/dev/check_movement.gd) exercises 144 Natural and 108 Classic traversals across both directions and three loads. It checks the 53° stop separately and tests the 35 cm curb at all four Natural gaits and three loads. Pass `-- --feel-only` after the test script to check load changes, flashlight visibility, cadence, camera pacing, gait changes and steering at different frame rates. It checks for a missed landing, lost floor contact or head movement of 8 cm or more in one tick at 60 Hz. The [controller check](../tests/smoke_player_movement.gd) also covers separate tread bodies, diagonal restarts and overhead clearance. Classic and Crossroads allow 29 cm steps and block 30 cm. Natural allows 35 cm steps, requires enough overhead clearance and blocks 36 cm. Standing up from a crouch fails at 1.82 m and succeeds at 1.83 m.

## Automated checks

After importing the project, run these from its root with Godot on your path.

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_character.gd
godot --headless --path . --fixed-fps 60 --script res://tools/check_lab_grips.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_movement.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_movement_pistol.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_guns.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_labs.gd
```

The grip test samples contact at five regions and checks wrist alignment, swapping, the switch, the beam and retraction. The clearance solver uses spheres. Inspect cloth, fingers and prop intersections in rendered views as well.
