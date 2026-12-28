@tool
extends Node3D
## AF05.2 · C07, The dawn kitchen. The floor plan is measured from
## the inner rear-left wall corner. All heights are relative to finished floor.
const KIT = preload("res://scripts/levels/c07/kit.gd")
const CASEMENTS = preload("res://scripts/levels/c07/windows.gd")
const DOORS = preload("res://scripts/levels/c07/doors.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const SEARCHES := {"c07_pantry":"Kitchen cupboard", "c07_wardrobe":"Bedroom wardrobe"}
const FRONTS := {"c07_pantry":"PantryFront", "c07_wardrobe":"WardrobeFront"}
const NOTE := "clue_home_c07"
const WINDOWS := [
    {"zone":"bed1","id":"W01","side":"N","centre":252,"width":132,"sill":88,"height":136},
    {"zone":"day","id":"W02","side":"S","centre":100,"width":100,"sill":89,"height":135},
    {"zone":"day","id":"W03","side":"S","centre":303,"width":100,"sill":89,"height":135},
    {"zone":"wash","id":"W04","side":"E","centre":446,"width":64,"sill":158,"height":64},
    {"zone":"kitchen","id":"W05","side":"E","centre":135,"width":100,"sill":100,"height":124},
    {"zone":"entry","id":"W06","side":"E","centre":723,"width":72,"sill":121,"height":103},
]
# Revision 05. Collision envelopes in cm: left, rear, width, depth, top.
const FURNITURE := [
    ["DairyBed", 3, 220, 200, 96, 68],
    ["ChildBed", 3, 4, 200, 96, 68],
    ["Wardrobe", 337, 7, 62, 140, 198],
    ["Shower", 620, 313, 80, 80, 218],
    ["Basin", 656, 482, 43, 55, 98],
    ["Toilet", 632, 417, 67, 40, 82],
    ["ColdCabinet", 637, 13, 62, 60, 146],
    ["KitchenSink", 637, 73, 62, 60, 86],
    ["Counter", 637, 133, 62, 95, 86],
    ["Cooker", 637, 228, 62, 60, 90],
    ["Pantry", 413, 99, 39, 78, 186],
    ["CoatBench", 413, 780, 80, 34, 190],
    ["Table", 74, 444, 112, 76, 76],
    ["DiningChair", 108, 394, 44, 44, 86],
    ["NorthChair", 108, 526, 44, 44, 86],
    ["Sofa", 5, 605, 84, 200, 84],
    ["SchoolDesk", 263, 754, 118, 58, 73],
    ["StudyChair", 291, 704, 44, 44, 78],
    ["CoffeeTable", 158, 671, 52, 77, 46],
]

var _front_origins: Dictionary = {}
var _motion: Dictionary = {}

func _ready() -> void:
    if has_node("Doors") or (Engine.is_editor_hint() and DisplayServer.get_name() == "headless"):
        return
    # The shell, cabinet fronts and fixed joinery come from the packed scene.
    # Construct only the live controls, search targets and swinging leaves.
    CASEMENTS.register_glass(get_node("Structure"), WINDOWS)
    _fit_out()
    DOORS.build(KIT.new(self))
    for id in FRONTS:
        var front := get_node(FRONTS[id]) as Node3D
        _front_origins[id] = front.position

func _fixture(parent: Node3D, label: String, at: Vector3, size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = at
    parent.add_child(body)
    var part := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    part.shape = shape
    body.add_child(part)
    return body

func _fit_out() -> void:
    var fixtures := Node3D.new()
    fixtures.name = "Fixtures"
    add_child(fixtures)
    for spec in FURNITURE:
        var size := Vector3(spec[3],spec[5],spec[4]) * 0.01
        var at := Vector3(spec[1],0,spec[2]) * 0.01 + size * 0.5
        var body := _fixture(fixtures,spec[0],at,size)
        if spec[0] in ["Pantry","Wardrobe"]:
            METADATA.set_target(body,"c07_"+str(spec[0]).to_lower())
    # The small paper lies above the desktop collider. Keep its focus strictly
    # local to the writing surface and out of the adjacent chair's approach.
    var letter := _fixture(self,"BreakfastNote",Vector3(3.477,0.738,7.674),Vector3(0.184,0.014,0.136))
    letter.rotation.y = 0.12
    METADATA.set_target(letter,NOTE)
    letter.set_meta(METADATA.CLUE_TITLE,"Before school")
    letter.set_meta(METADATA.CLUE_TEXT,"I took the small can. Leave the big one by the step.\n\nYour porridge is in the covered bowl. Finish the last two sums in your book before you go.\n\nI’ll be back after milking.\nMama")

func slide(id: String, opened: bool, instant := false) -> void:
    if not _front_origins.has(id):
        return
    var front := get_node(FRONTS[id]) as Node3D
    var end: Vector3 = _front_origins[id]
    if opened:
        end += front.get_meta("slide")
    var old := _motion.get(id) as Tween
    if old != null and old.is_valid():
        old.kill()
    _motion.erase(id)
    if instant:
        front.position = end
    else:
        var motion := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _motion[id] = motion
        motion.tween_property(front,"position",end,0.31).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func begin_run(ledger, run_number: int) -> void:
    DOORS.reset(self)
    for id in FRONTS:
        slide(id,false,true)
    # One ordinary local find per piece. No objective stock or random drops
    # in the civic recovery cases are replaced. Inspecting never rolls again.
    var roll := RandomNumberGenerator.new()
    roll.seed = hash(["dawn_kitchen",run_number])
    var meal := "buckwheat" if roll.randi_range(0,1) == 0 else "cereal"
    var clothing := "wool_socks" if roll.randi_range(0,1) == 0 else "scarf"
    ledger.remaining["c07_pantry"] = {meal:1}
    ledger.remaining["c07_wardrobe"] = {clothing:1}
