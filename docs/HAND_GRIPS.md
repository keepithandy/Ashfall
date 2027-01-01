# Shared hand grips

A grip belongs to the prop. Its wrist frame, finger landmarks and opening angles stay in the prop's local coordinates. Each character converts those contacts to its own bind pose once when equipping the item.

The first consumer is **NPC model Walks**. Use **C** while moving, **V** to change the camera and **S** for quarter speed. **Space** pauses and **N** steps forward. The player skeleton is covered by a headless test. Gameplay scenes and first-person equipment are unchanged.

## Using a grip

- [HandGrip](../scripts/equipment/hand_grip.gd) binds one skeleton hand and prepares reusable local poses. Use one instance per hand per actor.
- [RifleGrips](../scripts/equipment/rifle_grips.gd) supplies the stock, support and shoulder contacts for the existing rifle mesh. The same definitions work in world space, skeleton space and camera space.
- [GripArm](../scripts/equipment/grip_arm.gd) blends a free arm toward a wrist target while keeping both limb lengths. Give it a shoulder point, the free elbow and wrist, a target, an elbow pole direction and a weight. Keep these in one coordinate space. Read back `elbow`, `wrist` and the remaining reach error. If the target is unreachable, move the prop or shoulder to keep the grip seated.

```gdscript
const Grip = preload("res://scripts/equipment/hand_grip.gd")
const Rifle = preload("res://scripts/equipment/rifle_grips.gd")
var contact := Rifle.new().stock
var fingers := Grip.new()
var closed: Grip.Pose

func equip(rig: Skeleton3D, wrist_index: int) -> bool:
    if not fingers.bind(rig, wrist_index, contact.left):
        return false
    closed = fingers.prepare(contact)
    return closed != null

func unequip() -> void:
    fingers.unbind()
    closed = null

func reach(prop_in_rig: Transform3D, amount: float, approach: float) -> Transform3D:
    fingers.apply(closed, amount, 0.0, approach)
    return contact.target(prop_in_rig)
```

Feed the returned transform to the arm solver. For a world prop, compute `rig.global_transform.affine_inverse() * prop.global_transform`. For a rigid view hand with a known wrist frame, `contact.mount(prop, mesh_wrist)` returns the transform of the mesh root. A rigid glove still needs a fitted finger shape. A rigged glove can use the same digit poses as the world model.

For example, the player's existing position solver accepts a world point and pole. A held grip can then align the wrist in skeleton space without stretching the arm.

```gdscript
func hold(player, prop_world: Transform3D, pole_world: Vector3) -> float:
    var socket := contact.target(prop_world)
    var gap: float = player.solve_hand(contact.left, socket.origin, pole_world)
    fingers.orient_wrist(player.global_transform.affine_inverse() * socket)
    fingers.apply(closed, 1.0)
    return gap
```

Call `unbind()` before handing the fingers back to another animation system. It restores the saved joint offsets and rotations along with any wrist rotation controlled through `orient_wrist()`. Prepare new poses after rebinding. A contact can be shared across actors, while each prepared pose belongs to one binding.

The walking model uses `HandL` and `HandR`. The player skeleton uses `hand_l` and `hand_r`. Both have three joints per digit, named from `thumb_1_l` through `little_3_l` on the left and ending in `_r` on the right. Tip markers are optional. Other skeletons can pass fifteen explicit indices in chain order to `bind`. Each finger starts at a child of the wrist. The standard hand points down the local negative Y axis with the thumb toward negative Z.

## Adding a prop

Measure the wrist and four points per digit on the final mesh, starting at the base knuckle and ending at the tip. Order the five rows as thumb, index, middle, ring and little. Use metres for `Grip.Contact`. The rifle profile stores the measurements in millimetres and converts them once. Optional rotation vectors open the fingers around each base knuckle in prop space, in radians.

Prepare each contact on equip. Raise the approach weight as the palm nears the prop and then close the fingers. Keep an occupied wrist at `contact.target(prop)` while the prop moves. Open the fingers before withdrawing the wrist. Pass a null pose and a clench weight for a free hand.

The poses place the knuckles at the measured landmarks and use the tip to orient the last segment. Check skin thickness, wrist axes and arm reach when fitting a differently sized hand. Neither the bindings nor the prepared poses need a scene singleton.

## Verification

Run `godot --headless --path . --script res://tests/smoke_hand_grips.gd` to exercise both rigs, solve each contact on a rotated player, switch back to an existing item pose, check the rigid wrist mount and check the hand, sleeve and vest meshes against inset volumes in the stock, fore-end, bolt and barrel. Run `godot --headless --path . --script res://tests/smoke_npc_sling.gd` to check the walking transfer, direction changes, grip error and inspection controls.
