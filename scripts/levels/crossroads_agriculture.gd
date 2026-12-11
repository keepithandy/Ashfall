@tool
extends Node3D
## Authored agricultural parcel pilot; no terrain or mission relocation.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
var land := PROFILE.new()

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    if has_node("OrchardRows"):
        return
    var orchard := Node3D.new()
    orchard.name = "OrchardRows"
    add_child(orchard)
    var random := RandomNumberGenerator.new()
    random.seed = 761401
    var crowns: Array[Mesh] = [TREES.crown("broadleaf"),TREES.crown("broadleaf",false,false,1)]
    var distant: Array[Mesh] = [TREES.crown("broadleaf",true),TREES.crown("broadleaf",true,false,1)]
    var skipped := 0
    var planted := 0
    # Three staggered rows parallel to the farm lane, grass between them,
    # ample turning space at both ends, occasional missing mature trees.
    for row in range(3):
        for slot in range(6):
            if (row*7+slot)%11==4:
                skipped += 1
                continue
            var at := PROFILE.ORCHARD.position+Vector2(4.0+row*6.0+random.randf_range(-0.32,0.32),6.0+slot*6.0+random.randf_range(-0.40,0.40))
            if not can_plant(at):
                skipped += 1
                continue
            var tree := BARE.instantiate() as Node3D
            tree.name = "FruitTree_%d_%d" % [row,slot]
            tree.position = Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)
            tree.rotation.y = random.randf_range(-PI,PI)
            tree.scale = Vector3.ONE*random.randf_range(0.53,0.76)
            TREES.dress_tree(tree,crowns[(row+slot)%2],distant[(row+slot)%2])
            STYLE.apply(tree)
            orchard.add_child(tree)
            TREES.ground_roots(tree,land)
            planted += 1
    orchard.set_meta("planted",planted)
    orchard.set_meta("skipped",skipped)
    print("MP01_4_ORCHARD: planted=",planted," skipped=",skipped)

func can_plant(at: Vector2) -> bool:
    if not PROFILE.ORCHARD.grow(-2.5).has_point(at):
        return false
    if land.is_thoroughfare(at.x,at.y,3.0) or land.creek_excludes_planting(at,3.0):
        return false
    if DESTINATIONS.blocks_planting(at,3.0) or SERVICES.blocks_planting(land,at) or EVERYDAY.blocks_planting(at,3.0) or VEHICLES.blocks_planting(land,at,3.0):
        return false
    for site in PROFILE.HOMES:
        if at.distance_to(Vector2(site["x"],site["z"]))<25.0:
            return false
    var dx := (land.surface_height_at(at.x+1.0,at.y)-land.surface_height_at(at.x-1.0,at.y))*0.5
    var dz := (land.surface_height_at(at.x,at.y+1.0)-land.surface_height_at(at.x,at.y-1.0))*0.5
    return Vector2(dx,dz).length()<=0.30
