extends Node
## The existing top drawer remains the only stock-bearing drawer.
## Reserve the entire authored extension before opening; release only after
## closing. The base cabinet never moves and the ledger owns all stock.
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const TRAVEL := 0.23
const DURATION := 0.30
var drawer_index := 2
var cabinet: StaticBody3D
var drawer: Node3D
var extension: CollisionShape3D
var progress := 0.0
var desired_open := false

func _ready() -> void:
    cabinet = get_parent() as StaticBody3D
    drawer = cabinet.get_node("Drawer%d"%drawer_index) as Node3D
    var collision_name := "OpenDrawerCollision" if drawer_index==2 else "OpenDrawerCollision%d"%drawer_index
    extension = cabinet.get_node(collision_name) as CollisionShape3D
    set_physics_process(false)

func request_toggle() -> String:
    if not desired_open:
        if not MOTION.clear_shape(cabinet.get_world_3d(),extension.shape,extension.global_transform,cabinet):
            return "Drawer blocked."
        extension.set_deferred("disabled",false)
    desired_open = not desired_open
    if drawer_index==2:
        cabinet.set_meta(METADATA.DRAWER_OPEN,desired_open)
        cabinet.set_meta(METADATA.DRAWER_MOVING,true)
    set_physics_process(true)
    return "Drawer open." if desired_open else "Drawer closed."

func _physics_process(delta: float) -> void:
    progress = MOTION.advance(progress,desired_open,DURATION,delta)
    drawer.position.z = TRAVEL*MOTION.eased(progress)
    if is_equal_approx(progress,1.0 if desired_open else 0.0):
        drawer.position.z = TRAVEL if desired_open else 0.0
        if not desired_open:
            extension.set_deferred("disabled",true)
        if drawer_index==2:
            cabinet.set_meta(METADATA.DRAWER_MOVING,false)
        set_physics_process(false)

## Resolve only hits on the physical front of the cabinet. The top drawer
## retains the historical source id; the other two have no ledger stock.
static func target_at(source_id: String, local_hit: Vector3) -> String:
    if local_hit.z<0.24 or absf(local_hit.x)>0.48:
        return ""
    var index := roundi((local_hit.y-0.32)/0.42)
    if index<0 or index>2 or absf(local_hit.y-(0.32+float(index)*0.42))>0.20:
        return ""
    return source_id if index==2 else "drawer_"+source_id+"_"+str(index)
