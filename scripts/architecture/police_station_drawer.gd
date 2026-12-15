extends Node3D
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const DURATION := 0.42
@export var fixture_id := ""
@export var travel_distance := 0.44
@onready var leaf: AnimatableBody3D = $Leaf
@onready var hit: CollisionShape3D = $Leaf/Collision
var progress := 0.0
var opened := false
var moving := false
var target_open := false
var base_position := Vector3.ZERO

func _ready() -> void:
    base_position = leaf.position
    METADATA.set_target(leaf,fixture_id)
    leaf.set_meta(METADATA.POLICE_FIXTURE,"drawer")
    set_physics_process(false)

func _at(value: float) -> Vector3:
    return base_position+Vector3(0,0,travel_distance*MOTION.eased(value))

func _clear(value: float) -> bool:
    var pose := leaf.transform
    pose.origin = _at(value)
    return MOTION.clear_shape(get_world_3d(),hit.shape,global_transform*pose*hit.transform,leaf,true)

func request_toggle() -> String:
    if moving:
        return "Drawer moving."
    var goal := 0.0 if opened else 1.0
    for i in range(13):
        if not _clear(lerpf(progress,goal,float(i)/12.0)):
            return "Drawer blocked."
    target_open = not opened
    moving = true
    set_physics_process(true)
    return "Opening drawer." if target_open else "Closing drawer."

func _physics_process(delta: float) -> void:
    if not moving:
        return
    var next := MOTION.advance(progress,target_open,DURATION,delta)
    if not _clear(next):
        return
    progress = next
    leaf.position = _at(progress)
    if is_equal_approx(progress,1.0 if target_open else 0.0):
        opened = target_open
        moving = false
        set_physics_process(false)

func fixture_prompt() -> String:
    if moving:
        return "Drawer moving"
    return "[E] Close filing drawer" if opened else "[E] Open filing drawer"
