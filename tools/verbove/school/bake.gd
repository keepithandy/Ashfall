extends SceneTree
## --headless --script res://tools/verbove/school/bake.gd
## Rebuild the village rain cover after any change to the roof silhouette.
const School = preload("res://tools/verbove/school/building.gd")
const FILE := "res://scenes/levels/verbove_school.scn"

func _initialize() -> void:
    var school := Node3D.new()
    school.name = "VillageSchool"
    school.position = Vector3(6., 8.04, -2.)
    school.rotation.y = PI * .5
    var kit := School.new(school, School.palette())
    kit.build()
    for child in school.find_children("*", "", true, false):
        child.owner = school
    var packed := PackedScene.new()
    var result := packed.pack(school)
    if result == OK:
        result = ResourceSaver.save(packed, FILE, ResourceSaver.FLAG_COMPRESS)
    print("SCHOOL ", error_string(result), " sources ", kit.stock.keys(), ", solids ", school.get_node("Structure").get_child_count())
    school.free()
    quit(result)
