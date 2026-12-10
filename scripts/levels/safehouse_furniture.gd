extends Node3D
## Decorative furniture only. Nothing here grants loot or writes a profile.
@export var furniture_name := "Drawer"
@export var travel := 0.30
@export var half_width := 0.52
@export var lower_y := 0.0
@export var upper_y := 1.15
@export var motion_axis := Vector3.FORWARD
@onready var moving: AnimatableBody3D = $Moving
var fraction := 0.0
var target_open := false
var rest := Vector3.ZERO

func _ready() -> void:
    rest = moving.position

func occupied(player_position: Vector3) -> bool:
    var p := to_local(player_position)
    # Conservative full swept volume, including standing player radius.
    var sideways := absf(motion_axis.x)>0.5
    var x_limit := half_width+0.37+(travel if sideways else 0.0)
    var z_limit := (0.35 if sideways else 0.09+travel)+0.37
    return absf(p.x)<=x_limit and p.z>= -0.37 and p.z<=z_limit and p.y<upper_y and p.y+1.78>lower_y

func toggle(player_position: Vector3) -> String:
    if occupied(player_position):
        return "Furniture blocked — step back."
    target_open = not target_open
    return ("Opening " if target_open else "Closing ")+furniture_name

func advance(delta: float,player_position: Vector3) -> void:
    # Freeze travel when the player enters the swept volume, never push.
    var next := move_toward(fraction,1.0 if target_open else 0.0,maxf(0.0,delta)*2.8)
    if next==fraction or occupied(player_position):
        return
    fraction = next
    moving.position = rest+motion_axis*travel*fraction

func action_label() -> String:
    return ("Close " if target_open else "Open ")+furniture_name
