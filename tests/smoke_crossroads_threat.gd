extends SceneTree
const PORTAL = preload("res://scripts/levels/crossroads_threat_portal.gd")
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const THREAT = preload("res://scripts/levels/crossroads_threat.gd")
const VARIATION = preload("res://scripts/levels/crossroads_run_variation.gd")
const RECORDER = preload("res://tools/dread/encounter_recorder.gd")
const MODEL = preload("res://scripts/levels/crossroads_threat_model.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const INDOOR = preload("res://dev/reviews/threat/dread_interior_fixture.tscn")
const ACOUSTICS = preload("res://scripts/levels/field_acoustics.gd")
var failures: Array[String] = []
var checks := 0
var land := PROFILE.new()
var baseline_tick_us: Array[int] = []

class TestPlayer extends CharacterBody3D:
    var crouched := false

class VisibilityWorld extends Node3D:
    var exposure := 1.0
    func dread_exposure_at(_at: Vector3) -> float:
        return exposure

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool,why: String) -> void:
    checks += 1
    if not value:
        failures.append(why)

func _body(parent: Node3D,at: Vector3,size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)
    parent.add_child(body)
    body.position = at
    return body

func _step(frames: int) -> void:
    for i in range(frames):
        await physics_frame

func _run() -> void:
    _baseline_controls()
    _diagnostic_controls()
    _intelligence_controls()
    await _creature_controls()
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    check(brain.mode==BRAIN.Mode.PATROL,"Initial state not patrol")
    check(BRAIN.hearing_radius(true,false,false)==4.5,"Crouched radius wrong")
    check(BRAIN.hearing_radius(false,false,false)==14.0,"Walking radius wrong")
    check(BRAIN.hearing_radius(false,true,false)==32.0,"Sprinting radius wrong")
    check(is_equal_approx(BRAIN.hearing_radius(false,true,true),26.24),"Indoor attenuation wrong")
    check(BRAIN.audible(20.0,32.0,false),"Sprint should be heard in range")
    check(not BRAIN.audible(20.0,32.0,true),"Occluded sound not attenuated")
    check(not BRAIN.audible(5.0,4.5,false),"Distant crouch heard")
    check(BRAIN.sight_candidate(3.0,-1.0,true),"Near detection not omnidirectional")
    check(not BRAIN.sight_candidate(20.0,0.0,false),"Peripheral sight exceeded cone")
    check(not BRAIN.sight_candidate(15.0,1.0,true),"Crouched sight range exceeded")
    check(BRAIN.sight_candidate(20.0,1.0,false),"Standing sight not recognized")
    brain.hear(Vector3(10,0,0))
    check(brain.mode==BRAIN.Mode.INVESTIGATE and brain.target==Vector3(10,0,0),"Hearing failed to investigate")
    brain.tick(0.1,false,Vector3.ZERO,false,true)
    check(brain.mode==BRAIN.Mode.SEARCH,"Arrival did not begin search")
    brain.tick(8.1,false,Vector3.ZERO,false,true)
    check(brain.mode==BRAIN.Mode.RETURN,"Search did not expire")
    brain.arrived_at_patrol()
    check(brain.mode==BRAIN.Mode.PATROL,"Return did not resume patrol")
    brain.tick(0.2,true,Vector3(0,0,4),false,false)
    check(brain.mode==BRAIN.Mode.PATROL,"Vision acquired too early")
    brain.tick(0.16,true,Vector3(0,0,4),false,false)
    check(brain.mode==BRAIN.Mode.PURSUE and brain.sight_count==1,"Standing sight did not acquire")
    check(brain.advance_attack(0.1,2.0,true)==0.0 and not brain.attack_pending,"Attack exceeded reach")
    check(brain.advance_attack(0.1,1.2,false)==0.0 and not brain.attack_pending,"Attack through cover accepted")
    check(brain.advance_attack(0.1,1.2,true)==0.0 and brain.attack_pending,"Attack windup missing")
    check(brain.advance_attack(0.2,1.2,true)==0.0,"Damage before windup finished")
    check(brain.advance_attack(0.16,1.2,true)==22.0 and not brain.attack_pending,"Valid strike rejected")
    check(brain.advance_attack(0.1,1.2,true)==0.0 and not brain.attack_pending,"Attack cooldown bypassed")
    brain.tick(1.5,true,Vector3(0,0,1),false,false)
    check(brain.advance_attack(0.1,1.2,true)==0.0 and brain.attack_pending,"Attack cooldown failed to expire")
    check(brain.advance_attack(0.1,2.0,true)==0.0 and not brain.attack_pending and brain.missed_attacks==1,"Leaving range did not evade attack")
    brain.tick(0.6,true,Vector3(0,0,1),false,false)
    brain.advance_attack(0.1,1.2,true)
    check(brain.advance_attack(0.1,1.2,false)==0.0 and not brain.attack_pending,"Breaking sight did not cancel strike")
    brain.tick(0.6,true,Vector3(0,0,1),false,false)
    brain.advance_attack(0.1,1.2,true)
    check(brain.advance_attack(0.36,1.2,true)==22.0,"Attack after evasion cooldown failed")
    brain.tick(2.21,false,Vector3(90,0,90),false,false)
    check(brain.mode==BRAIN.Mode.SEARCH and brain.target==Vector3(0,0,1),"Lost sight tracked hidden player")
    brain.reset(Vector3.ZERO)
    brain.tick(0.5,true,Vector3(0,0,4),true,false)
    check(brain.mode==BRAIN.Mode.PATROL,"Crouched acquisition too fast")
    brain.tick(0.16,true,Vector3(0,0,4),true,false)
    check(brain.mode==BRAIN.Mode.PURSUE,"Crouched acquisition never completed")
    # Authored portal geometry: front approach, flank, rear and exit.
    var half := Vector2(3.0,3.0)
    var inside_target := Vector3(1.0,0.0,-1.0)
    check(PORTAL.inside(inside_target,half),"Interior classifier rejected room")
    check(not PORTAL.inside(Vector3(0,0,3.5),half),"Exterior classified as room")
    check(PORTAL.next_point(Vector3(0,0,6),inside_target,half,1.55).is_equal_approx(Vector3(0,0,2.05)),"Aligned approach did not enter portal")
    check(PORTAL.next_point(Vector3(2,0,6),inside_target,half,1.55).is_equal_approx(Vector3(0,0,4.5)),"Off-center approach did not align")
    check(PORTAL.next_point(Vector3(4,0,0),inside_target,half,1.55).is_equal_approx(Vector3(3.85,0,4.5)),"Flank approach did not go around wall")
    check(PORTAL.next_point(Vector3(0,0,-5),inside_target,half,1.55).is_equal_approx(Vector3(3.85,0,-5)),"Rear approach did not route outside")
    check(PORTAL.next_point(Vector3(3.7,0,-5),inside_target,half,1.55).is_equal_approx(Vector3(3.85,0,4.5)),"Rear corner failed to advance toward front")
    check(PORTAL.next_point(Vector3(1.5,0,0),Vector3(4,0,6),half,1.55).is_equal_approx(Vector3(0,0,2.05)),"Interior exit did not align")
    check(PORTAL.next_point(Vector3(0,0,2),Vector3(4,0,6),half,1.55).is_equal_approx(Vector3(0,0,4.5)),"Aligned exit did not cross threshold")
    check(PORTAL.next_point(Vector3(0,0,0),inside_target,half,1.55)==inside_target,"Interior target unnecessarily rerouted")
    # Headless physics fixture: real body, occluder, ray and gravity.
    var fixture := VisibilityWorld.new()
    root.add_child(fixture)
    var z := -104.0
    var x: float = land.main_road_x(z)
    var y: float = land.surface_height_at(x,z)
    _body(fixture,Vector3(x,y-0.25,z),Vector3(80,0.5,80))
    var player := TestPlayer.new()
    player.collision_layer = 2
    player.collision_mask = 1
    var hit := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.78
    hit.shape = capsule
    hit.position.y = 0.89
    player.add_child(hit)
    fixture.add_child(player)
    player.position = Vector3(x,y+0.04,z+8.0)
    var enemy := THREAT.new()
    fixture.add_child(enemy)
    _patrol_variation_controls(enemy)
    enemy.start_patrol()
    var d13_start := failures.size()
    var d13_original := player.global_position
    player.global_position = Vector3(0,0,118.01)
    check(not enemy.can_see(player,false),"D13 protected south denies sight")
    check(not enemy.hear(player.global_position,1000.0,player),"D13 protected south rejects even loud noise")
    player.global_position = d13_original
    enemy.start_patrol()
    if failures.size()==d13_start:
        print("AF03_D13_BOUNDARY: PASS")
    check(not enemy.diagnostics_enabled and enemy.diagnostic_records.is_empty(),"D15.1 diagnostics disabled by default")
    check(enemy.begin_diagnostics(),"D15.1 editor-only diagnostic opt-in")
    await _step(3)
    check(enemy.active and enemy.visible and enemy.collision_layer==1,"Threat activation failed")
    check(enemy.can_see(player,false),"Clear forward sight failed")
    var d08_start := failures.size()
    check(is_equal_approx(BRAIN.night_exposure(0.0),0.90) and is_equal_approx(BRAIN.night_exposure(24.0),0.65),"D08 authored exposure endpoints")
    check(BRAIN.night_exposure(12.0)<0.90 and BRAIN.night_exposure(12.0)>0.65,"D08 continuous verge transition")
    check(BRAIN.sight_candidate(3.0,-1.0,true,0.65),"D08 close sight unchanged")
    check(not BRAIN.sight_candidate(9.5,1.0,true,0.65) and BRAIN.sight_candidate(9.5,1.0,true,1.0),"D08 equal distance dark vs exposed")
    check(not BRAIN.sight_candidate(25.0,1.0,false,2.0),"D08 exposure never expands original reach")
    check(not BRAIN.sight_candidate(5.0,1.0,false,NAN),"D08 invalid exposure rejected")
    var original_position := player.global_position
    player.global_position = original_position+Vector3(0,0,1.5)
    var visibility_head := Node3D.new()
    visibility_head.name = "Head"
    player.add_child(visibility_head)
    var lamp := SpotLight3D.new()
    lamp.name = "Flashlight"
    lamp.position.y = 1.38
    lamp.spot_range = 15.0
    lamp.spot_angle = 25.0
    visibility_head.add_child(lamp)
    lamp.hide()
    fixture.exposure = 0.65
    check(not enemy.can_see(player,true),"D08 dark crouched target outside exposure range")
    lamp.show()
    lamp.look_at(lamp.global_position+Vector3.FORWARD*-1.0)
    check(not enemy.can_see(player,true),"D08 flashlight pointed away grants no exposure")
    lamp.look_at(enemy.global_position+Vector3.UP*1.68)
    check(enemy.can_see(player,true),"D08 actual aimed flashlight restores bounded exposure")
    lamp.spot_range = 2.0
    check(not enemy.can_see(player,true),"D08 flashlight cannot reveal beyond its range")
    lamp.spot_range = 15.0
    var wall := _body(fixture,Vector3(x,y+1.5,z+4),Vector3(5,3,0.35))
    await _step(3)
    check(not enemy.can_see(player,false),"Physical wall failed to block sight")
    check(not enemy.can_see(player,true),"D08 aimed beam cannot bypass physical wall")
    lamp.hide()
    fixture.exposure = 1.0
    player.global_position = original_position
    if failures.size()==d08_start:
        print("AF03_D08_VISIBILITY: PASS")
    check(not enemy.hear(player.global_position,14.0,player),"Wall failed to attenuate distant walk")
    check(enemy.hear(player.global_position,32.0,player),"Nearby sprint should penetrate attenuated range")
    check(enemy.hear(player.global_position,32.0,player,"footstep",1,"player","gravel"),"D02 valid gameplay sound")
    check(enemy.diagnostic_records[-1]["material"]=="gravel","D03 typed noise retains surface classification")
    var heard_before := enemy.brain.heard_count
    var rays_before := enemy.diagnostic_rays
    var remembered := enemy.brain.last_heard
    check(not enemy.hear(player.global_position,32.0,player,"footstep",1,"player"),"D02 duplicate event rejected")
    check(not enemy.hear(player.global_position,32.0,player,"cosmetic",2,"ui"),"D02 cosmetic event rejected")
    check(not enemy.hear(Vector3(INF,0,0),32.0,player,"landing",2,"player"),"D02 nonfinite position rejected")
    check(not enemy.hear(player.global_position,0.0,player,"landing",2,"player"),"D02 invalid radius rejected")
    check(enemy.brain.heard_count==heard_before and enemy.brain.last_heard==remembered and enemy.diagnostic_rays==rays_before,"D02 rejected stimuli do not query or update knowledge")
    check(not enemy.hear(Vector3(1000,0,1000),32.0,player,"distraction",2,"stone"),"D02 outside patrol bounds rejected")
    check(not enemy.hear(player.global_position,32.0,player,"distraction",2,"stone"),"D02 rejected event cannot be replayed")
    check(enemy.brain.heard_count==heard_before and enemy.diagnostic_rays==rays_before,"D02 stale event does not query or update knowledge")
    wall.queue_free()
    await _step(3)
    check(enemy.can_see(player,false),"Sight did not recover after wall removed")
    enemy.brain.reset(enemy.global_position)
    for i in range(50):
        await physics_frame
        var started := Time.get_ticks_usec()
        enemy.tick(1.0/60.0,player)
        baseline_tick_us.append(Time.get_ticks_usec()-started)
    check(enemy.brain.mode==BRAIN.Mode.PURSUE,"Physical tick failed to acquire pursuit")
    check(enemy.grounded_ticks>0,"Threat failed to ground on collision floor")
    check(enemy.global_position.z>z+0.2,"Threat did not physically move")
    player.global_position = enemy.global_position+Vector3(0,0,1.3)
    await _step(2)
    var damage := 0.0
    for i in range(35):
        await physics_frame
        var started := Time.get_ticks_usec()
        damage += enemy.tick(1.0/60.0,player)
        baseline_tick_us.append(Time.get_ticks_usec()-started)
    check(damage==22.0,"Physical contact damage missing or repeated")
    _baseline_cost_receipt()
    check(enemy.diagnostic_tick==85 and enemy.diagnostic_dropped==0,"D15.1 live controller tick count")
    var traced_ticks := 0
    var traced_rays := 0
    var traced_shapes := 0
    for record in enemy.diagnostic_records:
        if record["kind"]=="tick":
            traced_ticks += 1
            traced_rays += int(record["controller_rays"])
            traced_shapes += int(record["step_shape_queries"])
            check(int(record["controller_rays"])<=23 and int(record["step_shape_queries"])<=4,"D03 explicit controller query ceiling")
    check(traced_ticks==85 and traced_rays>0,"D15.1 actual controller ray counts captured")
    print("AF03_D151_LIVE: ",JSON.stringify({"ticks":traced_ticks,"controller_rays":traced_rays,"step_shape_queries":traced_shapes,"records":enemy.diagnostic_records.size(),"dropped":enemy.diagnostic_dropped,"scope":"synthetic_floor_wall"}))
    var ledger := STATE.new()
    var condition := CONDITION.new()
    ledger.begin()
    ledger.inspect("store_stock")
    ledger.take("store_stock","bandage")
    condition.health -= damage
    check(condition.use(ledger,"bandage") and condition.health==100.0,"Injury treatment did not recover health")
    _navigation_controls(enemy)
    enemy.stop_patrol()
    check(not enemy.active and not enemy.visible and enemy.collision_layer==0,"Stopped threat still collidable")
    check(enemy.tick(0.1,player)==0.0,"Stopped threat dealt damage")
    check(enemy.threat_audio.listener_room==0.0 and enemy.threat_audio.occlusion==0.0 and enemy.threat_audio.contact.stream==null and enemy.threat_audio.vocal.stream==null,"D05 stop clears room, obstruction and voices")
    check(not enemy.hear(player.global_position,32.0,player,"footstep",3,"player"),"D02 inactive threat rejects stimulus")
    # Stop actual audio producers and drain the audio server in real time.
    # Fixed-FPS fixtures otherwise finish before stopped streams are released.
    enemy.silence_audio()
    enemy.step_clips.clear()
    if OS.get_environment("ASHFALL_DREAD_SCREENSHOT_DIR").is_empty():
        await _physical_replay(fixture,player,Vector3(x,y,z))
    fixture.process_mode = Node.PROCESS_MODE_DISABLED
    await _drain_audio_wall_clock()
    fixture.queue_free()
    await _step(3)
    await _drain_audio_wall_clock()
    check(not is_instance_valid(fixture),"Threat fixture released")
    if OS.get_environment("ASHFALL_DREAD_SCREENSHOT_DIR").is_empty():
        await _indoor_controls()
    check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"No orphan threat fixture nodes")
    # Release test-owned RefCounted instances before engine shutdown.
    brain = null
    ledger = null
    condition = null
    land = null
    print("ASHFALL_THREAT_ACCEPTANCE: ",checks-failures.size(),"/",checks," passed")
    for failure in failures:
        push_error(failure)
    call_deferred("quit",0 if failures.is_empty() else 1)

# D01 preparation: test-only baseline samples of the existing brain. These
# deliberately preserve current semantics; D15.1 will own production traces.
# No synthetic physics fixture is a substitute for actual Crossroads routes.
func _snapshot(brain: RefCounted) -> Dictionary:
    var target: Vector3 = brain.target
    var seen: Vector3 = brain.last_seen
    return {"mode":int(brain.mode),"target":[target.x,target.y,target.z],"last_seen":[seen.x,seen.y,seen.z],"transitions":int(brain.transition_count),"heard":int(brain.heard_count),"sight":int(brain.sight_count),"attacks":int(brain.attack_count),"pending":bool(brain.attack_pending)}

func _baseline_replay(scenario: String) -> Array[Dictionary]:
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    var records: Array[Dictionary] = []
    records.append(_snapshot(brain))
    match scenario:
        "quiet":
            for i in range(120):
                brain.tick(1.0/60.0,false,Vector3(float(i)*0.1,0,9),true,false)
        "distraction":
            brain.hear(Vector3(6,0,4))
            records.append(_snapshot(brain))
            brain.tick(0.1,false,Vector3(90,0,90),false,true)
            records.append(_snapshot(brain))
            brain.tick(BRAIN.SEARCH_SECONDS+0.1,false,Vector3(-90,0,-90),false,false)
            records.append(_snapshot(brain))
            brain.arrived_at_patrol()
        "retreat":
            brain.tick(0.36,true,Vector3(0,0,4),false,false)
            records.append(_snapshot(brain))
            brain.advance_attack(0.1,1.2,true)
            records.append(_snapshot(brain))
            brain.advance_attack(0.1,2.0,false)
            records.append(_snapshot(brain))
            brain.tick(BRAIN.LOST_SECONDS+0.01,false,Vector3(90,0,90),false,false)
            records.append(_snapshot(brain))
            brain.tick(BRAIN.SEARCH_SECONDS+0.1,false,Vector3(-90,0,-90),false,false)
        _:
            return []
    records.append(_snapshot(brain))
    return records

func _baseline_controls() -> void:
    for scenario in ["quiet","distraction","retreat"]:
        var first := _baseline_replay(scenario)
        var second := _baseline_replay(scenario)
        check(not first.is_empty() and first==second,"D01 repeated input differs or missing: "+scenario)
        if first.is_empty():
            continue
        match scenario:
            "quiet":
                check(first.size()==2 and first[0]==first[1],"D01 quiet negative control acquired evidence")
            "distraction":
                check(first.size()==5 and first[1]["mode"]==BRAIN.Mode.INVESTIGATE and first[1]["sight"]==0 and first[2]["mode"]==BRAIN.Mode.SEARCH and first[3]["mode"]==BRAIN.Mode.RETURN and first[4]["mode"]==BRAIN.Mode.PATROL,"D01 investigation progression")
            "retreat":
                check(first.size()==6 and first[1]["mode"]==BRAIN.Mode.PURSUE and first[2]["pending"] and not first[3]["pending"] and first[3]["attacks"]==0 and first[4]["mode"]==BRAIN.Mode.SEARCH and first[4]["target"]==[0.0,0.0,4.0] and first[5]["mode"]==BRAIN.Mode.RETURN,"D01 retreat and evaded strike")
        print("AF03_D01_CONTROL: ",JSON.stringify({"scenario":scenario,"records":first,"repeat_equal":first==second,"scope":"synthetic_brain"}))
    # Historical D01 receipt showed audio_changed_visual_memory=true.
    # D02 must preserve the visual record when sound changes the target.
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    brain.tick(0.36,true,Vector3(0,0,4),false,false)
    brain.tick(0.1,false,Vector3(90,0,90),false,false)
    var before: Vector3 = brain.last_seen
    brain.hear(Vector3(5,0,2))
    check(before==brain.last_seen and brain.last_heard==Vector3(5,0,2),"D02 fixes D01 visual-memory overwrite")
    print("AF03_D01_MODALITY_OBSERVATION: ",JSON.stringify({"audio_changed_visual_memory":before!=brain.last_seen,"state":_snapshot(brain)}))
    check(_baseline_replay("missing").is_empty(),"D01 unknown control must not produce evidence")

func _baseline_cost_receipt() -> void:
    check(baseline_tick_us.size()==85,"D01 physical timing sample incomplete")
    if baseline_tick_us.is_empty():
        return
    baseline_tick_us.sort()
    var n := baseline_tick_us.size()
    print("AF03_D01_COST: ",JSON.stringify({"scope":"synthetic_floor_wall_controller_tick","samples":n,"unit":"us","p50":baseline_tick_us[ceili(n*0.50)-1],"p95":baseline_tick_us[ceili(n*0.95)-1],"p99":baseline_tick_us[ceili(n*0.99)-1],"worst":baseline_tick_us[n-1],"hardware":OS.get_processor_name(),"engine":Engine.get_version_info()["string"],"budget_accepted":false}))

# D15.1 preparation: record/replay only in this test script, never loaded
# by the game. Do not invent modality ages or route/query results before the
# real instrumentation seam is enabled on an accepted upstream baseline.
const DIAGNOSTIC_CAP := 4096

func _recorded_inputs(scenario: String) -> Array[Dictionary]:
    var inputs: Array[Dictionary] = []
    match scenario:
        "quiet":
            for i in range(120):
                inputs.append({"kind":"tick","dt":1.0/60.0,"visible":false,"at":[i*0.1,0,9],"crouched":true,"arrived":false})
        "distraction":
            inputs = [{"kind":"hear","at":[6,0,4]},{"kind":"tick","dt":0.1,"visible":false,"at":[90,0,90],"crouched":false,"arrived":true},{"kind":"tick","dt":BRAIN.SEARCH_SECONDS+0.1,"visible":false,"at":[-90,0,-90],"crouched":false,"arrived":false},{"kind":"patrol_arrival"}]
        "retreat":
            inputs = [{"kind":"tick","dt":0.36,"visible":true,"at":[0,0,4],"crouched":false,"arrived":false},{"kind":"attack","dt":0.1,"distance":1.2,"visible":true},{"kind":"attack","dt":0.1,"distance":2.0,"visible":false},{"kind":"tick","dt":BRAIN.LOST_SECONDS+0.01,"visible":false,"at":[90,0,90],"crouched":false,"arrived":false},{"kind":"tick","dt":BRAIN.SEARCH_SECONDS+0.1,"visible":false,"at":[-90,0,-90],"crouched":false,"arrived":false}]
    return inputs

func _replay_recorded(scenario: String,inputs: Array,expected_count: int,cap: int=DIAGNOSTIC_CAP) -> Dictionary:
    if not scenario in ["quiet","distraction","retreat"] or inputs.is_empty() or inputs.size()!=expected_count or cap<1 or cap>DIAGNOSTIC_CAP:
        return {"ok":false,"reason":"missing_or_incomplete_fixture","records":[],"dropped":0}
    if inputs.size()>cap:
        return {"ok":false,"reason":"capacity_exceeded","records":[],"dropped":inputs.size()-cap}
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    var records: Array[Dictionary] = []
    for input in inputs:
        if not input is Dictionary:
            return {"ok":false,"reason":"invalid_input","records":[],"dropped":0}
        var kind := str(input.get("kind",""))
        var before := int(brain.mode)
        var harm := 0.0
        match kind:
            "tick","hear":
                var at: Variant = input.get("at")
                if not at is Array or at.size()!=3:
                    return {"ok":false,"reason":"invalid_position","records":[],"dropped":0}
                var position := Vector3(float(at[0]),float(at[1]),float(at[2]))
                if not position.is_finite():
                    return {"ok":false,"reason":"invalid_position","records":[],"dropped":0}
                if kind=="hear":
                    brain.hear(position)
                else:
                    var dt := float(input.get("dt",0.0))
                    if not is_finite(dt) or dt<=0.0 or not input.get("visible") is bool or not input.get("crouched") is bool or not input.get("arrived") is bool:
                        return {"ok":false,"reason":"invalid_tick","records":[],"dropped":0}
                    brain.tick(dt,input["visible"],position,input["crouched"],input["arrived"])
            "attack":
                var dt := float(input.get("dt",0.0))
                var distance := float(input.get("distance",-1.0))
                if not is_finite(dt) or dt<=0.0 or not is_finite(distance) or distance<0.0 or not input.get("visible") is bool:
                    return {"ok":false,"reason":"invalid_attack","records":[],"dropped":0}
                harm = brain.advance_attack(dt,distance,input["visible"])
            "patrol_arrival":
                brain.arrived_at_patrol()
            _:
                return {"ok":false,"reason":"unknown_input","records":[],"dropped":0}
        records.append({"sequence":records.size()+1,"input":input.duplicate(true),"old_mode":before,"state":_snapshot(brain),"damage":harm})
    return {"ok":true,"schema":1,"scenario":scenario,"scope":"test_only_brain_replay","seed":0,"records":records,"dropped":0}

func _diagnostic_controls() -> void:
    for scenario in ["quiet","distraction","retreat"]:
        var inputs := _recorded_inputs(scenario)
        var trace := _replay_recorded(scenario,inputs,inputs.size())
        var decoded: Variant = JSON.parse_string(JSON.stringify(inputs))
        var repeated := _replay_recorded(scenario,decoded,inputs.size())
        # Godot JSON decodes all numeric values as floats; compare the
        # serialized data model rather than integer/float text formatting.
        var equal: bool = JSON.parse_string(JSON.stringify(trace))==JSON.parse_string(JSON.stringify(repeated))
        check(bool(trace.get("ok",false)) and bool(repeated.get("ok",false)) and equal,"D15.1 serialized input replay: "+scenario)
        var records: Array = trace.get("records",[])
        check(records.size()==inputs.size() and int(trace.get("dropped",-1))==0,"D15.1 complete ordered trace: "+scenario)
        if not records.is_empty():
            var expected := _baseline_replay(scenario)
            check(records[-1]["state"]==expected[-1],"D15.1 matches D01 final state: "+scenario)
        print("AF03_D151_REPLAY: ",JSON.stringify({"scenario":scenario,"count":records.size(),"dropped":trace.get("dropped",-1),"equal":equal,"scope":"test_only"}))
    var missing := _replay_recorded("quiet",[],120)
    var incomplete := _replay_recorded("quiet",_recorded_inputs("quiet").slice(0,119),120)
    var overflow := _replay_recorded("quiet",_recorded_inputs("quiet"),120,8)
    var invalid := _replay_recorded("quiet",[{"kind":"cosmetic"}],1)
    check(not missing["ok"] and not incomplete["ok"] and not overflow["ok"] and int(overflow["dropped"])==112 and not invalid["ok"],"D15.1 missing, truncated, overflow and invalid inputs fail closed")
    print("AF03_D151_NEGATIVE_CONTROLS: ",JSON.stringify({"missing":missing["reason"],"truncated":incomplete["reason"],"overflow":overflow["reason"],"dropped":overflow["dropped"],"invalid":invalid["reason"]}))

func _drain_audio_wall_clock() -> void:
    var deadline := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<deadline:
        await process_frame

func _intelligence_controls() -> void:
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    check(not brain.seen_valid and not brain.heard_valid and brain.target_modality=="none","D02 reset has no evidence")
    brain.tick(0.36,true,Vector3(0,0,4),false,false)
    check(brain.seen_valid and brain.target_modality=="visual" and brain.seen_age==0.0,"D02 visible acquisition")
    brain.tick(0.1,false,Vector3(90,0,90),false,false)
    var prior_seen := brain.last_seen
    var prior_age := brain.seen_age
    var prior_loss := brain.lost_time
    check(brain.hear(Vector3(5,0,2)),"D02 finite sound accepted")
    check(brain.last_seen==prior_seen and brain.seen_age==prior_age and brain.lost_time==prior_loss,"D02 sound leaves visual evidence and loss timer intact")
    check(brain.heard_valid and brain.heard_age==0.0 and brain.target_modality=="auditory" and brain.target==Vector3(5,0,2),"D02 recent sound owns target during lost contact")
    brain.tick(0.1,false,Vector3(-90,0,-90),false,false)
    check(brain.target==Vector3(5,0,2) and brain.last_seen==prior_seen and brain.heard_age>0.0,"D02 hidden motion cannot redirect search")
    check(brain.advance_attack(0.1,1.0,false)==0.0 and not brain.attack_pending,"D02 remembered position cannot authorize attack")
    brain.tick(0.1,true,Vector3(1,0,3),false,false)
    check(brain.target_modality=="visual" and brain.target==Vector3(1,0,3) and brain.last_heard==Vector3(5,0,2),"D02 current sight takes precedence")
    brain.tick(BRAIN.LOST_SECONDS+0.01,false,Vector3(99,0,99),false,false)
    check(brain.mode==BRAIN.Mode.SEARCH and brain.target==Vector3(1,0,3),"D02 last evidence anchors search")
    brain.tick(BRAIN.SEARCH_SECONDS+0.1,false,Vector3(-99,0,-99),false,false)
    check(brain.mode==BRAIN.Mode.RETURN and not brain.seen_valid and not brain.heard_valid and brain.target_modality=="none","D02 quiet expiry clears evidence")
    brain.arrived_at_patrol()
    check(brain.mode==BRAIN.Mode.PATROL,"D02 returns to patrol")
    brain.reset(Vector3.ZERO)
    check(not brain.hear(Vector3(INF,0,0)) and brain.heard_count==0,"D02 brain rejects nonfinite sound")
    brain.hear(Vector3(4,0,0))
    brain.tick(5.0,false,Vector3(100,0,0),false,false)
    brain.hear(Vector3(8,0,0))
    check(brain.investigate_time==5.0 and brain.target==Vector3(8,0,0),"D02 distinct sound refines without resetting investigation ceiling")
    brain.tick(9.1,false,Vector3(100,0,0),false,false)
    check(brain.mode==BRAIN.Mode.SEARCH,"D02 investigation ceiling retained")
    brain.tick(BRAIN.SEARCH_SECONDS+0.1,false,Vector3(100,0,0),false,false)
    check(brain.mode==BRAIN.Mode.RETURN and not brain.heard_valid,"D02 exhausted investigation releases evidence")
    brain.reset(Vector3.ZERO)
    check(not brain.seen_valid and not brain.heard_valid and not brain.attack_pending,"D02 new run clears evidence and attack")
    print("AF03_D02_INTELLIGENCE: ","PASS" if failures.is_empty() else "FAIL")

# Directed-progress and edge arithmetic controls on the actual controller.
# These supplement rather than replace the physical and current-world probes.
func _navigation_controls(enemy: CharacterBody3D) -> void:
    var edge := Vector3(0,0,THREAT.SOUTH_LIMIT-THREAT.BODY_RADIUS-0.02)
    var limited: Vector3 = enemy.call("_bounded_horizontal_velocity",edge,Vector3(0,0,4.2),0.1)
    check(limited.z>=0.0 and edge.z+limited.z*0.1<=THREAT.SOUTH_LIMIT-THREAT.BODY_RADIUS+0.0001,"D03 south edge stops intended capsule motion")
    var north := Vector3(0,0,THREAT.NORTH_LIMIT+THREAT.BODY_RADIUS+0.02)
    limited = enemy.call("_bounded_horizontal_velocity",north,Vector3(0,0,-4.2),0.1)
    check(limited.z<=0.0 and north.z+limited.z*0.1>=THREAT.NORTH_LIMIT+THREAT.BODY_RADIUS-0.0001,"D03 north edge stops intended capsule motion")
    var outside := Vector3(THREAT.EAST_LIMIT+1,0,0)
    limited = enemy.call("_bounded_horizontal_velocity",outside,Vector3(1,0,0),0.1)
    check(limited.is_zero_approx(),"D03 outside edge never synthesizes outward or inward speed")
    limited = enemy.call("_bounded_horizontal_velocity",outside,Vector3(-1,0,0),0.1)
    check(limited.is_equal_approx(Vector3(-1,0,0)),"D03 inward recovery remains available")
    limited = enemy.call("_bounded_horizontal_velocity",Vector3(THREAT.WEST_LIMIT+THREAT.BODY_RADIUS,0,0),Vector3.LEFT,0.1)
    check(limited.is_zero_approx(),"D03 west edge retains capsule")
    var original := enemy.global_position
    for side in [-1.0,1.0]:
        var edge_x: float = THREAT.SAFETY.WEST_EDGE-THREAT.BODY_RADIUS if side<0 else THREAT.SAFETY.EAST_EDGE+THREAT.BODY_RADIUS
        var lane := Vector3(edge_x,0,150)
        var inward := Vector3(-side,0,0)
        limited = enemy.call("_bounded_horizontal_velocity",lane,inward,0.1)
        check(limited.is_zero_approx(),"D03 side lane cannot enter South Road")
        var corner := Vector3(edge_x+float(side)*0.01,0,THREAT.SOUTH_LIMIT-THREAT.BODY_RADIUS-0.01)
        limited = enemy.call("_bounded_horizontal_velocity",corner,inward+Vector3.BACK,0.1)
        check(corner.z+limited.z*0.1<=THREAT.SOUTH_LIMIT-THREAT.BODY_RADIUS+0.0001,"D03 no diagonal corner cut")
        var end := Vector3(edge_x,0,THREAT.SAFETY.VILLAGE_END-THREAT.BODY_RADIUS)
        limited = enemy.call("_bounded_horizontal_velocity",end,Vector3.BACK,0.1)
        check(limited.is_zero_approx(),"D03 side lane ends before the southern countryside")
        enemy.global_position = lane
        var opposite := Vector3(-side*42.0,0,150)
        var detour: Vector3 = enemy.call("_around_south",opposite)
        check(detour.z<THREAT.SOUTH_LIMIT and (detour.x-edge_x)*side>0,"D03 round the near corner first")
        enemy.global_position = detour
        detour = enemy.call("_around_south",opposite)
        check(detour.z<THREAT.SOUTH_LIMIT and detour.x*side<0,"D03 cross north of the protected road")
        enemy.global_position = detour
        check(enemy.call("_around_south",opposite)==opposite,"D03 far side lane reachable")
    enemy.global_position = original
    enemy.brain.reset(enemy.global_position)
    var unreachable := enemy.global_position+Vector3(0,0,5)
    enemy.brain.hear(unreachable)
    var before := enemy.global_position
    var previous_recoveries: int = enemy.stalled_recoveries
    var previous_exhausted: int = enemy.exhausted_routes
    enemy.set("route_watch_target",Vector3.INF)
    enemy.set("route_retry_count",0)
    enemy.call("_watch_route",0.1,unreachable,true,false)
    for i in range(2):
        enemy.call("_watch_route",THREAT.STALL_WINDOW+0.01,unreachable,true,false)
    check(enemy.brain.mode==BRAIN.Mode.RETURN and enemy.exhausted_routes==previous_exhausted+1,"D03 exhausted evidence route returns")
    check(enemy.stalled_recoveries==previous_recoveries+2 and enemy.global_position==before,"D03 bounded retries without teleport")
    enemy.brain.reset(enemy.global_position)
    enemy.brain.tick(0.36,true,unreachable,false,false)
    check(not enemy.brain.abandon_unreachable_target() and enemy.brain.mode==BRAIN.Mode.PURSUE,"D03 route failure cannot discard current sight")
    print("AF03_D03_NAVIGATION: ","PASS" if failures.is_empty() else "FAIL")

# D04 isolated art/pose fixture. Screenshots are actual renderer output at
# player eye height, under controlled lighting, not campaign acceptance.
func _creature_controls() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var model := MODEL.new()
    stage.add_child(model)
    model.build()
    check(model.ankles.size()==2 and model.legs.size()==2 and model.shins.size()==2,"D04 articulated ankle/leg hierarchy")
    check(model.cloth.albedo_texture!=null and model.trousers.albedo_texture==model.cloth.albedo_texture,"D04 shared original textile texture")
    check(model.torso.get_node_or_null("OffsetShoulderPatch")!=null and model.head.get_node_or_null("OffsetHoodRepair")!=null,"D04 asymmetric identity")
    check(model.pose_state=="idle" and model.locomotion_weight==0.0,"D04 initial neutral pose")
    model.animate(0.2,2.1,false,false,0,0.22)
    var support_start: Vector3 = model.ankles[0].global_position
    var support_angle: float = model.ankles[0].global_rotation.x
    check(model.pose_state=="walk" and model.support_foot==0,"D04 first support phase")
    model.animate(0.1,2.1,false,false,0,0.44)
    var support_end: Vector3 = model.ankles[0].global_position
    check(absf((support_end.z-support_start.z)-0.22)<0.025,"D04 support foot counter-travels displacement")
    check(absf(support_end.y-MODEL.ANKLE_GROUND)<0.025 and absf(support_angle)<0.025 and absf(model.ankles[0].global_rotation.x)<0.025,"D04 modeled plane sole contact and angle")
    model.animate(0.1,4.2,true,false,1,0.0)
    check(model.pose_state=="pursuit" and model.support_foot==1,"D04 contact switches support during pursuit")
    model.animate(0.2,0.0,false,false,1,0.0,true)
    check(model.pose_state=="search" and model.locomotion_weight==0.0,"D04 search settles feet")
    model.animate(0.0,0.0,true,true,1,0.0,false,0.0)
    var initial_arm: float = model.arms[0].rotation.x
    model.animate(0.1,0.0,true,true,1,0.0,false,1.0)
    check(model.pose_state=="windup" and model.arms[0].rotation.x<initial_arm-0.3,"D04 visible attack preparation progresses")
    model.animate(0.1,0.0,true,true,1,0.0,false,-1.0,1.0)
    check(model.pose_state=="recovery" and model.arms[0].rotation.x>0.8,"D04 strike and recovery separated from preparation")
    model.reset_pose()
    check(model.pose_state=="idle" and model.locomotion_weight==0.0 and model.support_foot==0,"D04 restart resets presentation")
    var capture_dir := OS.get_environment("ASHFALL_DREAD_SCREENSHOT_DIR")
    if not capture_dir.is_empty():
        await _capture_creature(stage,model,capture_dir)
    stage.queue_free()
    await process_frame
    await physics_frame
    print("AF03_D04_CREATURE: ","PASS" if failures.is_empty() else "FAIL")

func _capture_creature(stage: Node3D,model: Node3D,capture_dir: String) -> void:
    if DisplayServer.get_name()=="headless":
        check(false,"D04 render evidence requested in headless mode")
        return
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.08,0.10,0.12)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.56,0.64,0.78)
    env.ambient_light_energy = 0.42
    world.environment = env
    stage.add_child(world)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(22,22)
    ground.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.20,0.22,0.19)
    mat.roughness = 1.0
    ground.material_override = mat
    stage.add_child(ground)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-38,-40,0)
    light.light_color = Color(0.74,0.82,1.0)
    light.light_energy = 0.72
    light.shadow_enabled = true
    stage.add_child(light)
    var camera := Camera3D.new()
    stage.add_child(camera)
    camera.position = Vector3(0.7,1.62,-3.6)
    camera.look_at(Vector3(0,1.03,0))
    camera.make_current()
    model.reset_pose()
    await _creature_frame(capture_dir,"01-front-identity.png")
    camera.position = Vector3(3.4,1.62,-1.2)
    camera.look_at(Vector3(0,1.03,0))
    model.animate(0.2,2.1,false,false,0,0.44)
    await _creature_frame(capture_dir,"02-side-walk.png")
    camera.position = Vector3(-0.5,1.62,-5.0)
    camera.look_at(Vector3(0,1.03,0))
    env.ambient_light_energy = 0.09
    light.light_energy = 0.16
    var flashlight := SpotLight3D.new()
    flashlight.spot_range = 9.0
    flashlight.spot_angle = 22.0
    flashlight.light_energy = 3.0
    camera.add_child(flashlight)
    model.animate(0.2,0.0,true,true,1,0.0,false,0.9)
    await _creature_frame(capture_dir,"03-flashlight-windup.png")
    model.animate(0.1,0.0,true,true,1,0.0,false,-1.0,0.9)
    await _creature_frame(capture_dir,"04-flashlight-recovery.png")
    print("AF03_D04_RENDERED_EVIDENCE: ","PASS" if failures.is_empty() else "FAIL")

func _creature_frame(capture_dir: String,filename: String) -> void:
    await process_frame
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    if frame==null or frame.is_empty():
        check(false,"D04 empty rendered frame "+filename)
        return
    check(frame.save_png(capture_dir.path_join(filename))==OK,"D04 save rendered frame "+filename)

# D09: actual Movement V2.1 player traverses a separately instantiated room.
# The fixture is not a live village building or human acceptance claim.
func _indoor_walk(player: CharacterBody3D,target: Vector3) -> bool:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var reached := false
    for i in range(300):
        var offset := Vector2(target.x-player.global_position.x,target.z-player.global_position.z)
        if offset.length()<0.35:
            reached = true
            break
        player.rotation.y = atan2(-offset.x,-offset.y)
        await physics_frame
    Input.action_release("ashfall_forward")
    await _step(16)
    return reached and player.is_on_floor()

func _indoor_controls() -> void:
    var initial := failures.size()
    var stage := INDOOR.instantiate() as Node3D
    var z := -104.0
    var x: float = land.main_road_x(z)
    stage.position = Vector3(x,land.surface_height_at(x,z),z)
    root.add_child(stage)
    var player := stage.get_node("Player") as CharacterBody3D
    var room := stage.get_node("VillageDestinations/WatchRoom") as Node3D
    var front := room.to_global(Vector3(0,0,5))
    var entry := room.to_global(Vector3(0,0,1.5))
    var rear_inside := room.to_global(Vector3(1.6,0,-1.8))
    var rear_outside := room.to_global(Vector3(1.6,0,-5))
    var previous_mouse := Input.mouse_mode
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    await _step(10)
    check(not bool(stage.call("listener_inside",player.global_position)),"D09 starts outside")
    check(await _indoor_walk(player,entry),"D09 actual controller enters front doorway")
    check(bool(stage.call("listener_inside",player.global_position)),"D09 indoor room classification")
    check(await _indoor_walk(player,front),"D09 actual controller exits front doorway")
    check(not bool(stage.call("listener_inside",player.global_position)),"D09 outside room classification")
    check(await _indoor_walk(player,entry),"D09 front doorway re-entry")
    # Closed front does not trap the player: the offset rear route remains.
    stage.call("set_front_open",false)
    await _step(3)
    check(await _indoor_walk(player,rear_inside),"D09 alternate exit accessible inside room")
    check(await _indoor_walk(player,rear_outside),"D09 actual controller escapes rear doorway")
    check(not bool(stage.call("listener_inside",player.global_position)),"D09 rear exit clears room")
    check(await _indoor_walk(player,rear_inside),"D09 alternate doorway supports reverse traversal")
    var enemy := THREAT.new()
    stage.get_node("FieldExpedition").add_child(enemy)
    enemy.start_patrol()
    # Controlled placement for paired near-range wall/door observations.
    # Only the test positions bodies; production pursuit does not teleport.
    enemy.global_position = room.to_global(Vector3(0,0.04,3.78))
    enemy.rotation.y = 0.0
    player.call("set_arrival",room.to_global(Vector3(0,0.04,2.28))-stage.global_position,0.0)
    player.set("controls_locked",true)
    await _step(8)
    var eye := enemy.global_position+Vector3.UP*1.35
    var ear := player.global_position+Vector3.UP*1.35
    var excluded: Array[RID] = [player.get_rid(),enemy.get_rid()]
    var space := stage.get_world_3d().direct_space_state
    check(not enemy.can_see(player,false),"D09 closed front leaf occludes near sight")
    check(is_equal_approx(ACOUSTICS.obstruction(space,ear,eye,excluded),1.0),"D09 closed door blocks all three acoustic rays")
    stage.call("set_front_open",true)
    await _step(4)
    check(enemy.can_see(player,false),"D09 open physical doorway restores sight")
    check(is_zero_approx(ACOUSTICS.obstruction(space,ear,eye,excluded)),"D09 open doorway restores acoustic path")
    enemy.threat_audio.update_obstruction(0.2,player,bool(stage.call("listener_inside",player.global_position)))
    check(enemy.threat_audio.listener_room>0.0,"D09 indoor listener room blend")
    enemy.brain.tick(0.4,enemy.can_see(player,false),player.global_position,false,false)
    check(enemy.brain.mode==BRAIN.Mode.PURSUE,"D09 actual open-door sight acquires pursuit")
    var distance := Vector2(player.global_position.x-enemy.global_position.x,player.global_position.z-enemy.global_position.z).length()
    check(enemy.brain.advance_attack(0.01,distance,enemy.can_see(player,false))==0.0 and enemy.brain.attack_pending,"D09 open doorway contact starts windup")
    var known := enemy.brain.last_seen
    stage.call("set_front_open",false)
    await _step(3)
    check(enemy.tick(1.0/60.0,player)==0.0 and not enemy.brain.attack_pending,"D09 closed door cancels pending strike without damage")
    check(not enemy.can_see(player,false),"D09 closed doorway remains opaque")
    enemy.brain.tick(2.3,enemy.can_see(player,false),player.global_position,false,false)
    check(enemy.brain.mode==BRAIN.Mode.SEARCH and enemy.brain.last_seen==known,"D09 lost contact searches last seen location")
    var next: Vector3 = enemy.call("_route_destination",room.to_global(Vector3(0,0,-1)))
    check(next.is_finite() and absf(room.to_local(next).x)<0.01,"D09 existing portal planner guides toward front entry")
    player.call("set_arrival",rear_outside-stage.global_position,0.0)
    await _step(3)
    enemy.threat_audio.update_obstruction(1.0,player,bool(stage.call("listener_inside",player.global_position)))
    check(is_zero_approx(enemy.threat_audio.listener_room),"D09 outdoor listener room returns dry")
    _check_offset_portal(stage,enemy,entry)
    enemy.stop_patrol()
    enemy.silence_audio()
    enemy.step_clips.clear()
    stage.process_mode = Node.PROCESS_MODE_DISABLED
    Input.mouse_mode = previous_mouse
    await _drain_audio_wall_clock()
    stage.queue_free()
    await _step(3)
    await _drain_audio_wall_clock()
    check(not is_instance_valid(stage),"D09 fixture released")
    if failures.size()==initial:
        print("AF03_D09_INTERIOR: PASS")

# A metadata-only fixture exercises the residential branch without
# registering or instantiating a home in the game.
func _check_offset_portal(stage: Node3D,enemy: THREAT,civic_target: Vector3) -> void:
    var original := enemy.global_position
    var group := Node3D.new()
    group.name = "Houses"
    stage.add_child(group)
    var room := Node3D.new()
    room.position = Vector3(-50,0,12)
    room.rotation.y = 1.12
    group.add_child(room)
    var target := room.to_global(Vector3.ZERO)
    enemy.global_position = room.to_global(Vector3(0,0,7))
    check(enemy._route_destination(target)==target,"D09 markers do not invent portals")
    room.set_meta("interior_size",Vector2(8,6))
    room.set_meta("entry_local",Vector3(-2,0,3))
    room.set_meta("entry_opening",1.34)
    var next := room.to_local(enemy._route_destination(target))
    check(next.distance_to(Vector3(-2,0,4.5))<0.001,"D09 align with rotated offset entrance")
    enemy.global_position = room.to_global(Vector3(-2,0,5))
    next = room.to_local(enemy._route_destination(target))
    check(next.distance_to(Vector3(-2,0,2.05))<0.001,"D09 pass through offset entrance")
    enemy.global_position = room.to_global(Vector3(1,0,0))
    next = room.to_local(enemy._route_destination(civic_target))
    check(next.distance_to(Vector3(-2,0,2.05))<0.001,"D09 leave current room before routing to a public building")
    enemy.global_position = original
    group.free()

func _patrol_variation_controls(enemy: THREAT) -> void:
    var initial := failures.size()
    var signatures := {}
    for run_number in range(1,33):
        enemy.start_patrol(run_number)
        var start := VARIATION.patrol_start(run_number)
        var direction := VARIATION.patrol_direction(run_number)
        var route := enemy.patrol_route
        var next := posmod(start+direction,route.size())
        check(enemy.patrol_index==next and enemy.patrol_direction==direction and is_equal_approx(enemy.global_position.z,THREAT.PATROL_Z[start]),"D12 actual start follows authored patrol variant")
        check(enemy.brain.mode==BRAIN.Mode.PATROL and not enemy.brain.seen_valid and not enemy.brain.heard_valid,"D12 new run starts without fabricated evidence")
        signatures[str([start,next])] = true
        var visited := {}
        var index := start
        var bounded := true
        for step in range(route.size()):
            visited[index] = true
            var point := route[index]
            bounded = bounded and enemy._in_bounds(Vector3(point.x,0,point.y))
            index = posmod(index+direction,route.size())
        check(bounded,"D12 authored patrol stays within bounds")
        check(visited.size()==route.size() and index==start,"D12 patrol cycle retains all waypoints")
        var junction := route.find(route[0],THREAT.PATROL_Z.size())
        check(junction>0,"D12 return to the main road between districts")
        if junction>0:
            enemy.patrol_index = junction
            enemy.global_position = enemy._patrol_point(junction)
            enemy._nearest_patrol()
            check(enemy.patrol_index==junction,"D12 resume the same leg at repeated road junctions")
        enemy.stop_patrol()
    check(signatures.size()==6,"D12 six deterministic start/direction combinations")
    if failures.size()==initial:
        print("AF03_D12_PATROL: PASS")

# Same fixed collision floor and actual controller, replay recorded player
# positions and crouch state. Fixture controls placement, not live gameplay.
func _physical_replay(fixture: Node3D,player: CharacterBody3D,origin: Vector3) -> void:
    var initial := failures.size()
    var receipts: Array[Dictionary] = []
    var inputs: Array[Dictionary] = []
    for attempt in range(2):
        var enemy := THREAT.new()
        fixture.add_child(enemy)
        enemy.start_patrol(1)
        check(enemy.begin_diagnostics(),"D15.2 actual controller recorder enabled")
        await _step(3)
        for tick in range(60):
            var at := origin+Vector3(0,0.04,8.0+float(tick)*0.025)
            var crouched := tick>=30
            if attempt==1:
                at = RECORDER.point(inputs[tick]["at"])
                crouched = bool(inputs[tick]["crouched"])
            else:
                inputs.append({"at":[at.x,at.y,at.z],"crouched":crouched})
            player.global_position = at
            player.crouched = crouched
            await physics_frame
            if tick==12:
                enemy.hear(at,32.0,player,"footstep",1,"fixture","gravel")
            enemy.tick(1.0/60.0,player)
        var receipt := RECORDER.capture(enemy,"physical_floor_replay",OS.get_environment("ASHFALL_DREAD_REVISION"))
        var decoded: Variant = JSON.parse_string(JSON.stringify(receipt))
        check(decoded is Dictionary and RECORDER.complete(decoded),"D15.2 serialized actual receipt complete")
        if decoded is Dictionary:
            receipts.append(decoded)
        check(int(receipt["cost"]["samples"])==60 and int(receipt["cost"]["peak_rays"])<=23 and int(receipt["cost"]["peak_shapes"])<=4,"D15.2 controller timing and query receipt")
        enemy.stop_patrol()
        enemy.silence_audio()
        enemy.step_clips.clear()
        enemy.queue_free()
        await _step(3)
        await _drain_audio_wall_clock()
    if receipts.size()==2:
        check(RECORDER.compare(receipts[0],receipts[1]),"D15.2 physical replay within 0.15m and matching decisions")
        var truncated := receipts[0].duplicate(true)
        truncated["records"].pop_back()
        check(not RECORDER.complete(truncated),"D15.2 missing record rejected")
        var overflow := receipts[0].duplicate(true)
        overflow["dropped"] = 1
        check(not RECORDER.complete(overflow),"D15.2 overflow rejected")
        var changed := receipts[1].duplicate(true)
        changed["records"][-1]["enemy_position"][0] += 1.0
        check(not RECORDER.compare(receipts[0],changed),"D15.2 drift outside tolerance rejected")
        var malformed := receipts[0].duplicate(true)
        malformed["records"][-1]["route_position"] = [1.0,2.0]
        check(not RECORDER.complete(malformed) and not RECORDER.compare(receipts[0],malformed),"D16 malformed replay coordinates rejected")
        malformed = receipts[0].duplicate(true)
        malformed["records"][-1]["target_position"] = [NAN,0.0,0.0]
        check(not RECORDER.complete(malformed),"D16 nonfinite replay coordinates rejected")
        malformed = receipts[0].duplicate(true)
        malformed["revision"] = "different-candidate"
        check(not RECORDER.compare(receipts[0],malformed),"D16 cross-revision replay rejected")
        print("AF03_D152_COST: ",JSON.stringify(receipts[0]["cost"]))
        var directory := OS.get_environment("ASHFALL_DREAD_TRACE_DIR")
        if not directory.is_empty():
            var file := FileAccess.open(directory.path_join("physical-replay.json"),FileAccess.WRITE)
            check(file!=null,"D15.2 CI trace file opened")
            if file!=null:
                file.store_string(JSON.stringify({"inputs":inputs,"receipts":receipts},"  "))
                file.close()
    else:
        check(false,"D15.2 two physical receipts required")
    if failures.size()==initial:
        print("AF03_D152_REPLAY: PASS")
