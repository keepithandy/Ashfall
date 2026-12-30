extends SceneTree
## Standalone and map checks. Pass -- --library=res://ashfall_clutter/
## in a blank project for the standalone tests only.
const KEYS := ["pantry_spill","kitchen_step","wash_day","fallen_chair","rain_barrel","bin_spill",
    "garden_pots","apple_crate","milk_round","field_tools","broken_hurdle","roof_sheets",
    "tool_chest","fuel_stain","brick_fall","stove_ash","newspapers","bottle_cache",
    "cold_fire","birch_fall","leaf_drift","rotting_logs","flood_line","bank_stones",
    "crate_stack","kitchen_cabinet","drum_dump","brush_heap",
    "paper_trail","pottery_scatter","gutter_leaves","mossy_rubble"]
var passed := 0
var failed := 0

func _initialize() -> void:
    call_deferred("_run")

func check(test: bool,label: String) -> void:
    if test:
        passed += 1
    else:
        failed += 1
        push_error(label)

func _run() -> void:
    var folder := "res://scenes/props/ground_clutter/"
    var standalone := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--library="):
            folder = arg.trim_prefix("--library=")
            standalone = true
    var scene := Node3D.new()
    root.add_child(scene)
    for key in KEYS:
        var model := load(folder.path_join(key+".scn")) as PackedScene
        check(model!=null,key+" packed scene")
        if model==null:
            continue
        var a = model.instantiate()
        var b = model.instantiate()
        scene.add_child(a)
        scene.add_child(b)
        check(a.transform.is_equal_approx(Transform3D.IDENTITY),key+" floor pivot")
        check(a.get_meta("objects")>=4 and a.get_meta("radius")<1.6,key+" group bounds")
        check(a.find_children("*","CollisionObject3D",true,false).is_empty(),key+" no gameplay collision")
        check(a.find_children("*","Area3D",true,false).is_empty(),key+" no gameplay triggers")
        check(a.has_node("GroundMarks") and a.has_node("Windblown") and a.has_node("Regrowth"),
            key+" separable details")
        var shared := true
        var contact := INF
        var count := 0
        for part in a.get_children():
            var peer = b.get_node(NodePath(part.name))
            shared = shared and part.mesh==peer.mesh and part.material_override!=peer.material_override
            if part.name not in [&"GroundMarks",&"Windblown",&"Regrowth"]:
                count += 1
                for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
                    contact = minf(contact,(part.transform*v).y)
        check(shared,key+" shared mesh and independent materials")
        check(count>=1 and absf(contact)<.041,key+" grounded visible objects")
        b.rotation.y = .67
        b.position = Vector3(-4.,.2,5.)
        b.dampness = .78
        b.wear_pattern = 62
        b.weathering = .94
        b.low_growth = false
        b.ground_marks = false
        b.loose_litter = false
        check(a.get_node("Windblown").visible and not b.get_node("Windblown").visible,key+" litter switch")
        check(a.get_node("Regrowth").visible and not b.get_node("Regrowth").visible,key+" foliage switch")
        check(a.get_node("GroundMarks").visible and not b.get_node("GroundMarks").visible,key+" contact switch")
        var aa: Vector4 = a.get_node("Windblown").material_override.get_shader_parameter(&"finish")
        var bb: Vector4 = b.get_node("Windblown").material_override.get_shader_parameter(&"finish")
        check(aa.is_equal_approx(Vector4(0,.68,.36,0)) and bb.is_equal_approx(Vector4(62,.94,.78,0)),
            key+" isolated patina")
        a.free()
        b.free()
    scene.free()
    print("CLUTTER LIBRARY ",KEYS.size()," models • ",passed," passed • ",failed," failed")
    if not standalone:
        await test_map()
    print("GROUND CLUTTER ",passed," passed • ",failed," failed")
    quit(1 if failed else 0)

func test_map() -> void:
    var placed := load("res://scenes/levels/verbove_clutter.scn") as PackedScene
    if not placed:
        check(false,"Verbove clutter layer")
        return
    var layer = placed.instantiate()
    root.add_child(layer)
    layer.set_process(false)
    var land = load("res://scripts/verbove/land.gd").new()
    var roads = load("res://scripts/terrain/verbove_streets.gd")
    var barns = load("res://scripts/terrain/verbove_farmsteads.gd")
    var parcels = load("res://scripts/terrain/verbove_cropland.gd")
    var models := {}
    var meters := {}
    var seen := {}
    var groups := 0
    var pressed := true
    var ground := true
    var clear := true
    var coverage := {}
    var count := 0
    var signatures := {}
    var bounds := Rect2(Vector2.ZERO,Vector2.ZERO)
    for k in KEYS:
        var instance = layer.catalogue[k].instantiate()
        meters[k] = instance.get_meta("radius")
        models[k] = instance.get_meta("objects")
        instance.free()
    for slot in layer.cells:
        for entry: Array in layer.cells[slot]:
            var pose: Transform3D = entry[1]
            var radius: float = meters[entry[0]]*pose.basis.get_scale().x
            var p := Vector2(pose.origin.x,pose.origin.z)
            var height: float = land.ground(p.x,p.y)
            var pixel := Vector2i(((p+Vector2(700.,750.))*2.).floor())
            pressed = pressed and layer.footprint.get_pixelv(pixel).r>.89
            ground = ground and absf(pose.origin.y-height)<.004 and pose.basis.y.normalized().y>=.987
            ground = ground and height>land.creek_water_y(p.y)+.215
            clear = clear and not roads.reserved(p,radius) and not barns.reserved(p,radius)
            clear = clear and not parcels.access_reserved(p,radius) and roads.bridge(p).is_empty()
            for box in roads._spatial.get(Vector2i((p/roads.INDEX_STEP).floor()),[]):
                if box[4]==2 and roads.contains(box,p,radius):
                    clear = false
            if not coverage.has(entry[7]):
                coverage[entry[7]] = {}
            coverage[entry[7]][entry[8]] = true
            seen[entry[0]] = true
            bounds = bounds.expand(p)
            count += models[entry[0]]
            groups += 1
            signatures[p] = entry[0]
    check(seen.size()==KEYS.size(),"all groups represented")
    check(count==layer.get_meta("objects") and groups==layer.get_meta("groups"),"placement counts")
    check(pressed,"grass pressed under every cluster")
    check(ground and layer.get_meta("error")<=.0161,"slope fit and water line")
    check(clear,"roads, bridges, access lanes and barn thresholds clear")
    check(coverage.yard.size()==60 and coverage.field.size()==40,"all gardens and fields")
    check(coverage.verge.size()==67 and coverage.shed.size()==8 and coverage.barn.size()==4,"roads and farms")
    check(coverage.public.size()==11,"all public sites")
    check(bounds.size.x>1320. and bounds.size.y>1420. and signatures.size()==groups,"map extent and unique positions")
    var origin := Vector3(73.,9.,34.)
    layer.refresh(origin)
    var initial: Array = layer.active.keys()
    check(initial.size()>0 and initial.size()<=25,"bounded stream at spawn")
    var draws := 0
    var copies := 0
    for batch in layer.find_children("*","MultiMeshInstance3D",true,false):
        var mesh: MultiMesh = batch.multimesh
        draws += 1
        copies += mesh.instance_count
    check(draws>0 and copies>draws,"map uses instanced drawing")
    layer.refresh(Vector3(-410,6,322))
    await process_frame
    check(not layer.active.is_empty() and not layer.active.has(initial.front()),"stream moves to farms")
    layer.refresh(Vector3(0,350,0))
    await process_frame
    check(layer.active.is_empty() and layer.get_child_count()==0,"overhead culling")
    layer.refresh(origin)
    check(initial==layer.active.keys(),"stable on revisiting")
    print("VERBOVE CLUTTER ",groups," groups, ",count," objects • ",draws," batches for ",copies," parts at spawn")
    layer.free()
