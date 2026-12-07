extends "res://tests/smoke_crossroads.gd"
## Frame timing with the normal player controller and shipped lighting.
## ASHFALL_WALK_PROFILE names the JSON receipt.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")

var last_frame := 0
var frame_ms: Array[float] = []
var draw_calls: Array[float] = []
var primitives: Array[float] = []
var recording := false

func _run() -> void:
    var output := OS.get_environment("ASHFALL_WALK_PROFILE")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        push_error("Walk timing requires a renderer and ASHFALL_WALK_PROFILE")
        quit(1)
        return
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","0")
    OS.set_environment("ASHFALL_SCREENSHOT_DIR","")
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    var boot := BOOT.instantiate()
    root.add_child(boot)
    current_scene = boot
    var deadline := Time.get_ticks_msec()+45000
    var enter := boot.get_node("Center/Stack/Actions/Enter") as Button
    while enter.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    if enter.disabled:
        push_error("Crossroads intro timed out")
        quit(1)
        return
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
    await _settle(35)
    require(bool(field.get("ready_for_play")) and bool(field.get("threat_enabled")),"Expected a playable Crossroads arrival")
    var shop := level.get_node("VillageDestinations/VillageGeneralStore") as Node3D
    var shop_aisle_end := shop.to_global(Vector3(0,0,-2.75))
    var sections: Array[Dictionary] = [
        {"name":"South Road","from":_surface(Vector2(terrain.main_road_x(157.0),157.0)),
            "to":Vector2(terrain.main_road_x(147.0),147.0),"torch":false},
        {"name":"General store","from":shop.to_global(Vector3(0,0.06,2.55)),
            "to":Vector2(shop_aisle_end.x,shop_aisle_end.z),"torch":true},
        {"name":"West woodland","from":_surface(Vector2(-101,141)),
            "to":Vector2(-101,131),"torch":false},
    ]
    RenderingServer.frame_post_draw.connect(_record_frame)
    var results: Array[Dictionary] = []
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
        "res":[root.size.x,root.size.y],"vsync":"disabled","mission_phase":field.get("ledger").get("phase"),
        "segments":results,
    },"  ")+"\n")
    file.close()
    print("CROSSROADS_WALK_PROFILE: PASS segments=",results.size())
    quit(0)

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
    frame_ms.clear()
    draw_calls.clear()
    primitives.clear()
    last_frame = 0
    recording = true
    var reached := await _walk_to(player,target,str(section["name"]),400)
    recording = false
    require(reached and frame_ms.size()>=24,"Insufficient timed walking frames")
    return {
        "section":section["name"],"from":[start.x,start.y,start.z],"to":[target.x,target.y],
        "frames":frame_ms.size(),"flashlight":section["torch"],
        "median_ms":_percentile(frame_ms,0.5),"p95_ms":_percentile(frame_ms,0.95),
        "median_draw_calls":_percentile(draw_calls,0.5),"median_primitives":_percentile(primitives,0.5),
    }

func _record_frame() -> void:
    if not recording:
        return
    var now := Time.get_ticks_usec()
    if last_frame>0:
        frame_ms.append(float(now-last_frame)/1000.0)
        draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
        primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    last_frame = now

func _percentile(values: Array[float],fraction: float) -> float:
    if values.is_empty():
        return 0.0
    values.sort()
    return values[clampi(ceili(fraction*values.size())-1,0,values.size()-1)]
