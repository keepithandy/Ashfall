extends Node3D
## A single physical door leaf and its hardware rotate together.
## Initially propped open; refuses to move if a character occupies its sweep.
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const DURATION := 0.62
var travel := 0.0
var start_angle := 0.0
var opened := true
var target_angle := 0.0
var closed_angle := 0.0
var open_angle := 0.0
var locked := false
var moving := false
var leaf: CollisionObject3D
var hit: CollisionShape3D

func configure(side: float) -> void:
    var body := get_node("TimberLeafBody") as CollisionObject3D
    var shape := body.get_node("CollisionShape3D") as CollisionShape3D
    configure_leaf(body,shape,"door_south_front" if side>0.0 else "door_south_rear",0.0,-side*PI*0.5)

## Shared hinge contract for already-authored door leaf geometry.
func configure_leaf(body: CollisionObject3D, shape: CollisionShape3D, id: String, open_yaw: float, closed_yaw: float) -> void:
    leaf = body
    hit = shape
    open_angle = open_yaw
    closed_angle = closed_yaw
    opened = true
    rotation.y = open_angle
    target_angle = open_angle
    METADATA.set_target(leaf,id)
    set_physics_process(false)

func _clear_at(angle: float) -> bool:
    if leaf==null or hit==null:
        return false
    var local := Transform3D(Basis(Vector3.UP,angle),position)
    var parent := get_parent() as Node3D
    # Existing frame overlap is intentional; still reject character sweeps.
    return MOTION.clear_shape(get_world_3d(),hit.shape,parent.global_transform*local*leaf.transform*hit.transform,leaf,true)

func request_toggle() -> String:
    if moving:
        return "Door moving."
    if locked and not opened:
        return "Door locked."
    var goal := closed_angle if opened else open_angle
    for i in range(13):
        if not _clear_at(lerpf(rotation.y,goal,float(i)/12.0)):
            return "Door blocked."
    target_angle = goal
    start_angle = rotation.y
    travel = 0.0
    moving = true
    set_physics_process(true)
    return "Closing door." if opened else "Opening door."

func _physics_process(delta: float) -> void:
    if not moving:
        return
    var next_travel := MOTION.advance(travel,true,DURATION,delta)
    var next := lerpf(start_angle,target_angle,MOTION.eased(next_travel))
    # Pause safely if a character steps into the sweep after it began.
    if not _clear_at(next):
        return
    travel = next_travel
    rotation.y = next
    if is_equal_approx(rotation.y,target_angle):
        rotation.y = target_angle
        opened = is_equal_approx(target_angle,open_angle)
        moving = false
        set_physics_process(false)
