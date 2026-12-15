extends "res://scripts/levels/crossroads_benchmark_door.gd"
## Ordinary building hardware. No player, save or world ownership.
@export var door_id := ""
@export var initial_open_yaw := 0.0
@export var shut_yaw := 0.0
@export var starts_open := true
@export var fixture_kind := "door"

func _ready() -> void:
    var body := $Leaf as CollisionObject3D
    var shape := $Leaf/Collision as CollisionShape3D
    configure_leaf(body,shape,door_id,initial_open_yaw,shut_yaw)
    body.set_meta(METADATA.POLICE_STATION_DOOR,fixture_kind=="door")
    body.set_meta(METADATA.POLICE_FIXTURE,fixture_kind)
    if not starts_open:
        opened = false
        rotation.y = shut_yaw
        target_angle = shut_yaw

func fixture_prompt() -> String:
    if moving:
        return "Moving..."
    return "[E] Close "+fixture_kind if opened else "[E] Open "+fixture_kind
