extends SceneTree
## Optional focused check: godot --headless --path . --script tests/smoke_rural_cottage_v2.gd
const COTTAGE = preload("res://scenes/houses/rural_cottage_v2.tscn")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var house := COTTAGE.instantiate()
    root.add_child(house)
    await process_frame
    var built := house.get_node_or_null("BuiltCottage")
    var failures := 0
    for label in ["Hall","KitchenDining","LivingRoom","Bedroom","Bathroom","Bathroom/Bathtub","Bathroom/Toilet","Bathroom/Basin"]:
        if built==null or not built.has_node(label):
            push_error("Missing cottage component: "+label)
            failures += 1
    var doors: Dictionary = house.get("doors")
    for label in ["Front","Rear","Kitchen","Living","Bedroom","Bathroom"]:
        var door := doors.get(label) as Node3D
        if door==null or not door.has_node("Leaf/CollisionShape3D"):
            push_error("Missing cottage door: "+label)
            failures += 1
    print("COTTAGE_V2_STRUCTURE: ", "PASS" if failures==0 else "FAIL"," doors=",doors.size())
    house.queue_free()
    await process_frame
    quit(0 if failures==0 else 1)
