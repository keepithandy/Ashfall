extends "res://scripts/levels/crossroads_benchmark_door.gd"
## Ordinary building hardware. No player, save or world ownership.
@export var door_id := ""
@export var initial_open_yaw := 0.0
func _ready() -> void:
    var body := $Leaf as CollisionObject3D
    var shape := $Leaf/Collision as CollisionShape3D
    configure_leaf(body,shape,door_id,initial_open_yaw,0.0)
    body.set_meta("police_station_door",true)
