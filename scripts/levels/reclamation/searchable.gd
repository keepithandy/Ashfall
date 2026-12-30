extends Node3D
## Drop this scene under <building>/Storage. Leaving it in a prop gallery
## keeps the model inert. The room supplies the ID, never the mesh.
const Fitting = preload("res://scripts/levels/reclamation/room_piece.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
@export_storage var role: String
## Optional for repeated fixtures. Use a stable name, e.g. "upstairs".
@export var instance_id := ""

func _ready() -> void:
    var piece := $Piece as Node3D
    var factor := piece.scale*scale
    scale = Vector3.ONE
    var bank := get_parent()
    if bank==null or bank.name!="Storage" or not bank.get_parent() is Node3D:
        Fitting.fit(piece,factor)
        return
    var building := bank.get_parent()
    var suffix := instance_id.strip_edges().to_snake_case()
    if suffix.is_empty() and str(name).to_snake_case()!=role:
        suffix = str(name).to_snake_case()
    var unit := Store.new()
    unit.name = "Search"
    if not unit.mount(piece,Transform3D.IDENTITY,factor,building.name,role,suffix):
        unit.free()
        push_error("Invalid search furniture at "+str(get_path()))
        return
    Fitting.fit(piece,factor)
    add_child(unit)
