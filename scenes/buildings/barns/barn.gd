@tool
extends Node3D
## A placed barn. Origin is the centre of the finished floor. +Z faces
## the yard. Materials and meshes are shared between repeat placements.
## The inspector changes only this instance, including its shadow casters.

@export_group("Barn finish")
@export_range(0, 99, 1) var wear_pattern := 0:
    set(value):
        wear_pattern = clampi(value, 0, 99)
        _finish()
@export_range(0.0, 1.0, 0.01) var weathering := 0.63:
    set(value):
        weathering = clampf(value, 0.0, 1.0)
        _finish()
## A negative value follows the current environment. Zero is dry.
@export_range(-1.0, 1.0, 0.01) var wetness := -1.0:
    set(value):
        wetness = clampf(value, -1.0, 1.0)
        _finish()

@export_group("Dressing")
@export var wall_ivy := true:
    set(value):
        wall_ivy = value
        _toggle([&"OldRunners"], value)
@export var loose_debris := true:
    set(value):
        loose_debris = value
        _toggle([&"UnderTheHoles", &"Windfall"], value)

func _ready() -> void:
    _finish()
    _toggle([&"OldRunners"], wall_ivy)
    _toggle([&"UnderTheHoles", &"Windfall"], loose_debris)

func _finish() -> void:
    if not is_node_ready():
        return
    var values := Vector4(float(wear_pattern), weathering, wetness, 0.0)
    for part in get_children():
        if part is MeshInstance3D and part.has_meta(&"barn_finish"):
            part.set_instance_shader_parameter(&"barn_variation", values)

func _toggle(batches: Array, enabled: bool) -> void:
    if not is_node_ready():
        return
    for part in get_children():
        if part is MeshInstance3D and String(part.name).trim_suffix("Shadow") in batches:
            part.visible = enabled
