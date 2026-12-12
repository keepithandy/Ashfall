extends SceneTree
const EXPEDITION_STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const EXPEDITION_SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var terrain = PROFILE.new()
var failures: Array[String] = []
func _initialize() -> void:
    call_deferred("_run")
func require(value: bool, message: String) -> void:
    if not value:
        failures.append(message)
func _settle(frames: int) -> void:
    for i in range(frames):
        await physics_frame
func _aim_player(player: CharacterBody3D,target: Vector3) -> void:
    var head := player.get_node("Head") as Node3D
    var camera := head.get_node("Camera3D") as Camera3D
    var direction := (target-camera.global_position).normalized()
    player.rotation.y = atan2(-direction.x,-direction.z)
    var pitch := clampf(asin(direction.y),-1.42,1.42)
    player.set("pitch",pitch)
    head.rotation.x = pitch
func _request_expedition(controller,expected: String) -> bool:
    var found: String = controller.call("_ray_target")
    require(found==expected,"Expedition ray: expected "+expected+" got "+found)
    if found!=expected:
        return false
    controller.set("requested",true)
    await _settle(2)
    return true
func _road_walk(player: CharacterBody3D,from_z: float,to_z: float) -> bool:
    var count := maxi(1,ceili(absf(to_z-from_z)/12.0))
    for i in range(count+1):
        var z := lerpf(from_z,to_z,float(i)/float(count))
        if not await _walk_to(player,Vector2(terrain.main_road_x(z),z),"Road %.0f" % z,550):
            return false
    return true
## E01 uses the F5 startup, real player motion and physics ray interaction.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
var trace: Array[Dictionary] = []

func _walk_to(player: CharacterBody3D,target: Vector2,label: String,max_frames: int = 1800) -> bool:
    var start := player.global_position
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var success := false
    for i in range(max_frames):
        var delta := target-Vector2(player.position.x,player.position.z)
        if delta.length()<0.60:
            success = true
            break
        player.rotation.y = atan2(-delta.x,-delta.y)
        await physics_frame
    for j in range(player.get_slide_collision_count()):
        var col := player.get_slide_collision(j)
        print("E01_CONTACT ",col.get_collider().get_path()," normal=",col.get_normal())
    Input.action_release("ashfall_forward")
    await _settle(14)
    if not success:
        var hit := player.get_last_slide_collision()
        require(false,"Walk blocked at %s position %s contact %s" % [label,player.position,str(hit.get_collider()," normal=",hit.get_normal()) if hit!=null else "none"])
    trace.append({"label":label,"from":str(start),"to":str(player.global_position),"target":str(target),"reached":success})
    print("E01_TRACE ",JSON.stringify(trace.back()))
    return success

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    var boot := BOOT.instantiate()
    root.add_child(boot)
    current_scene = boot
    var enter := boot.get_node("Center/Stack/Actions/Enter") as Button
    var deadline := Time.get_ticks_msec()+180000
    while enter.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    if enter.disabled:
        push_error("Startup preparation timed out")
        quit(1)
        return
    enter.pressed.emit()
    while (current_scene == null or current_scene.name != "Crossroads") and Time.get_ticks_msec()<deadline:
        await process_frame
    if current_scene == null or current_scene.name != "Crossroads":
        push_error("Startup scene transition timed out")
        quit(1)
        return
    var level := current_scene as Node3D
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    while not field.ready_for_play and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play:
        push_error("Field installation failed or timed out")
        quit(1)
        return
    var player := level.get_node("Player") as CharacterBody3D
    var hub = field.props.safehouse
    var desk := hub.station.get_node("Interiors/PublicLobby/ReceptionCounter") as StaticBody3D
    var initial_completed := int(field.profile.data["completed"])
    var initial_abandoned := int(field.profile.data["abandoned"])
    await _settle(20)
    print("E01_START ",player.global_position)
    _aim_player(player,desk.to_global(Vector3(0,0.55,0.40)))
    await _settle(2)
    var ok := await _request_expedition(field,"safehouse_desk")
    if ok:
        require(field.open_view=="safehouse","Reception did not open safehouse")
        field.call("_show_briefing")
        field.call("_accept")
        ok = field.ledger.phase == EXPEDITION_STATE.Phase.ACTIVE
        require(ok,"Briefing did not start expedition")
    var aisle: Vector3 = hub.to_global(Vector3(3.75,0,5.0))
    var inside: Vector3 = hub.to_global(Vector3(0,0,4.0))
    var door: Vector3 = hub.to_global(Vector3(0,0,6.15))
    var outside: Vector3 = hub.to_global(Vector3(0,0,8.6))
    for point in [aisle,inside,door,outside]:
        if ok:
            ok = await _walk_to(player,Vector2(point.x,point.z),"Exit police station",550)
    var start_z := player.position.z
    var utility := level.get_node("VillageDestinations/VillageUtilityStation") as Node3D
    var records := field.props.caches.get("utility_records") as StaticBody3D
    var edge: float = utility.get_meta("entry_edge")
    var entrance := utility.to_global(Vector3(0,0,edge+4.25))
    var interior := utility.to_global(Vector3(0,0,edge-1.9))
    var stand := utility.to_global(Vector3(0.68,0,0.55))
    if ok:
        ok = await _road_walk(player,start_z,utility.global_position.z)
    for point in [entrance,interior,stand]:
        if ok:
            ok = await _walk_to(player,Vector2(point.x,point.z),"Utility case approach",550)
    if ok:
        _aim_player(player,records.to_global(Vector3(0,0.17,0)))
        await _settle(2)
        ok = await _request_expedition(field,"utility_records")
    if ok:
        field.call("_take",EXPEDITION_STATE.OBJECTIVE)
        ok = field.ledger.objective_carried()
        require(ok,"Records were not transferred")
        field.call("_close")
    for point in [interior,entrance]:
        if ok:
            ok = await _walk_to(player,Vector2(point.x,point.z),"Leave utility",550)
    if ok:
        ok = await _road_walk(player,utility.global_position.z,start_z)
    var reception: Vector3 = hub.to_global(Vector3(3.75,0,4.0))
    for point in [outside,door,inside,aisle,reception]:
        if ok:
            ok = await _walk_to(player,Vector2(point.x,point.z),"Return to reception",550)
    if ok:
        _aim_player(player,desk.to_global(Vector3(0,0.55,0.40)))
        await _settle(2)
        ok = await _request_expedition(field,"safehouse_desk")
    if ok:
        await _settle(ceili(EXPEDITION_SITES.EXTRACT_SECONDS*60.0)+10)
    require(ok and field.ledger.phase==EXPEDITION_STATE.Phase.EXTRACTED,"Desk extraction did not complete")
    require(int(field.profile.data["completed"])==initial_completed+1,"Settlement was not recorded once")
    require(int(field.profile.data["abandoned"])==initial_abandoned,"Unexpected arrival reset or abandonment")
    print("E01_RESULT ",JSON.stringify({"passed":failures.is_empty(),"failures":failures,"trace":trace,"completed":field.profile.data["completed"],"abandoned":field.profile.data["abandoned"]}))
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() else 1)
