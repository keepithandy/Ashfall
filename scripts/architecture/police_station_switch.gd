extends Node3D
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
@export var fixture_id := ""
@export var room_name := ""
@export var light_path: NodePath
@export var lens_path: NodePath
@onready var lamp: OmniLight3D = get_node(light_path)
@onready var lens: MeshInstance3D = get_node(lens_path)
@onready var button: MeshInstance3D = $Body/Rocker
@onready var indicator: MeshInstance3D = $Body/Indicator
var enabled := true
var supplied := true
var lit: StandardMaterial3D
var unlit: StandardMaterial3D
var green: StandardMaterial3D
var dark: StandardMaterial3D

func _ready() -> void:
    METADATA.set_target($Body,fixture_id)
    $Body.set_meta(METADATA.POLICE_FIXTURE,"switch")
    lit = lens.get_active_material(0).duplicate() as StandardMaterial3D
    unlit = lit.duplicate() as StandardMaterial3D
    unlit.emission_enabled = false
    unlit.albedo_color = Color(0.37,0.38,0.34)
    green = StandardMaterial3D.new()
    green.albedo_color = Color(0.25,0.52,0.25)
    green.emission_enabled = true
    green.emission = Color(0.20,0.50,0.20)
    green.emission_energy_multiplier = 0.25
    dark = StandardMaterial3D.new()
    dark.albedo_color = Color(0.12,0.14,0.12)
    _apply()

func _apply() -> void:
    lamp.visible = enabled and supplied
    lens.material_override = lit if lamp.visible else unlit
    button.rotation.x = -0.15 if enabled else 0.15
    indicator.material_override = green if enabled and supplied else dark

func set_supply(value: bool) -> void:
    if supplied==value:
        return
    supplied = value
    _apply()

func request_toggle() -> String:
    enabled = not enabled
    _apply()
    return room_name+(" lights on." if enabled else " lights off.") if supplied else room_name+" switch set. No power."

func fixture_prompt() -> String:
    if not supplied:
        return "[E] Set "+room_name+" switch (no power)"
    return "[E] Turn off "+room_name+" lights" if enabled else "[E] Turn on "+room_name+" lights"
