extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var land = PROFILE.new()
var results: Array = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play or not bool(level.get_meta("construction_ready",false)):
        push_error("World initialization failed")
        quit(1)
        return
    var player := level.get_node("Player") as CharacterBody3D
    var road: Array = []
    for at in PROFILE.MAIN_ROAD:
        if at.y>=-206.0 and at.y<=206.0: road.append(at)
    var bridge_x: float = land.creek_x(PROFILE.CREEK_BRIDGE_Z)
    var routes := {"main_road":road,"west_track":PROFILE.WEST_CART_TRACK,"east_lane":PROFILE.EAST_FARM_LANE,"creek_bank":land.creek_bank_trail(),"farm_crossing":land.farm_crossing_path(),"creek_trail":PROFILE.CREEK_TRAIL,"creek_overlook":PROFILE.CREEK_OVERLOOK,"footbridge":[PROFILE.CREEK_TRAIL[-1],Vector2(bridge_x,PROFILE.CREEK_BRIDGE_Z),PROFILE.CREEK_OVERLOOK[0]]}
    for i in range(PROFILE.DISTRICT_LANES.size()): routes[PROFILE.DISTRICT_LANES[i].id] = land.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()): routes[PROFILE.DISTRICT_WALKS[i].id] = land.district_walk_path(i)
    for site in PROFILE.BUILD_PLOTS:
        var access: Array = [site.road]
        access.append_array(land.plot_access_path(site))
        routes["plot_"+site.id] = access
    for name in routes:
        var path: Array = routes[name]
        for direction in [1,-1]:
            var ordered := path.duplicate()
            if direction<0: ordered.reverse()
            var receipt = await _walk(level,player,ordered,name,direction)
            results.append(receipt)
            _write()
            print("AF04_WALK: ",JSON.stringify(receipt))
    Input.action_release("ashfall_forward")
    print("AF04_WALK_COMPLETE: ",results.size())
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues != null:
        field.cues.silence()
        for voice in field.cues.voices: voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    quit(0)

func _drain_audio() -> void:
    var until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until: await process_frame

func _walk(level: Node3D,player: CharacterBody3D,path: Array,label: String,direction: int) -> Dictionary:
    var start: Vector2 = path[0]
    var space := level.get_world_3d().direct_space_state
    var y: float = land.surface_height_at(start.x,start.y)
    var ray := PhysicsRayQueryParameters3D.create(Vector3(start.x,y+5.0,start.y),Vector3(start.x,y-3.0,start.y),1)
    var hit := space.intersect_ray(ray)
    if hit.is_empty(): return {"route":label,"direction":direction,"status":"no_start_surface"}
    player.global_position = Vector3(start.x,hit.position.y+0.15,start.y)
    player.velocity = Vector3.ZERO
    for i in range(15): await physics_frame
    var ticks := 0
    var checkpoints := 0
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    for segment in range(path.size()-1):
        var a: Vector2 = path[segment]
        var b: Vector2 = path[segment+1]
        var count := maxi(1,ceili(a.distance_to(b)/3.0))
        for j in range(1,count+1):
            var target := a.lerp(b,float(j)/count)
            var reached := false
            for frame in range(220):
                var delta := target-Vector2(player.global_position.x,player.global_position.z)
                if delta.length()<0.6:
                    reached = true
                    break
                player.rotation.y = atan2(-delta.x,-delta.y)
                await physics_frame
                ticks += 1
            if not reached:
                Input.action_release("ashfall_forward")
                var collision := player.get_last_slide_collision()
                return {"route":label,"direction":direction,"status":"blocked","segment":segment,"target":[target.x,target.y],"position":[player.global_position.x,player.global_position.y,player.global_position.z],"contact":str(collision.get_collider()) if collision else "none","ticks":ticks,"checkpoints":checkpoints}
            checkpoints += 1
    Input.action_release("ashfall_forward")
    return {"route":label,"direction":direction,"status":"reached","ticks":ticks,"checkpoints":checkpoints,"end":[player.global_position.x,player.global_position.y,player.global_position.z]}

func _write() -> void:
    var f := FileAccess.open("res://docs/production/af04_walk_survey.json",FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(results,"  "))
        f.close()
