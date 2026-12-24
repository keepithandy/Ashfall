extends SceneTree
## AF04 ROUTES-01.4.5. Read-only live footbridge geometry and collision survey.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_farm_crossing_inventory"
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
        push_error("Farm crossing audit: world initialization timed out")
        quit(1)
        return
    for i in range(5):
        await physics_frame
    var bridge := level.find_child("AgriculturalCreekCrossing",true,false) as Node3D
    if bridge == null:
        push_error("Farm crossing audit: missing AgriculturalCreekCrossing")
        quit(1)
        return
    var deck := bridge.get_node_or_null("FarmCrossingDeckAndRamps") as MeshInstance3D
    if deck == null or deck.mesh == null:
        push_error("Farm crossing audit: missing walkable deck mesh")
        quit(1)
        return
    var faces := deck.mesh.get_faces()
    if faces.is_empty() or faces.size()%3 != 0:
        push_error("Farm crossing audit: invalid deck triangles")
        quit(1)
        return
    var world_faces := PackedVector3Array()
    for vertex in faces:
        world_faces.append(deck.global_transform * vertex)
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var csv := FileAccess.open(OUT+"/crossing_samples.csv",FileAccess.WRITE)
    var report := FileAccess.open(OUT+"/crossing_summary.json",FileAccess.WRITE)
    if csv == null or report == null:
        quit(1)
        return
    csv.store_line("x_m,z_m,offset_m,deck_y_m,collision_y_m,deck_hit,height_delta_m,flag")
    var land = PROFILE.new()
    var z: float = PROFILE.FARM_CROSSING_Z
    var x: float = land.creek_x(z)
    var span: float = PROFILE.FARM_CROSSING_HALF_RAMP
    var space := level.get_world_3d().direct_space_state
    var missing := 0
    var mismatches := 0
    var max_delta := 0.0
    var samples := 0
    var approaches: Array = []
    var center_heights: Array = []
    var max_grade := 0.0
    var min_underdeck_clearance := INF
    var previous_center: Variant = null
    for station in range(-ceili((span+APPROACH_WINDOW)*4.0),ceili((span+APPROACH_WINDOW)*4.0)+1):
        var dx := float(station)*0.25
        for offset in [-1.4,0.0,1.4]:
            var at := Vector3(x+dx,deck.global_position.y+20.0,z+float(offset))
            var query := PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*50.0,1)
            var hit := space.intersect_ray(query)
            var mesh_y: Variant = null
            for t in range(0,world_faces.size(),3):
                var point: Variant = Geometry3D.ray_intersects_triangle(at,Vector3.DOWN,world_faces[t],world_faces[t+1],world_faces[t+2])
                if point != null and (mesh_y == null or point.y > mesh_y):
                    mesh_y = point.y
            var hit_y: Variant = hit.get("position",Vector3.ZERO).y if not hit.is_empty() else null
            var collider: Object = hit.get("collider")
            var on_deck := collider is Node and (collider == deck or (bridge.get_node_or_null("FarmCrossingCollision") == collider))
            var flag := ""
            var delta: Variant = null
            if mesh_y != null:
                if not on_deck:
                    missing += 1
                    flag = "deck_collision_missing_or_occluded"
                if hit_y != null:
                    delta = absf(float(hit_y)-float(mesh_y))
                    max_delta = maxf(max_delta,float(delta))
                    if float(delta)>HEIGHT_TOLERANCE:
                        mismatches += 1
                        flag += "|height_mismatch"
            elif absf(dx)>=span:
                if float(offset)==0.0:
                    approaches.append({"x_m":x+dx,"collision_y_m":hit_y})
                if hit.is_empty():
                    flag = "approach_no_surface"
            if float(offset)==0.0:
                center_heights.append(hit_y)
                if mesh_y != null:
                    if previous_center != null:
                        max_grade = maxf(max_grade,absf(float(mesh_y)-float(previous_center))/0.25)
                    if absf(dx)<=float(PROFILE.FARM_CROSSING_HALF_DECK):
                        min_underdeck_clearance = minf(min_underdeck_clearance,float(mesh_y)-0.37-land.creek_water_y(z))
                previous_center = mesh_y
            samples += 1
            csv.store_line("%s,%s,%s,%s,%s,%s,%s,%s" % [x+dx,z+float(offset),offset,mesh_y,hit_y,on_deck,delta,flag])
    csv.close()
    report.store_string(JSON.stringify({"schema":"af04-farm-crossing-v1","samples":samples,"deck_triangles":world_faces.size()/3,"half_span_m":span,"half_deck_m":PROFILE.FARM_CROSSING_HALF_DECK,"half_width_m":PROFILE.FARM_CROSSING_HALF_WIDTH,"station_spacing_m":0.25,"offsets_m":[-1.4,0.0,1.4],"height_tolerance_m":HEIGHT_TOLERANCE,"missing_or_occluded_deck_hits":missing,"height_mismatches":mismatches,"maximum_height_difference_m":max_delta,"maximum_center_grade_pct":max_grade*100.0,"minimum_slab_underdeck_clearance_m":min_underdeck_clearance if is_finite(min_underdeck_clearance) else null,"approach_center_samples":approaches,"center_collision_heights_m":center_heights,"status":"live ray survey; controller traversal and visual review remain separate"}, "\t"))
    report.close()
    print("AF04_FARM_CROSSING_SURVEY: samples=",samples," missing=",missing," mismatches=",mismatches," output=",ProjectSettings.globalize_path(OUT))
    quit(1 if missing>0 or mismatches>0 else 0)
