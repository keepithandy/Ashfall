extends SceneTree
## AF04 ROUTES-01.4.7. Read-only live footbridge geometry and collision survey.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_water_inventory"
const HEIGHT_TOLERANCE := 0.04
const APPROACH_WINDOW := 2.0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var grass := level.get_node_or_null("AshfallGrassCoverage")
    if grass != null:
        grass.set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play or not bool(level.get_meta("construction_ready",false)):
        push_error("Water audit: world initialization timed out")
        quit(1)
        return
    for i in range(5):
        await physics_frame
    var land = PROFILE.new()
    var space := level.get_world_3d().direct_space_state
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var csv := FileAccess.open(OUT+"/water_depth_samples.csv",FileAccess.WRITE)
    var report := FileAccess.open(OUT+"/water_summary.json",FileAccess.WRITE)
    if csv == null or report == null:
        quit(1)
        return
    csv.store_line("z_m,x_m,offset_m,water_y_m,profile_bed_y_m,collision_bed_y_m,signed_depth_m,clearance_probe_blocked,review")
    # A screening probe only. Actual movement and water rules need controller runs.
    var probe := SphereShape3D.new()
    probe.radius = 0.35
    var shape_query := PhysicsShapeQueryParameters3D.new()
    shape_query.shape = probe
    shape_query.collision_mask = 1
    var reach := int(PROFILE.CREEK_REACH_FULL)
    var samples := 0
    var missing := 0
    var wet := 0
    var blocked := 0
    var deepest := 0.0
    var max_profile_delta := 0.0
    for z in range(-reach,reach+1,5):
        var center: float = land.creek_x(z)
        var water: float = land.creek_water_y(z)
        var left: float = land.creek_flood_width(z,-1.0)
        var right: float = land.creek_flood_width(z,1.0)
        for offset in range(-ceili(left)-2,ceili(right)+3):
            var x := center+float(offset)
            var ground: float = land.surface_height_at(x,z)
            if not is_finite(ground) or not is_finite(water):
                push_error("Water audit: nonfinite profile")
                quit(1)
                return
            # Start below bridge decks to sample the bed rather than the crossing.
            var origin := Vector3(x,minf(water+0.05,ground+2.0),z)
            var query := PhysicsRayQueryParameters3D.create(origin,Vector3(x,minf(water,ground)-15.0,z),1)
            var hit := space.intersect_ray(query)
            var bed: Variant = null
            var depth: Variant = null
            var obstructed := false
            var flag := ""
            if hit.is_empty():
                missing += 1
                flag = "bed_collision_missing"
            else:
                bed = hit.position.y
                depth = water-float(bed)
                if float(depth)>0.0:
                    wet += 1
                    deepest = maxf(deepest,float(depth))
                max_profile_delta = maxf(max_profile_delta,absf(float(bed)-ground))
                shape_query.transform = Transform3D(Basis.IDENTITY,Vector3(x,float(bed)+0.36,z))
                obstructed = not space.intersect_shape(shape_query,1).is_empty()
                if obstructed:
                    blocked += 1
                    flag = "clearance_review"
            csv.store_line("%s,%s,%s,%s,%s,%s,%s,%s,%s" % [z,x,offset,water,ground,bed,depth,obstructed,flag])
            samples += 1
    csv.close()
    report.store_string(JSON.stringify({"schema":"af04-water-depth-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"station_spacing_m":5,"offset_spacing_m":1,"probe_radius_m":0.35,"samples":samples,"wet_samples":wet,"missing_bed_hits":missing,"blocked_probe_samples":blocked,"maximum_sampled_depth_m":deepest,"maximum_profile_collision_delta_m":max_profile_delta,"status":"Water surface from authored profile; collision sampled live. Probe is a screening heuristic. Actual swimming, wading and bidirectional controller traversal remain unverified."},"\t"))
    report.close()
    print("AF04_WATER_SURVEY: ",ProjectSettings.globalize_path(OUT))
    quit(1 if missing>0 else 0)
