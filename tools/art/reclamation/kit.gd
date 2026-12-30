extends "res://scripts/levels/c07/kit.gd"
## Offline metric primitives. Reuse the pilot's UV projection, bevels and
## batching without its house-specific UV2 atlas or its runtime dressing.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const PLANS = preload("res://tools/art/reclamation/plans.gd")
const AGE = preload("res://tools/art/reclamation/surfaces.gd")
var wind := ShaderMaterial.new()
var plan: Dictionary
var plot: String
var width: float
var depth: float
var wall: float
var rng := RandomNumberGenerator.new()
var far := false
var tone := Color.WHITE
var terrain := PROFILE.new()
var verbove_grid: Resource
var location: Transform3D
var _terrain_cache := {}
var pads: Array[Rect2] = []
var tile_zones: Array[Rect2] = []
var cover: Array[Rect2] = []
var cases: Array[Dictionary] = []
var leaf_bank: Array[Dictionary] = []
var fixtures: Array[Dictionary] = []

func _init(home: Node3D, data: Dictionary, distant := false) -> void:
    super(home, data.windows, AGE.materials(data.id))
    wind.shader = preload("res://assets/shaders/reclaimed_foliage.gdshader")
    plan = data
    if data.has("blueprint"):
        verbove_grid=load("res://scenes/terrain/verbove_relief.res")
        verbove_grid.prepare()
    else:
        terrain.cache_water_vertices = true
    # The blueprint controls apertures and storeys. The address controls stock and wear.
    plot = data.get("blueprint",data.id)
    width = data.size.x
    depth = data.size.y
    wall = data.wall
    far = distant
    if far:
        var base := StandardMaterial3D.new()
        base.vertex_color_use_as_albedo = true
        base.vertex_color_is_srgb = true
        base.roughness = .96
        _materials["distant"] = base
    rng.seed = hash("street-" + str(data.id))
    location = Transform3D(Basis(Vector3.UP, data.yaw), data.origin)
    for pad: Array in plan.paving:
        pads.append(pad[1])
    for room: Array in plan.rooms:
        if room[0] in ["wash","kitchen"]:
            tile_zones.append(Rect2(room[1]*.01,room[2]*.01,room[3]*.01,room[4]*.01))

# The same cuts, broken eaves and tree positions fit a single distant draw.
# One parent determines visibility for all detail groups at the same time.
func _attach(mesh: ArrayMesh, transparent: bool, label: String) -> void:
    if not far:
        super._attach(mesh,transparent,label)
        return
    if mesh.get_surface_count()==0:
        return
    var distant := MeshInstance3D.new()
    distant.name = label
    distant.mesh = mesh
    distant.visibility_range_begin = 112
    distant.visibility_range_begin_margin = 5
    distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(distant)
    for child: Node in root.get_children():
        if child is GeometryInstance3D and (child.name in ["Shell","Roof","Trunks","ShellShadow","RoofShadow","TrunksShadow"] or child.name.ends_with("Crown")):
            child.visibility_range_end = 0.0
            child.visibility_parent = NodePath("../Distant")

func _batch(key: String) -> SurfaceTool:
    if far:
        var merged := super._batch("distant")
        var ink := mat(key).albedo_color
        match key:
            "brick": ink = Color("915741")
            "plaster","lime": ink = Color("b6aa95")
            "roof": ink = Color("666458")
            "field": ink = Color("4b5b2f")
            "bark": ink = Color("524431")
        var tint := ink*tone
        merged.set_color(tint)
        return merged
    var item := super._batch(key)
    item.set_color(tone)
    return item

func wash(amount: float = 1.0) -> void:
    tone = Color(amount, amount, amount)

func pick(a: float, b: float) -> float:
    return rng.randf_range(a,b)

func grade(x: float, z: float) -> float:
    if plan.has("layers"):
        var at_world := location*Vector3(x,0,z)
        if verbove_grid:
            return verbove_grid.at(at_world.x,at_world.z)-location.origin.y
        return terrain.surface_height_at(at_world.x,at_world.z)-location.origin.y
    var cell := Vector2i(roundi(x*8.0),roundi(z*8.0))
    if not _terrain_cache.has(cell):
        var p := location * Vector3(cell.x/8.0,0,cell.y/8.0)
        var y := terrain.height_at(p.x,p.z)
        _terrain_cache[cell] = y-location.origin.y
    return _terrain_cache[cell]

func at(x: float,z: float,lift := 0.0) -> Vector3:
    return Vector3(x,grade(x,z)+lift,z)

# Sample contact shadows across long rendered faces as well as the corners.
func quad(key: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3) -> void:
    if far or key not in ["brick","plaster","lime","ceiling","parquet","concrete"]:
        super.quad(key,a,b,c,d,n)
        return
    var spacing := .192 if key in ["plaster","lime"] else .36
    var rows := maxi(1,ceili(a.distance_to(b)/spacing))
    var cols := maxi(1,ceili(a.distance_to(d)/spacing))
    for j in rows:
        var l := a.lerp(b,float(j)/rows)
        var r := d.lerp(c,float(j)/rows)
        var s := a.lerp(b,float(j+1)/rows)
        var t := d.lerp(c,float(j+1)/rows)
        for i in cols:
            var low := float(i)/cols
            var high := float(i+1)/cols
            super.quad(key,l.lerp(r,low),s.lerp(t,low),s.lerp(t,high),l.lerp(r,high),n)

func solid_box(label: String, key: String, pos: Vector3, size: Vector3, angles := Vector3.ZERO) -> void:
    box(key,pos,size,angles)
    if not far:
        solid(label,pos,size,angles)

func span(key: String, a: Vector3, b: Vector3, thick: float, tall: float, roll := 0.0) -> void:
    var axis := (b-a).normalized()
    if axis.is_zero_approx():
        return
    var before := Vector3.UP if absf(axis.y) < 0.985 else Vector3.BACK
    var side := axis.cross(before).normalized().rotated(axis,roll)
    var axes := Basis(axis,side.cross(axis),side)
    box(key,(a+b)*0.5,Vector3(a.distance_to(b),tall,thick),axes.get_euler())

func branch(key: String, a: Vector3, b: Vector3, bottom: float, tip: float, count := 7) -> void:
    var along := (b-a).normalized()
    if along.is_zero_approx():
        return
    var start := along.cross(Vector3.BACK if absf(along.y) > .9 else Vector3.UP).normalized()
    var last := start
    for j in range(1,count+1):
        var here := start.rotated(along,TAU*j/count)
        quad(key,a+last*bottom,a+here*bottom,b+here*tip,b+last*tip,last+here)
        last = here

func hand_off(label: String, distance: float, margin := 4.0) -> void:
    wash()
    var first := root.get_child_count()
    finish(label)
    for i in range(first,root.get_child_count()):
        var part := root.get_child(i) as MeshInstance3D
        part.visibility_range_end = distance
        part.visibility_range_end_margin = margin

func room_height(p: Vector2) -> float:
    return 0.0 if Rect2(Vector2.ZERO,plan.size).has_point(p) else grade(p.x,p.y)

func clear_route(p: Vector2, gap: float) -> bool:
    for i in range(1,plan.path.size()):
        if Geometry2D.get_closest_point_to_segment(p,plan.path[i-1],plan.path[i]).distance_to(p) < gap:
            return false
    for pose: Array in plan.poses:
        if (Vector2(pose[2],pose[3])*.01).distance_to(p) < gap:
            return false
    return true
