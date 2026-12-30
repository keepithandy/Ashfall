extends SceneTree
## AF05.2 C07, Rev05. Run headless at --fixed-fps 60.
## One controlled spawn on the street pad. After that, only yaw and normal
## forward input move the player. No calls to the controller's physics methods.
const LAND = preload("res://scripts/terrain/crossroads_profile.gd")
const WORLD = preload("res://scenes/levels/crossroads.tscn")
const PLAYER = preload("res://scripts/levels/exploration_player.gd")
const FIELD = preload("res://scripts/levels/crossroads_expedition.gd")
const DOORS = preload("res://scripts/levels/c07/doors.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
const FRONT := "door_c07_d01"
const BACK := "door_c07_d02"
# C07.json site.links street and yard, floor.path_cm and the four operating
# stances. Cross each stair in one continuous stride sequence, without a
# steering point on either riser. Plan metres, positive local Z toward street.
const PATH := [
    Vector2(3.50, 12.50), Vector2(3.50, 11.61), Vector2(5.91, 11.61),
    Vector2(5.91, 10.25), Vector2(5.91, 9.16), Vector2(5.91, 8.40),
    Vector2(5.91, 8.15), Vector2(5.69, 7.10923), Vector2(5.52924, 6.83076),
    Vector2(4.93076, 6.33924), Vector2(4.77, 6.06077), Vector2(4.74, 2.84923),
    Vector2(5.12, 1.93077), Vector2(5.16, 0.46), Vector2(5.16, 0.0),
    Vector2(5.16, -0.25), Vector2(5.16, -1.79), Vector2(2.87, -1.79),
    Vector2(2.87, -3.00), Vector2(2.87, -3.66)
]
const STOPS := {4: FRONT, 8: FRONT, 13: BACK, 16: BACK}
var level: Node3D
var home: Node3D
var actor: PLAYER
var field: FIELD
var errors: Array[String] = []
var previous: Vector3
var travelled := 0.0
var ticks := 0
var resets := 0
var switches := 0
var max_jump := 0.0
var max_lateral := 0.0
var airborne := 0
var max_airborne := 0
var weight_g := 0
var deadzone := 0.0
var legs := 0


func _initialize() -> void:
    call_deferred("_run")


func _check(ok: bool, why: String) -> bool:
    if not ok and errors.size() < 12:
        errors.append(why)
        push_error("C07 TRAVERSE " + why)
    return ok


func _reset_seen() -> void:
    resets += 1


func _position() -> Vector3:
    return home.to_local(actor.global_position)


func _flat(at: Vector3) -> Vector2:
    return Vector2(at.x, at.z)


func _height(index: int) -> float:
    if index <= 1:
        return -0.28
    return -0.35 if index >= 17 else 0.0


func _tick() -> void:
    await physics_frame
    var here := _position()
    var advance := previous.distance_to(here)
    ticks += 1
    travelled += _flat(previous).distance_to(_flat(here))
    max_jump = maxf(max_jump, advance)
    airborne = 0 if actor.is_on_floor() else airborne + 1
    max_airborne = maxi(max_airborne, airborne)
    _check(resets == 0 and advance < 0.5, "Discontinuity %s to %s" % [previous, here])
    _check(here.y > -0.48 and here.y < 0.18 and airborne <= 10, "Lost support at " + str(here))
    _check(actor.field_input_active() and not actor.crouched, "Unexpected controls/stance at " + str(here))
    _check(is_equal_approx(actor.mobility_scale, RULES.mobility(weight_g)), "Changed pack scaling")
    previous = here


func _contact() -> String:
    var impact := actor.get_last_slide_collision()
    if impact == null:
        return "no slide contact"
    return str(impact.get_collider(), " normal=", impact.get_normal())


func _walk(index: int, step: int) -> void:
    var start: Vector2 = PATH[index-step]
    var goal: Vector2 = PATH[index]
    var world_goal := home.to_global(Vector3(goal.x, _height(index), goal.y))
    var stop := STOPS.has(index) or index == 0 or index == PATH.size()-1
    # Slow into the short turns. Full-speed approaches to the two ramps.
    var reached := false
    for _frame in range(240):
        var offset := _flat(world_goal-actor.global_position)
        var remaining := offset.length()
        if remaining < (0.036 if stop else 0.075):
            reached = true
            break
        actor.rotation.y = atan2(-offset.x, -offset.y)
        var amount := clampf(remaining*1.25, 0.18, 1.0)
        Input.action_press("ashfall_forward", lerpf(deadzone, 1.0, amount))
        await _tick()
        var point := _flat(previous)
        var deviation := point.distance_to(Geometry2D.get_closest_point_to_segment(point, start, goal))
        max_lateral = maxf(max_lateral, deviation)
        if not _check(deviation < 0.24, "Off route at %s on leg to %d" % [previous, index]) or not errors.is_empty():
            break
    Input.action_release("ashfall_forward")
    if not errors.is_empty():
        return
    if not _check(reached, "Stalled toward %d at %s, %s" % [index, previous, _contact()]):
        return
    if stop:
        for _wait_tick in range(12):
            await _tick()
        _check(actor.is_on_floor() and _flat(previous).distance_to(goal) < 0.08, "Did not stop at " + str(goal))
    _check(absf(previous.y-_height(index)) < 0.065, "Wrong floor at point %d, actual %s" % [index, previous])


func _probe_door(key: String, opened: bool) -> void:
    # Test both leaves through the actual world collision layer. Also sweep
    # the production capsule across the sill without changing its transform.
    var axis := 5.91 if key == FRONT else 5.16
    var hinge_z := 8.15 if key == FRONT else -0.25
    var space := home.get_world_3d().direct_space_state
    for side: float in [-0.795, -0.38, 0.38, 0.795]:
        var a := home.to_global(Vector3(axis+side, 1.10, hinge_z+0.42))
        var b := home.to_global(Vector3(axis+side, 1.10, hinge_z-0.42))
        var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
        var body := hit.get("collider") as Node
        if opened:
            _check(hit.is_empty(), "%s open aperture blocked at %.3f by %s" % [key, side, body])
        else:
            _check(body != null and str(body.get_meta("expedition_target", "")) == key,
                "%s closed leaf missing at %.3f, got %s" % [key, side, body])
    var pose := actor.global_transform
    pose.origin = home.to_global(Vector3(axis, 0.025, hinge_z+0.8))
    var blocked := actor.test_move(pose, home.global_basis * Vector3(0, 0, -1.6))
    _check(blocked != opened, "%s wrong capsule response, open=%s" % [key, opened])


func _operate(index: int, step: int) -> void:
    var key: String = STOPS[index]
    var opening := (index == 4 or index == 13) == (step == 1)
    if not _check(DOORS.is_open(home, key) != opening, key + " wrong initial state"):
        return
    _probe_door(key, not opening)
    if not errors.is_empty():
        return
    var stance := _position()
    var door_node := home.get_node("Doors/D01" if key == FRONT else "Doors/D02")
    var leaf := door_node.get_node("LeafA") as Node3D
    var direction := (leaf.global_position-actor.camera.global_position).normalized()
    actor.rotation.y = atan2(-direction.x,-direction.z)
    actor.pitch = clampf(asin(direction.y),-1.42,1.42)
    actor.head.rotation.x = actor.pitch
    for i in 8:
        await _tick()
    if not _check(field._ray_target() == key, "Cannot aim at " + key):
        return
    _check(field.prompt.get_theme_stylebox("normal") is StyleBoxEmpty, "Unexpected interaction backdrop")
    var prior := field.interaction_checks
    for down in [true, false]:
        var event := InputEventKey.new()
        event.keycode = KEY_E
        event.physical_keycode = KEY_E
        event.pressed = down
        root.push_input(event, true)
    for i in 2:
        await _tick()
    if not _check(field.interaction_checks == prior+1 and bool(door_node.get("moving")),
            "%s rejected at %s" % [key, stance]):
        return
    for _motion_tick in range(150):
        await _tick()
        if not bool(door_node.get("moving")) and DOORS.is_open(home, key) == opening:
            break
    await _tick()
    _check(not bool(door_node.get("moving")) and DOORS.is_open(home, key) == opening,
        "%s failed to finish swing from point %d (%s)" % [key, index, stance])
    _check(stance.distance_to(_position()) < 0.04, key + " displaced the stationary player")
    _probe_door(key, opening)
    switches += 1


func _leg(step: int) -> void:
    var before := travelled
    var start_tick := ticks
    var count := PATH.size()
    for n in range(1, count):
        var index: int = n if step == 1 else count-1-n
        await _walk(index, step)
        if errors.is_empty() and STOPS.has(index):
            await _operate(index, step)
        if not errors.is_empty():
            return
    var length_m := travelled-before
    _check(length_m > 20.0 and length_m < 23.0, "Unexpected street/yard distance " + str(length_m))
    _check(not DOORS.is_open(home, FRONT) and not DOORS.is_open(home, BACK), "Exit left open")
    legs += 1
    print("AF05_C07_LEG ", JSON.stringify({"direction":"yard" if step == 1 else "street",
        "grams":weight_g, "hour":level.get("sky_hour"), "metres":length_m,
        "physics_ticks":ticks-start_tick, "end_local":str(previous), "torch":actor.flashlight.visible}))


func _load_pack(full: bool) -> void:
    # The gate test needs exact loads independent of random drop quantities.
    # Fill a real household target in this isolated walking fixture only.
    var order := {"service_records":1,"spare_parts":1,"wire_coil":1,"food_tin":2}
    if full:
        for i in 2:
            _check(field.ledger.discard("food_tin"), "Unable to exchange test cargo")
        order = {"tool_kit":1,"spare_parts":1,"seed_sack":1,"wire_coil":1}
    var target := "store_ruin_c05_work"
    _check(field.ledger.remaining.has(target),"Missing work drawer")
    if not full:
        for stock: Dictionary in field.ledger.remaining.values():
            stock.erase("service_records")
    field.ledger.remaining[target] = order.duplicate()
    _check(field.ledger.inspect(target),"Cannot inspect test drawer")
    for id: String in order:
        _check(field.ledger.take_many(target,id,order[id]),"Cannot load "+id)
    weight_g = field.ledger.weight_g()
    _check(weight_g == (8000 if full else 4000) and field.ledger.objective_carried(), "Wrong pack weight")
    if not full:
        level.set("sky_hour", 17.0)
        for i in 3:
            await physics_frame
        _check(is_equal_approx(actor.mobility_scale, 0.91), "Ledger did not apply half load")
        return
    level.set("sky_hour", 0.0)
    if not actor.flashlight.visible:
        actor.toggle_flashlight()
    # Let the field update the gameplay mobility from the ledger.
    for _idle in range(3):
        await physics_frame
    _check(is_zero_approx(float(level.get("sky_hour"))) and actor.flashlight.visible, "Night pass missing torch")
    _check(is_equal_approx(actor.mobility_scale, 0.82), "Ledger did not apply full load")


# A character who arrives mid-swing should make the leaf reverse safely.
# The washroom in particular has only 420 mm between hinge and test centre.
func _blocked_swings() -> void:
    var body := CharacterBody3D.new()
    body.collision_layer = 2
    var part := CollisionShape3D.new()
    part.shape = actor.capsule.duplicate()
    body.add_child(part)
    home.add_child(body)
    var count := 0
    for code in ["D01","D02","D04","D05"]:
        var door := home.get_node("Doors/"+code) as DOORS.DoorController
        var initial := 1.0 if door.initial_open else 0.0
        for leaf in door.leaves:
            var end := door.position + leaf.pose(1.0-initial).origin
            end.y = 0.89
            body.position = end
            for i in 3:
                await physics_frame
            _check(door.request_toggle() == "Door blocked." and not door.moving, "Occupied swing " + code)
            body.position = Vector3(2.4,0.89,5.95)
            for i in 3:
                await physics_frame
            _check(door.request_toggle() in ["Opening door.","Closing door."], "Clear swing rejected " + code)
            _check(door.request_toggle() == "Door moving.", "Repeated request " + code)
            for i in 7:
                await physics_frame
            body.position = end
            for i in 64:
                await physics_frame
            _check(body.position.distance_to(end)<0.0001 and not door.moving and is_equal_approx(door.openness,initial),
                "Failed to reverse safely " + code)
            count += 1
    body.queue_free()
    await physics_frame
    _check(count == 6, "Did not exercise all six leaves")


func _throw_at_road() -> void:
    # Shoot down the open gravel approach from the street gate. Exercise
    # normal input, delayed contact, one impact per stone and the cooldown.
    var target := home.to_global(Vector3(3.5,-0.32,21.0))
    var look := (target-actor.camera.global_position).normalized()
    actor.rotation.y = atan2(-look.x,-look.z)
    actor.pitch = asin(look.y)
    actor.head.rotation.x = actor.pitch
    for i in 5:
        await physics_frame
    var impacts: Array[Vector3] = []
    for attempt in 2:
        for pressed in [true,false]:
            var event := InputEventKey.new()
            event.keycode = KEY_G
            event.physical_keycode = KEY_G
            event.pressed = pressed
            root.push_input(event,true)
        for i in 3:
            await physics_frame
    if not _check(field.distractions == 2 and field.stones.size() == 1, "Throw supply or cooldown"):
        return
    var stone := field.stones[0]
    stone.landed.connect(func(at: Vector3): impacts.append(at))
    var start := stone.global_position
    for i in 17:
        await physics_frame
    _check(start.distance_to(stone.global_position)>1.0 and impacts.is_empty(), "Stone failed to travel")
    for i in 100:
        await physics_frame
    _check(impacts.size()==1 and start.distance_to(impacts[0])>5.0, "Expected one distant stone impact")


func _glass() -> void:
    # Use the dormant patroller's actual sight and obstruction rays. The
    # close-up probes start and stop clear of the furnishings and the sill.
    for id in ["W01","W02","W03","W04","W05","W06"]:
        var frame := home.get_node("Structure/Window"+id) as CollisionShape3D
        for side: float in [-1.0,1.0]:
            var a := frame.to_global(Vector3(0.15,-0.06,side*0.47))
            var b := frame.to_global(Vector3(0.15,-0.06,-side*0.47))
            _check(field.threat._clear_ray(a,b,actor,true) == (id != "W04"), "Pane visibility " + id)
            _check(not field.threat._clear_ray(a,b,actor), "Physical reach through " + id)
            b = frame.to_global(Vector3(-0.15,-0.06,-side*0.47))
            _check(not field.threat._clear_ray(a,b,actor,true), "Visible through central post " + id)


func _exercise() -> void:
    var pad := home.to_global(Vector3(3.50, -0.28, 12.50))
    var yard := home.to_global(Vector3(2.87, -0.35, -3.66))
    _check(pad.distance_to(Vector3(21.0039022, -0.50, -46.7501596)) < 0.03, "Street gate placement")
    _check(yard.distance_to(Vector3(37.1363448, -0.57, -47.8845299)) < 0.03, "Rear gate placement")
    _check(is_equal_approx(actor.capsule.radius, 0.32) and is_equal_approx(actor.capsule.height, 1.78),
        "Production standing capsule changed")
    var grass := level.get_node("AshfallGrassCoverage")
    _check(not grass.is_processing() and grass.get_child_count() == 0, "Grass must stay disabled")
    if not errors.is_empty():
        return
    level.set("sky_cycle_minutes", 0.0)
    level.set("sky_hour", 9.25)
    if DisplayServer.get_name() != "headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    for action: StringName in [&"ashfall_left", &"ashfall_right", &"ashfall_forward", &"ashfall_back"]:
        deadzone += InputMap.action_get_deadzone(action) * 0.25
    actor.set_arrival(level.to_local(pad + Vector3.UP*0.12), home.rotation.y)
    actor.arrival_reset.connect(_reset_seen)
    field.call("_open", "briefing")
    field.call("_accept")
    for _idle in range(20):
        await physics_frame
    previous = _position()
    _glass()
    _check(field.ledger.weight_g() == 0 and bool(field.profile.data.get("active", false)), "Empty trial not active")
    _check(actor.is_on_floor() and actor.global_position.distance_to(pad) < 0.065, "Missing street pad support")
    for run in range(3):
        if run > 0:
            await _load_pack(run == 2)
        for direction: int in [1, -1]:
            if not errors.is_empty():
                return
            await _leg(direction)
        if not errors.is_empty():
            return
        _check(field.ledger.weight_g() == weight_g and bool(field.profile.data.get("active", false)),
            "Expedition or cargo changed")
    _check(actor.flashlight.visible and field.flashlight_budget_ms > 0, "Torch lost during night pass")
    _check(legs == 6 and switches == 24 and resets == 0, "Incomplete return trips")
    await _blocked_swings()
    await _throw_at_road()


func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE", "1")
    OS.set_environment("ASHFALL_DISABLE_THREAT", "1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK", "1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST", "0")
    level = WORLD.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    actor = level.get_node("Player") as PLAYER
    field = level.get_node("FieldExpedition") as FIELD
    var deadline := Time.get_ticks_msec() + 120000
    while not bool(level.get_meta("play_ready", false)) and not field.installation_failed and Time.get_ticks_msec() < deadline:
        await process_frame
    _check(bool(level.get_meta("play_ready", false)) and bool(level.get_meta("construction_ready", false))
        and field.ready_for_play and field.profile.ephemeral and not field.threat_enabled, "Isolated field not ready")
    home = get_first_node_in_group("af05_c07") as Node3D
    _check(home != null and level.is_ancestor_of(home) and get_nodes_in_group("af05_c07").size() == 1, "Missing or duplicate C07")
    var houses := level.get_node("Houses")
    var stakes := level.get_node("ResidentialPlotStakes")
    _check(houses.get_child_count()==30 and stakes.get_child_count()==0 and LAND.plot_layout_matches(houses,stakes),
        "Expected one home on every surveyed plot including the original pilot")
    if errors.is_empty():
        _check(home.get_node("Fixtures").get_child_count() == 19 and home.get_node("Doors").get_child_count() == 4,
            "Incomplete pilot fixtures or doors")
        await _exercise()
    Input.action_release("ashfall_forward")
    print("AF05_C07_TRAVERSE ", JSON.stringify({"legs":legs, "door_toggles":switches, "resets":resets,
        "physics_hz":Engine.physics_ticks_per_second, "ticks":ticks, "metres":travelled,
        "max_tick_m":max_jump, "max_path_error_m":max_lateral, "longest_air_ticks":max_airborne, "errors":errors}))
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if is_instance_valid(field.cues):
        field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain()
    _check(not is_instance_valid(level), "Scene did not release")
    print("AF05_C07_TRAVERSE: ", "PASS" if errors.is_empty() else "FAIL")
    quit(0 if errors.is_empty() else 1)


func _drain() -> void:
    var until := Time.get_ticks_msec() + 500
    while Time.get_ticks_msec() < until:
        await process_frame
