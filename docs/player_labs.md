# Player labs

Open the [lab directory](../dev/labs.tscn) or a scene below in Godot 4.7.2 and press **F6**. **F1** hides or restores the interface, **F4** reloads the current lab and **F9** returns to the directory. **F5** starts the game.

| What to check | Scene |
| --- | --- |
| Silhouette, garment seams, joint deformation or foot placement | [Character model](../dev/labs/character/character.tscn) |
| First-person framing, grip, beam, watch or wall clearance | [First-person equipment](../dev/labs/equipment/equipment.tscn) |
| Acceleration, stamina and pack weight | [Movement](../dev/labs/movement/movement.tscn) |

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

## Movement

Equipment and Movement share the [exploration controller](../scripts/levels/exploration_player.gd). Click to capture the mouse and press **Esc** to release it. Use **WASD** to move, **Shift** to sprint forward, **C** to crouch, **Space** to jump and **R** to retry from the start.

The flat grid uses one-metre squares. **P** cycles between 0, 4 and 8 kg and returns you to the start. Compare speed, distance and stamina on the same run. The **Obstacles** node is empty so you can add geometry later without changing the shared controller.

## Automated checks

After importing the project, run these from its root with Godot on your path.

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_character.gd
godot --headless --path . --fixed-fps 60 --script res://tools/check_lab_grips.gd
godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_labs.gd
```

The grip test samples contact at five regions and checks wrist alignment, swapping, the switch, the beam and retraction. The clearance solver uses spheres. Inspect cloth, fingers and prop intersections in rendered views as well.
