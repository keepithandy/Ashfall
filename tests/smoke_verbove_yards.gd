extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_verbove_yards.gd -- --verbove
## Verify the actual installed world, not just the offline placement list.
const Survey = preload("res://tools/verbove/traffic_survey.gd")
const Sites = preload("res://tools/verbove/yard_sites.gd")
const Farms = preload("res://scripts/terrain/verbove_farmsteads.gd")
const Roads = Survey.Roads
const LAYER := "res://scenes/levels/verbove_yards.scn"
const COVER := "res://scenes/terrain/verbove_yard_cover.res"
var survey := Survey.new()
var world: Node3D
var space: PhysicsDirectSpaceState3D
var errors := {}
var solids := 0
var placements := 0
var contacts := 0
var models := {}
var mounts := {}

func _initialize() -> void:
    for flag in ["ASHFALL_HEADLESS_ACCEPTANCE", "ASHFALL_EPHEMERAL_PROFILE", "ASHFALL_DISABLE_THREAT", "ASHFALL_AUDIO_NO_PACK"]:
        OS.set_environment(flag, "1")
    run.call_deferred()

func check(ok: bool, note: String) -> void:
    if ok or errors.has(note):
        return
    errors[note] = true
    print("FAIL ", note)

func run() -> void:
    create_timer(180.).timeout.connect(func(): push_error("Yard test stalled"); quit(2))
    world = load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene = world
    while not world.has_meta("play_ready"):
        await process_frame
    for i in 4:
        await physics_frame
    space = world.get_world_3d().direct_space_state
    var layer := world.get_node_or_null("OutdoorYards")
    if not layer:
        print("FAIL OutdoorYards missing")
        quit(1)
        return
    check(layer.scene_file_path == LAYER, "Wrong scene")
    check(world.get_node("GroundClutter").footprint.resource_path == COVER, "Grass cover not bound")
    for node in layer.find_children("*", "", true, false):
        check(node.get_script() == null and node.get_groups().is_empty(), "Active node " + str(node.name))
        check(node.get_class() in ["Node3D", "MeshInstance3D", "StaticBody3D", "CollisionShape3D"], "Unexpected node " + str(node.name))
        if node is StaticBody3D:
            check(not node.input_ray_pickable and node.collision_mask == 0, "Interactive body")
    for id: String in Sites.OUTDOORS:
        check(ResourceLoader.exists("res://scenes/props/" + id + ".tscn"), "Missing Studio original " + id)
        var index := 0
        for site: Array in Sites.OUTDOORS[id].sites:
            index += 1
            var label := "%s%02d" % [id.to_pascal_case(), index]
            var node := layer.get_node_or_null(label) as Node3D
            check(node != null, "Missing " + label)
            if node == null:
                continue
            placements += 1
            check(node.get_meta("studio")[0] == id and node.get_meta("place") == site[0], "Wrong source " + label)
            check(Vector2(node.position.x, node.position.z).distance_to(Vector2(site[1], site[2])) < .001, "Moved " + label)
            var mount: String = node.get_meta("mount")
            mounts[mount] = mounts.get(mount, 0) + 1
            check(mount == (site[4] if site.size() > 4 else "ground"), "Wrong mount " + label)
            if site.size() > 4:
                check(absf(node.position.y - site[5]) < .001, "Wrong height " + label)
            var form: MeshInstance3D = node.get_node("Form")
            check(form.mesh.get_surface_count() == 1 and form.visibility_range_end > 0., "Missing batch " + label)
            check(models.get(id, form.mesh) == form.mesh, "Unshared mesh " + label)
            models[id] = form.mesh
            examine(node, form.mesh, mount)
            var body := node.get_node_or_null("Structure")
            if body:
                for part in body.get_children():
                    check_shape(part, label)
    check(layer.get_child_count() == placements and models.size() == 50, "Incomplete exterior collection")
    print("YARDS ", placements, " placements, ", models.size(), " meshes, ", solids, " shapes, ", contacts, " ground contacts. ", mounts, ". Errors ", errors.size())
    world.queue_free()
    for i in 5:
        await process_frame
    quit(0 if errors.is_empty() else 1)

func examine(node: Node3D, mesh: Mesh, mount: String) -> void:
    var label := str(node.name)
    var land := survey.land
    var box := mesh.get_aabb()
    if mount == "ground":
        var max_gap := -INF
        var min_gap := INF
        for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            if v.y > .0005:
                continue
            var at := node.to_global(v)
            var gap := at.y - land.ground(at.x, at.z)
            max_gap = maxf(max_gap, gap)
            min_gap = minf(min_gap, gap)
            contacts += 1
        check(max_gap < .002 and min_gap > -.139, "Unseated " + label)
    elif mount == "riverbed":
        var top := node.position.y + .721
        var depth := top - land.creek_water_y(node.position.z)
        check(depth > .1 and depth < .45, "Landing height " + label)
        for x in [-.693, .693]:
            for z in [-.949, .949]:
                var at := node.to_global(Vector3(x, -.4, z))
                check(at.y < land.ground(at.x, at.z), "Floating platform " + label)
            var bank := node.to_global(Vector3(x, .721, -1.249))
            check(absf(bank.y - land.ground(bank.x,bank.z)) < .16, "Detached platform " + label)
    elif mount == "beach":
        var level := node.position.y - land.creek_water_y(node.position.z)
        check(level > -.03 and level < .10, "Punt waterline " + label)
    elif mount == "pile":
        check(node.position.y + box.size.y < land.surface_height_at(node.position.x, node.position.z) - .6, "Gauge in deck " + label)
    if mount != "ground":
        check(mount in ["roof", "pile", "beach", "riverbed", "wall", "counter"], "Unknown mount " + label)
        return
    for x in [box.position.x, box.get_center().x, box.end.x]:
        for z in [box.position.z, box.get_center().z, box.end.z]:
            var at := node.to_global(Vector3(x, 0., z))
            var p := Vector2(at.x, at.z)
            check(not Roads.reserved(p, .23), "Road or shoulder " + label)
            check(not Farms.reserved(p, .13), "Farm entrance " + label)
            check(not Roads.Fields.access_reserved(p, .23), "Field entrance " + label)
            for lane in Roads.ACCESS:
                var q := Geometry2D.get_closest_point_to_segment(p, Vector2(lane[0], lane[1]), Vector2(lane[2], lane[3]))
                check(p.distance_to(q) > lane[4]+.15, "Public access " + label)
            check(not land.refuge(at), "Refuge " + label)

func check_shape(part: CollisionShape3D, label: String) -> void:
    solids += 1
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = part.shape
    query.transform = part.global_transform
    query.collision_mask = 1
    query.exclude = [part.get_parent().get_rid()]
    for hit in space.intersect_shape(query, 16):
        if world.get_node("Terrain").is_ancestor_of(hit.collider):
            continue
        check(false, "Overlap %s with %s" % [label, hit.collider.get_path()])
