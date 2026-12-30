extends RefCounted
## Offline survey only. Read the actual fitted houses and existing
## collision instead of assuming every garden uses the same footprint.
const Roads = preload("res://scripts/terrain/verbove_streets.gd")
const Plans = preload("res://tools/art/reclamation/village/plans.gd")
const Sites = preload("res://scripts/terrain/verbove_farmsteads.gd")
const STEP := 12.
const LAYERS := {
    "streets": "res://scenes/levels/verbove_streets.scn",
    "public": "res://scenes/levels/verbove_public.scn",
    "farmsteads": "res://scenes/levels/verbove_farmsteads.scn",
    "houses": "res://scenes/levels/verbove_houses.tscn",
    "woods": "res://scenes/levels/verbove_woods.scn",
    "details": "res://scenes/levels/verbove_details.scn",
}
var blocks := {}
var houses := []
var streets := {}
var tally := 0

func _init() -> void:
    Roads.initialize()
    var plans := Plans.load_sites(true)
    for k: String in LAYERS:
        var layer: Node3D = load(LAYERS[k]).instantiate()
        if k=="houses":
            for h: Node3D in layer.get_children():
                if not plans.has(h.name):
                    continue
                var plan: Dictionary = plans[h.name]
                var origin := point(h.position)
                var yaw := -h.rotation.y
                var size: Vector2 = plan.size
                var center := origin+(size*.5).rotated(yaw)
                houses.append([h.name,center,size*.5,yaw])
                protect(center,size*.5+Vector2.ONE*.21,yaw)
                for i in range(1,plan.path.size()):
                    var a: Vector2 = origin+plan.path[i-1].rotated(yaw)
                    var b: Vector2 = origin+plan.path[i].rotated(yaw)
                    protect((a+b)*.5,Vector2(a.distance_to(b)*.5+.33,.83),a.direction_to(b).angle())
                for row in plan.paving:
                    var pad: Rect2 = row[1]
                    protect(origin+pad.get_center().rotated(yaw),pad.size*.5+Vector2.ONE*.18,yaw)
        elif k=="details":
            survey_props(layer)
        elif k=="streets":
            for site in layer.get_children():
                if site is Node3D:
                    streets[String(site.name)] = [point(site.position),-site.rotation.y]
        if k!="details":
            survey_shapes(layer,Transform3D.IDENTITY)
        layer.free()
    # Doorways, training spawn and the ladder approach need a little
    # extra air. Civic open squares can keep litter at their perimeter.
    protect(Vector2(73.,34.),Vector2(3.7,3.7))
    protect(Vector2(11.,173.),Vector2(11.,18.))
    protect(Vector2(249.,-260.),Vector2(5.8,6.1))
    protect(Vector2(406.,-288.),Vector2(21.,21.))
    for name in Roads.Plan.PLACES:
        var size: Vector3 = Roads.Plan.CIVIC[name]
        protect(Roads.Plan.PLACES[name],Vector2(size.x,size.y)+Vector2.ONE*.37,-size.z)

func point(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)

func survey_shapes(n: Node,pose: Transform3D) -> void:
    if n is Node3D:
        pose = pose*n.transform
    if n is CollisionShape3D and not n.disabled:
        var shape = n.shape
        if shape is BoxShape3D:
            var x := point(pose.basis.x)
            var z := point(pose.basis.z)
            var half := Vector2(x.length()*shape.size.x,z.length()*shape.size.z)*.5
            half += point(pose.basis.y).abs()*shape.size.y*.5
            protect(point(pose.origin),half+Vector2.ONE*.054,x.angle())
        elif shape is CylinderShape3D or shape is CapsuleShape3D:
            var scale := pose.basis.get_scale().abs()
            var radius: float = shape.radius*maxf(scale.x,scale.z)+.126
            protect(point(pose.origin),Vector2.ONE*radius)
    for c in n.get_children():
        survey_shapes(c,pose)

func survey_props(layer: Node3D) -> void:
    for slot: Vector2i in layer.parcels:
        var center: Vector2 = (Vector2(slot)+Vector2(.5,.5))*layer.SIDE
        for tag: String in layer.parcels[slot]:
            if tag.left(-1) in ["grass","fern","nettles","bloom","weed","twig"]:
                continue
            var mesh: Mesh = layer.library[tag].mesh
            var bounds := mesh.get_aabb()
            var data: PackedFloat32Array = layer.parcels[slot][tag][0]
            for i in range(0,data.size(),12):
                var t := Transform3D(Vector3(data[i],data[i+4],data[i+8]),
                    Vector3(data[i+1],data[i+5],data[i+9]),Vector3(data[i+2],data[i+6],data[i+10]),
                    Vector3(data[i+3],data[i+7],data[i+11]))
                var box := t*bounds
                var extent := point(box.size)*.5
                if tag.begins_with("thorn"):
                    extent *= .47
                protect(center+point(box.get_center()),extent+Vector2.ONE*.09)

func protect(p: Vector2,half: Vector2,yaw:=0.) -> void:
    var axis := Vector2.from_angle(yaw)
    var entry := [p,axis,axis.orthogonal(),half]
    var size := half.length()+1.94
    var lo := Vector2i(((p-Vector2.ONE*size)/STEP).floor())
    var hi := Vector2i(((p+Vector2.ONE*size)/STEP).floor())
    for x in range(lo.x,hi.x+1):
        for z in range(lo.y,hi.y+1):
            var slot := Vector2i(x,z)
            if not blocks.has(slot):
                blocks[slot] = []
            blocks[slot].append(entry)
    tally += 1

func free_at(p: Vector2,r: float) -> bool:
    if absf(p.x)>696.-r or absf(p.y)>746.-r or Roads.reserved(p,r):
        return false
    if Sites.reserved(p,r) or Roads.Fields.access_reserved(p,r) or not Roads.bridge(p).is_empty():
        return false
    for row: Array in Roads._spatial.get(Vector2i((p/Roads.INDEX_STEP).floor()),[]):
        if row[4]==2 and Roads.contains(row,p,r):
            return false
    for box: Array in blocks.get(Vector2i((p/STEP).floor()),[]):
        if Roads.contains(box,p,r):
            return false
    return true
