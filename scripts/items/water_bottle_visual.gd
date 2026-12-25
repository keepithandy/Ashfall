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
    liquid.visible = id != "empty_bottle"
    var liquid_mat := liquid.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    liquid_mat.albedo_color = Color(0.48, 0.47, 0.34) if id == "untreated_water" else Color(0.46, 0.62, 0.65)
    liquid.material_override = liquid_mat
    var cap := $Cap as MeshInstance3D
    var cap_mat := cap.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    match id:
        "untreated_water": cap_mat.albedo_color = Color(0.56, 0.35, 0.18)
        "potable_water": cap_mat.albedo_color = Color(0.24, 0.42, 0.32)
        "empty_bottle": cap_mat.albedo_color = Color(0.38, 0.38, 0.37)
    cap.material_override = cap_mat
