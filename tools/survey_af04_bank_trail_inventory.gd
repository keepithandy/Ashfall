extends SceneTree
## AF04 ROUTES-01.4.6. Read-only live footbridge geometry and collision survey.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_bank_trail_inventory"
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
        push_error("Bank trail audit: world initialization timed out")
        quit(1)
        return
    for i in range(5):
        await physics_frame
    var trail := level.find_child("ContinuousEastBankTrail",true,false) as MeshInstance3D
    if trail == null or trail.mesh == null:
        push_error("Missing live creek-bank trail mesh")
        quit(1)
        return
    var land = PROFILE.new()
    var path: Array = land.creek_bank_trail()
    if path.size()<2 or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var csv := FileAccess.open(OUT+"/trail_samples.csv",FileAccess.WRITE)
    var report := FileAccess.open(OUT+"/trail_summary.json",FileAccess.WRITE)
    if csv == null or report == null:
        quit(1)
        return
    csv.store_line("segment,x_m,z_m,ground_y_m,collision_y_m,grade_pct,flag")
    var space := level.get_world_3d().direct_space_state
    var gaps := 0
    var max_grade := 0.0
    var length := 0.0
    var samples := 0
    var previous: Variant = null
    for i in range(path.size()-1):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i+1]
        var distance := a.distance_to(b)
        length += distance
        var steps := maxi(1,ceili(distance))
        for j in range(steps+1):
            if i>0 and j==0:
                continue
            var at := a.lerp(b,float(j)/steps)
            var ground: float = land.surface_height_at(at.x,at.y)
            var origin := Vector3(at.x,ground+10.0,at.y)
            var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*25.0,1))
            var y: Variant = hit.get("position",Vector3.ZERO).y if not hit.is_empty() else null
            var grade := 0.0
            if y != null and previous != null:
                var prev: Vector3 = previous
                var dist := at.distance_to(Vector2(prev.x,prev.z))
                if dist>0.001:
                    grade = absf(float(y)-prev.y)/dist*100.0
            var flag := ""
            if y == null:
                gaps += 1
                flag = "no_collision"
                previous = null
            else:
                previous = Vector3(at.x,float(y),at.y)
                max_grade = maxf(max_grade,grade)
                if grade>12.0:
                    flag = "grade_review"
            csv.store_line("%s,%s,%s,%s,%s,%s,%s" % [i,at.x,at.y,ground,y,grade,flag])
            samples += 1
    var junctions: Array = []
    var targets := {"footbridge":Vector2(land.creek_x(PROFILE.CREEK_BRIDGE_Z),PROFILE.CREEK_BRIDGE_Z),"farm_approach":Vector2(land.creek_x(PROFILE.FARM_CROSSING_Z)+15.5,PROFILE.FARM_CROSSING_Z)}
    for label in targets:
        var target: Vector2 = targets[label]
        var nearest := INF
        var closest := Vector2.ZERO
        for i in range(path.size()-1):
            var a: Vector2 = path[i]
            var b: Vector2 = path[i+1]
            var point := Geometry2D.get_closest_point_to_segment(target,a,b)
            if target.distance_to(point)<nearest:
                nearest = target.distance_to(point)
                closest = point
        junctions.append({"target":label,"distance_m":nearest,"closest_xz":[closest.x,closest.y],"target_xz":[target.x,target.y]})
    csv.close()
    report.store_string(JSON.stringify({"schema":"af04-bank-trail-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"length_m":length,"samples":samples,"missing_collision_samples":gaps,"maximum_sampled_grade_pct":max_grade,"grade_review_threshold_pct":12.0,"junction_proximity":junctions,"status":"Live collision sampling and authored path proximity only; controller traversal and visual continuity remain unverified"}, "\t"))
    report.close()
    print("AF04_BANK_TRAIL_SURVEY: ",ProjectSettings.globalize_path(OUT))
    quit(1 if gaps>0 else 0)
