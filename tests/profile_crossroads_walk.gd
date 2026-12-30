extends "res://tests/smoke_crossroads.gd"
## Frame timing with the normal player controller and shipped lighting.
## ASHFALL_WALK_PROFILE names the JSON receipt.
const SURVEY = preload("res://scripts/diagnostics/performance_survey.gd")
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")

var last_frame := 0
var frame_ms: Array[float] = []
var draw_calls: Array[float] = []
var primitives: Array[float] = []
var recording := false
var coverage: Node
var process_ms: Array[float] = []
var physics_ms: Array[float] = []

func _run() -> void:
    var output := OS.get_environment("ASHFALL_WALK_PROFILE")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        push_error("Walk timing requires a renderer and ASHFALL_WALK_PROFILE")
        quit(1)
        return
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","0")
    OS.set_environment("ASHFALL_SCREENSHOT_DIR","")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    var launch_started := Time.get_ticks_msec()
    var boot := BOOT.instantiate()
    boot.start_in_verbove=false
    root.add_child(boot)
    current_scene = boot
    var deadline := Time.get_ticks_msec()+45000
    var enter := boot.get_node("Layout/Actions/Enter") as Button
    while enter.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    if enter.disabled:
        push_error("Crossroads intro timed out")
        quit(1)
        return
    var intro_ms := Time.get_ticks_msec()-launch_started
    var enter_started := Time.get_ticks_msec()
    enter.pressed.emit()
    while (current_scene==null or current_scene.name!="Crossroads") and Time.get_ticks_msec()<deadline:
        await process_frame
    if current_scene==null or current_scene.name!="Crossroads":
        push_error("Crossroads did not load through the intro")
        quit(1)
        return
    var level := current_scene as Node3D
    var player := level.get_node("Player") as CharacterBody3D
    var field := level.get_node("FieldExpedition")
    deadline = Time.get_ticks_msec()+60000
    while (not bool(field.get("ready_for_play")) or not bool(level.get_meta("play_ready",false))) and Time.get_ticks_msec()<deadline and not bool(field.get("installation_failed")):
        await process_frame
    if not bool(field.get("ready_for_play")) or not bool(level.get_meta("play_ready",false)):
        push_error("Crossroads construction or field installation timed out")
        quit(1)
        return
    var ready_ms := Time.get_ticks_msec()-enter_started
    require(bool(field.get("threat_enabled")),"Expected a playable Crossroads arrival")
    coverage = level.get_node("AshfallGrassCoverage")
    var options = field.get("options")
    var grass_arg := OS.get_environment("ASHFALL_PROFILE_GRASS")
    var msaa_arg := OS.get_environment("ASHFALL_PROFILE_MSAA")
    options.width = clampi(int(OS.get_environment("ASHFALL_PROFILE_WIDTH")),960,7680) if OS.has_environment("ASHFALL_PROFILE_WIDTH") else 1280
    options.height = clampi(int(OS.get_environment("ASHFALL_PROFILE_HEIGHT")),540,4320) if OS.has_environment("ASHFALL_PROFILE_HEIGHT") else 720
    options.window_mode = 0
    options.apply_display()
    options.grass_range = clampf(grass_arg.to_float(),0.5,1.0) if not grass_arg.is_empty() else 1.0
    options.msaa = clampi(msaa_arg.to_int(),0,3) if not msaa_arg.is_empty() else 0
    options.vsync = false
    options.fps_limit = 0
    options.telemetry = false
    field.call("_apply_options")
    # Startup applies preferences after CLI flags; explicitly reapply here.
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    Engine.max_fps = 0
    await _settle(35)
    var survey := SURVEY.capture(level)
    # The census can read renderer resources; keep it outside the timing interval.
    await _settle(35)
    var sections: Array[Dictionary] = [
        {"name":"South Road","from":_surface(Vector2(terrain.main_road_x(157.0),157.0)),
            "to":Vector2(terrain.main_road_x(147.0),147.0),"torch":false},
        {"name":"West woodland","from":_surface(Vector2(-101,141)),
            "to":Vector2(-101,131),"torch":false},
    ]
    RenderingServer.frame_post_draw.connect(_record_frame)
    var results: Array[Dictionary] = []
    var guided := OS.get_environment("ASHFALL_PROFILE_GUIDED")=="1"
    var woodland_approach := OS.get_environment("ASHFALL_PROFILE_WOODLAND_APPROACH")=="1"
    if woodland_approach:
        results.append(await _sample_woodland_approach(player))
    elif guided:
        results = await _guided_session(player,field)
    else:
        var sweep_seconds := clampi(int(OS.get_environment("ASHFALL_PROFILE_SWEEP_SECONDS")),5,60)
        var station := field.get("props").safehouse as Node3D
        var at_reception := station != null and player.global_position.distance_to(station.call("arrival_position")) < 0.75
        var sweep_label := "Police reception sweep" if at_reception else "New Game arrival sweep"
        results.append(await _sample_arrival(player,sweep_seconds,sweep_label))
        for section in sections:
            results.append(await _sample(player,section))
    RenderingServer.frame_post_draw.disconnect(_record_frame)
    for failure in failures:
        push_error(failure)
    if not failures.is_empty():
        quit(1)
        return
    var file := FileAccess.open(output,FileAccess.WRITE)
    if file==null:
        push_error("Could not open walk timing receipt")
        quit(1)
        return
    file.store_string(JSON.stringify({
        "engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),
        "res":[root.size.x,root.size.y],"vsync":"disabled","fps_cap":Engine.max_fps,
        "grass_range":options.grass_range,"msaa":options.msaa,"mission_phase":field.get("ledger").get("phase"),
        "gpu":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),
        "grass_final":coverage.call("stats"),
        "startup":{"intro_ms":intro_ms,"enter_to_ready_ms":ready_ms},
        "scene_survey":survey,"memory_final":SURVEY.memory_snapshot(),
        "fov":options.fov,"display_driver":DisplayServer.get_name(),
        "video_driver":RenderingServer.get_video_adapter_api_version(),
        "audio_driver":AudioServer.get_driver_name(),
        "benchmark_protocol":2,"mode":"woodland-approach" if woodland_approach else ("guided" if guided else "controlled"),
        "segments":results,
    },"  ")+"\n")
    file.close()
    print("CROSSROADS_WALK_PROFILE: PASS segments=",results.size())
    quit(0)

# User-driven real gameplay; labels are operator annotations, not proof that
# the actions occurred. No synthetic encounter, free items, or teleporting.
# F9 starts the first segment and advances after >=60 seconds per segment.
# F10 aborts with a failing exit rather than emitting a partial PASS receipt.
func _guided_session(player: CharacterBody3D,field: Node) -> Array[Dictionary]:
    var labels: Array[String] = ["Police interior and doors","South road traversal","Woodland sprint and camera turns",
        "Creek and crossing","Inventory and cooking","Active threat encounter","Extraction and return"]
    var results: Array[Dictionary] = []
    var original_title := root.title
    var key_down := false
    for label in labels:
        root.title = "PERF: "+label+" — F9 start"
        print("PERF_GUIDED: prepare ",label,"; F9 to start; F10 abort")
        while true:
            var pressed := Input.is_physical_key_pressed(KEY_F9)
            if Input.is_physical_key_pressed(KEY_F10) or current_scene==null or not is_instance_valid(field):
                require(false,"Guided session aborted")
                root.title = original_title
                return results
            if pressed and not key_down:
                key_down = true
                break
            key_down = pressed
            await process_frame
        var start := player.global_position
        var started := Time.get_ticks_msec()
        var phase_before: int = int(field.get("ledger").get("phase"))
        var light := player.get_node("Head/Flashlight") as SpotLight3D
        var torch_before := light.visible
        var threat_before: bool = bool(field.get("threat").get("active"))
        root.title = "PERF: "+label+" — record >=60s, F9 finish"
        _begin_sample()
        while true:
            var pressed := Input.is_physical_key_pressed(KEY_F9)
            if Input.is_physical_key_pressed(KEY_F10) or current_scene==null or not is_instance_valid(field):
                recording = false
                require(false,"Guided session aborted")
                root.title = original_title
                return results
            if pressed and not key_down and Time.get_ticks_msec()-started>=60000:
                key_down = true
                break
            key_down = pressed
            await process_frame
        recording = false
        require(frame_ms.size()>=24,"Insufficient guided frame samples: "+label)
        var result := _summary(label,torch_before)
        result["from"] = [start.x,start.y,start.z]
        var finish := player.global_position
        result["to"] = [finish.x,finish.y,finish.z]
        result["duration_target_seconds"] = 60
        result["operator_annotation"] = true
        result["phase_before"] = phase_before
        result["phase_after"] = int(field.get("ledger").get("phase"))
        result["threat_active_before"] = threat_before
        result["threat_active_after"] = bool(field.get("threat").get("active"))
        result["flashlight_after"] = light.visible
        result["memory_after"] = SURVEY.memory_snapshot()
        results.append(result)
        print("PERF_GUIDED: recorded ",label," frames=",frame_ms.size())
    root.title = original_title
    return results

func _surface(at: Vector2) -> Vector3:
    return Vector3(at.x,terrain.surface_height_at(at.x,at.y)+0.11,at.y)

func _sample(player: CharacterBody3D, section: Dictionary) -> Dictionary:
    var start: Vector3 = section["from"]
    var target: Vector2 = section["to"]
    player.position = start
    player.velocity = Vector3.ZERO
    player.rotation.y = atan2(start.x-target.x,start.z-target.y)
    (player.get_node("Head/Flashlight") as SpotLight3D).visible = bool(section["torch"])
    await _settle(35)
    require(player.is_on_floor(),"Player didn't settle at "+str(section["name"]))
    _begin_sample()
    var reached := await _walk_to(player,target,str(section["name"]),400)
    recording = false
    require(reached and frame_ms.size()>=24,"Insufficient timed walking frames")
    var result := _summary(str(section["name"]),bool(section["torch"]))
    result["memory_after"] = SURVEY.memory_snapshot()
    result["from"] = [start.x,start.y,start.z]
    result["to"] = [target.x,target.y]
    return result

func _sample_woodland_approach(player: CharacterBody3D) -> Dictionary:
    # Go around the working pasture's southern fence instead of cutting across it.
    var pasture := PROFILE.PASTURE
    var start := Vector2(terrain.main_road_x(141.0),141.0)
    var east := pasture.end.x+5.0
    var west := pasture.position.x-5.0
    var south := pasture.end.y+4.0
    var points: Array[Vector2] = [Vector2(east,start.y),Vector2(east,south),Vector2(west,south),
        Vector2(west,start.y),Vector2(-101.0,start.y),Vector2(-101.0,131.0)]
    player.position = _surface(start)
    player.velocity = Vector3.ZERO
    (player.get_node("Head/Flashlight") as SpotLight3D).visible = false
    await _settle(35)
    require(player.is_on_floor(),"Player didn't settle at the woodland approach start")
    _begin_sample()
    for i in range(points.size()):
        if not await _walk_to(player,points[i],"West woodland approach waypoint %s" % i,1800):
            break
        print("WOODLAND_APPROACH_POINT ",i," ",player.global_position)
    recording = false
    var result := _summary("South Road to West woodland via pasture boundary",false)
    result["from"] = [start.x,start.y]
    result["to"] = [player.global_position.x,player.global_position.z]
    result["waypoints_xz"] = []
    for point in points:
        result["waypoints_xz"].append([point.x,point.y])
    result["memory_after"] = SURVEY.memory_snapshot()
    return result



func _sample_arrival(player: CharacterBody3D,seconds: int,label: String) -> Dictionary:
    # Record the real spawn rather than assuming the opening location. A
    # stationary camera sweep avoids obsolete building paths or teleporting
    # into furniture. This is a render test, not an interior walk.
    var origin := player.global_position
    var yaw := player.rotation.y
    var light := player.get_node("Head/Flashlight") as SpotLight3D
    light.visible = true
    _begin_sample()
    var started := Time.get_ticks_usec()
    var duration := seconds*1000000
    while Time.get_ticks_usec()-started<duration:
        var phase := float(Time.get_ticks_usec()-started)/5000000.0
        player.rotation.y = yaw+TAU*phase
        await process_frame
    recording = false
    player.rotation.y = yaw
    light.visible = false
    require(frame_ms.size()>=24,"Insufficient arrival sweep frames")
    var result := _summary(label,true)
    result["from"] = [origin.x,origin.y,origin.z]
    result["duration_target_seconds"] = seconds
    result["memory_after"] = SURVEY.memory_snapshot()
    return result

func _begin_sample() -> void:
    frame_ms.clear()
    draw_calls.clear()
    primitives.clear()
    process_ms.clear()
    physics_ms.clear()
    last_frame = 0
    recording = true

func _summary(section: String,torch: bool) -> Dictionary:
    var sorted := frame_ms.duplicate()
    sorted.sort()
    var count := maxi(1,ceili(sorted.size()*0.01))
    var slow_total := 0.0
    var hitch_33 := 0
    var hitch_50 := 0
    for i in range(sorted.size()):
        if i>=sorted.size()-count:
            slow_total += sorted[i]
        if sorted[i]>33.333:
            hitch_33 += 1
        if sorted[i]>50.0:
            hitch_50 += 1
    return {
        "section":section,"frames":frame_ms.size(),"flashlight":torch,
        "median_ms":_percentile(sorted,0.5),"p95_ms":_percentile(sorted,0.95),
        "p99_ms":_percentile(sorted,0.99),"max_ms":_percentile(sorted,1.0),
        "one_percent_low_fps":1000.0*count/slow_total if slow_total>0.0 else 0.0,
        "hitches_over_33ms":hitch_33,"hitches_over_50ms":hitch_50,
        "median_draw_calls":_percentile(draw_calls,0.5),"median_primitives":_percentile(primitives,0.5),
        "p95_process_ms":_percentile(process_ms,0.95),"p95_physics_ms":_percentile(physics_ms,0.95),
        "frame_ms":frame_ms.duplicate(),"grass_cumulative":coverage.call("stats"),
    }

func _record_frame() -> void:
    if not recording:
        return
    var now := Time.get_ticks_usec()
    if last_frame>0:
        frame_ms.append(float(now-last_frame)/1000.0)
        draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
        primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
        process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
        physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
    last_frame = now

func _percentile(values: Array[float],fraction: float) -> float:
    if values.is_empty():
        return 0.0
    values.sort()
    return values[clampi(ceili(fraction*values.size())-1,0,values.size()-1)]
