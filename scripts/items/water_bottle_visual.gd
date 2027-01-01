extends Node3D
## Presentation only: item identity is supplied by the caller.
## No gameplay state, timers, or per-frame processing.
var item_id := "water"

func _ready() -> void:
    set_item_id(item_id)

func set_item_id(id: String) -> void:
    if not id in ["water", "empty_bottle", "untreated_water", "potable_water"]:
        return
    item_id = id
    if not is_node_ready():
        return
    var liquid := $Liquid as MeshInstance3D
    set_fill(0.0 if id == "empty_bottle" else 1.0)
    var liquid_mat := liquid.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    if id == "untreated_water":
        liquid_mat.albedo_color = Color("#99804c")
    liquid.material_override = liquid_mat
    var cap := $Cap as MeshInstance3D
    var cap_mat := cap.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    match id:
        "untreated_water": cap_mat.albedo_color = Color(0.56, 0.35, 0.18)
        "potable_water": cap_mat.albedo_color = Color(0.24, 0.42, 0.32)
        "empty_bottle": cap_mat.albedo_color = Color(0.38, 0.38, 0.37)
    cap.material_override = cap_mat

## Scale from the bottom so the surface drops while the base stays fixed.
func set_fill(fraction: float) -> void:
    var liquid := $Liquid as MeshInstance3D
    var level := clampf(fraction, 0.0, 1.0)
    liquid.visible = level > 0.0
    liquid.scale.y = maxf(level, 0.001)
    liquid.position.y = -0.058 + 0.046 * level
