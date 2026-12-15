extends RefCounted
## Shared furnishing placement, conservative house-local box checks. Existing
## non-box collision and actual movement are still subject to Godot playtest.
const BENCHMARK = preload("res://scripts/levels/crossroads_benchmark_homestead.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const FOOTPRINTS := {
    "sofa":Vector3(1.36,0.88,0.69),
    "armchair":Vector3(0.70,0.88,0.69),
    "television":Vector3(0.80,1.24,0.39),
    "wardrobe":Vector3(0.68,1.83,0.44),
    "work_chest":Vector3(0.76,0.52,0.40),
}
var builder = BENCHMARK.new()

func _box_bounds(home: Node3D,hit: CollisionShape3D) -> AABB:
    var shape := hit.shape as BoxShape3D
    var relative := home.global_transform.affine_inverse()*hit.global_transform
    return relative*AABB(-shape.size*0.5,shape.size)

func _occupied(home: Node3D,y: float) -> Array[AABB]:
    var occupied: Array[AABB] = []
    for child in home.find_children("*","CollisionShape3D",true,false):
        var hit := child as CollisionShape3D
        var body := hit.get_parent() as CollisionObject3D
        if hit.disabled or body==null or (body.collision_layer&1)==0 or not hit.shape is BoxShape3D:
            continue
        var bounds := _box_bounds(home,hit)
        # Skip the supporting floor and overhead geometry.
        if bounds.end.y<=y+0.045 or bounds.position.y>=y+2.05:
            continue
        occupied.append(bounds)
    return occupied

func _keep_clear(root: Node3D,_y: float) -> Array[AABB]:
    var reserve: Array[AABB] = []
    var cabinet := root.get_node("Furnishings/StorageCabinet") as Node3D
    # Existing stock drawers open forward. Retain standing and targeting space.
    reserve.append(AABB(cabinet.position+Vector3(-0.80,0,0.20),Vector3(1.60,2.0,1.45)))
    var table := root.get_node("Furnishings/WorkTable") as Node3D
    reserve.append(AABB(table.position+Vector3(-0.80,0,-0.60),Vector3(1.60,1.5,1.87)))
    var details := root.get_node("HouseholdDetails")
    for label in ["KitchenSinkCabinet","EnamelCookingRange"]:
        var appliance := details.get_node_or_null(label) as Node3D
        if appliance!=null:
            reserve.append(AABB(appliance.position+Vector3(-0.65,0,-1.55),Vector3(1.30,2.0,1.60)))
    return reserve

func _bounds(at: Vector3,yaw: float,size: Vector3) -> AABB:
    var frame := Transform3D(Basis(Vector3.UP,yaw),at)
    return frame*AABB(Vector3(-size.x*0.5,0,-size.z*0.5),size)

func _fits(bounds: AABB,occupied: Array[AABB],reserved: Array[AABB],half: Vector2,kind: String) -> bool:
    var margin := bounds.grow(0.16)
    if margin.position.x < -half.x+0.18 or margin.end.x > half.x-0.18 or margin.position.z < -half.y+0.18 or margin.end.z > half.y-0.18:
        return false
    # Central hall and lateral room portals remain empty in original homes.
    var hall_half := 2.0 if kind=="lane_brick" else 1.55
    if margin.position.x<hall_half and margin.end.x>-hall_half:
        return false
    if margin.position.z<0.95 and margin.end.z>-0.95:
        return false
    # Lane brick has a front entrance at x=-2, not the centre.
    if kind=="lane_brick" and margin.position.x<-1.0 and margin.end.x>-3.0 and margin.end.z>half.y-2.0:
        return false
    for item in occupied:
        if margin.intersects(item):
            return false
    for item in reserved:
        if margin.intersects(item):
            return false
    return true

func _place(_home: Node3D,group: Node3D,piece: String,half: Vector2,y: float,kind: String,site: String,occupied: Array[AABB],reserved: Array[AABB],weave: Texture2D,preferred_side: float) -> Node3D:
    var size: Vector3 = FOOTPRINTS[piece]
    # Try wall-backed pockets first; reject overlap rather than force a prop.
    # A wardrobe's swinging doors need a further 0.34m of front clearance.
    for side_value in [preferred_side,-preferred_side]:
        var side := float(side_value)
        var yaw := -side*PI*0.5
        var wall_x := side*(half.x-0.78)
        for z_value in [half.y-0.94,-half.y+0.94,half.y*0.51,-half.y*0.51]:
            var at := Vector3(wall_x,y,float(z_value))
            var bounds := _bounds(at,yaw,size)
            if not _fits(bounds,occupied,reserved,half,kind):
                continue
            if piece=="wardrobe":
                var swing := _bounds(at+Vector3(-side*0.17,0,0),yaw,size+Vector3(0,0,0.34))
                if not _fits(swing,occupied,reserved,half,kind):
                    continue
                reserved.append(swing)
            var node: Node3D = builder.build_village_piece(group,piece,at,yaw,site,weave)
            if node!=null:
                occupied.append(bounds)
                return node
    return null

func dress(home: Node3D,root: Node3D,kind: String,dimensions: Vector2,y: float,site: Dictionary,mode: String,weave: Texture2D) -> Dictionary:
    var group := Node3D.new()
    group.name = "VillageFurnishings"
    root.add_child(group)
    var name_value := str(site["name"])
    var occupied := _occupied(home,y)
    var reserved := _keep_clear(root,y)
    var half := dimensions*0.5
    var doors: Dictionary = {}
    var placed: Array[String] = []
    var skipped: Array[String] = []
    var candidates: Array[String] = ["armchair","wardrobe"]
    if mode=="workshop":
        candidates = ["work_chest","armchair"]
    elif mode=="quiet_home":
        candidates = ["sofa","television","wardrobe"]
    else:
        candidates = ["armchair","wardrobe","television"]
    for index in range(candidates.size()):
        var piece := candidates[index]
        var preferred := -1.0 if index%2==0 else 1.0
        var node := _place(home,group,piece,half,y,kind,name_value,occupied,reserved,weave,preferred)
        if node==null:
            skipped.append(piece)
            continue
        placed.append(piece)
        if piece=="wardrobe":
            for label in ["LeftDoor","RightDoor"]:
                var pivot := node.get_node(label)
                var leaf := pivot.get_node("Leaf") as AnimatableBody3D
                doors[str(leaf.get_meta(METADATA.TARGET))] = pivot
    group.set_meta("placed_count",placed.size())
    group.set_meta("placed_types",placed)
    group.set_meta("skipped_for_clearance",skipped)
    group.set_meta("household_identity",mode)
    print("CROSSROADS_VILLAGE_FURNISHINGS: ",name_value," placed=",placed," skipped=",skipped)
    return {"count":placed.size(),"doors":doors}
