extends Node3D
## Standalone D09 authoring fixture only; never instantiated by Crossroads.
## E opens/closes the front leaf near its handle; the rear exit stays open.
const PORTAL = preload("res://scripts/levels/crossroads_threat_portal.gd")
@onready var room: Node3D = $VillageDestinations/WatchRoom
@onready var door: Node3D = $VillageDestinations/WatchRoom/FrontDoor
@onready var player: CharacterBody3D = $Player
var front_open := true

func set_front_open(value: bool) -> void:
    front_open = value
    door.rotation.y = PI*0.5 if value else 0.0

func listener_inside(at: Vector3) -> bool:
    return PORTAL.inside(room.to_local(at),Vector2(3.0,3.0))

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode!=KEY_E:
        return
    var local := room.to_local(player.global_position)
    if Vector2(local.x,local.z-3.0).length()>2.2:
        return
    # Do not close a leaf around the player in this review scene.
    if front_open and local.x>-0.9 and local.x<0.9 and local.z>1.25 and local.z<3.5:
        return
    set_front_open(not front_open)
    get_viewport().set_input_as_handled()
