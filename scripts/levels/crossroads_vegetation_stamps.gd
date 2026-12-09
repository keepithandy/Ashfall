extends RefCounted
## Limited authored ER-01 placement pilot. Independent from existing RNG.
const STAMP = preload("res://scenes/nature/ashfall_grass_patch_meadow.tscn")
# [x, z, preset, width, depth, density, yaw degrees]
const PLAN := [
    [-14.0,155.0,0,5.0,2.0,0.55,10.0],
    [17.0,154.0,1,5.0,4.0,0.60,25.0],
    [-18.0,111.0,2,4.0,3.0,0.60,0.0],
    [18.0,80.0,3,5.0,2.5,0.60,15.0],
    [-18.0,-35.0,0,5.0,2.5,0.55,5.0],
    [20.0,-125.0,2,5.0,3.0,0.55,20.0],
    [-63.0,126.0,4,6.0,4.0,0.65,35.0],
    [68.0,140.0,4,6.0,4.0,0.65,25.0],
    [-65.0,-64.0,4,6.0,4.0,0.65,10.0],
    [68.0,-138.0,1,6.0,4.0,0.60,0.0],
]

static func overlaps_ground(at: Vector2, radius: float, ground: Node) -> bool:
    if ground==null:
        return false
    for node in ground.get_children():
        var stamp := node as Node3D
        var footprint: Vector2 = stamp.get_meta("er02_footprint",Vector2.ZERO)
        var other_radius := footprint.length()*0.5+0.65
        if at.distance_to(Vector2(stamp.position.x,stamp.position.z)) < radius+other_radius:
            return true
    return false

static func build(parent: Node3D, clear: Callable) -> int:
    if parent.has_node("ER01VegetationStamps"):
        return parent.get_node("ER01VegetationStamps").get_child_count()
    var layer := Node3D.new()
    layer.name = "ER01VegetationStamps"
    parent.add_child(layer)
    var ground := parent.get_node_or_null("ER02GroundDressing")
    var count := 0
    for i in range(PLAN.size()):
        var spec: Array = PLAN[i]
        var at := Vector2(float(spec[0]),float(spec[1]))
        var footprint := Vector2(float(spec[3]),float(spec[4]))
        var radius := footprint.length()*0.5+0.85
        if not bool(clear.call(at.x,at.y,radius)) or overlaps_ground(at,radius,ground):
            continue
        var patch := STAMP.instantiate() as Node3D
        patch.name = "VegetationStamp_%02d"%i
        patch.position = Vector3(at.x,0.0,at.y)
        patch.rotation.y = deg_to_rad(float(spec[6]))
        patch.set("preset",int(spec[2]))
        patch.set("width",footprint.x)
        patch.set("depth",footprint.y)
        patch.set("density",float(spec[5]))
        patch.set("placement_seed",82100+i)
        patch.set("terrain_mode",1)
        parent.get_node("ER01VegetationStamps").add_child(patch)
        if patch.get_child_count()==0:
            layer.remove_child(patch)
            patch.queue_free()
            continue
        patch.set_meta("er01_footprint",footprint)
        patch.set_meta("er01_preset",int(spec[2]))
        count += 1
    return count
