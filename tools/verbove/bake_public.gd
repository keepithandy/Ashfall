extends SceneTree
const Land = preload("res://scripts/verbove/land.gd")
const Plan = Land.Plan
const Joinery = preload("res://tools/verbove/joinery.gd")
const FILE := "res://scenes/levels/verbove_public.scn"
var field:=Land.new()
var places:=Node3D.new()
var palette:=Joinery.palette()

func own(node: Node) -> void:
    for item: Node in node.get_children():
        item.owner=places
        if item.scene_file_path.is_empty():
            own(item)

func site(key: String,id: String,builder: String) -> void:
    var house:=Node3D.new()
    house.name=id
    house.set_meta("landmark",key)
    var pos: Vector2=Plan.PLACES[key]
    house.position=field.here(pos,.094)
    house.rotation.y=Plan.CIVIC[key].z
    places.add_child(house)
    var kit=load("res://tools/verbove/"+builder+".gd").new(house,palette)
    kit.build()
    var storage:=house.get_node_or_null("Storage")
    print("PLACE ",key,"   ",house.position,"   search ",storage.get_child_count() if storage else 0)

func _initialize() -> void:
    places.name="VillageDestinations"
    site("Church","StMichael","church")
    site("Market","Market","grocery")
    site("Mill co-op","MillCoop","grocery")
    for key: String in ["Depot","Repair","Substation","Machinery","Tower","Winnowing barn","Dairy"]:
        site(key,key.to_pascal_case(),"works")
    own(places)
    var packed:=PackedScene.new()
    if packed.pack(places)!=OK or ResourceSaver.save(packed,FILE,ResourceSaver.FLAG_COMPRESS)!=OK:
        quit(1)
        return
    places.free()
    quit()
