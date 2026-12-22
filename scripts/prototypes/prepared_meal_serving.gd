extends Node3D
## Serving representation only; no gameplay container or state writes.
const DETAIL = preload("res://scripts/prototypes/prepared_meal_visual.gd")
const COLORS := {"beans": Color(0.36,0.16,0.07), "stew": Color(0.32,0.18,0.09), "soup": Color(0.65,0.43,0.17), "noodles": Color(0.72,0.57,0.29), "meat_noodles": Color(0.57,0.40,0.20), "milk_cereal": Color(0.82,0.76,0.59)}
var item_id := "prepared_beans"
func _ready() -> void:
    _build()
func set_item_id(id: String) -> void:
    var kind := id.trim_prefix("prepared_").trim_prefix("half_")
    if not COLORS.has(kind) or id == item_id:
        return
    item_id = id
    if is_node_ready():
        _build()
func _build() -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    var kind := item_id.trim_prefix("prepared_").trim_prefix("half_")
    var half := item_id.begins_with("half_")
    _disc("DishBase",0.075,0.065,0.008,0.004,Color(0.48,0.49,0.46),true)
    _disc("DishWall",0.092,0.075,0.035,0.025,Color(0.48,0.49,0.46),false)
    var fill_height := 0.010 if half else 0.024
    var radius := 0.075 if half else 0.083
    _disc("Food",radius,0.071,fill_height,0.009+fill_height*0.5,COLORS[kind],true)
    var detail := DETAIL.new()
    detail.position.y = 0.009+fill_height
    if half:
        detail.scale = Vector3(0.75,0.8,0.75)
    add_child(detail)
    detail.set_recipe("cook_"+kind)
func _disc(label: String, top: float, bottom: float, height: float, y: float, color: Color, caps: bool) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = top
    mesh.bottom_radius = bottom
    mesh.height = height
    mesh.radial_segments = 32
    mesh.cap_top = caps
    mesh.cap_bottom = caps
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.6
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    node.material_override = mat
    node.position.y = y
    add_child(node)
