extends SceneTree
const HOUSE = preload("res://scenes/houses/worn_white_house_v2_candidate.tscn")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var house := HOUSE.instantiate()
    root.add_child(house)
    await process_frame
    var registry: Dictionary = house.call("interaction_registry")
    var cabinet = registry["cabinets"].get("cabinet_WornWhiteHouse")
    var letter := house.get_node_or_null("BuiltCottage/KitchenDining/HouseholdLetter")
    var ok: bool = registry["doors"].size()==6 and registry["compartments"].size()==2 and is_instance_valid(cabinet) and letter!=null
    ok = ok and registry["switches"].has("switch_WornWhiteHouse") and registry["furniture_doors"].size()==2
    if ok:
        ok = str(cabinet.get_meta("expedition_target"))=="cabinet_WornWhiteHouse" and cabinet.has_node("DrawerMotion") and str(letter.get_meta("expedition_target"))=="clue_home_WornWhiteHouse"
    print("WORN_WHITE_V2_REGISTRY: ","PASS" if ok else "FAIL")
    house.queue_free()
    await process_frame
    quit(0 if ok else 1)
