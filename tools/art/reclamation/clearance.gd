extends RefCounted
## Sample the same static contacts used by movement. This is a local
## horizontal clearance map for the single patrol body, not a player limit.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Guide = preload("res://scripts/levels/reclamation/guide.gd")
const R := .335

static func bake(k: Kit) -> Dictionary:
    var fence_x: float = k.plan.fence[0][1].x
    var max_z: float = k.plan.path.front().y
    var min_z: float = k.plan.path[-2].y
    var lot := Rect2(fence_x,min_z,k.width-2*fence_x,max_z-min_z)
    var area := lot.grow(1.592)
    var size := Vector2i((area.size/Guide.CELL).ceil())+Vector2i.ONE
    var cells := PackedByteArray()
    cells.resize(size.x*size.y)
    var front: Array = k.plan.doors[0]
    var rear: Array = k.plan.doors[1]
    var door := _rect(front)
    var escape := _rect(rear)
    var shell := Rect2(Vector2.ZERO,k.plan.size)
    var garden := k.root.get_node_or_null("Garden")
    var front_limit := k.width+.45 if garden else k.width*.5+1.189
    var rear_limit := k.width+.35 if garden else k.width*.5+1.316
    for y in size.y:
        for x in size.x:
            var p := area.position+Vector2(x,y)*Guide.CELL
            var index := x+y*size.x
            # A patrol must come up the front steps. Seal the rear escape
            # on this map alone and keep both outside flanks available.
            if escape.grow(R).has_point(p):
                cells[index] = 1
                continue
            if shell.has_point(p):
                continue
            if p.y>=k.depth and p.y<max_z-.023 and p.x>=-.45 and p.x<=front_limit:
                var near := INF
                for j in range(1,k.plan.path.size()):
                    var q: Vector2 = k.plan.path[j]
                    near = minf(near,p.distance_to(Geometry2D.get_closest_point_to_segment(p,k.plan.path[j-1],q)))
                    if q.y<=k.depth+.002:
                        break
                if near>.298:
                    cells[index] = 1
            if p.y<0.0 and p.y>min_z and p.x>-.35 and p.x<rear_limit:
                cells[index] = 1
    var solids: Array[Rect2] = []
    for part: CollisionShape3D in k.root.get_node("Structure").get_children():
        var label := String(part.name)
        var used := false
        for prefix in ["Wall","Window","Fixture","Coat","Chair","Shower","Headboard","RoomTree","Orchard",
                "Rail","Stake","BrokenRail","Truss","Fallen","Debris","Loose","Mullion"]:
            if label.begins_with(prefix):
                used = true
                break
        if not used:
            continue
        var half := (part.shape as BoxShape3D).size*.5
        var b := part.transform.basis
        var ext := b.x.abs()*half.x + b.y.abs()*half.y + b.z.abs()*half.z
        if part.position.y-ext.y>1.982 or part.position.y+ext.y<0.01:
            continue
        var center := Vector2(part.position.x,part.position.z)
        var v := Vector2(ext.x,ext.z)
        solids.append(Rect2(center-v,2*v))
    if garden:
        # These shared trunks are installed on entering the tree, after
        # the bake. Read their physical cylinders from the actual donors.
        for i in garden.roots.size():
            var tree: Node3D = garden.trees[i].instantiate()
            var stem := tree.get_node("Stem00") as CollisionShape3D
            var cylinder := stem.shape as CylinderShape3D
            var tr: Transform3D = garden.roots[i]*stem.transform
            var slope := tr.basis.y.abs()*cylinder.height*.5
            var span := Vector2(slope.x,slope.z)+Vector2.ONE*cylinder.radius*tr.basis.x.length()
            solids.append(Rect2(Vector2(tr.origin.x,tr.origin.z)-span,span*2.))
            tree.free()
    # Open leaves still project into the adjoining room.
    var closures := {}
    for entry: Array in k.plan.doors:
        if entry[1]=="open" or entry[0]=="D02":
            continue
        var paired: bool = entry[1]=="pair"
        var r := _rect(entry)
        closures[entry[0]] = r.grow(.284)
        var spec: Dictionary
        for d in k.leaf_bank:
            if d.code==entry[0]:
                spec = d
                break
        for sign_x: float in ([1.0,-1.0] if paired else [1.0]):
            var pose: Transform3D = spec.pose
            var length: float = spec.span
            var s := .03*sign_x
            var pos := Vector3(-sign_x*length*(1.0 if paired else .5)+s,0,-spec.back*length*.5)
            var q := pose*pos
            var extent := pose.basis*Vector3(.03,0,length*.5)
            var half_2d := Vector2(absf(extent.x),absf(extent.z))
            solids.append(Rect2(Vector2(q.x,q.z)-half_2d,2*half_2d))
    for rect in solids:
        var low := Vector2i(((rect.position-area.position-Vector2.ONE*R)/Guide.CELL).floor()).max(Vector2i.ZERO)
        var high := Vector2i(((rect.end-area.position+Vector2.ONE*R)/Guide.CELL).ceil()).min(size-Vector2i.ONE)
        for y in range(low.y,high.y+1):
            for x in range(low.x,high.x+1):
                var p := area.position+Vector2(x,y)*Guide.CELL
                if p.clamp(rect.position,rect.end).distance_squared_to(p)<R*R:
                    cells[x+size.x*y] = 1
    return {"lot":lot,"size":size,"offset":area.position,"blocked":cells,
        "closures":closures,"entry":door.get_center()}

static func _rect(row: Array) -> Rect2:
    return Rect2(row[3]*.01,row[4]*.01,row[5]*.01,row[6]*.01)
