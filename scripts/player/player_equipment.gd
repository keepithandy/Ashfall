extends RefCounted
## Lab props share a coordinate frame with their fitted gloves. The reflected
## basis belongs only to the glove, so the lettering on the tin stays readable.
const ITEMS := ["flashlight", "canned_beans"]
const GLOVES := [
    preload("res://assets/models/player/glove_flashlight.glb"),
    preload("res://assets/models/player/glove_beans.glb"),
]
const PROPS := [
    preload("res://scenes/equipment/flashlight.tscn"),
    preload("res://scenes/food/canned_beans.tscn"),
]
# Wrist centers in the glove meshes, in meters.
const WRISTS := [Vector3(0.061,-0.042,0.023), Vector3(0.066,-0.024,0.063)]
var index := 0
var left_primary := false
var attached := true
var blend := 1.0
var pending_cycle := false
var pending_swap := false

func item() -> String:
    return ITEMS[index] if attached else "empty"

# Labs can supply additional props without loading their assets in the game.
func create_prop() -> Node3D:
    return PROPS[index].instantiate() as Node3D

func grip_index() -> int:
    return index

func next_index() -> int:
    return (index + 1) % ITEMS.size()

func cycle() -> void:
    if not attached:
        attached = true
        blend = 0.0
    else:
        pending_cycle = not pending_cycle

func detach() -> void:
    attached = false
    pending_cycle = false
    pending_swap = false

func swap_hand() -> void:
    pending_swap = not pending_swap

## Exchange fitted meshes at the bottom of the movement. A second quick
## press can cancel the change before the hand has left the screen.
func update(delta: float) -> bool:
    if pending_cycle or pending_swap:
        blend = move_toward(blend,0.0,delta*8.5)
        if blend <= 0.0 or not attached:
            if pending_cycle:
                index = next_index()
            if pending_swap:
                left_primary = not left_primary
            pending_cycle = false
            pending_swap = false
            return true
    else:
        blend = move_toward(blend,1.0,delta*5.0)
    return false

func uses_left() -> bool:
    return attached and left_primary

func uses_right() -> bool:
    return attached and not left_primary

func glove_basis() -> Basis:
    var basis := Basis.IDENTITY
    if grip_index() == 0:
        basis = Basis(Vector3.BACK,deg_to_rad(-66.0))*Basis(Vector3.RIGHT,-PI/2)
    if left_primary:
        basis = Basis.FLIP_X*basis
    return basis

func wrist_offset() -> Vector3:
    return glove_basis()*WRISTS[grip_index()]

func target(beam_basis: Basis, motion, inspect: float) -> Transform3D:
    var side := -1.0 if left_primary else 1.0
    var torch := grip_index() == 0
    var at := Vector3(0.174,-0.128,-0.324) if torch else Vector3(0.147,-0.113,-0.315)
    var angles := Vector3(0.065,0.16,0.0) if torch else Vector3(-0.10,0.30,-0.10)
    var review := Vector3(0.07,-0.046,-0.285)
    at = at.lerp(review,inspect)
    angles = angles.lerp(Vector3(0.18,1.05,-0.12) if torch else Vector3(-0.12,1.12,0.05),inspect)
    var lowering := 1.0-smoothstep(0.0,1.0,blend)
    at.x = side*(at.x+sin(motion.phase)*motion.strength*0.009)
    at.y += sin(motion.breath)*0.002 + cos(motion.phase*2.0)*motion.strength*0.006
    at.y -= lowering*0.36 + motion.landing*0.048 + motion.run_blend*0.047
    angles.x -= lowering*0.32 + motion.run_blend*0.22
    angles.y *= side
    angles.z *= side
    var basis := Basis.from_euler(angles)
    if torch:
        basis = beam_basis*basis
    return Transform3D(basis,at)
