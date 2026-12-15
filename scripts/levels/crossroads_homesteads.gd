@tool
extends Node3D
## Level-specific architectural boundaries. No furniture or legacy prop library.
const LIVING_TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const VEGETATION_STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TIMBER = preload("res://assets/materials/shared/wood.tres")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const SHRUB = preload("res://scenes/nature/low_shrub.tscn")
const TERRACE = preload("res://scripts/architecture/residential_terrace.gd")
var land = PROFILE.new()
var fence_spans := 0
var gates := 0
var orchard_trees := 0
var rear_openings := 0
var damaged_spans := 0
var rng := RandomNumberGenerator.new()
var boundary_crown: ArrayMesh

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name() == "headless":
        return
    if has_node("Homesteads"):
        return
    rng.seed = 601211
    boundary_crown = LIVING_TREES.crown("shrub")
    var root := Node3D.new()
    root.name = "Homesteads"
    add_child(root)
    for i in range(PROFILE.HOMES.size()):
        _plot(root, PROFILE.HOMES[i], i)

func _plot(root: Node3D, site: Dictionary, i: int) -> void:
    var plot := Node3D.new()
    plot.name = str(site["name"])
    root.add_child(plot)
    var side := float(site["side"])
    var x := float(site["x"])
    var z := float(site["z"])
    var door: Vector2 = land.door_approach(site)
    var front: float = land.plot_front_x(site,i)
    var rear_gate: Vector2 = site.get("rear_gate",Vector2(x+side*(18.0+float(i%4)*0.8),z+2.8))
    var rear := rear_gate.x
    var half := float(site.get("yard_half",12.5+float(i%4)*0.55))
    var gate_half := 2.15
    var gate := door.y
    var rear_center := rear_gate.y
    var planks: Array[Transform3D] = []
    var rails: Array[Transform3D] = []
    var body := StaticBody3D.new()
    body.name = "FenceCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    plot.add_child(body)
    _fence(Vector2(front,z-half), Vector2(front,gate-gate_half), body, planks, rails, i)
    _fence(Vector2(front,gate+gate_half), Vector2(front,z+half), body, planks, rails, i)
    _fence(Vector2(rear,z-half), Vector2(rear,rear_center-2.5), body, planks, rails, i)
    _fence(Vector2(rear,rear_center+2.5), Vector2(rear,z+half), body, planks, rails, i)
    _fence(Vector2(front,z-half), Vector2(rear,z-half), body, planks, rails, i)
    _fence(Vector2(front,z+half), Vector2(rear,z+half), body, planks, rails, i)
    for g in [-1.0, 1.0]:
        var at := Vector2(front, gate + float(g) * (gate_half + 0.10))
        _post(at, Vector2(0,1), 1.46, rails)
    plot.set_meta("front_gate", Vector3(front, land.surface_height_at(front,gate), gate))
    plot.set_meta("rear_opening", Vector3(rear, land.surface_height_at(rear,rear_center), rear_center))
    gates += 1
    rear_openings += 1
    var wood := TIMBER.duplicate() as StandardMaterial3D
    var tints := [Color(0.73,0.65,0.53),Color(0.61,0.67,0.57),Color(0.79,0.73,0.61),Color(0.63,0.51,0.39)]
    wood.albedo_color = tints[i % tints.size()]
    wood.vertex_color_use_as_albedo = true
    _batch(plot, "WeatheredBoards", planks, wood)
    var frame := wood.duplicate() as StandardMaterial3D
    frame.albedo_color = wood.albedo_color.darkened(0.17)
    _batch(plot, "PostsAndRails", rails, frame)
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        if int(spec[0])==i:
            TERRACE.build(plot,land,i)
            break
    # Keep front yards and thresholds clear; tree silhouettes sit behind the homes.
    for j in range(2 if i % 3 != 0 else 1):
        var at := Vector2(x + side * (11.0 + float(j) * 2.0), z + (-1.0 if j == 0 else 1.0) * (6.6 + float(i % 2)))
        var tree := BARE.instantiate() as Node3D
        tree.name = "OldYardTree%d" % j
        tree.position = Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)
        tree.rotation.y = rng.randf_range(-PI,PI)
        tree.scale = Vector3.ONE * rng.randf_range(0.68,0.88)
        if land.terrace_wall_reserved(at,0.75) or land.terrace_access_reserved(at,0.85) or land.garden_swale_reserved(at,0.55):
            tree.free()
            continue
        VEGETATION_STYLE.apply(tree)
        plot.add_child(tree)
        orchard_trees += 1
        var shrub := MeshInstance3D.new()
        shrub.mesh = boundary_crown
        shrub.name = "BoundaryScrub%d" % j
        var scrub_at := at + Vector2(-side * 1.2, 1.1)
        if land.terrace_wall_reserved(scrub_at,0.50) or land.terrace_access_reserved(scrub_at,0.65) or land.garden_swale_reserved(scrub_at,0.35):
            shrub.free()
            continue
        shrub.position = Vector3(scrub_at.x,land.surface_height_at(scrub_at.x,scrub_at.y),scrub_at.y)
        VEGETATION_STYLE.apply(shrub)
        plot.add_child(shrub)

func _ground(p: Vector2) -> Vector3:
    return Vector3(p.x, land.surface_height_at(p.x,p.y), p.y)

func _box(center: Vector3, direction: Vector3, length: float, height: float, thickness: float) -> Transform3D:
    var along := direction.normalized()
    var across := along.cross(Vector3.UP).normalized()
    var up := across.cross(along).normalized()
    return Transform3D(Basis(along * length, up * height, across * thickness),center)

func _post(at: Vector2, tangent: Vector2, height: float, dest: Array[Transform3D]) -> void:
    dest.append(_box(_ground(at)+Vector3.UP*(height*0.5-0.04),Vector3(tangent.x,0,tangent.y),0.13,height+0.08,0.13))

func _fence(a: Vector2, b: Vector2, body: StaticBody3D, planks: Array[Transform3D], rails: Array[Transform3D], style: int) -> void:
    var length := a.distance_to(b)
    if length < 0.3:
        return
    var tangent := (b-a).normalized()
    var pieces := maxi(1,ceili(length/2.45))
    for i in range(pieces):
        var start := a.lerp(b,float(i)/float(pieces))
        var finish := a.lerp(b,float(i+1)/float(pieces))
        _post(start,tangent,1.30,rails)
        if i == pieces-1:
            _post(finish,tangent,1.30,rails)
        var first := _ground(start)
        var last := _ground(finish)
        var direction := last-first
        var center := (first+last)*0.5
        # Continuous rails remain even where age has removed individual planks.
        for y in [0.35,0.93]:
            rails.append(_box(center+Vector3.UP*float(y),direction,direction.length(),0.09,0.09))
        var damaged := (style==8 or style==4 or style==11) and i%5==2
        if damaged:
            damaged_spans += 1
        var boards := maxi(2,floori(start.distance_to(finish)/0.19))
        for j in range(boards):
            if (j+style*3+i*7)%41 == 0 or (damaged and j%3==1):
                continue
            var at := start.lerp(finish,(float(j)+0.5)/float(boards))
            var h := rng.randf_range(1.03,1.23)
            if damaged and j%3==0:
                h *= 0.78
            planks.append(_box(_ground(at)+Vector3.UP*(h*0.5+0.05),Vector3(tangent.x,0,tangent.y),0.135,h,0.045))
        var shape := BoxShape3D.new()
        shape.size = Vector3(direction.length(),1.23,0.12)
        var hit := CollisionShape3D.new()
        hit.shape = shape
        var unit := _box(center+Vector3.UP*0.60,direction,1.0,1.0,1.0)
        hit.transform = unit
        body.add_child(hit)
        fence_spans += 1

func _batch(parent: Node3D, label: String, items: Array[Transform3D], mat: Material) -> void:
    if items.is_empty():
        return
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    mesh.material = mat
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.use_colors = true
    mm.instance_count = items.size()
    for i in range(items.size()):
        mm.set_instance_transform(i,items[i])
        # Independent deterministic finish: does not advance the layout RNG.
        var at := items[i].origin
        var weather := 0.76+0.24*absf(sin(at.x*13.17+at.z*8.31+at.y*3.12))
        var damp := 0.94 if at.y-land.surface_height_at(at.x,at.z)<0.65 else 1.0
        mm.set_instance_color(i,Color(weather*damp,weather*damp,weather*damp*0.98))
    var multimesh_node := MultiMeshInstance3D.new()
    multimesh_node.name = label
    multimesh_node.multimesh = mm
    multimesh_node.visibility_range_end = 260.0
    parent.add_child(multimesh_node)
