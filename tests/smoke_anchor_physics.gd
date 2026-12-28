extends SceneTree
## Current terrain and roads; no residential or continuous mission assumptions.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const THREAT = preload("res://scripts/levels/crossroads_threat.gd")
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
var terrain = PROFILE.new()
var failures: Array[String] = []
var checked := 0

func _initialize() -> void:
    call_deferred("_run")

func require(value: bool,message: String) -> void:
    checked += 1
    if not value:
        failures.append(message)
        push_error(message)

func _settle(frames: int) -> void:
    for i in range(frames):
        await physics_frame

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+60000
    while not field.ready_for_play and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    require(field.ready_for_play and field.profile.ephemeral,"Isolated current world initialized")
    var construction_deadline := Time.get_ticks_msec()+60000
    while not bool(level.get_meta("construction_ready",false)) and Time.get_ticks_msec()<construction_deadline:
        await process_frame
    require(bool(level.get_meta("construction_ready",false)),"Full construction before terrain checks and teardown")
    await _settle(12)
    if field.ready_for_play:
        require(level.find_child("NorthJunctionFingerpost",true,false)==null,"Retired northern track junction has no misleading fingerpost")
        require(level.find_child("SouthJunctionFingerpost",true,false)!=null,"Existing southern track junction remains signed")
        _check_seams(level)
        _check_district_route_clearance(level)
        _check_road_support(level)
        var player := level.get_node("Player") as CharacterBody3D
        var start := Vector2(player.position.x,player.position.z)
        # Localized road walk from the direct-scene arrival (not F5 or E01).
        var target := Vector2(terrain.main_road_x(start.y-8.0),start.y-8.0)
        require(await _walk_to(player,target,"South Road northbound",600),"Road walk reached checkpoint")
        require(player.is_on_floor(),"Grounded after road walk")
        require(await _walk_to(player,start,"South Road return",600),"Road walk returned")
        require(player.is_on_floor(),"Grounded after road return")
        print("AF00_A04_ROAD_WALK: start=",start," target=",target," end=",player.position)
        if bool(level.get_meta("construction_ready",false)):
            _check_d08_exposure(level,field,player)
            _check_ambient_landmarks(level,field)
            await _check_threat_patrol(field,player)
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues!=null:
        field.cues.silence()
        for voice in field.cues.voices:
            voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain_audio_wall_clock()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio_wall_clock()
    call_deferred("_finish")

func _finish() -> void:
    require(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"No orphan nodes at teardown")
    print("AF00_A04_PHYSICS: checks=",checked," failures=",failures.size())
    print("AF00_A04_PHYSICS: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _check_road_support(level: Node3D) -> void:
    var space := level.get_world_3d().direct_space_state
    var roads := level.get_node("Roads")
    var routes := {"VillageRoad":PROFILE.MAIN_ROAD,"WestBackTrack":PROFILE.WEST_CART_TRACK,"EastBackTrack":PROFILE.EAST_FARM_LANE}
    var samples := 0
    for label in routes:
        var visual := roads.get_node_or_null(label) as MeshInstance3D
        require(visual!=null and visual.mesh!=null,"Current route mesh: "+label)
        var path: Array = routes[label]
        for i in range(path.size()-1):
            var a: Vector2 = path[i]
            var b: Vector2 = path[i+1]
            var count := maxi(1,ceili(a.distance_to(b)/4.0))
            for j in range(count):
                var p := a.lerp(b,float(j)/count)
                var y: float = terrain.surface_height_at(p.x,p.y)
                var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,y+0.4,p.y),Vector3(p.x,y-0.4,p.y),1)
                var hit := space.intersect_ray(ray)
                require(not hit.is_empty() and absf(Vector3(hit.get("position",Vector3.INF)).y-y)<0.12,"Road support: "+label+" "+str(p))
                samples += 1
    print("AF00_A04_ROAD_SUPPORT: samples=",samples)

func _check_seams(level: Node3D) -> void:
    for p in [Vector2(-180,-40),Vector2(180,40),Vector2(0,-210),Vector2(0,210),Vector2(-180,-210),Vector2(180,210)]:
        for dx in [-0.12,0.12]:
            for dz in [-0.12,0.12]:
                var x: float = p.x+dx
                var z: float = p.y+dz
                var y: float = terrain.surface_height_at(x,z)
                var query := PhysicsRayQueryParameters3D.create(Vector3(x,y+0.8,z),Vector3(x,y-0.8,z),1)
                var hit := level.get_world_3d().direct_space_state.intersect_ray(query)
                require(not hit.is_empty(),"Missing terrain seam collision at "+str(Vector2(x,z)))
                if not hit.is_empty():
                    var pos: Vector3 = hit["position"]
                    require(absf(pos.y-y)<0.045,"Seam height mismatch at "+str(Vector2(x,z)))

func _walk_to(player: CharacterBody3D,target: Vector2,label: String,max_frames: int = 1800) -> bool:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var reached := false
    for i in range(max_frames):
        var delta := target-Vector2(player.position.x,player.position.z)
        if delta.length()<0.42:
            reached = true
            break
        player.rotation.y = atan2(-delta.x,-delta.y)
        await physics_frame
    Input.action_release("ashfall_forward")
    await _settle(14)
    if not reached:
        var hit := player.get_last_slide_collision()
        var contact := str(hit.get_collider()," normal=",hit.get_normal()) if hit!=null else "none"
        require(false,"Walkthrough could not reach %s (%s) from %s; contact %s" % [label,target,player.position,contact])
    return reached

func _check_district_route_clearance(level: Node3D) -> void:
    var shape := SphereShape3D.new()
    shape.radius = 0.32
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1
    var space := level.get_world_3d().direct_space_state
    var paths: Dictionary = {}
    for i in range(PROFILE.DISTRICT_LANES.size()):
        paths[str(PROFILE.DISTRICT_LANES[i]["id"])] = terrain.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        paths[str(PROFILE.DISTRICT_WALKS[i]["id"])] = terrain.district_walk_path(i)
    var samples := 0
    var blocked := 0
    for label in paths:
        var path: Array = paths[label]
        for i in range(path.size()-1):
            var a: Vector2 = path[i]
            var b: Vector2 = path[i+1]
            var count := maxi(1,ceili(a.distance_to(b)/2.0))
            for k in range(count+1):
                if i>0 and k==0:
                    continue
                var at := a.lerp(b,float(k)/float(count))
                var h: float = terrain.surface_height_at(at.x,at.y)
                samples += 1
                query.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,h+1.0,at.y))
                var hits := space.intersect_shape(query,1)
                if not hits.is_empty():
                    blocked += 1
                    require(false,"District route obstruction: %s at %s collider=%s" % [label,str(at),str(hits[0].get("collider"))])
    print("MP03_CLEARANCE: samples=",samples," blocked=",blocked)

# Use the real assembled scene's threat, not another generated test floor.
# Only quiet road patrol and existing territory exclusion are proved here.
# Crossings beyond the current territory are not silently enabled.
func _check_threat_patrol(field: Node,player: CharacterBody3D) -> void:
    var enemy := field.get("threat") as CharacterBody3D
    require(is_instance_valid(enemy),"D03 current-world threat exists")
    if not is_instance_valid(enemy):
        return
    require(not bool(field.get("threat_enabled")),"D03 fixture owns threat ticks")
    var safe_point := Vector3(PROFILE.POLICE_STATION_CENTER.x,0,PROFILE.POLICE_STATION_CENTER.y)
    require(not bool(enemy.call("_in_bounds",safe_point)),"D03 police station remains outside threat territory")
    enemy.call("start_patrol",1)
    require(bool(enemy.call("begin_diagnostics")),"D03 current-world diagnostics opt-in")
    await _settle(3)
    var origin := enemy.global_position
    var max_step := 0.0
    var total_harm := 0.0
    var inside := true
    var grounded := 0
    for i in range(120):
        await physics_frame
        var before := enemy.global_position
        total_harm += float(enemy.call("tick",1.0/60.0,player))
        var travel := Vector2(enemy.global_position.x-before.x,enemy.global_position.z-before.z).length()
        max_step = maxf(max_step,travel)
        inside = inside and bool(enemy.call("_in_bounds",enemy.global_position))
        if enemy.is_on_floor():
            grounded += 1
    var travelled := Vector2(enemy.global_position.x-origin.x,enemy.global_position.z-origin.z).length()
    require(travelled>0.5 and grounded>0,"D03 real road patrol progresses and grounds")
    require(inside and max_step<=THREAT.CHASE_SPEED/60.0+0.12,"D03 real patrol stays in bounds without horizontal teleport")
    require(total_harm==0.0 and int(enemy.brain.mode)==BRAIN.Mode.PATROL,"D03 quiet road patrol does not acquire remote player")
    require(not bool(enemy.call("hear",safe_point,1000.0,player,"distraction",1,"station_control")),"D03 protected station noise cannot pull threat beyond territory")
    require(int(enemy.get("diagnostic_tick"))==120 and int(enemy.get("diagnostic_dropped"))==0,"D03 current-world trace complete")
    print("AF03_D03_WORLD_PATROL: ",JSON.stringify({"scope":"current_crossroads_road_and_station_exclusion","ticks":120,"start":str(origin),"end":str(enemy.global_position),"distance":travelled,"max_step":max_step,"grounded_ticks":grounded,"controller_rays":enemy.get("diagnostic_rays"),"step_shape_queries":enemy.get("diagnostic_shapes"),"dropped":enemy.get("diagnostic_dropped"),"damage":total_harm}))
    enemy.call("stop_patrol")
    # Exercise the other configured starts on the actual assembled road,
    # not just waypoint arithmetic. These short probes are not full routes.
    var matrix_initial := failures.size()
    var matrix: Array[Dictionary] = [{"run":1,"ticks":120,"distance":travelled,"grounded":grounded,"damage":total_harm}]
    for run_number in range(2,7):
        enemy.call("start_patrol",run_number)
        await _settle(3)
        var at := enemy.global_position
        var grounded_count := 0
        var harm := 0.0
        var bounded := true
        for i in range(60):
            await physics_frame
            var previous := enemy.global_position
            harm += float(enemy.call("tick",1.0/60.0,player))
            var horizontal := Vector2(enemy.global_position.x-previous.x,enemy.global_position.z-previous.z).length()
            bounded = bounded and bool(enemy.call("_in_bounds",enemy.global_position)) and horizontal<=THREAT.CHASE_SPEED/60.0+0.12
            if enemy.is_on_floor():
                grounded_count += 1
        var displacement := Vector2(enemy.global_position.x-at.x,enemy.global_position.z-at.z).length()
        require(bounded and grounded_count>0 and displacement>0.2,"D16 configured road patrol progresses in bounds: run "+str(run_number))
        require(harm==0.0 and int(enemy.brain.mode)==BRAIN.Mode.PATROL,"D16 remote player remains unknown: run "+str(run_number))
        require(int(enemy.get("diagnostic_tick"))==60 and int(enemy.get("diagnostic_dropped"))==0,"D16 trace complete: run "+str(run_number))
        matrix.append({"run":run_number,"ticks":60,"distance":displacement,"grounded":grounded_count,"damage":harm})
        enemy.call("stop_patrol")
    print("AF03_D16_WORLD_MATRIX: ",JSON.stringify(matrix))
    if failures.size()==matrix_initial:
        print("AF03_D16_WORLD: PASS")
    _check_plot_coverage(enemy as THREAT,player)
    enemy.step_clips.clear()

# Probe actual sight and hearing at the closest point on the patrol path.
# No scene tick elapses while the test temporarily places the two bodies.
func _check_plot_coverage(enemy: THREAT,player: CharacterBody3D) -> void:
    var original := player.global_position
    enemy.start_patrol(1)
    var route := enemy.patrol_route
    var event := 0
    for plot in PROFILE.BUILD_PLOTS:
        var center: Vector2 = plot.at
        var axis: Vector2 = (plot.road-center).normalized()
        for side in [-1.0,1.0]:
            for end in [-1.0,1.0]:
                var corner: Vector2 = center+axis*plot.half.y*end+axis.orthogonal()*plot.half.x*side
                require(enemy._in_bounds(Vector3(corner.x,0,corner.y)),"Plot corner in territory "+plot.id)
        var nearest := Vector2.INF
        for i in route.size():
            var point := Geometry2D.get_closest_point_to_segment(center,route[i-1],route[i])
            if point.distance_squared_to(center)<nearest.distance_squared_to(center):
                nearest = point
        require(nearest.distance_to(center)<=BRAIN.WALK_HEARING,"Patrol reaches walking range "+plot.id)
        if PROFILE.plot_occupied(plot.id):
            continue # Walls must still be able to block perception.
        player.global_position = Vector3(center.x,terrain.surface_height_at(center.x,center.y),center.y)
        enemy.global_position = Vector3(nearest.x,terrain.surface_height_at(nearest.x,nearest.y),nearest.y)
        enemy.rotation.y = atan2(nearest.x-center.x,nearest.y-center.y)
        require(enemy.can_see(player,false),"Line of sight to exposed plot "+plot.id)
        event += 1
        require(enemy.hear(player.global_position,BRAIN.WALK_HEARING,player,"footstep",event,"plot_check"),"Audible walk on plot "+plot.id)
    player.global_position = original
    enemy.stop_patrol()

func _drain_audio_wall_clock() -> void:
    var until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until:
        await process_frame

# Actual scene anchors, with threat explicitly disabled. This probe samples
# nearby outdoor listener positions without claiming a human quiet-route pass.
func _check_ambient_landmarks(level: Node3D,field: Node) -> void:
    var audio := level.get_node("EnvironmentalAudio")
    var night = audio.get("night_audio")
    require(is_instance_valid(night) and night.installed,"D06 ambient system installed after construction")
    if not is_instance_valid(night) or not night.installed:
        return
    require(night.sites.size()==3,"D06 all three authored live sources resolved")
    if night.sites.is_empty():
        return
    var enemy = field.get("threat")
    require(not bool(field.get("threat_enabled")) and not enemy.active,"D06 threat-disabled control")
    var prior_heard: int = enemy.brain.heard_count
    var prior_mode: int = enemy.brain.mode
    var prior_target: Vector3 = enemy.brain.target
    var voice: AudioStreamPlayer3D = night.sites[0]["voice"]
    var sample := voice.global_position+Vector3(0,0,12)
    # Exercise the production adapter, not a hardcoded eligibility boolean.
    # Temporary fixture states are restored synchronously before the next tick.
    var ledger = field.get("ledger")
    var player := level.get_node("Player") as CharacterBody3D
    var saved_phase = ledger.phase
    var saved_view = field.get("open_view")
    var saved_lock = player.get("controls_locked")
    var saved_inside = audio.get("inside")
    var saved_mouse := Input.mouse_mode
    var before: int = night.events_played
    var gate_failures := failures.size()
    var saved_director = field.get("dread_director")
    var director = saved_director.get_script().new()
    director.begin(6001)
    field.set("dread_director",director)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    player.set("controls_locked",false)
    field.set("open_view","")
    audio.set("inside",false)
    night.rng.seed = 6001
    for phase in [STATE.Phase.READY,STATE.Phase.EXTRACTED,STATE.Phase.ABANDONED]:
        ledger.phase = phase
        require(not bool(field.call("dread_ambience_active")),"D06 non-active phase denies ambience: "+str(phase))
        for i in range(120):
            audio.call("_advance_night_audio",1.0,sample)
        require(night.events_played==before and night.active_voice==null,"D06 non-active phase remains quiet: "+str(phase))
    ledger.phase = STATE.Phase.ACTIVE
    require(bool(field.call("dread_ambience_active")),"D06 active outdoor control permits ambience without threat")
    for i in range(360):
        audio.call("_advance_night_audio",1.0,sample)
    var count: int = night.events_played-before
    require(count>0,"D06 live anchors produce sparse local events through production adapter")
    require(director.opportunities==count,"D11 only actual emitted cues are counted")
    var d11_count: int = night.events_played
    for i in range(100):
        audio.call("_advance_night_audio",1.0,Vector3(12,0,181))
    require(night.events_played==d11_count and night.active_voice==null,"D11 actual adapter excludes station and suppresses current voice")
    require(director.remaining>=28.0,"D11 no protected-zone backlog")
    require(enemy.brain.heard_count==prior_heard and enemy.brain.mode==prior_mode and enemy.brain.target==prior_target,"D06 cosmetic cue leaves enemy knowledge unchanged")
    var active_count: int = night.events_played
    field.set("open_view","pack")
    require(not bool(field.call("dread_ambience_active")),"D06 modal denies ambience")
    for i in range(120):
        audio.call("_advance_night_audio",1.0,sample)
    require(night.events_played==active_count and night.active_voice==null,"D06 modal quiet and cleanup")
    field.set("open_view","")
    player.set("controls_locked",true)
    require(not bool(field.call("dread_ambience_active")),"D06 locked input denies ambience")
    for i in range(120):
        audio.call("_advance_night_audio",1.0,sample)
    require(night.events_played==active_count and night.active_voice==null,"D06 locked input remains quiet")
    player.set("controls_locked",false)
    audio.set("inside",true)
    for i in range(120):
        audio.call("_advance_night_audio",1.0,sample)
    require(night.events_played==active_count and night.active_voice==null,"D06 indoor quiet and cleanup")
    require(float(night.wait)>=28.0,"D06 suppressed time does not accumulate a cue backlog")
    ledger.phase = saved_phase
    field.set("dread_director",saved_director)
    field.set("open_view",saved_view)
    player.set("controls_locked",saved_lock)
    audio.set("inside",saved_inside)
    Input.mouse_mode = saved_mouse
    if failures.size()==gate_failures:
        print("AF03_D06_PHASE_GATE: PASS")
        print("AF03_D11_WORLD: PASS")
    print("AF03_D06_WORLD: ",JSON.stringify({"sources":night.sites.size(),"events":count,"classification":"cosmetic","threat_disabled":true,"knowledge_unchanged":enemy.brain.heard_count==prior_heard,"scope":"actual_anchor_probe"}))

# Actual authored Crossroads bands and unchanged rendering/accessibility seam.
func _check_d08_exposure(level: Node3D,field: Node,player: CharacterBody3D) -> void:
    var start := failures.size()
    var z := -104.0
    var road := Vector3(terrain.main_road_x(z),0,z)
    var verge := road+Vector3(24,0,0)
    var open_value := float(level.call("dread_exposure_at",road))
    var dark_value := float(level.call("dread_exposure_at",verge))
    require(is_equal_approx(open_value,0.90) and is_equal_approx(dark_value,0.65),"D08 current authored road/verge bands")
    var previous_flash: bool = field.options.reduced_flash
    var previous_grass: float = field.options.grass_range
    field.options.reduced_flash = not previous_flash
    field.options.grass_range = 0.5
    require(is_equal_approx(float(level.call("dread_exposure_at",road)),open_value) and is_equal_approx(float(level.call("dread_exposure_at",verge)),dark_value),"D08 presentation options do not change detection proxy")
    field.options.reduced_flash = previous_flash
    field.options.grass_range = previous_grass
    var lamp := player.get_node("Head/Flashlight") as SpotLight3D
    require(is_instance_valid(lamp) and is_equal_approx(lamp.spot_range,15.0),"D08 live flashlight retains bounded range")
    if failures.size()==start:
        print("AF03_D08_WORLD: PASS")
