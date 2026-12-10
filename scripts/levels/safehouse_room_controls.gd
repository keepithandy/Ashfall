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

func _ready() -> void:
    lamp_on = StandardMaterial3D.new()
    lamp_on.albedo_color = Color(0.84,0.76,0.58)
    lamp_on.emission_enabled = true
    lamp_on.emission = Color(0.85,0.69,0.44)
    lamp_on.emission_energy_multiplier = 0.32
    lamp_off = StandardMaterial3D.new()
    lamp_off.albedo_color = Color(0.38,0.39,0.35)
    _apply_leaves()
    _apply_light()

func doorway_occupied(player_position: Vector3) -> bool:
    var local := to_local(player_position)
    return absf(local.x)<=SAFETY_X and absf(local.z)<=SAFETY_Z and local.y<2.32 and local.y> -1.78

func toggle_door(player_position: Vector3) -> String:
    if target_open and doorway_occupied(player_position):
        return "Doorway occupied — leave the threshold clear."
    target_open = not target_open
    return "Opening "+room_name if target_open else "Closing "+room_name

func advance(delta: float,player_position: Vector3) -> void:
    # An already closed door stays closed. Only an in-flight closing leaf
    # reverses, so approaching a shut room never opens it automatically.
    if not target_open and fraction>0.0 and doorway_occupied(player_position):
        target_open = true
    var next := move_toward(fraction,1.0 if target_open else 0.0,maxf(0.0,delta)*SPEED)
    if next!=fraction:
        fraction = next
        _apply_leaves()

func _apply_leaves() -> void:
    left.position.z = -0.41-TRAVEL*fraction
    right.position.z = 0.41+TRAVEL*fraction

func toggle_light() -> String:
    light_on = not light_on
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

func action_label(kind: String) -> String:
    if kind=="door":
        return ("Close " if target_open else "Open ")+room_name+" doors"
    return ("Switch off " if light_on else "Switch on ")+room_name+" light"
