extends RefCounted
## Small authored ER-02 pilot, separate from the existing vegetation RNG.
const STAMP = preload("res://scenes/nature/ashfall_ground_detail.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
# [house index, outward offset, Z offset, preset, width, depth]
const YARD_PLAN := [
    [0, 12.0, -7.0, 13, 2.5, 1.5],
    [2, 13.0, 5.0, 12, 2.5, 1.5],
    [3, 12.0, -7.0, 4, 3.0, 2.0],
    [4, 14.0, 6.0, 11, 2.0, 1.5],
    [5, 13.0, -7.0, 5, 2.0, 1.5],
    [6, 12.0, 6.0, 10, 2.0, 1.5],
    [8, 13.0, -7.0, 13, 2.5, 1.5],
    [9, 14.0, 6.0, 7, 2.5, 1.5],
    [10, 12.0, -7.0, 4, 3.0, 2.0],
    [11, 13.0, 5.0, 12, 2.5, 1.5],
]
const VERGE_PLAN := [
    [-140.0, -1.0, 8], [-88.0, 1.0, 9], [-29.0, -1.0, 10],
    [24.0, 1.0, 6], [81.0, -1.0, 0], [161.0, 1.0, 6],
]
const WOOD_PLAN := [
    [-70.0, -110.0, 4], [70.0, -75.0, 5],
    [-70.0, 55.0, 4], [75.0, 120.0, 5],
]

# Clearance is tested over a conservative disk around each stamp, including
# a margin for the longest debris (boards). No attempt to fill rejected sites.
static func footprint_clear(at: Vector2, width: float, depth: float, clear: Callable) -> bool:
    var radius := Vector2(width, depth).length()*0.5+0.65
    if not bool(clear.call(at.x,at.y,radius)):
        return false
    return true

static func _place(parent: Node3D, name_value: String, at: Vector2, preset: int, width: float, depth: float, seed_value: int, clear: Callable) -> bool:
    if not footprint_clear(at,width,depth,clear):
        return false
    var stamp := STAMP.instantiate() as Node3D
    stamp.name = name_value
    stamp.position = Vector3(at.x,0.0,at.y)
    stamp.set("preset",preset)
    stamp.set("width",width)
    stamp.set("depth",depth)
    stamp.set("placement_seed",seed_value)
    stamp.set("terrain_mode",1)
    parent.add_child(stamp)
    if not stamp.has_node("GroundDetailVisual"):
        parent.remove_child(stamp)
        stamp.queue_free()
        return false
    stamp.set_meta("er02_preset",preset)
    stamp.set_meta("er02_footprint",Vector2(width,depth))
    return true

static func build(parent: Node3D, land: RefCounted, clear: Callable) -> int:
    if parent.has_node("ER02GroundDressing"):
        return parent.get_node("ER02GroundDressing").get_child_count()
    var layer := Node3D.new()
    layer.name = "ER02GroundDressing"
    parent.add_child(layer)
    var count := 0
    for i in range(YARD_PLAN.size()):
        var spec: Array = YARD_PLAN[i]
        var home_index := int(spec[0])
        # MP-04 intentionally removed all legacy homes. Do not index a
        # retired house or place its yard debris on a reserved empty plot.
        if home_index<0 or home_index>=PROFILE.HOMES.size():
            continue
        var site: Dictionary = PROFILE.HOMES[home_index]
        if site.has("plot_id"):
            continue
        var at := Vector2(float(site["x"])+float(site["side"])*float(spec[1]),float(site["z"])+float(spec[2]))
        if _place(layer,"Yard_"+str(site["name"]),at,int(spec[3]),float(spec[4]),float(spec[5]),81200+i,clear):
            count += 1
    for i in range(VERGE_PLAN.size()):
        var spec: Array = VERGE_PLAN[i]
        var z := float(spec[0])
        var at := Vector2(float(land.call("main_road_x",z))+float(spec[1])*11.0,z)
        if _place(layer,"Verge_%02d"%i,at,int(spec[2]),2.0,1.5,81300+i,clear):
            count += 1
    for i in range(WOOD_PLAN.size()):
        var spec: Array = WOOD_PLAN[i]
        var at := Vector2(float(spec[0]),float(spec[1]))
        if _place(layer,"Woodland_%02d"%i,at,int(spec[2]),3.0,2.0,81400+i,clear):
            count += 1
    return count
