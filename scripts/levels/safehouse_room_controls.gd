extends Node3D
## Two pocket leaves retract into the existing wall. The local doorway's
## safety zone includes the player's capsule plus a movement margin.
const TRAVEL := 0.88
const SPEED := 1.65
const SAFETY_X := 0.85
const SAFETY_Z := 1.29
@export var room_id := ""
@export var room_name := ""
@export var task_light_path: NodePath
@export var luminaire_path: NodePath
@onready var left: AnimatableBody3D = $LeftLeaf
@onready var right: AnimatableBody3D = $RightLeaf
@onready var task_light: OmniLight3D = get_node(task_light_path) as OmniLight3D
@onready var luminaire: MeshInstance3D = get_node(luminaire_path) as MeshInstance3D
var fraction := 1.0
var target_open := true
var light_on := true
var power_available := true
var lamp_on: StandardMaterial3D
var lamp_off: StandardMaterial3D
var indicators: Dictionary = {}
var door_status := ""
var light_status := ""
var button_pulse := 0.0
var pulse_kind := ""
var blocked_remaining := 0.0

func _ready() -> void:
    lamp_on = StandardMaterial3D.new()
    lamp_on.albedo_color = Color(0.84,0.76,0.58)
    lamp_on.emission_enabled = true
    lamp_on.emission = Color(0.85,0.69,0.44)
    lamp_on.emission_energy_multiplier = 0.32
    lamp_off = StandardMaterial3D.new()
    lamp_off.albedo_color = Color(0.38,0.39,0.35)
    for entry in [["open",Color(0.35,0.62,0.35)],["closed",Color(0.50,0.18,0.12)],["moving",Color(0.71,0.52,0.19)],["blocked",Color(0.87,0.31,0.09)],["off",Color(0.19,0.22,0.19)]]:
        var material := StandardMaterial3D.new()
        material.albedo_color = entry[1]
        material.emission_enabled = entry[0]!="off"
        material.emission = entry[1]
        material.emission_energy_multiplier = 0.55
        indicators[entry[0]] = material
    _apply_leaves()
    _apply_light()
    _update_indicators()

func doorway_occupied(player_position: Vector3) -> bool:
    var local := to_local(player_position)
    return absf(local.x)<=SAFETY_X and absf(local.z)<=SAFETY_Z and local.y<2.32 and local.y> -1.78

func toggle_door(player_position: Vector3) -> String:
    _pulse("door")
    if target_open and doorway_occupied(player_position):
        blocked_remaining = 1.2
        _update_indicators()
        return "Doorway occupied — leave the threshold clear."
    target_open = not target_open
    blocked_remaining = 0.0
    _update_indicators()
    return "Opening "+room_name if target_open else "Closing "+room_name

func advance(delta: float,player_position: Vector3) -> void:
    # An already closed door stays closed. Only an in-flight closing leaf
    # reverses, so approaching a shut room never opens it automatically.
    if not target_open and fraction>0.0 and doorway_occupied(player_position):
        target_open = true
        blocked_remaining = 1.2
    if blocked_remaining>0.0:
        blocked_remaining = maxf(0.0,blocked_remaining-maxf(delta,0.0))
    if button_pulse>0.0:
        button_pulse = maxf(0.0,button_pulse-maxf(delta,0.0))
        _apply_buttons()
    var next := move_toward(fraction,1.0 if target_open else 0.0,maxf(0.0,delta)*SPEED)
    if next!=fraction:
        fraction = next
        _apply_leaves()
    _update_indicators()

func _pulse(kind: String) -> void:
    pulse_kind = kind
    button_pulse = 0.16
    _apply_buttons()

func _apply_buttons() -> void:
    for side in ["West","East"]:
        for kind in ["Door","Light"]:
            var button := get_node(side+kind+"/Button") as MeshInstance3D
            var sign_x := -1.0 if side=="West" else 1.0
            var press := 0.012*(button_pulse/0.16) if pulse_kind==kind.to_lower() else 0.0
            button.position.x = sign_x*(0.05-press)

func _update_indicators() -> void:
    if indicators.is_empty():
        return
    var next_door := "blocked" if blocked_remaining>0.0 else ("moving" if not is_equal_approx(fraction,1.0 if target_open else 0.0) else ("open" if target_open else "closed"))
    var next_light := "open" if light_on and power_available else ("moving" if light_on else "off")
    if next_door!=door_status:
        door_status = next_door
        for side in ["West","East"]:
            (get_node(side+"Door/Indicator") as MeshInstance3D).material_override = indicators[door_status]
            (get_node(side+"Door/Label") as Label3D).text = "DOOR / "+door_status.to_upper()
    if next_light!=light_status:
        light_status = next_light
        var caption := "ON" if light_status=="open" else ("NO POWER" if light_status=="moving" else "OFF")
        for side in ["West","East"]:
            (get_node(side+"Light/Indicator") as MeshInstance3D).material_override = indicators[light_status]
            (get_node(side+"Light/Label") as Label3D).text = "LIGHT / "+caption

func _apply_leaves() -> void:
    left.position.z = -0.41-TRAVEL*fraction
    right.position.z = 0.41+TRAVEL*fraction

func toggle_light() -> String:
    light_on = not light_on
    _pulse("light")
    _apply_light()
    return room_name+" lights "+("on" if light_on else "off")+(" (room power unavailable)" if not power_available else "")

func set_power(available: bool) -> void:
    if available==power_available:
        return
    power_available = available
    if is_node_ready():
        _apply_light()

func _apply_light() -> void:
    var lit := light_on and power_available
    task_light.visible = lit
    luminaire.material_override = lamp_on if lit else lamp_off
    _update_indicators()

func action_label(kind: String) -> String:
    if kind=="door":
        return ("Close " if target_open else "Open ")+room_name+" doors"
    return ("Switch off " if light_on else "Switch on ")+room_name+" light"
