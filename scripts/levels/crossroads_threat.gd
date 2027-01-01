extends CharacterBody3D
## One physical enemy follows the village routes and steers around obstacles.
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const VARIATION = preload("res://scripts/levels/crossroads_run_variation.gd")
const THREAT_AUDIO = preload("res://scripts/levels/crossroads_threat_audio.gd")
var threat_audio: THREAT_AUDIO
const PORTAL = preload("res://scripts/levels/crossroads_threat_portal.gd")
const C07_WINDOWS = preload("res://scripts/levels/c07/windows.gd")
const C07_PURSUIT = preload("res://scripts/levels/c07/pursuit.gd")
const MODEL = preload("res://scripts/levels/crossroads_threat_model.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const PATROL_Z: Array[float] = [-104.0,-78.0,-43.0,-18.0,-43.0,-78.0]
# The single patrol returns along the original spine between district
# visits. These are outdoor waypoints, clear of the reserved footprints.
# A run changes the order of visits, never the senses or number of enemies.
const DISTRICT_ROUTES := [
    # North hamlet, back street and east end of the utility approach.
    [Vector2(-1,-104),Vector2(18,-105),Vector2(20,-132),Vector2(33,-133),
        Vector2(33,-148),Vector2(53,-146),Vector2(60,-151),Vector2(60,-173),
        Vector2(52,-184),Vector2(52,-134),Vector2(-2,-132)],
    # West district and the two western entrances above South Road.
    [Vector2(2,-50),Vector2(-61,-51),Vector2(-87,-52),Vector2(-87,-16),
        Vector2(-86,15),Vector2(-94,59),Vector2(-98,99),Vector2(-96,128),
        Vector2(-87,192),Vector2(-66,190),Vector2(-49,185),Vector2(-38,185),
        Vector2(-38,171),Vector2(-22,154),
        Vector2(-22,141),Vector2(-21,92),Vector2(-19,40),Vector2(-17,-16),
        Vector2(-16,-50),Vector2(1,-73)],
    # North-west cottages and the cart track outside the crop field.
    [Vector2(-2,-132),Vector2(-21,-131),Vector2(-25,-180),Vector2(-49,-180),
        Vector2(-65,-189),Vector2(-88,-184),Vector2(-91,-157),Vector2(-87,-128),
        Vector2(-86,-106),Vector2(-87,-80),Vector2(-91,-55),Vector2(-61,-51),
        Vector2(-43,-50),Vector2(-20,-57),Vector2(-20,-72),Vector2(1,-73)],
    # Centre-east lane, hillside spur and orchard lane.
    [Vector2(2,-46),Vector2(19,-46),Vector2(10,-20),Vector2(12,8),Vector2(32,19),
        Vector2(32,27.5),Vector2(78,30),Vector2(98,31),Vector2(118,31),
        Vector2(137,45),Vector2(136,50),Vector2(125,50),Vector2(102,67),Vector2(76,92),
        Vector2(97,97),Vector2(117,109),Vector2(122,118),Vector2(137,129),
        Vector2(136,134),Vector2(117,109),Vector2(97,97),Vector2(76,92),
        Vector2(56,29),Vector2(32,27.5),Vector2(3,27),Vector2(4,9),Vector2(2,-55)],
    # South-east branch and the upper hillside, clear of the station.
    [Vector2(4,9),Vector2(3,42),Vector2(18,66),Vector2(30,88),Vector2(30,108),
        Vector2(42,111),Vector2(42,123),Vector2(56,130),Vector2(50,147),Vector2(42,158),
        Vector2(57,160),Vector2(71,169),Vector2(70,180),Vector2(54,164),
        Vector2(42,158),Vector2(45,136),Vector2(43,113),Vector2(7,110),
        Vector2(2,67),Vector2(4,9),Vector2(2,-55)]
]
var patrol_route: Array[Vector2] = []
var _c07 := C07_PURSUIT.new()
const RUIN_PURSUIT = preload("res://scripts/levels/reclamation/guide.gd")
var _ruin := RUIN_PURSUIT.new()
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const WALK_SPEED := Motor.WALK
const INVESTIGATE_SPEED := Motor.HURRY
const CHASE_SPEED := Motor.RUN
const WEST_LIMIT := -110.0
const EAST_LIMIT := 152.0
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const SOUTH_LIMIT := SAFETY.SOUTH_LIMIT
const NORTH_LIMIT := -214.0
const BODY_RADIUS := 0.29
const STALL_WINDOW := 1.25
const STALL_PROGRESS := 0.15
const MAX_EVIDENCE_ROUTE_RETRIES := 2
var brain := BRAIN.new()
var land = PROFILE.new()
var model: MODEL
var foot: AudioStreamPlayer3D
var step_clips: Array[AudioStream] = []
const MAX_HEALTH := 100
const STAGGER_SECONDS := 0.42
const FALL_SECONDS := 0.88
var health := MAX_HEALTH
const LOOT_GROUP := &"fallen_patrol"
const LOOT_BOUNDS := AABB(Vector3(-0.34,0.0,-0.86),Vector3(0.68,0.42,1.88))
var loot: Dictionary = {}
var downed := false
var stagger_remaining := 0.0
var fall_elapsed := 0.0
var _fall_basis := Basis.IDENTITY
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
const GAMEPLAY_NOISE_KINDS := ["footstep","landing","door","fixture","drawer","case","distraction","gunshot"]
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
var _ground_query := PhysicsRayQueryParameters3D.new()
var _uneven_time := 0.0
var _probe_count := 0
var simulation_seconds := 0.0
var noise_material := "unspecified"
var last_visibility_exposure := 1.0
var last_silhouette_light := 0.0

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
    model.floor_sample = _floor_height
    _ground_query.collision_mask = 1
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

func _build_patrol(run_number: int) -> void:
    patrol_route.clear()
    for i in range(DISTRICT_ROUTES.size()):
        for z in PATROL_Z:
            patrol_route.append(Vector2(land.main_road_x(z),z))
        var district := posmod(run_number-1+i,DISTRICT_ROUTES.size())
        patrol_route.append_array(DISTRICT_ROUTES[district])

func _patrol_point(index: int) -> Vector3:
    var point := patrol_route[index]
    return Vector3(point.x,land.surface_height_at(point.x,point.y)+0.07,point.y)

func start_patrol(run_number: int=1) -> void:
    # Repeatable per-run variation, while the first expedition preserves the
    # onboarding patrol used by the existing acceptance fixture.
    _ruin = RUIN_PURSUIT.new()
    diagnostic_run = run_number
    _build_patrol(run_number)
    var start_index := VARIATION.patrol_start(run_number)
    patrol_direction = VARIATION.patrol_direction(run_number)
    patrol_index = posmod(start_index+patrol_direction,patrol_route.size())
    global_position = _patrol_point(start_index)
    var heading := patrol_route[patrol_index]-patrol_route[start_index]
    rotation.y = atan2(-heading.x,-heading.y)
    brain.reset(global_position)
    last_noise_event = 0
    diagnostic_tick = 0
    diagnostic_rays = 0
    diagnostic_shapes = 0
    simulation_seconds = 0.0
    noise_material = "unspecified"
    last_visibility_exposure = 1.0
    last_silhouette_light = 0.0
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
    health = MAX_HEALTH
    _reset_loot()
    downed = false
    stagger_remaining = 0.0
    fall_elapsed = 0.0
    collision_mask = 3
    _uneven_time = 0.0
    _probe_count = 0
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
    _reset_loot()
    downed = false
    stagger_remaining = 0.0
    collision_layer = 0
    velocity = Vector3.ZERO
    last_damage = 0.0
    silence_audio()
    hide()

# Receive the combined impacts of one discharge, even for buckshot.
# The player can interrupt a telegraphed hit up to the tick it would land.
func receive_hit(damage: int) -> void:
    if damage<=0 or not active:
        return
    health = maxi(0,health-damage)
    velocity.x = 0.0
    velocity.z = 0.0
    attack_pose = 0.0
    last_damage = 0.0
    brain.attack_pending = false
    brain.windup_remaining = 0.0
    brain.attack_wait = maxf(brain.attack_wait,BRAIN.MISSED_ATTACK_COOLDOWN)
    if health>0:
        stagger_remaining = STAGGER_SECONDS
        return
    active = false
    downed = true
    collision_layer = 0
    collision_mask = 0
    stagger_remaining = 0.0
    velocity = Vector3.ZERO
    silence_audio()
    _fall_basis = _clear_fall()
    model.begin_fall()

func _clear_fall() -> Basis:
    # Pick the first clear axis for the shoulders and boots. Sample the
    # floor on both ends once, so a body on a grade follows the ground.
    var space := get_world_3d().direct_space_state
    var center := global_position + Vector3.UP * 0.34
    for angle in [0.0, PI*0.25, -PI*0.25, PI*0.5, -PI*0.5, PI]:
        var turn := Basis(Vector3.UP,float(angle))
        var back := global_basis * turn.z
        var samples: Array[float] = []
        for reach in [1.06,-0.90]:
            var end := center + back*float(reach)
            if not space.intersect_ray(PhysicsRayQueryParameters3D.create(center,end,1,[get_rid()])).is_empty():
                break
            var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(end,end-Vector3.UP*0.72,1,[get_rid()]))
            if ground.is_empty() or ground.normal.y<0.70:
                break
            samples.append(ground.position.y)
        if samples.size()==2:
            return turn * Basis(Vector3.RIGHT,atan2(samples[1]-samples[0],1.96))
    return Basis.IDENTITY

func advance_fall(delta: float) -> void:
    if not downed or fall_elapsed>=FALL_SECONDS:
        return
    fall_elapsed = minf(FALL_SECONDS,fall_elapsed+delta)
    model.collapse(fall_elapsed/FALL_SECONDS,_fall_basis)
    if fall_elapsed>=FALL_SECONDS:
        add_to_group(LOOT_GROUP)

func _reset_loot() -> void:
    if is_in_group(LOOT_GROUP):
        remove_from_group(LOOT_GROUP)
    loot.clear()

# Fallen patrols have no physics collider. Test the visible segment in the
# settled model frame so slopes and alternate fall directions are respected.
func loot_hit_distance(origin: Vector3, end: Vector3) -> float:
    var local := model.to_local(origin)
    var hit: Variant = LOOT_BOUNDS.intersects_segment(local,model.to_local(end))
    return INF if hit==null else local.distance_to(hit)

func silence_audio() -> void:
    if is_instance_valid(foot):
        foot.stop()
        foot.stream = null
    if is_instance_valid(threat_audio):
        threat_audio.silence()

func _in_bounds(at: Vector3) -> bool:
    return at.is_finite() and at.x>=WEST_LIMIT and at.x<=EAST_LIMIT and at.z>=NORTH_LIMIT and not SAFETY.protected_south(at)

func _clamped(at: Vector3) -> Vector3:
    var x := clampf(at.x,WEST_LIMIT+BODY_RADIUS,EAST_LIMIT-BODY_RADIUS)
    var z := clampf(at.z,NORTH_LIMIT+BODY_RADIUS,SAFETY.VILLAGE_END-BODY_RADIUS)
    var top := SOUTH_LIMIT-BODY_RADIUS
    var left := SAFETY.WEST_EDGE-BODY_RADIUS
    var right := SAFETY.EAST_EDGE+BODY_RADIUS
    # A search offset can land inside the protected corridor. Guide to
    # the nearest face that the entire capsule can actually reach.
    if z>top and x>left and x<right:
        if z-top<=minf(x-left,right-x):
            z = top
        else:
            x = left if x-left<right-x else right
    return Vector3(x,land.surface_height_at(x,z),z)

func _flat(at: Vector3) -> Vector3:
    return Vector3(at.x,0,at.z)

# Sample the two sole targets on steps and rough ground only. This
# corrects presentation without letting a boot move the collision body.
func _floor_height(foot: Vector3,fallback: float) -> float:
    if _probe_count<=0:
        return fallback
    _probe_count -= 1
    var at := to_global(foot)
    _ground_query.from = at+Vector3.UP*0.28
    _ground_query.to = at-Vector3.UP*0.32
    if diagnostics_enabled:
        diagnostic_rays += 1
    var hit := get_world_3d().direct_space_state.intersect_ray(_ground_query)
    if hit.is_empty() or hit.normal.y<cos(floor_max_angle):
        return fallback
    return hit.position.y-global_position.y

func _clear_ray(a: Vector3,b: Vector3,player: CharacterBody3D,through_glass := false) -> bool:
    var exclude: Array[RID] = [get_rid(),player.get_rid()]
    var query := PhysicsRayQueryParameters3D.create(a,b,1,exclude)
    var space := get_world_3d().direct_space_state
    # At most two panes (one house). Only the visual sensor opts in.
    for i in 3:
        if diagnostics_enabled:
            diagnostic_rays += 1
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            return true
        if not through_glass or i == 2:
            return false
        var beyond := C07_WINDOWS.sight_exit(hit,b)
        if not beyond.is_finite():
            return false
        query.from = beyond
    return false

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

# Map-specific attenuation belongs at the listener. Both campaign and
# practice units pass through the same event validation and occlusion checks.
func _footstep_transmission() -> float:
    return 1.0

func _sight_transmission(_eye: Vector3,_target: Vector3) -> float:
    return 1.0

func _silhouette_light(_target: Vector3) -> float:
    return 0.0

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
    if kind=="footstep" and source_id=="player":
        radius *= _footstep_transmission()
        if distance>radius:
            return _noise_result("masked",kind,event_id,source_id,at,radius,false)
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

func can_see(player: CharacterBody3D,crouched: bool,through_glass := true) -> bool:
    last_visibility_exposure = 1.0
    last_silhouette_light = 0.0
    if not active or not is_instance_valid(player) or not _in_bounds(player.global_position):
        return false
    var offset := _flat(player.global_position-global_position)
    var distance := offset.length()
    var forward := -global_basis.z
    var eye := global_position+Vector3.UP*1.68
    var target := player.global_position+Vector3.UP*(0.80 if crouched else 1.38)
    var exposure := _visibility_exposure(player,eye)
    var transmission := 1.0
    var light := 0.0
    if distance>BRAIN.CLOSE_SIGHT and distance<=BRAIN.SIGHT_STANDING:
        transmission = _sight_transmission(eye,target)
        light = _silhouette_light(target)
        # Strong backlighting restores contrast up to the normal stance limit.
        exposure = lerpf(exposure,1.0,light)
        transmission = lerpf(transmission,1.0,light)
    last_visibility_exposure = exposure*transmission
    if not BRAIN.sight_candidate(distance,forward.dot(offset.normalized()),crouched,exposure,transmission):
        return false
    if not _clear_ray(eye,target,player,through_glass):
        return false
    last_silhouette_light = light
    return true

func _nearest_patrol() -> Vector3:
    var at := Vector2(global_position.x,global_position.z)
    var best := INF
    var selected := 0
    # The same road waypoint occurs on several legs. Rejoin the current
    # leg on ties so a distraction cannot restart the whole patrol cycle.
    for step in patrol_route.size():
        var i := posmod(patrol_index+step*patrol_direction,patrol_route.size())
        var distance := patrol_route[i].distance_squared_to(at)
        if distance<best:
            best = distance
            selected = i
    patrol_index = selected
    return _patrol_point(selected)

func _steer(direction: Vector3,player: CharacterBody3D,reach: float=1.45) -> Vector3:
    if direction.length_squared()<0.001:
        return Vector3.ZERO
    var origin := global_position+Vector3.UP*0.8
    # Choose a local clearance corridor, including shoulder-width rays.
    # Persistent side preference discourages oscillation at obstacles.
    for angle in [0.0,0.55*steer_side,-0.55*steer_side,1.10*steer_side,-1.10*steer_side,1.57*steer_side,-1.57*steer_side]:
        var candidate := direction.rotated(Vector3.UP,float(angle))
        var sideways := candidate.cross(Vector3.UP).normalized()*0.30
        var end := origin+candidate*reach
        if not _in_bounds(end):
            continue
        if _clear_ray(origin,end,player) and _clear_ray(origin+sideways,end+sideways,player) and _clear_ray(origin-sideways,end-sideways,player):
            return candidate
    return Vector3.ZERO

func tick(delta: float,player: CharacterBody3D) -> float:
    if not active or not is_finite(delta) or delta<=0.0 or not is_instance_valid(player):
        return 0.0
    if stagger_remaining>0.0:
        stagger_remaining = maxf(0.0,stagger_remaining-delta)
        velocity.y = -0.1 if is_on_floor() else velocity.y-18.0*delta
        move_and_slide()
        model.stagger(delta,1.0-stagger_remaining/STAGGER_SECONDS,footsteps,step_distance)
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
    brain.tick(delta,has_visibility,player.global_position,crouched,target_distance<1.25,last_silhouette_light)
    var destination := brain.target
    var speed := WALK_SPEED
    match brain.mode:
        BRAIN.Mode.PATROL:
            destination = _patrol_point(patrol_index)
            if _flat(destination-global_position).length()<1.1:
                patrol_index = posmod(patrol_index+patrol_direction,patrol_route.size())
                destination = _patrol_point(patrol_index)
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
                patrol_index = posmod(patrol_index+patrol_direction,patrol_route.size())
    var direct_destination := destination
    destination = _around_south(_clamped(_route_destination(destination)))
    var using_portal := _flat(destination-direct_destination).length()>0.05
    var offset := _flat(destination-global_position)
    var distance := _flat(player.global_position-global_position).length()
    var reach := 1.45
    var stop := 0.16 if using_portal else 0.55
    if _c07.active or _ruin.active:
        # Don't look through the far wall after a short turn. Slow down for
        # the landing or jamb so momentum cannot carry us past the next leg.
        reach = minf(reach,offset.length())
        if using_portal:
            stop = 0.075
            speed = minf(speed,sqrt(16.0*maxf(0.0,offset.length()-0.05)))
    var moving := offset.length()>stop
    if brain.attack_pending or (brain.mode==BRAIN.Mode.PURSUE and distance<1.25 and has_visibility):
        moving = false
    var desired := _steer(offset.normalized(),player,reach) if moving else Vector3.ZERO
    var yaw_before := rotation.y
    if desired.length_squared()>0.01:
        rotation.y = Motor.facing(rotation.y,desired,delta)
    elif brain.mode==BRAIN.Mode.SEARCH:
        rotation.y += delta*0.72
    model.braking = desired.is_zero_approx() or velocity.dot(desired)<-0.05
    var drive := Motor.drive(velocity,desired,rotation.y,speed,delta)
    velocity.x = drive.x
    velocity.z = drive.z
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
    var measured_speed := travel/maxf(delta,0.0001)
    var turn := angle_difference(yaw_before,rotation.y)
    step_distance = Motor.advance_phase(step_distance,travel,measured_speed,turn/maxf(delta,0.0001),not model.feet.moving and measured_speed>0.025)
    if step_distance>=MODEL.CONTACT_SPACING:
        step_distance = fmod(step_distance,MODEL.CONTACT_SPACING)
        footsteps += 1
        var surface := "unspecified"
        if is_instance_valid(environment_audio):
            if environment_audio.has_method("surface_at"):
                surface = str(environment_audio.call("surface_at",global_position))
            else:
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
    last_damage = brain.advance_attack(delta,attack_distance,can_see(player,crouched,false) and vertical_gap<1.25)
    if last_damage>0.0:
        attack_pose = 0.38
    elif was_winding and not brain.attack_pending:
        attack_pose = 0.24
    threat_audio.advance(delta,player.global_position.distance_to(global_position),brain.mode==BRAIN.Mode.PURSUE,brain.attack_pending,travel>delta*0.24)
    attack_pose = maxf(0.0,attack_pose-delta)
    var windup := clampf(1.0-brain.windup_remaining/BRAIN.ATTACK_WINDUP,0.0,1.0) if brain.attack_pending else -1.0
    var local_motion := global_basis.transposed()*_flat(global_position-before)
    var ground := global_basis.transposed()*get_floor_normal() if is_on_floor() else Vector3.UP
    _uneven_time = maxf(0.0,_uneven_time-delta)
    var rise := global_position.y-before.y
    if is_on_floor() and absf(rise)>0.05 and absf(rise)<=0.4:
        model.absorb_step(rise)
    if is_on_floor() and (absf(rise)>0.018 or ground.y<0.99):
        _uneven_time = 0.52
    if is_on_floor() and _uneven_time>0.0:
        _ground_query.exclude = [get_rid(),player.get_rid()]
        _probe_count = 2
    model.animate(delta,measured_speed,brain.mode==BRAIN.Mode.PURSUE,attack_pose>0.0 or brain.attack_pending,footsteps,step_distance,brain.mode==BRAIN.Mode.SEARCH,windup,attack_pose/0.38,turn,local_motion,ground)
    if diagnostics_enabled:
        _trace({"player_position":_trace_point(player.global_position),"enemy_position":_trace_point(global_position),"route_position":_trace_point(destination),"target_position":_trace_point(brain.target),"crouched":crouched,"kind":"tick","old_mode":trace_before,"visible":has_visibility,"exposure":sight_exposure,"dt":delta,"direct_destination":str(direct_destination),"route_destination":str(destination),"portal":using_portal,"blocked":moving and desired.is_zero_approx(),"travel":travel,"damage":last_damage,"controller_rays":diagnostic_rays-trace_rays_before,"step_shape_queries":diagnostic_shapes-trace_shapes_before,"route_retries":route_retry_count,"exhausted_routes":exhausted_routes,"elapsed_us":Time.get_ticks_usec()-trace_start})
    return last_damage

func _route_destination(destination: Vector3) -> Vector3:
    _c07.active = false
    _ruin.active = false
    var level := get_parent().get_parent()
    if level==null:
        return destination
    # C07 uses the rear-left floor datum and has a fenced, turning approach.
    # AF06 houses have their own local clearance maps.
    var pilot := level.get_node_or_null(^"Houses/C07") as Node3D
    if pilot!=null and not pilot.is_in_group(&"af05_c07"):
        pilot = null
    if pilot!=null:
        var guided := _c07.next_point(pilot,global_position,destination)
        if _c07.active:
            if _flat(guided-destination).length()>0.05:
                portal_guidance_ticks += 1
            return guided
    var homes := level.get_node_or_null(^"Houses")
    if homes!=null:
        for home in homes.get_children():
            if not home.is_in_group(&"af06_ruin"):
                continue
            var guided := _ruin.next_point(home,global_position,destination)
            if _ruin.active:
                if _flat(guided-destination).length()>0.05:
                    portal_guidance_ticks += 1
                return guided
    # Leave the current room before approaching another one. Empty outdoor
    # cache markers and unstaged plots are not portals.
    var target_room: Node3D
    for group in ["VillageDestinations","FieldBuildings","Houses"]:
        var buildings := level.get_node_or_null(group)
        if buildings==null:
            continue
        for child in buildings.get_children():
            var building := child as Node3D
            if building==null or building==pilot or not building.has_meta("interior_size") or not building.has_meta("entry_opening"):
                continue
            var size: Vector2 = building.get_meta("interior_size")
            if PORTAL.inside(building.to_local(global_position),size*0.5):
                return _portal_point(building,destination)
            if PORTAL.inside(building.to_local(destination),size*0.5):
                target_room = building
    if target_room!=null:
        return _portal_point(target_room,destination)
    return destination

func _portal_point(building: Node3D,destination: Vector3) -> Vector3:
    var size: Vector2 = building.get_meta("interior_size")
    var opening := float(building.get_meta("entry_opening"))
    var entry: Vector3 = building.get_meta("entry_local",Vector3.ZERO)
    var local_from := building.to_local(global_position)
    var local_to := building.to_local(destination)
    var next := PORTAL.next_point(local_from,local_to,size*0.5,opening,entry.x)
    if next.distance_to(local_to)<=0.02:
        return destination
    portal_guidance_ticks += 1
    return building.to_global(next)

# If a straight line cuts the protected road, round its north corner.
# A path between the two side lanes visits both corners in turn.
func _around_south(destination: Vector3) -> Vector3:
    var origin := global_position
    var top := SOUTH_LIMIT-BODY_RADIUS
    var left := SAFETY.WEST_EDGE-BODY_RADIUS
    var right := SAFETY.EAST_EDGE+BODY_RADIUS
    if maxf(origin.z,destination.z)<=top or maxf(origin.x,destination.x)<=left or minf(origin.x,destination.x)>=right:
        return destination
    var south := origin if origin.z>top else destination
    if minf(origin.z,destination.z)<=top:
        var crossing := lerpf(origin.x,destination.x,(top-origin.z)/(destination.z-origin.z))
        if (south.x<=left and crossing<=left) or (south.x>=right and crossing>=right):
            return destination
    var x := left-1.8 if south.x<=left else right+1.8
    return Vector3(x,origin.y,top-1.8)

# Clip the intended motion before collision. The safe South Road corridor
# cuts into the village from the south, between two traversable lanes.
func _bounded_horizontal_velocity(at: Vector3,requested: Vector3,delta: float) -> Vector3:
    if delta<=0.0:
        return Vector3.ZERO
    var west := WEST_LIMIT+BODY_RADIUS
    var east := EAST_LIMIT-BODY_RADIUS
    var south := SAFETY.VILLAGE_END-BODY_RADIUS
    var left := SAFETY.WEST_EDGE-BODY_RADIUS
    var right := SAFETY.EAST_EDGE+BODY_RADIUS
    var top := SOUTH_LIMIT-BODY_RADIUS
    if at.z>top:
        if at.x<=left:
            east = left
        elif at.x>=right:
            west = right
        else:
            south = top
    elif maxf(at.x,at.x+requested.x*delta)>left and minf(at.x,at.x+requested.x*delta)<right:
        south = top
    var x := clampf(requested.x,(west-at.x)/delta,(east-at.x)/delta)
    var z := clampf(requested.z,(NORTH_LIMIT+BODY_RADIUS-at.z)/delta,(south-at.z)/delta)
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
