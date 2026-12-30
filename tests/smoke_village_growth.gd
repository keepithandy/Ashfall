extends SceneTree
## Validate what the baked plots actually instantiate. Exercise both the
## player collision shapes and the patrol's baked view of each tree.
const World = preload("res://scenes/levels/crossroads.tscn")
const Terrain = preload("res://scripts/terrain/crossroads_terrain.gd")
const Plans = preload("res://tools/art/reclamation/village/plans.gd")
const Layouts = preload("res://tools/art/household/layouts.gd")
const Guide = preload("res://scripts/levels/reclamation/guide.gd")
const Garden = preload("res://scripts/levels/reclamation/garden.gd")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
var land := Land.new()
var shared := {}
var issues := PackedStringArray()
var counts := {"plots":0,"trees":0,"inside":0,"grass":0,"shrubs":0,"understory":0,"vines":0}
var minimum := {"trees":999,"grass":99999,"shrubs":99999,"understory":99999,"vines":999999}
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool,what: String) -> void:
    if not ok:
        issues.append(what)
        push_error(what)

func _run() -> void:
    var level := Node3D.new()
    root.add_child(level)
    level.add_child(Terrain.new())
    var scene := World.instantiate()
    var houses := scene.get_node("Houses")
    scene.remove_child(houses)
    scene.free()
    level.add_child(houses)
    await physics_frame
    await physics_frame
    space = level.get_world_3d().direct_space_state
    var sites := Plans.load_sites()
    for id: String in sites:
        _garden(houses.get_node(id),sites[id])
    _check(shared.size()==17 and counts.plots==26,"Missing gardens or unused donors")
    for id: String in ["C07","N04","S04","C05"]:
        _check(not houses.has_node(id+"/Garden"),id+" duplicated planting")
    print("GARDENS ",JSON.stringify(counts)," min ",JSON.stringify(minimum)," models=",shared.size()," errors=",issues.size())
    level.queue_free()
    await process_frame
    await physics_frame
    quit(0 if issues.is_empty() else 1)

func _stock(scene: PackedScene) -> String:
    var path := scene.resource_path
    _check(path.begins_with(Layouts.YARD) and shared.get(path,scene)==scene,path+" unshared model")
    shared[path] = scene
    return path.get_file().get_basename()

func _garden(house: Node3D,site: Dictionary) -> void:
    var garden := house.get_node("Garden") as Garden
    var id: String = site.id
    var layer := {}
    var inside := 0
    counts.plots += 1
    _check(garden.plants.size()==garden.transforms.size(),id+" incomplete understory")
    for i in garden.plants.size():
        var bank: PackedFloat32Array = garden.transforms[i]
        var name := _stock(garden.plants[i])
        _check(bank.size()>0 and bank.size()%12==0,id+" empty planting "+name)
        layer[name] = bank.size()/12
    var active := 0
    for batch in garden.get_children():
        if batch is MultiMeshInstance3D:
            var mesh := (batch as MultiMeshInstance3D).multimesh
            _check(mesh!=null and mesh.mesh==batch.prototype and mesh.instance_count*12==batch.placements.size(),id+" bad batch")
            active += 1
    _check(active>=layer.size(),id+" missing foliage layer")
    var canopy: ShaderMaterial
    var guide := Guide.new()
    guide._configure(house,0)
    var points := PackedVector2Array()
    for i in garden.trees.size():
        var tree := garden.get_node("Tree%02d"%i) as StaticBody3D
        var species := _stock(garden.trees[i])
        var label := id+" "+species
        layer[species] = 1
        for part in tree.get_children():
            if part is MeshInstance3D:
                if not canopy:
                    canopy = part.material_override as ShaderMaterial
                _check(canopy and part.material_override==canopy,label+" missing garden wall boundary")
        var stem := tree.get_node("Stem00") as CollisionShape3D
        var at := tree.global_position
        var p := Vector2(tree.position.x,tree.position.z)
        var room := Rect2(Vector2.ZERO,site.size).has_point(p)
        if room:
            inside += 1
            _check(site.rank==4 and Geometry2D.is_point_in_polygon(p,site.exposure),label+" inside a roof")
        else:
            _check(absf(at.y+.031-land.surface_height_at(at.x,at.z))<.009,label+" displaced from grade")
        for other in points:
            _check(other.distance_to(p)>.41,label+" doubled trunk")
        points.append(p)
        var q := stem.global_position
        var across := stem.global_basis.x*.353
        var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q-across,q+across,1))
        _check(hit.get("collider")==tree,label+" no stem contact")
        _check(not guide._free(guide._id(p)),label+" patrol cell open")
    if canopy:
        var axes: Vector4 = canopy.get_shader_parameter("house_axes")
        var center: Vector3 = house.to_local(canopy.get_shader_parameter("roof_centre"))
        var right := house.global_basis.x.normalized()
        _check(Vector2(axes.x,axes.y).distance_to(Vector2(right.x,right.z))<.001,id+" canopy angle")
        _check(Vector2(axes.z,axes.w).distance_to(site.size*.5)<.001 and
            Vector2(center.x,center.z).distance_to(site.size*.5)<.001,id+" canopy extent")
    _check((inside>=2 if site.rank==4 else inside==0),id+" wrong room planting")
    for key in site.yard:
        _check(layer.has(key),id+" missing palette "+key)
    var grass: int = layer.bent_grass+layer.clover+layer.rye
    var understory: int = layer.fern+layer.burdock+layer.nettles+layer.wild_carrot
    var shrubs: int = house.get_node("ScrubLeaves").placements.size()/12
    var ivy: Mesh = house.get_node("GroundIvy").mesh
    var vines := ivy.get_faces().size()/3
    var total := {"trees":points.size(),"inside":inside,"grass":grass,"shrubs":shrubs,"understory":understory,"vines":vines}
    for key: String in total:
        counts[key] += total[key]
        if minimum.has(key):
            minimum[key] = mini(minimum[key],total[key])
    print("YARD ",id," ",JSON.stringify(total))
    # The lightest of the three original gardens has 3,656 grass or
    # clover clumps, 240 scrub sprays and 7,716 ivy triangles.
    _check(grass>=3656 and understory>=510 and shrubs>=240 and vines>=7716 and points.size()>=4,id+" thin cover")
    var door: Vector2 = house.guidance.entry
    guide._route(site.path.front()+Vector2.DOWN*.5,door+Vector2.UP*.994)
    _check(not guide.path.is_empty() and not guide.stopped,id+" blocked patrol entrance")
