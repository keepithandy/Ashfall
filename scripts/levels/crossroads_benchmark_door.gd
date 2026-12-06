extends Node3D
## A single physical door leaf and its hardware rotate together.
## Initially propped open; refuses to move if a character occupies its sweep.
var opened := true
var target_angle := 0.0
var closed_angle := 0.0
var moving := false
var leaf: CollisionObject3D
var hit: CollisionShape3D

func configure(side: float) -> void:
    closed_angle = -side*PI*0.5
    leaf = get_node("TimberLeafBody") as CollisionObject3D
    hit = leaf.get_node("CollisionShape3D") as CollisionShape3D
    leaf.set_meta("expedition_target","door_south_front" if side>0.0 else "door_south_rear")
    set_physics_process(false)

func _clear_at(angle: float) -> bool:
    if leaf==null or hit==null:
        return false
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = hit.shape
    var local := Transform3D(Basis(Vector3.UP,angle),position)
    var parent := get_parent() as Node3D
    query.transform = parent.global_transform*local*leaf.transform*hit.transform
    query.collision_mask = 3
    query.exclude = [leaf.get_rid()]
    # Fixed architectural clearance is verified separately. Ignore the
    # intended hinge/frame overlap but never swing through a character.
    for item in get_world_3d().direct_space_state.intersect_shape(query,32):
        if item.get("collider") is CharacterBody3D:
            return false
    return true

func request_toggle() -> String:
    if moving:
        return "Door moving."
    var goal := closed_angle if opened else 0.0
    for i in range(13):
        if not _clear_at(lerpf(rotation.y,goal,float(i)/12.0)):
            return "Door blocked."
    target_angle = goal
    moving = true
    set_physics_process(true)
    return "Closing door." if opened else "Opening door."

func _physics_process(delta: float) -> void:
    if not moving:
        return
    var next := move_toward(rotation.y,target_angle,delta*2.6)
    if not _clear_at(next):
        return
    rotation.y = next
    if is_equal_approx(rotation.y,target_angle):
        rotation.y = target_angle
        opened = is_zero_approx(target_angle)
        moving = false
        set_physics_process(false)
