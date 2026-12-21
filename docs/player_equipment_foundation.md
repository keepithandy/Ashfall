# Player lab · flashlight and canned beans

Open [Player Model Lab](../scenes/levels/player_model_lab.tscn) and press **F6**. The flashlight starts in the right hand. Press **G** to switch directly between the flashlight and the existing 400 g bean tin. **H** changes hands, **V** brings the item up while held, and **F** toggles the beam. **J** puts the item away and **G** restores it. The watch is available on **T** with the left hand free. The campaign inventory is separate.

Use the inspection monitor to see the other side of the grip. Walk, crouch, sprint and approach a wall to check for sliding or clipping. **L** cycles the room lights. **U** compares the full arm rig with the viewmodel sleeve. **B** hides the body and **R** resets movement.

## Fit and motion

The 54 mm rubber rings require more finger flexion than the 84 mm can sleeve. The direction of this change follows [research on grasping cylinders](https://pmc.ncbi.nlm.nih.gov/articles/PMC6339738/). The two poses are original fits to the game assets. The sculpted pads follow the rings, the switch and the paper label. The left hand reflects only the glove. The light rotates its switch under the thumb, and the tin keeps its label facing the player.

Each closed grip is a fixed mesh. During a swap the arm lowers, the grip changes, and the arm comes back up. The arm solver targets the wrist offset from the held item and corrects both together when reach is limited. The cuff follows the direction of the forearm. Individual fingers do not animate through a pickup or dynamically fit arbitrary props.

## Reproduction

Godot imports the checked-in meshes directly. To rebuild them, run `python tools/art/build_grip_gloves.py` from the project root with the dependencies listed in that script. Reimport before checking the result.

Run `godot --headless --path . --script res://tools/check_lab_grips.gd` after import. It samples the five contact regions, checks the switch and beam, exercises both hands, movement poses, swapping, detaching and wall retraction. Contact samples test the imported vertices against the grip surfaces. They cannot establish continuous triangle or cloth collision.

In Godot 4.7.2 on Windows, the Compatibility renderer showed both grips in first person and from the reverse angle. The sampled overlap was below 0.13 mm for both props. The lab uses a clearance sphere near walls.
