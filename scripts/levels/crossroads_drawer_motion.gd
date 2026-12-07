extends Node
## The existing top drawer remains the only stock-bearing drawer.
## Reserve the entire authored extension before opening; release only after
## closing. The base cabinet never moves and the ledger owns all stock.
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const TRAVEL := 0.23
const DURATION := 0.30
var cabinet: StaticBody3D
var drawer: Node3D
var extension: CollisionShape3D
var progress := 0.0
var desired_open := false

func _ready() -> void:
    cabinet = get_parent() as StaticBody3D
    drawer = cabinet.get_node("Drawer2") as Node3D
    extension = cabinet.get_node("OpenDrawerCollision") as CollisionShape3D
    set_physics_process(false)

func request_toggle() -> String:
    if not desired_open:
        if not MOTION.clear_shape(cabinet.get_world_3d(),extension.shape,extension.global_transform,cabinet):
            return "Drawer blocked."
        extension.set_deferred("disabled",false)
    desired_open = not desired_open
    cabinet.set_meta("drawer_open",desired_open)
    cabinet.set_meta("drawer_moving",true)
    set_physics_process(true)
    return "Drawer open." if desired_open else "Drawer closed."

func _physics_process(delta: float) -> void:
    progress = MOTION.advance(progress,desired_open,DURATION,delta)
    drawer.position.z = TRAVEL*MOTION.eased(progress)
    if is_equal_approx(progress,1.0 if desired_open else 0.0):
        drawer.position.z = TRAVEL if desired_open else 0.0
        if not desired_open:
            extension.set_deferred("disabled",true)
        cabinet.set_meta("drawer_moving",false)
        set_physics_process(false)
