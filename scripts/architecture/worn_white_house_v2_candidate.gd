extends "res://scripts/architecture/rural_cottage_v2.gd"
## Integration candidate only; no automatic live-scene swap.
const INTERIORS = preload("res://scripts/levels/crossroads_interiors.gd")
const SITE := "WornWhiteHouse"
const SOURCE := "cabinet_WornWhiteHouse"
var cabinet_registry: Dictionary = {}
var compartment_registry: Dictionary = {}
var entry_registry: Dictionary = {}
var switch_registry: Dictionary = {}
var furniture_registry: Dictionary = {}

func _ready() -> void:
    super._ready()
    var built := get_node("BuiltCottage")
    for label in doors:
        var hinge := doors[label] as Node3D
        var leaf := hinge.get_node("Leaf") as AnimatableBody3D
        var id := "door_entry_"+SITE+"_"+str(label).to_lower()
        leaf.set_meta("expedition_target",id)
        entry_registry[id] = hinge
    # Reuse the exact existing drawer construction and motion contract.
    # The helper is never added to the tree; its scene-wide _ready is not run.
    var helper = INTERIORS.new()
    var timber := WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.58,0.48,0.36)
    var dark := WOOD.duplicate() as StandardMaterial3D
    dark.albedo_color = Color(0.36,0.30,0.24)
    helper.furniture_materials = {"timber":timber,"dark":dark}
    var bath := built.get_node("Bathroom") as Node3D
    helper._cabinet(bath,Vector2(2.0,-0.51),0.0,SITE)
    cabinet_registry = helper.operable_cabinets.duplicate()
    compartment_registry = helper.compartment_mechanisms.duplicate()
    var cabinet := cabinet_registry[SOURCE] as StaticBody3D
    cabinet.rotation.y = PI
    helper._electrical_details(built,"white",Vector2(WIDTH,DEPTH),0.0,0.0,SITE)
    switch_registry = helper.unpowered_switches.duplicate()
    var switch_body := switch_registry["switch_"+SITE] as StaticBody3D
    switch_body.position = Vector3(0.76,1.22,DEPTH*0.5-0.15)
    helper.free()
    var wardrobe := built.get_node_or_null("Bedroom/BedroomWardrobe")
    if wardrobe!=null:
        for label in ["LeftDoor","RightDoor"]:
            var pivot := wardrobe.get_node(label) as Node3D
            var leaf := pivot.get_node("Leaf") as AnimatableBody3D
            var id := "door_entry_furniture_"+SITE+"_wardrobe_"+("left" if label=="LeftDoor" else "right")
            leaf.set_meta("expedition_target",id)
            furniture_registry[id] = pivot
    var kitchen := built.get_node("KitchenDining") as Node3D
    var letter := _solid(kitchen,"HouseholdLetter",Vector3(-2.98,0.809,1.57),Vector3(0.16,0.012,0.12),_material(Color(0.72,0.67,0.54),0.96))
    letter.set_meta("expedition_target","clue_home_"+SITE)
    letter.set_meta("clue_text","Washing still outside. Take the warm coats.")
    set_meta("site_id",SITE)
    set_meta("candidate_only",true)
    set_meta("stock_source",SOURCE)
    set_meta("interior_floor_y",0.0)
    set_meta("entry_local",Vector3(0,0,5.0))

func interaction_registry() -> Dictionary:
    return {"doors":entry_registry.duplicate(),"cabinets":cabinet_registry.duplicate(),"compartments":compartment_registry.duplicate(),"switches":switch_registry.duplicate(),"furniture_doors":furniture_registry.duplicate()}
