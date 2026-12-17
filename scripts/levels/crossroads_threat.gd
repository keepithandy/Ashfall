extends CharacterBody3D
## Physical enemy for Operation 01. Navigation is bounded local steering,
## not a full navmesh: the road patrol is authored, obstacles are queried.
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const VARIATION = preload("res://scripts/levels/crossroads_run_variation.gd")
const THREAT_AUDIO = preload("res://scripts/levels/crossroads_threat_audio.gd")
var threat_audio: THREAT_AUDIO
const PORTAL = preload("res://scripts/levels/crossroads_threat_portal.gd")
const MODEL = preload("res://scripts/levels/crossroads_threat_model.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const PATROL_Z: Array[float] = [-104.0,-78.0,-43.0,-18.0,-43.0,-78.0]
const WALK_SPEED := 2.1
const INVESTIGATE_SPEED := 2.9
const CHASE_SPEED := 4.2
const HOME_LIMIT_X := 55.0
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const SOUTH_LIMIT := SAFETY.SOUTH_LIMIT
const NORTH_LIMIT := -146.0
const BODY_RADIUS := 0.29
const STALL_WINDOW := 1.25
const STALL_PROGRESS := 0.15
const MAX_EVIDENCE_ROUTE_RETRIES := 2
var brain := BRAIN.new()
var land := PROFILE.new()
var model: MODEL
var foot: AudioStreamPlayer3D
var step_clips: Array[AudioStream] = []
var active := false
var patrol_index := 0
var patrol_direction := 1
var step_distance := 0.0
var step_index := 0
var last_damage := 0.0
var attack_pose := 0.0
var blocked_seconds := 0.0
var steer_side := 1.0
var grounded_ticks := 0
var heard_events := 0
var ignored_events := 0
var footsteps := 0
var portal_guidance_ticks := 0
var stalled_recoveries := 0
var slow_progress_seconds := 0.0
var step_ups := 0
var route_retry_count := 0
var exhausted_routes := 0
var route_watch_target := Vector3.INF
var route_best_distance := INF
const GAMEPLAY_NOISE_KINDS := ["footstep","landing","door","fixture","drawer","case","distraction"]
var last_noise_event := 0
# Explicit opt-in from editor/test harness only; no normal export diagnostics.
const TRACE_CAP := 4096
var diagnostics_enabled := false
var diagnostic_records: Array[Dictionary] = []
var diagnostic_dropped := 0
var diagnostic_tick := 0
var diagnostic_run := 0
var diagnostic_rays := 0
var diagnostic_shapes := 0
var simulation_seconds := 0.0
var noise_material := "unspecified"
var last_visibility_exposure := 1.0

func _ready() -> void:
    collision_layer = 0
    collision_mask = 3
    floor_snap_length = 0.4
    floor_max_angle = 0.9
    var capsule := CapsuleShape3D.new()
    capsule.radius = BODY_RADIUS
    capsule.height = 1.94
    var hit := CollisionShape3D.new()
    hit.shape = capsule
    hit.position.y = 0.97
    add_child(hit)
    model = MODEL.new()
    model.name = "ThreatModel"
    add_child(model)
    model.build()
    foot = AudioStreamPlayer3D.new()
    foot.name = "ThreatFootfalls"
    foot.position.y = 0.13
    foot.max_distance = 28.0
    foot.unit_size = 3.0
    add_child(foot)
    threat_audio = THREAT_AUDIO.new()
    threat_audio.name = "ThreatPhysicalAudio"
    add_child(threat_audio)
    foot.bus = threat_audio.obstruction_bus
    for file in ["StoneL1.ogg","StoneR1.ogg","SandL1.ogg","SandR1.ogg"]:
        var path := "res://assets/audio/recordings/"+str(file)
        if OS.get_environment("ASHFALL_AUDIO_NO_PACK")!="1" and ResourceLoader.exists(path):
            var clip := ResourceLoader.load(path) as AudioStream
            if clip!=null:
                step_clips.append(clip)
    if step_clips.is_empty():
        var baseline = preload("res://scripts/levels/crossroads_baseline_audio.gd")
        step_clips = [baseline.make_threat_step(0),baseline.make_threat_step(1)]
    hide()

func _road_point(z: float) -> Vector3:
    var x: float = land.main_road_x(z)
    return Vector3(x,land.surface_height_at(x,z)+0.07,z)

func start_patrol(run_number: int=1) -> void:
    # Repeatable per-run variation, while the first expedition preserves the
    # onboarding patrol used by the existing acceptance fixture.
    diagnostic_run = run_number
    var start_index := VARIATION.patrol_start(run_number)
    patrol_direction = VARIATION.patrol_direction(run_number)
    patrol_index = posmod(start_index+patrol_direction,PATROL_Z.size())
    global_position = _road_point(PATROL_Z[start_index])
    rotation.y = PI if PATROL_Z[patrol_index]>PATROL_Z[start_index] else 0.0
    brain.reset(global_position)
    last_noise_event = 0
    diagnostic_tick = 0
    diagnostic_rays = 0
    diagnostic_shapes = 0
    simulation_seconds = 0.0
    noise_material = "unspecified"
    last_visibility_exposure = 1.0
    diagnostic_records.clear()
    diagnostic_dropped = 0
    velocity = Vector3.ZERO
    step_distance = 0.0
    step_index = 0
    threat_audio.reset()
    attack_pose = 0.0
    blocked_seconds = 0.0
    steer_side = 1.0
    grounded_ticks = 0
    heard_events = 0
    ignored_events = 0
    footsteps = 0
    last_damage = 0.0
    portal_guidance_ticks = 0
    stalled_recoveries = 0
    slow_progress_seconds = 0.0
    step_ups = 0
    model.reset_pose()
    route_retry_count = 0
    exhausted_routes = 0
    route_watch_target = Vector3.INF
    route_best_distance = INF
    collision_layer = 1
    active = true
    show()

func stop_patrol() -> void:
    active = false
    collision_layer = 0
    velocity = Vector3.ZERO
    last_damage = 0.0
    silence_audio()
    hide()

func silence_audio() -> void:
    if is_instance_valid(foot):
        foot.stop()
        foot.stream = null
    if is_instance_valid(threat_audio):
        threat_audio.silence()

func _in_bounds(at: Vector3) -> bool:
    return at.is_finite() and absf(at.x)<=HOME_LIMIT_X and at.z>=NORTH_LIMIT and at.z<=SOUTH_LIMIT

func _clamped(at: Vector3) -> Vector3:
    var x := clampf(at.x,-HOME_LIMIT_X,HOME_LIMIT_X)
    var z := clampf(at.z,NORTH_LIMIT,SOUTH_LIMIT)
    return Vector3(x,land.surface_height_at(x,z),z)

func _flat(at: Vector3) -> Vector3:
    return Vector3(at.x,0,at.z)

func _clear_ray(a: Vector3,b: Vector3,player: CharacterBody3D) -> bool:
    if diagnostics_enabled:
        diagnostic_rays += 1
    var exclude: Array[RID] = [get_rid(),player.get_rid()]
    var query := PhysicsRayQueryParameters3D.create(a,b,1,exclude)
    return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func begin_diagnostics() -> bool:
    if not OS.is_debug_build() or not OS.has_feature("editor"):
        return false
    diagnostics_enabled = true
    diagnostic_records.clear()
    diagnostic_dropped = 0
    diagnostic_tick = 0
    diagnostic_rays = 0
    diagnostic_shapes = 0
    return true

static func _trace_point(at: Vector3) -> Array:
    return [snappedf(at.x,0.001),snappedf(at.y,0.001),snappedf(at.z,0.001)]

func _trace(record: Dictionary) -> void:
    if not diagnostics_enabled:
        return
    if diagnostic_records.size()>=TRACE_CAP:
        diagnostic_dropped += 1
        return
    record["tick"] = diagnostic_tick
    record["simulation_seconds"] = simulation_seconds
    record["sequence"] = diagnostic_records.size()+1
    record["mode"] = int(brain.mode)
    record["target"] = str(brain.target)
    record["modality"] = brain.target_modality
    record["seen_age"] = brain.seen_age
    record["heard_age"] = brain.heard_age
    diagnostic_records.append(record)

func _noise_result(reason: String,kind: String,event_id: int,source_id: String,at: Vector3,radius: float,accepted: bool,occluded: bool=false,queried: bool=false) -> bool:
    if diagnostics_enabled:
        _trace({"kind":"hearing","source_kind":kind,"event":event_id,"source_id":source_id,"at":str(at),"radius":str(radius),"material":noise_material,"accepted":accepted,"reason":reason,"queried":queried,"occluded":occluded})
    if accepted:
        heard_events += 1
    else:
        ignored_events += 1
    return accepted

# Untagged calls are retained for existing standalone fixtures. Live
# expedition producers must use typed, monotonically numbered events.
func hear(at: Vector3,radius: float,player: CharacterBody3D,kind: String="test",event_id: int=0,source_id: String="fixture",material: String="unspecified") -> bool:
    noise_material = material
    if not active or not is_instance_valid(player):
        return _noise_result("inactive",kind,event_id,source_id,at,radius,false)
    if (kind!="test" and (not kind in GAMEPLAY_NOISE_KINDS or event_id<=0 or source_id.is_empty())) or (kind=="test" and event_id!=0):
        return _noise_result("invalid_source",kind,event_id,source_id,at,radius,false)
    if not at.is_finite() or not is_finite(radius) or radius<=0.0:
        return _noise_result("invalid_payload",kind,event_id,source_id,at,radius,false)
    if event_id>0:
        if event_id<=last_noise_event:
            return _noise_result("duplicate_or_stale",kind,event_id,source_id,at,radius,false)
        # Consume identity once even if geometry/range rejects the sound.
        last_noise_event = event_id
    if not _in_bounds(at):
        return _noise_result("outside_bounds",kind,event_id,source_id,at,radius,false)
    var distance := global_position.distance_to(at)
    if distance>radius:
        return _noise_result("outside_range",kind,event_id,source_id,at,radius,false)
    var clear := _clear_ray(global_position+Vector3.UP*1.65,at+Vector3.UP*0.8,player)
    if not BRAIN.audible(distance,radius,not clear):
        return _noise_result("occluded",kind,event_id,source_id,at,radius,false,true,true)
    var accepted := brain.hear(at)
    return _noise_result("accepted" if accepted else "invalid_payload",kind,event_id,source_id,at,radius,accepted,not clear,true)

# A visible flashlight aimed at the threat can reveal the player's presence,
# but never grants sight beyond the original stance range or through a wall.
# Only the existing player light is supported; no light enumeration/readback.
func _visibility_exposure(player: CharacterBody3D,eye: Vector3) -> float:
    var exposure := 1.0
    var world := player.get_parent()
    if is_instance_valid(world) and world.has_method("dread_exposure_at"):
        var authored := float(world.call("dread_exposure_at",player.global_position))
        if is_finite(authored):
            exposure = clampf(authored,BRAIN.MIN_NIGHT_EXPOSURE,1.0)
    var torch := player.get_node_or_null("Head/Flashlight") as SpotLight3D
    if is_instance_valid(torch) and torch.is_visible_in_tree() and torch.light_energy>0.0:
        var beam := eye-torch.global_position
        var reach := beam.length()
        if reach>0.001 and reach<=torch.spot_range and (-torch.global_basis.z.normalized()).dot(beam/reach)>=cos(deg_to_rad(torch.spot_angle)):
            exposure = 1.0
    return exposure

func can_see(player: CharacterBody3D,crouched: bool) -> bool:
    last_visibility_exposure = 1.0
    if not active or not is_instance_valid(player) or not _in_bounds(player.global_position):
        return false
    var offset := _flat(player.global_position-global_position)
    var distance := offset.length()
    var forward := -global_basis.z
    var eye := global_position+Vector3.UP*1.68
    last_visibility_exposure = _visibility_exposure(player,eye)
    if not BRAIN.sight_candidate(distance,forward.dot(offset.normalized()),crouched,last_visibility_exposure):
        return false
    var target := player.global_position+Vector3.UP*(0.80 if crouched else 1.38)
    return _clear_ray(eye,target,player)

func _nearest_patrol() -> Vector3:
    var best := INF
    var selected := 0
    for i in range(PATROL_Z.size()):
        var distance := absf(PATROL_Z[i]-global_position.z)
        if distance<best:
            best = distance
            selected = i
    patrol_index = selected
    return _road_point(PATROL_Z[selected])

func _steer(direction: Vector3,player: CharacterBody3D) -> Vector3:
    if direction.length_squared()<0.001:
        return Vector3.ZERO
    var origin := global_position+Vector3.UP*0.8
    # Choose a local clearance corridor, including shoulder-width rays.
    # Persistent side preference discourages oscillation at obstacles.
    for angle in [0.0,0.55*steer_side,-0.55*steer_side,1.10*steer_side,-1.10*steer_side,1.57*steer_side,-1.57*steer_side]:
        var candidate := direction.rotated(Vector3.UP,float(angle))
        var sideways := candidate.cross(Vector3.UP).normalized()*0.30
        var end := origin+candidate*1.45
        if not _in_bounds(end):
            continue
        if _clear_ray(origin,end,player) and _clear_ray(origin+sideways,end+sideways,player) and _clear_ray(origin-sideways,end-sideways,player):
            return candidate
    return Vector3.ZERO

func tick(delta: float,player: CharacterBody3D) -> float:
    if not active or not is_finite(delta) or delta<=0.0 or not is_instance_valid(player):
        return 0.0
    var trace_before := int(brain.mode)
    var trace_rays_before := diagnostic_rays
    var trace_shapes_before := diagnostic_shapes
    simulation_seconds += delta
    var trace_start := Time.get_ticks_usec() if diagnostics_enabled else 0
    if diagnostics_enabled:
        diagnostic_tick += 1
    var crouched: bool = player.get("crouched")
    var has_visibility := can_see(player,crouched)
    var sight_exposure := last_visibility_exposure
    var target_distance := _flat(brain.target-global_position).length()
    brain.tick(delta,has_visibility,player.global_position,crouched,target_distance<1.25)
    var destination := brain.target
    var speed := WALK_SPEED
    match brain.mode:
        BRAIN.Mode.PATROL:
            destination = _road_point(PATROL_Z[patrol_index])
            if _flat(destination-global_position).length()<1.1:
                patrol_index = posmod(patrol_index+patrol_direction,PATROL_Z.size())
                destination = _road_point(PATROL_Z[patrol_index])
        BRAIN.Mode.INVESTIGATE:
            speed = INVESTIGATE_SPEED
        BRAIN.Mode.PURSUE:
            speed = CHASE_SPEED
        BRAIN.Mode.SEARCH:
            speed = WALK_SPEED*0.65
            # Search around the last known location without tracking the
            # hidden player. Begin at the known point, then sweep offsets.
            if brain.search_time>=2.0:
                var sweep := mini(2,floori((brain.search_time-2.0)/2.0))
                var offsets: Array[Vector3] = [Vector3(2.4,0,1.4),Vector3(-2.4,0,-1.4),Vector3(0,0,2.6)]
                destination = brain.target+offsets[sweep]
        BRAIN.Mode.RETURN:
            destination = _nearest_patrol()
            if _flat(destination-global_position).length()<1.1:
                brain.arrived_at_patrol()
                patrol_index = posmod(patrol_index+patrol_direction,PATROL_Z.size())
    var direct_destination := destination
    destination = _route_destination(destination)
    var using_portal := destination.distance_to(direct_destination)>0.05
    destination = _clamped(destination)
    var offset := _flat(destination-global_position)
    var distance := _flat(player.global_position-global_position).length()
    var moving := offset.length()>(0.16 if using_portal else 0.55)
    if brain.attack_pending or (brain.mode==BRAIN.Mode.PURSUE and distance<1.25 and has_visibility):
        moving = false
    var desired := _steer(offset.normalized(),player) if moving else Vector3.ZERO
    var yaw_before := rotation.y
    if desired.length_squared()>0.01:
        var yaw := atan2(-desired.x,-desired.z)
        rotation.y = lerp_angle(rotation.y,yaw,minf(1.0,delta*7.0))
    elif brain.mode==BRAIN.Mode.SEARCH:
        rotation.y += delta*0.72
    velocity.x = move_toward(velocity.x,desired.x*speed,delta*12.0)
    velocity.z = move_toward(velocity.z,desired.z*speed,delta*12.0)
    velocity.y = -0.1 if is_on_floor() else velocity.y-18.0*delta
    var horizontal := _bounded_horizontal_velocity(global_position,Vector3(velocity.x,0,velocity.z),delta)
    velocity.x = horizontal.x
    velocity.z = horizontal.z
    var before := global_position
    if is_on_floor():
        _try_step(Vector3(velocity.x,0,velocity.z)*delta)
    move_and_slide()
    if is_on_floor():
        grounded_ticks += 1
    var travel := _flat(global_position-before).length()
    _watch_route(delta,destination,moving,has_visibility)
    var environment_audio: Node = get_parent().get_parent().get_node_or_null("EnvironmentalAudio")
    var listener_inside := bool(environment_audio.get("inside")) if is_instance_valid(environment_audio) else false
    threat_audio.update_obstruction(delta,player,listener_inside)
    step_distance += travel
    if step_distance>=MODEL.CONTACT_SPACING:
        step_distance = fmod(step_distance,MODEL.CONTACT_SPACING)
        footsteps += 1
        var surface := "unspecified"
        if is_instance_valid(environment_audio):
            surface = str(environment_audio.call("outdoor_surface",Vector2(global_position.x,global_position.z)))
        var bank: Array = THREAT_AUDIO.surface_bank(surface)
        if bank.is_empty():
            bank = step_clips
        var listener_distance := global_position.distance_to(player.global_position)
        if not bank.is_empty() and listener_distance<=THREAT_AUDIO.CONTACT_RANGE:
            foot.stop()
            foot.stream = bank[step_index%bank.size()]
            foot.pitch_scale = 0.78+float(step_index%3)*0.04
            foot.volume_db = THREAT_AUDIO.foot_gain(surface,brain.mode==BRAIN.Mode.PURSUE)
            foot.play()
            step_index += 1
            threat_audio.step(brain.mode==BRAIN.Mode.PURSUE,surface,listener_distance)
    var vertical_gap := absf(player.global_position.y-global_position.y)
    var attack_distance := _flat(player.global_position-global_position).length()
    var was_winding: bool = brain.attack_pending
    last_damage = brain.advance_attack(delta,attack_distance,can_see(player,crouched) and vertical_gap<1.25)
    if last_damage>0.0:
        attack_pose = 0.38
    elif was_winding and not brain.attack_pending:
        attack_pose = 0.24
    threat_audio.advance(delta,player.global_position.distance_to(global_position),brain.mode==BRAIN.Mode.PURSUE,brain.attack_pending,travel>delta*0.24)
    attack_pose = maxf(0.0,attack_pose-delta)
    var windup := clampf(1.0-brain.windup_remaining/BRAIN.ATTACK_WINDUP,0.0,1.0) if brain.attack_pending else -1.0
    var turn := angle_difference(yaw_before,rotation.y)
    model.animate(delta,travel/maxf(delta,0.0001),brain.mode==BRAIN.Mode.PURSUE,attack_pose>0.0 or brain.attack_pending,footsteps,step_distance,brain.mode==BRAIN.Mode.SEARCH,windup,attack_pose/0.38,turn)
    if diagnostics_enabled:
        _trace({"player_position":_trace_point(player.global_position),"enemy_position":_trace_point(global_position),"route_position":_trace_point(destination),"target_position":_trace_point(brain.target),"crouched":crouched,"kind":"tick","old_mode":trace_before,"visible":has_visibility,"exposure":sight_exposure,"dt":delta,"direct_destination":str(direct_destination),"route_destination":str(destination),"portal":using_portal,"blocked":moving and desired.is_zero_approx(),"travel":travel,"damage":last_damage,"controller_rays":diagnostic_rays-trace_rays_before,"step_shape_queries":diagnostic_shapes-trace_shapes_before,"route_retries":route_retry_count,"exhausted_routes":exhausted_routes,"elapsed_us":Time.get_ticks_usec()-trace_start})
    return last_damage

func _route_destination(destination: Vector3) -> Vector3:
    var level := get_parent().get_parent()
    if level==null:
        return destination
    var buildings := level.get_node_or_null("VillageDestinations")
    if buildings==null:
        return destination
    var ordered: Array[Node3D] = []
    for child in buildings.get_children():
        var building := child as Node3D
        if building==null or not building.has_meta("interior_size"):
            continue
        var size: Vector2 = building.get_meta("interior_size")
        if PORTAL.inside(building.to_local(global_position),size*0.5):
            ordered.push_front(building)
        else:
            ordered.append(building)
    for building in ordered:
        if building==null or not building.has_meta("interior_size"):
            continue
        var size: Vector2 = building.get_meta("interior_size")
        var opening: float = building.get_meta("entry_opening")
        var local_from := building.to_local(global_position)
        var local_to := building.to_local(destination)
        # Prioritize the occupied building's exit, then the target's entrance.
        if PORTAL.inside(local_from,size*0.5) or PORTAL.inside(local_to,size*0.5):
            var next := PORTAL.next_point(local_from,local_to,size*0.5,opening)
            if next.distance_to(local_to)>0.02:
                portal_guidance_ticks += 1
                return building.to_global(next)
    return destination

# Stop at the existing territory edge rather than correcting position after
# collision. Keep the full capsule inside the authored footprint.
func _bounded_horizontal_velocity(at: Vector3,requested: Vector3,delta: float) -> Vector3:
    if delta<=0.0:
        return Vector3.ZERO
    var x := clampf(requested.x,(-HOME_LIMIT_X+BODY_RADIUS-at.x)/delta,(HOME_LIMIT_X-BODY_RADIUS-at.x)/delta)
    var z := clampf(requested.z,(NORTH_LIMIT+BODY_RADIUS-at.z)/delta,(SOUTH_LIMIT-BODY_RADIUS-at.z)/delta)
    # Outside due to external displacement? Permit inward motion but never
    # synthesize speed or teleport back into bounds.
    x = clampf(x,minf(0.0,requested.x),maxf(0.0,requested.x))
    z = clampf(z,minf(0.0,requested.z),maxf(0.0,requested.z))
    return Vector3(x,0,z)

func _watch_route(delta: float,destination: Vector3,moving: bool,visible_now: bool) -> void:
    if not moving:
        slow_progress_seconds = 0.0
        route_retry_count = 0
        route_watch_target = Vector3.INF
        route_best_distance = INF
        return
    var remaining := _flat(destination-global_position).length()
    if not route_watch_target.is_finite() or _flat(destination-route_watch_target).length()>0.75:
        route_watch_target = destination
        route_best_distance = remaining
        slow_progress_seconds = 0.0
        # A moving visible target or search waypoint is not a new retry
        # budget. Progress, not waypoint changes, clears retry count.
        return
    if remaining<=route_best_distance-STALL_PROGRESS:
        route_best_distance = remaining
        slow_progress_seconds = 0.0
        route_retry_count = 0
        return
    slow_progress_seconds += delta
    if slow_progress_seconds<STALL_WINDOW:
        return
    slow_progress_seconds = 0.0
    steer_side *= -1.0
    stalled_recoveries += 1
    route_retry_count = mini(MAX_EVIDENCE_ROUTE_RETRIES,route_retry_count+1)
    if route_retry_count>=MAX_EVIDENCE_ROUTE_RETRIES and not visible_now:
        if brain.abandon_unreachable_target():
            exhausted_routes += 1
            route_retry_count = 0
            route_watch_target = Vector3.INF
            route_best_distance = INF

func _step_query(from: Transform3D,motion: Vector3,collision: KinematicCollision3D=null) -> bool:
    if diagnostics_enabled:
        diagnostic_shapes += 1
    return test_move(from,motion,collision)

func _try_step(motion: Vector3) -> void:
    if motion.length_squared()<0.00001:
        return
    var step := 0.26
    var wall := KinematicCollision3D.new()
    if not _step_query(global_transform,motion,wall) or wall.get_normal().y>cos(floor_max_angle):
        return
    if _step_query(global_transform,Vector3.UP*step):
        return
    var raised := global_transform
    raised.origin.y += step
    if _step_query(raised,motion):
        return
    raised.origin += motion
    var landing := KinematicCollision3D.new()
    if not _step_query(raised,Vector3.DOWN*(step+0.05),landing):
        return
    var lift := step+landing.get_travel().y+0.015
    if landing.get_normal().y>=cos(floor_max_angle) and lift>0.035 and lift<=step:
        global_position.y += lift
        step_ups += 1
