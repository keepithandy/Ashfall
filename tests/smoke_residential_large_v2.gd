extends SceneTree
## Optional focused structural check; no CI changes.
const FAMILY = preload("res://scenes/houses/family_residence_v2.tscn")
const FARM = preload("res://scenes/houses/farmhouse_v2.tscn")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var failures := 0
    for index in range(2):
        var packed: PackedScene = FAMILY if index==0 else FARM
        var house := packed.instantiate()
        root.add_child(house)
        await process_frame
        var built := house.get_node_or_null("BuiltCottage")
        var expected: Array[String] = ["Hall","Bedroom1","Bedroom2","Bathroom","KitchenDining","LivingRoom","Utility","Bathroom/Bathtub","Bathroom/Toilet","Bathroom/Basin"]
        if index==1:
            expected.append_array(["Bedroom3","Pantry"])
        for label in expected:
            if built==null or not built.has_node(label):
                push_error("Missing residential component: "+label)
                failures += 1
        var doors: Dictionary = house.get("doors")
        if doors.size()!=(8 if index==0 else 10):
            push_error("Incorrect architectural door count")
            failures += 1
        for id in doors:
            var pivot := doors[id] as Node3D
            if pivot==null or not pivot.has_node("Leaf/CollisionShape3D"):
                push_error("Missing physical door: "+str(id))
                failures += 1
        house.queue_free()
        await process_frame
    print("RESIDENTIAL_LARGE_V2_STRUCTURE: ","PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
