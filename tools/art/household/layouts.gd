extends RefCounted
## Furniture assemblies only. The level owns its structure, clear routes,
## daylight, plot transform, wear and yard. Never add these over a built home.
const Schedule = preload("res://tools/art/household/schedule.gd")
const Plans = preload("res://tools/art/reclamation/plans.gd")
const Fit = preload("res://scripts/levels/reclamation/room_piece.gd")
const DIR := "res://scenes/props/layouts/"
const SEARCH := "res://scenes/props/searchable/"
const CIVIC := "res://scenes/props/civic/"
const YARD := "res://scenes/nature/reclaimed/"
const DATA := "res://tools/art/household/blueprints.json"

# These are small furniture groupings for reserved buildings, with clear
# floor space in front of each working drawer. No public site is populated.
# Rows are [scene or search role, X, Z, yaw]. +Z is the open approach.
const CIVIC_SETS := {
    "VillageGeneralStore":[["pantry",-1.55,0,0],["sideboard",-.46,0,0],["archive_rack",1.16,0,0],["reception_counter",0,2.7,0]],
    "AgriculturalDepot":[["work",-1.52,0,0],["entry",-.32,0,0],["produce_bin",.88,0,0],["produce_bin",1.94,0,0]],
    "MotorRepairWorkshop":[["work",-1.59,0,0],["staff_counter",.1,0,0],["bench",1.73,0,0]],
    "VillageUtilityStation":[["work",-1.22,0,0],["entry",1.22,0,0],["office_chair",0,.48,PI]],
    "FarmEquipmentShed":[["bench",-1.69,0,0],["archive_rack",-.26,0,0],["work",1.32,0,0]]
}

static func blueprints() -> Dictionary:
    var houses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
    for plan: Dictionary in Plans.HOUSES:
        var floor_data: Dictionary = houses[plan.id].floors[0]
        assert(floor_data.plan==plan.id)
        floor_data.fixtures = plan.fixtures
    return houses

static func _empty(id: String) -> Node3D:
    var building := Node3D.new()
    building.name = id
    for group: String in ["Furniture","Storage"]:
        var bank := Node3D.new()
        bank.name = group
        building.add_child(bank)
        bank.owner = building
    return building

static func _piece(path: String) -> Node3D:
    var source := load(path) as PackedScene
    return source.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D

static func _place(building: Node3D,part: Node3D,pose: Transform3D,role: String,identity: String) -> void:
    var bank := building.get_node("Furniture" if role.is_empty() else "Storage")
    if role.is_empty():
        part.name = str(part.name)+"_"+identity
    elif bank.has_node(role.to_pascal_case()):
        part.name = role.to_pascal_case()+"_"+identity
        part.set("instance_id",identity)
    else:
        part.name = role.to_pascal_case()
    part.transform = pose.scaled_local(part.scale)
    bank.add_child(part)
    part.owner = building

static func _fit(use: Dictionary) -> Node3D:
    var active: bool = not use.role.is_empty()
    var path: String = SEARCH+use.role+".tscn" if active else Schedule.Catalog.DIR+use.model+".scn"
    var part := _piece(path)
    var piece := part.get_node("Piece") as Node3D if active else part
    var span: Vector3 = piece.get_meta("footprint")
    var shape := Vector3(use.width/span.x,1.,use.depth/span.z)
    if use.height>0.0 and span.y>0.0:
        shape.y = use.height/span.y
    if active:
        shape /= piece.scale
    else:
        part.set_script(Fit)
    part.scale = shape
    return part

static func home(plot: String,data: Dictionary) -> Node3D:
    var building := _empty(plot)
    for use: Dictionary in Schedule.sequence(plot,data.floors):
        var part := _fit(use)
        var pose: Transform3D = use.pose
        part.set_meta("blueprint",use.tag)
        _place(building,part,pose,use.role,use.tag)
        if use.coat_rail:
            var rail := _piece(Schedule.Catalog.DIR+"coat_rail.scn")
            _place(building,rail,pose.translated_local(Vector3(0,1.684,-.162)),"",use.tag)
    building.set_meta("yard_palette",PackedStringArray(data.yard))
    return building

static func civic(site: String) -> Node3D:
    var building := _empty(site)
    var idx := 0
    for entry: Array in CIVIC_SETS[site]:
        var id: String = entry[0]
        var role := id if Schedule.Catalog.ROLES.has(id) else ""
        var folder := Schedule.Catalog.DIR if id=="produce_bin" else CIVIC
        var path := folder+id+".scn" if role=="" else SEARCH+role+".tscn"
        _place(building,_piece(path),Transform3D(Basis(Vector3.UP,entry[3]),Vector3(entry[1],0,entry[2])),role,str(idx))
        idx += 1
    return building
