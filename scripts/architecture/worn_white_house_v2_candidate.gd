extends "res://scripts/architecture/rural_cottage_v2.gd"
## Site-specific V2 residence; standalone gallery and live village use the same asset.
const INTERIORS = preload("res://scripts/levels/crossroads_interiors.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const DETAILS = preload("res://scripts/levels/crossroads_household_details.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SITE := "WornWhiteHouse"
const SOURCE := "cabinet_WornWhiteHouse"
var cabinet_registry: Dictionary = {}
var compartment_registry: Dictionary = {}
var entry_registry: Dictionary = {}
var switch_registry: Dictionary = {}
var furniture_registry: Dictionary = {}
var thresholds_prepared := false

func _ready() -> void:
    super._ready()
    var built := get_node("BuiltCottage")
    for label in doors:
        var hinge := doors[label] as Node3D
        var leaf := hinge.get_node("Leaf") as AnimatableBody3D
        var id := "door_entry_"+SITE+"_"+str(label).to_lower()
        METADATA.set_target(leaf,id)
        entry_registry[id] = hinge
    # Reuse the exact existing drawer construction and motion contract.
    # The helper is never added to the tree; its scene-wide _ready is not run.
    var helper = INTERIORS.new()
    var timber := JOINERY.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.58,0.48,0.36)
    var dark := JOINERY.duplicate() as StandardMaterial3D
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
            METADATA.set_target(leaf,id)
            furniture_registry[id] = pivot
    var kitchen := built.get_node("KitchenDining") as Node3D
    var letter := _solid(kitchen,"HouseholdLetter",Vector3(-2.98,0.809,1.57),Vector3(0.16,0.012,0.12),_material(Color(0.72,0.67,0.54),0.96))
    METADATA.set_target(letter,"clue_home_"+SITE)
    letter.set_meta(METADATA.CLUE_TEXT,"Washing still outside.\nTake the warm coats.")
    _dress_candidate(built)
    built.set_meta("story_note",letter.get_meta(METADATA.CLUE_TEXT))
    set_meta("site_id",SITE)
    set_meta("candidate_only",true)
    set_meta("stock_source",SOURCE)
    set_meta("interior_floor_y",0.0)
    set_meta("entry_local",Vector3(0,0,5.0))
    set_meta("rear_entry_local",Vector3(0,0,-5.0))
    set_meta("interior_size",Vector2(WIDTH,DEPTH))
    set_meta("tiled_room_rect",Rect2(1.0,-4.87,3.36,4.80))
    set_meta("integration_revision","worn_white_v2_fitted_candidate")

func interaction_registry() -> Dictionary:
    return {"doors":entry_registry.duplicate(),"cabinets":cabinet_registry.duplicate(),"compartments":compartment_registry.duplicate(),"switches":switch_registry.duplicate(),"furniture_doors":furniture_registry.duplicate()}


# Explicit site-fit step: call only after applying the original home's world
# transform. The standalone gallery must not sample unrelated village ground.
func prepare_site_thresholds() -> bool:
    if thresholds_prepared:
        return true
    var land := PROFILE.new()
    var site: Dictionary = {}
    for item in PROFILE.HOMES:
        if str(item["name"])==SITE:
            site = item
            break
    if site.is_empty() or not is_inside_tree():
        return false
    var expected := Vector3(float(site["x"]),land.site_floor_height(site)+0.04,float(site["z"]))
    if global_position.distance_to(expected)>0.025 or absf(wrapf(global_rotation.y-float(site["yaw"]),-PI,PI))>0.005:
        return false
    var threshold_root := Node3D.new()
    threshold_root.name = "SiteThresholds"
    add_child(threshold_root)
    var helper = INTERIORS.new()
    helper._ramp(threshold_root,self,0.0,DEPTH*0.5,0.0,1.0)
    helper._ramp(threshold_root,self,0.0,DEPTH*0.5,0.0,-1.0)
    helper.free()
    thresholds_prepared = threshold_root.get_child_count()==2
    return thresholds_prepared

# Room-specific details, attached to the authored V2 furniture. No legacy
# generic furnishing pass: that would duplicate rooms and block door swings.
func _dress_candidate(built: Node3D) -> void:
    var detail = DETAILS.new()
    var kitchen := built.get_node("KitchenDining") as Node3D
    var bedroom := built.get_node("Bedroom") as Node3D
    var bathroom := built.get_node("Bathroom") as Node3D
    var living := built.get_node("LivingRoom") as Node3D
    var hall := built.get_node("Hall") as Node3D
    detail._cup(kitchen,Vector3(-2.38,0.80,1.38),detail.enamel)
    detail._plate(kitchen,Vector3(-2.61,0.80,1.19))
    detail._chair(kitchen,Vector3(-2.75,0,2.15))
    # Existing woven curtains, mounted just inside the window openings.
    detail._curtain(kitchen,-2.69,4.80,2.35,1.38,detail.cloth)
    detail._curtain(living,2.69,4.80,2.35,1.38,detail.cloth)
    detail._curtain(bedroom,-2.69,-4.80,2.35,1.38,detail.cloth)
    detail._curtain(bathroom,2.69,-4.80,2.35,1.38,detail.cloth)
    # Preserve the abandoned travel-case story on the actual mattress top.
    var luggage := Node3D.new()
    luggage.name = "HalfPackedCase"
    luggage.position = Vector3(-2.75,0.689,-3.05)
    bedroom.add_child(luggage)
    detail._packed_case(luggage,SITE)
    detail._book(bedroom,Vector3(-2.38,0.690,-3.24),-0.16,detail.rim)
    # Low-profile wall fixtures remain unpowered, with no extra lights.
    detail.fixtures.ceiling_fixture(kitchen,Vector3(-2.70,HEIGHT,2.5),"kitchen")
    detail.fixtures.ceiling_fixture(living,Vector3(2.70,HEIGHT,2.5),"quiet_home")
    detail.fixtures.ceiling_fixture(bedroom,Vector3(-2.70,HEIGHT,-2.5),"quiet_home")
    detail.fixtures.ceiling_fixture(bathroom,Vector3(2.70,HEIGHT,-2.5),"quiet_home")
    detail.fixtures.ceiling_fixture(hall,Vector3(0,HEIGHT,0),"quiet_home")
    # Keep the cabinet's top and pull faces unobstructed; add only a small
    # folded cloth on the top at a safe offset.
    var cabinet := cabinet_registry[SOURCE] as Node3D
    var towel := _material(Color(0.52,0.53,0.46),0.97)
    _mesh(cabinet,"FoldedWashcloth",Vector3(-0.30,1.535,0),Vector3(0.22,0.030,0.18),towel,0.009)
    built.set_meta("room_specific_dressing",true)
