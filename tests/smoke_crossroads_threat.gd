extends SceneTree
const PORTAL = preload("res://scripts/levels/crossroads_threat_portal.gd")
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const THREAT = preload("res://scripts/levels/crossroads_threat.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
var failures: Array[String] = []
var checks := 0
var land := PROFILE.new()
var baseline_tick_us: Array[int] = []

class TestPlayer extends CharacterBody3D:
    var crouched := false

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
    var fixture := Node3D.new()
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
    enemy.start_patrol()
    await _step(3)
    check(enemy.active and enemy.visible and enemy.collision_layer==1,"Threat activation failed")
    check(enemy.can_see(player,false),"Clear forward sight failed")
    var wall := _body(fixture,Vector3(x,y+1.5,z+4),Vector3(5,3,0.35))
    await _step(3)
    check(not enemy.can_see(player,false),"Physical wall failed to block sight")
    check(not enemy.hear(player.global_position,14.0,player),"Wall failed to attenuate distant walk")
    check(enemy.hear(player.global_position,32.0,player),"Nearby sprint should penetrate attenuated range")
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
    var ledger := STATE.new()
    var condition := CONDITION.new()
    ledger.begin()
    ledger.inspect("store_stock")
    ledger.take("store_stock","bandage")
    condition.health -= damage
    check(condition.use(ledger,"bandage") and condition.health==100.0,"Injury treatment did not recover health")
    enemy.stop_patrol()
    check(not enemy.active and not enemy.visible and enemy.collision_layer==0,"Stopped threat still collidable")
    check(enemy.tick(0.1,player)==0.0,"Stopped threat dealt damage")
    fixture.queue_free()
    await _step(3)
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
    # Characterize, not bless, the existing lost-contact audio/visual coupling.
    # This is intentionally a reported observation rather than a permanent
    # requirement that the defect remain present after D02.
    var brain := BRAIN.new()
    brain.reset(Vector3.ZERO)
    brain.tick(0.36,true,Vector3(0,0,4),false,false)
    brain.tick(0.1,false,Vector3(90,0,90),false,false)
    var before: Vector3 = brain.last_seen
    brain.hear(Vector3(5,0,2))
    print("AF03_D01_MODALITY_OBSERVATION: ",JSON.stringify({"audio_changed_visual_memory":before!=brain.last_seen,"state":_snapshot(brain)}))
    check(_baseline_replay("missing").is_empty(),"D01 unknown control must not produce evidence")

func _baseline_cost_receipt() -> void:
    check(baseline_tick_us.size()==85,"D01 physical timing sample incomplete")
    if baseline_tick_us.is_empty():
        return
    baseline_tick_us.sort()
    var n := baseline_tick_us.size()
    print("AF03_D01_COST: ",JSON.stringify({"scope":"synthetic_floor_wall_controller_tick","samples":n,"unit":"us","p50":baseline_tick_us[ceili(n*0.50)-1],"p95":baseline_tick_us[ceili(n*0.95)-1],"p99":baseline_tick_us[ceili(n*0.99)-1],"worst":baseline_tick_us[n-1],"hardware":OS.get_processor_name(),"engine":Engine.get_version_info()["string"],"budget_accepted":false}))
