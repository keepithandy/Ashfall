extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var land = PROFILE.new()
var results: Array = []
var negative_support := false

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    negative_support = "--negative-support" in OS.get_cmdline_user_args()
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
    var linked_path: Array = land.district_lane_path(0)
    linked_path.append_array(land.district_walk_path(0))
    for at in land.creek_bank_trail():
        if at.y>-55.0 and at.y<=-23.0: linked_path.append(at)
    linked_path.append(PROFILE.CREEK_TRAIL[-1])
    linked_path.append(PROFILE.CREEK_OVERLOOK[0])
    linked_path.append_array(PROFILE.CREEK_OVERLOOK)
    var routes := {"west_lane_creek_bridge_overlook":linked_path}
    var farm_link: Array = land.district_lane_path(0)
    farm_link.append_array(land.district_walk_path(0))
    for at in land.creek_bank_trail():
        if at.y>-55.0 and at.y<=PROFILE.FARM_CROSSING_Z: farm_link.append(at)
    var crossing: Array = land.farm_crossing_path()
    # The far bank is a spur: visit it and return over the same crossing
    # before taking the actual west-track connection south.
    farm_link.append(crossing[2])
    farm_link.append(crossing[1])
    farm_link.append(crossing[0])
    farm_link.append_array(crossing.slice(1))
    var southern_track: Array = []
    for at in PROFILE.WEST_CART_TRACK:
        if at.y>PROFILE.FARM_CROSSING_Z: southern_track.append(at)
    southern_track.reverse()
    farm_link.append_array(southern_track)
    routes["west_lane_bank_farm_spur_south_junction"] = farm_link
    # A connected alternative between the north hamlet and village centre:
    # follow the eastern lane, then return to the road at the centre junction.
    var east_link: Array = land.district_lane_path(1)
    var east_track: Array = []
    for at in PROFILE.EAST_FARM_LANE:
        if at.y > -138.0 and at.y < 31.0: east_track.append(at)
    east_track.reverse()
    east_link.append_array(east_track)
    var centre_return: Array = land.district_lane_path(2)
    centre_return.reverse()
    east_link.append_array(centre_return)
    routes["north_hamlet_east_lane_centre"] = east_link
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
    var failed := 0
    for receipt in results:
        if receipt.status != "reached": failed += 1
    quit(1 if failed>0 else 0)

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
    var grounded_ticks := 0
    var max_support_delta := 0.0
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
                if player.is_on_floor(): grounded_ticks += 1
                var sample := player.global_position
                if negative_support: sample.y -= 1.0
                var support_ray := PhysicsRayQueryParameters3D.create(sample+Vector3.UP*4.0,sample-Vector3.UP*3.0,1)
                support_ray.exclude = [player.get_rid()]
                var tick_support := space.intersect_ray(support_ray)
                if tick_support.is_empty():
                    Input.action_release("ashfall_forward")
                    return {"route":label,"direction":direction,"status":"missing_support","segment":segment,"ticks":ticks,"checkpoints":checkpoints}
                var tick_delta: float = sample.y-Vector3(tick_support.position).y
                max_support_delta = maxf(max_support_delta,absf(tick_delta))
                if tick_delta < -0.35 or tick_delta > 0.8:
                    Input.action_release("ashfall_forward")
                    return {"route":label,"direction":direction,"status":"surface_mismatch","segment":segment,"delta":tick_delta,"ticks":ticks,"checkpoints":checkpoints}
            if not reached:
                Input.action_release("ashfall_forward")
                var collision := player.get_last_slide_collision()
                return {"route":label,"direction":direction,"status":"blocked","segment":segment,"target":[target.x,target.y],"position":[player.global_position.x,player.global_position.y,player.global_position.z],"contact":str(collision.get_collider()) if collision else "none","ticks":ticks,"checkpoints":checkpoints}
            # Probe from above the expected surface, so falling beneath an
            # elevated deck cannot count as successful horizontal progress.
            var at := player.global_position
            var surface := PhysicsRayQueryParameters3D.create(at+Vector3.UP*4.0,at-Vector3.UP*3.0,1)
            surface.exclude = [player.get_rid()]
            var support := space.intersect_ray(surface)
            if support.is_empty():
                Input.action_release("ashfall_forward")
                return {"route":label,"direction":direction,"status":"missing_support","segment":segment,"position":[at.x,at.y,at.z],"ticks":ticks,"checkpoints":checkpoints}
            var support_delta: float = at.y-Vector3(support.position).y
            max_support_delta = maxf(max_support_delta,absf(support_delta))
            if support_delta < -0.35 or support_delta > 0.8:
                Input.action_release("ashfall_forward")
                return {"route":label,"direction":direction,"status":"surface_mismatch","segment":segment,"position":[at.x,at.y,at.z],"support_y":support.position.y,"delta":support_delta,"ticks":ticks,"checkpoints":checkpoints}
            checkpoints += 1
    Input.action_release("ashfall_forward")
    if ticks == 0 or float(grounded_ticks)/float(ticks) < 0.95:
        return {"route":label,"direction":direction,"status":"insufficient_ground_contact","ticks":ticks,"grounded_ticks":grounded_ticks,"checkpoints":checkpoints}
    return {"route":label,"direction":direction,"status":"reached","ticks":ticks,"grounded_ticks":grounded_ticks,"max_support_delta":max_support_delta,"checkpoints":checkpoints,"end":[player.global_position.x,player.global_position.y,player.global_position.z]}

func _write() -> void:
    var receipt_path := "res://docs/production/af04_linked_negative.json" if negative_support else "res://docs/production/af04_linked_walk.json"
    var f := FileAccess.open(receipt_path,FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(results,"  "))
        f.close()
