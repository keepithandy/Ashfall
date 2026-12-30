extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_movement.gd
## At 120 or 144 FPS append -- --feel-only for a quick camera and gait check.
const Movement = preload("res://dev/labs/movement/movement.gd")
const Scene = preload("res://dev/labs/movement/movement.tscn")
var lab: Movement
const EMPTY_WALK := 2.35
const LOADED_WALK_BASE := 2.19512
var failures := 0
var traversals := 0
var peak_head := 0.0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    _run.call_deferred()

func _check(ok: bool, detail: String) -> void:
    if not ok:
        failures += 1
        push_error(detail)

func _ticks(count: int) -> void:
    for i in count:
        await physics_frame

func _press(key: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.keycode = key
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)
    await _ticks(8)

# Drive the real capsule up to a landmark, with a timeout for blocked approaches.
func _advance(z: float, limit := 300) -> void:
    var direction := signf(z - lab.player.position.z)
    Input.action_press("ashfall_forward")
    for i in limit:
        await physics_frame
        if (lab.player.position.z - z) * direction >= 0:
            break
    Input.action_release("ashfall_forward")

func _both_ways(trial: String, run: float, rise: float) -> void:
    var player := lab.player
    var gaits := ["walk", "sprint", "crouch"]
    if player.natural:
        gaits.insert(1, "jog")
    for down in [false,true]:
        var end := 0.1 if down else -1.70 - run
        var target := 0.0 if down else rise
        for gait in gaits:
            if player.natural and player.jog_requested != (gait == "jog"):
                await _press(KEY_J)
            var detail := "%s %s %s" % [trial,"down" if down else "up",gait]
            await _press(KEY_R)
            if gait == "crouch":
                await _press(KEY_C)
                await _ticks(25) # Let the crouch eye settle before measuring steps.
            _check(player.is_on_floor() and absf(player.position.y - (rise - target)) < 0.03,
                "Invalid start for " + detail)
            var previous := player.head.global_position.y
            var biggest := 0.0
            var airborne := 0
            var reached := false
            Input.action_press("ashfall_forward")
            if gait == "sprint":
                Input.action_press("ashfall_sprint")
            for tick in 550:
                await physics_frame
                var eye := player.head.global_position.y
                biggest = maxf(biggest,absf(eye - previous))
                previous = eye
                if not player.is_on_floor():
                    airborne += 1
                if (down and player.position.z >= end) or (not down and player.position.z <= end):
                    reached = true
                    break
            Input.action_release("ashfall_forward")
            Input.action_release("ashfall_sprint")
            _check(reached and absf(player.position.y - target) < 0.03, "Missed landing on %s at %s" % [detail,player.position])
            _check(player.sprinting == (gait == "sprint") and player.crouched == (gait == "crouch")
                and player.jogging == (gait == "jog"),
                "Lost the selected gait on " + detail)
            _check(airborne == 0, "%d airborne ticks on %s" % [airborne,detail])
            _check(biggest < 0.08, "Head jumped %.3f m on %s" % [biggest,detail])
            peak_head = maxf(peak_head,biggest)
            traversals += 1
        await _press(KEY_X)

# Test the non-walkable ramp separately from the two-way traversal runs.
func _slope_limit(kg: int) -> void:
    for run in [false, true]:
        await _press(KEY_R)
        if run:
            Input.action_press("ashfall_sprint")
        await _advance(-1.5, 245)
        Input.action_release("ashfall_sprint")
        _check(lab.player.position.z < -0.7 and lab.player.position.z > -1.0 and lab.player.position.y < 0.03,
            "Expected a stop at the foot of the 53° slope, %d kg" % kg)

func _tall_curb() -> void:
    var player := lab.player
    if not player.natural:
        await _advance(-2.0, 210)
        _check(absf(player.position.z + 0.68) < 0.06, "Classic should keep its original 29 cm limit")
        return
    for kg in [0, 4, 8]:
        for gait in ["walk", "jog", "sprint", "crouch"]:
            player.jog_requested = gait == "jog"
            await _press(KEY_R)
            if gait == "crouch":
                await _press(KEY_C)
                await _ticks(25)
            if gait == "sprint":
                Input.action_press("ashfall_sprint")
            Input.action_press("ashfall_forward")
            var grounded := true
            var peak := 0.0
            var eye := player.head.global_position.y
            for i in 330:
                await physics_frame
                grounded = grounded and player.is_on_floor()
                peak = maxf(peak, absf(player.head.global_position.y - eye))
                eye = player.head.global_position.y
                if player.position.z < -1.75:
                    break
            Input.action_release("ashfall_forward")
            Input.action_release("ashfall_sprint")
            _check(grounded and peak < 0.08 and absf(player.position.y - 0.35) < 0.02 and player.position.z < -1.75,
                "35 cm curb failed at %d kg, %s, grounded=%s, peak=%.3f" % [kg, gait, grounded, peak])
        await _press(KEY_P)

    # Add a 1 cm cap and then an overhead obstruction to the same lane.
    # The taller step-up must still require a clear, reachable landing.
    for spec in [Vector2(0.355, 0.01), Vector2(2.22, 0.2), Vector2(2.24, 0.2)]:
        var body := StaticBody3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(3.0, spec.y, 2.0)
        var collider := CollisionShape3D.new()
        collider.shape = shape
        body.add_child(collider)
        body.position = Vector3(player.position.x, spec.x, -2.0)
        lab.add_child(body)
        await _press(KEY_R)
        await _advance(-1.75, 210)
        if spec.x > 2.23:
            _check(player.position.z < -1.75 and absf(player.position.y - 0.35) < 0.02,
                "A 35 cm curb with 2.14 m overhead clearance should pass")
        else:
            _check(player.position.z > -1.0 and player.position.y < 0.03,
                "Stepped onto a capped or obstructed 35 cm curb at %.3f m" % spec.x)
        body.queue_free()
        await _ticks(2)

func _obstacles() -> void:
    var player := lab.player
    # Exercise the actual lab selection, load, retry and reverse controls.
    for kg in [0,4,8]:
        _check(is_equal_approx(player.mobility_scale,Movement.Rules.mobility(kg * 1000)), "Wrong pack for %d kg" % kg)
        for angle in [15,30,52,53]:
            await _press(KEY_1)
            if angle == 53:
                await _slope_limit(kg)
                continue
            var tilt := deg_to_rad(angle)
            await _both_ways("%d kg, %d°" % [kg,angle],4.0 * cos(tilt),4.0 * sin(tilt))
        for step in [Vector2i(16,32),Vector2i(20,45),Vector2i(20,32)]:
            await _press(KEY_2)
            var trial := "%d kg, %d × %d cm" % [kg,step.x,step.y]
            await _both_ways(trial,step.y * 0.05,step.x * 0.05)
        await _press(KEY_P)
    print("Natural" if player.natural else "Classic", " stair and slope traversals: ",traversals,"   Peak head travel per tick: %.1f cm" % (peak_head * 100.0))

    for cm in [14, 20, 28]:
        await _press(KEY_TAB if cm == 20 else KEY_4)
        await _advance(-2.0)
        _check(absf(player.position.y - cm * 0.01) < 0.02, "Missed the %d cm curb" % cm)
    await _press(KEY_4)
    await _tall_curb()

    for cm in [130, 182, 183]:
        await _press(KEY_5)
        if cm == 130:
            await _advance(-2.0, 210)
            _check(player.position.z > -1.0, "Walked through the low ceiling standing")
        await _press(KEY_C)
        await _advance(-2.0)
        _check(player.position.z <= -2.0 and player.crouched, "Failed to enter the %d cm tunnel crouched" % cm)
        await _press(KEY_C)
        _check(player.crouched == (cm < 183), "Wrong stand clearance for the %d cm tunnel" % cm)

# 60 Hz coast references in docs/research/1980/measurements.md. The body must
# travel the full measured distance, including the first tick after release.
func _stop(gait: String, speed: float, distance: float, ticks: int) -> void:
    if lab.player.natural and lab.player.jog_requested != (gait == "Jog"):
        await _press(KEY_J)
    await _press(KEY_R)
    _check(lab.brake.result.is_empty(), "Retry kept the previous stop")
    if gait == "Crouch":
        await _press(KEY_C)
    if gait == "Sprint":
        Input.action_press("ashfall_sprint")
    await _advance(0.40, 480)
    var release := lab.player.position.z
    Input.action_release("ashfall_sprint")
    await _ticks(35)
    var result: Dictionary = lab.brake.result
    var trial := "Braking at %.3f m/s" % speed
    if result.is_empty():
        _check(false, trial + " produced no result")
        return
    _check(result.gait == gait, trial + " missed the release gait")
    var stop := lab.player.position.z
    _check(absf(result.speed - speed) < 0.005, trial + " reported the wrong release speed")
    _check(absf(result.distance - distance) < 0.002 and absf(result.distance - (release - stop)) < 0.001,
        trial + " reported the wrong coast distance")
    _check(result.ticks == ticks and absf(result.time - ticks / 60.0) < 0.001, trial + " counted the wrong ticks")
    _check(absf(result.error + stop) < 0.001, trial + " reported the wrong signed target error")

# Run after _process has posed the camera. Sampling at process_frame sees the
# previous visual offset on the new physics transform and can report false jumps.
class WalkProbe extends Node:
    var camera: Camera3D
    var previous := Vector3.ZERO
    var samples := 0
    var worst_error := 0.0
    var roll := 0.0
    var peak_lift := 0.0

    func _process(delta: float) -> void:
        var eye := camera.get_camera_transform().origin
        if samples > 0 and delta > 0.0:
            var speed := (previous.z - eye.z) / delta
            worst_error = maxf(worst_error, absf(speed - EMPTY_WALK))
        previous = eye
        roll = maxf(roll, absf(camera.global_rotation.z))
        peak_lift = maxf(peak_lift, absf(camera.position.y))
        samples += 1

func _load_and_light() -> void:
    var player := lab.player
    var gear := player.head.get_node("WalkingGear") as Node3D
    _check(not gear.visible and gear.get_child_count() == 1 and gear.has_node("TorchHand"),
        "Only the stowed torch grip should be present at spawn")
    Input.action_press("ashfall_forward")
    await _ticks(36)
    _check(not gear.visible, "Hands appeared while walking with the light off")
    # Walk continuously through every 1 kg setting without retrying the lane.
    var last_z := player.position.z
    for kg in 9:
        if kg > 0:
            await _press(KEY_BRACKETRIGHT)
            _check(player.position.z < last_z, "Changing pack weight reset the run")
        var speed := -player.get_real_velocity().z
        var expected := EMPTY_WALK if kg == 0 else lerpf(LOADED_WALK_BASE, 1.80, float(kg) / 8.0)
        _check(absf(player.walk_target() - expected) < 0.002, "Incorrect walk target on HUD")
        _check(absf(speed - expected) < 0.002, "Walk speed %.3f at %d kg, expected %.3f" % [speed, kg, expected])
        _check(is_equal_approx(player.sprint_cost_scale, Movement.Rules.stamina_cost(kg * 1000)),
            "Sprint cost detached from pack weight")
        last_z = player.position.z
        print("Pack %d kg   %.3f m/s" % [kg, speed])
    await _press(KEY_BRACKETRIGHT)
    _check(lab._weight == Movement.Rules.PACK_GRAMS, "Exceeded pack limit")
    var start := player.gait_phase
    await _ticks(60)
    _check(absf(player.gait_phase - start - 2.0) < 0.01, "Full pack lost the earlier walking cadence")
    await _press(KEY_BRACKETLEFT)
    _check(lab._weight == 7000, "Failed to remove 1 kg")
    lab.set_pack_weight(Movement.Rules.RECORD_GRAMS)
    await _ticks(18)
    _check(absf(-player.get_real_velocity().z - LOADED_WALK_BASE * Movement.Rules.mobility(900)) < 0.002,
        "A 900 g load was rounded to a whole kg")
    lab.set_pack_weight(1)
    await _ticks(15)
    _check(absf(-player.get_real_velocity().z - LOADED_WALK_BASE * Movement.Rules.mobility(1)) < 0.002,
        "Empty-pack bonus applied to a one-gram load")
    lab.set_pack_weight(0)
    await _ticks(15)
    _check(absf(-player.get_real_velocity().z - EMPTY_WALK) < 0.002, "Emptying the pack did not restore free walking")
    lab.set_pack_weight(Movement.Rules.RECORD_GRAMS)
    await _ticks(15)
    Input.action_release("ashfall_forward")
    await _ticks(2)
    await _press(KEY_BRACKETLEFT)
    _check(lab._weight == 0 and lab.brake.phase == Movement.Trial.Phase.INVALID,
        "Changing weight during braking should cancel the measurement and clamp the pack")
    await _press(KEY_R)
    await _press(KEY_F)
    await _ticks(15)
    var hand := gear.get_node("TorchHand") as Node3D
    _check(gear.visible and player.flashlight.visible and hand.transform.is_equal_approx(
        player.flashlight.transform.translated_local(Vector3.FORWARD * 0.23)), "Flashlight hand lost its grip")
    await _press(KEY_F)
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _ticks(45)
    _check(player.sprinting and not gear.visible, "Arms appeared while sprinting with light off")
    Input.action_release("ashfall_forward")
    Input.action_release("ashfall_sprint")
    await _press(KEY_R)

func _torch_stride() -> void:
    var p := lab.player
    var grip := p.head.get_node("WalkingGear/TorchHand") as Node3D
    await _press(KEY_F)
    for gait in ["walk", "jog", "sprint", "loaded jog", "sway disabled"]:
        lab.set_pack_weight(8000 if gait == "loaded jog" else 0)
        p.jog_requested = gait.contains("jog")
        p.preferences.light_sway = 0.0 if gait == "sway disabled" else 1.0
        await _press(KEY_R)
        Input.action_press("ashfall_forward")
        if gait in ["sprint", "sway disabled"]:
            Input.action_press("ashfall_sprint")
        await _ticks(60)
        var nearest := -INF
        var furthest := INF
        var aligned := true
        for i in 60:
            await physics_frame
            var light := p.flashlight.transform
            nearest = maxf(nearest, light.origin.z)
            furthest = minf(furthest, light.origin.z)
            aligned = aligned and grip.transform.is_equal_approx(light.translated_local(Vector3.FORWARD * 0.23))
        var span := nearest - furthest
        print("Torch ", gait, " travel %.1f cm" % (span * 100.0))
        _check(aligned and grip.is_visible_in_tree(), "Grip detached during " + gait)
        if gait.contains("jog"):
            _check(span > 0.035 and span < 0.05, "Expected a jogging swing at both pack weights")
        elif gait == "sprint":
            _check(span > 0.055 and span < 0.075, "Expected a stronger sprint swing")
        else:
            _check(span < 0.0001, "Unexpected torch swing during " + gait)
        Input.action_release("ashfall_forward")
        Input.action_release("ashfall_sprint")
        await _ticks(60)
        _check(p.flashlight.position.distance_to(p._flash_base) < 0.0002, "Light failed to settle after " + gait)
    p.preferences.light_sway = 1.0
    await _press(KEY_F)
    await _press(KEY_R)

func _walking() -> void:
    var player := lab.player
    _check(player.natural and not player.jog_requested, "Expected Natural walking at launch")
    Input.action_press("ashfall_forward")
    await physics_frame
    var initial := -player.get_real_velocity().z
    _check(initial > 0.1 and initial < 0.18, "Empty walk should ease in on the first tick")
    await _ticks(12)
    _check(-player.get_real_velocity().z >= EMPTY_WALK * 0.95, "Gentler takeoff added walking delay")
    await _ticks(32)
    var start := player.gait_phase
    var probe := WalkProbe.new()
    probe.process_priority = player.process_priority + 1
    probe.camera = player.camera
    lab.add_child(probe)
    await _ticks(60)
    probe.set_process(false)
    var cadence := (player.gait_phase - start) * 60.0
    print("Natural walk: %.1f steps/min, %d frames, peak camera speed deviation %.3f m/s" % [
        cadence, probe.samples, probe.worst_error])
    _check(absf(player.get_real_velocity().z + EMPTY_WALK) < 0.01, "Wrong natural walking speed")
    _check(absf(cadence - 135.5) < 1.0, "Walking cadence outside the expected range")
    _check(probe.samples > 1 and probe.worst_error < 0.36, "Camera stalled or jumped during steady walking")
    _check(probe.roll < deg_to_rad(0.15), "Horizon rocked during steady walking")
    _check(probe.peak_lift < 0.00195, "Empty walk had too much camera lift")
    print("Empty walk: %.3f m/s on first tick, peak camera lift %.2f mm" % [initial, probe.peak_lift * 1000.0])
    probe.queue_free()

    # Sideways input should respond even while braking the forward component.
    Input.action_release("ashfall_forward")
    Input.action_press("ashfall_back")
    Input.action_press("ashfall_left")
    await physics_frame
    var turn := player.get_real_velocity()
    _check(turn.x < -0.001 and turn.z < 0.0, "Backward diagonal did not steer while braking")
    Input.action_release("ashfall_back")
    Input.action_release("ashfall_left")
    await _press(KEY_R)
    _check(absf(player.camera.global_position.z - player.spawn_position.z) < 0.01,
        "Camera retained an offset after retry")

    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _ticks(60)
    _check(player.sprinting and absf(player.get_real_velocity().z + 5.6) < 0.01, "Wrong sprint speed")
    start = player.gait_phase
    await physics_frame
    var sprint_step := player.gait_phase - start
    Input.action_release("ashfall_sprint")
    var fastest := 0.0
    for i in 45:
        start = player.gait_phase
        await physics_frame
        fastest = maxf(fastest, player.gait_phase - start)
    _check(sprint_step > 0.0 and fastest <= sprint_step * 1.05, "Footfalls sped up on sprint release")
    _check(absf(player.get_real_velocity().z + EMPTY_WALK) < 0.01, "Did not settle back to walking")
    Input.action_release("ashfall_forward")

    await _press(KEY_J)
    await _press(KEY_R)
    Input.action_press("ashfall_forward")
    await _ticks(48)
    _check(player.jogging and absf(player.get_real_velocity().z + 3.4) < 0.01, "Jog lost on retry")
    Input.action_release("ashfall_forward")
    await _ticks(40)
    _check(lab.brake.result.get("gait") == "Jog", "Braking did not identify the jog")
    await _press(KEY_P)
    await _press(KEY_P)
    Input.action_press("ashfall_forward")
    await _ticks(60)
    _check(player.jogging and absf(player.get_real_velocity().z + 3.4 * Movement.Rules.mobility(8000)) < 0.01,
        "Jog lost or wrong speed with a full pack")
    Input.action_release("ashfall_forward")
    await _ticks(40)
    _check(not lab.brake.result.is_empty(), "Loaded jog failed to brake")
    await _press(KEY_V)
    _check(not player.natural and not player.jog_requested, "Switching to Classic retained the jog toggle")
    _check(lab.brake.result.is_empty(), "Switching modes kept the previous stopping result")
    await _press(KEY_P)

func _classic() -> void:
    _check(is_equal_approx(lab.player.position.z, 10.0), "Expected the 10 m approach")
    await _press(KEY_3)
    _check(is_equal_approx(lab.player.position.z, 5.0), "Expected the 5 m approach")
    await _press(KEY_TAB)
    _check(is_equal_approx(lab.player.position.z, 15.0), "Expected the 15 m approach")
    await _obstacles()

    await _press(KEY_3)
    await _advance(0.4)
    await _ticks(2)
    Input.action_press("ashfall_forward")
    await _ticks(3)
    Input.action_release("ashfall_forward")
    await _ticks(20)
    _check(lab.brake.result.is_empty(), "Reapplying input during braking counted as a clean stop")
    await _press(KEY_R)
    await _advance(0.4)
    Input.action_press("ashfall_jump")
    await _ticks(3)
    Input.action_release("ashfall_jump")
    _check(not lab.player.is_on_floor(), "Jump did not leave the ground")
    await _ticks(45)
    _check(lab.brake.phase == Movement.Trial.Phase.INVALID and lab.brake.result.is_empty(),
        "Jumping during braking should invalidate the run")
    await _stop("Crouch", 1.65, 0.049, 5)
    await _stop("Walk", 3.4, 0.235, 10)
    await _stop("Sprint", 5.6, 0.667, 16)
    await _press(KEY_P)
    await _stop("Crouch", 1.502, 0.050, 5)
    await _stop("Walk", 3.094, 0.238, 11)
    await _stop("Sprint", 5.096, 0.673, 17)
    await _press(KEY_P)
    _check(lab.brake.result.is_empty(), "Changing the pack kept the previous stop")
    await _stop("Crouch", 1.353, 0.053, 6)
    await _stop("Walk", 2.788, 0.249, 12)
    await _stop("Sprint", 4.592, 0.699, 20)
    var first_stop := lab.brake.result.duplicate()
    await _advance(-1.0)
    await _ticks(30)
    _check(lab.brake.result == first_stop, "Corrective movement replaced the first stop")

func _run() -> void:
    lab = Scene.instantiate()
    root.add_child(lab)
    await _ticks(10)
    await _load_and_light()
    await _torch_stride()
    await _walking()
    if not OS.get_cmdline_user_args().has("--feel-only"):
        await _classic()
        await _press(KEY_V)
        _check(lab.player.natural, "Could not switch back to Natural")
        await _press(KEY_P) # Classic trials finish at 8 kg.
        traversals = 0
        peak_head = 0.0
        await _obstacles()
        await _press(KEY_3)
        await _stop("Walk", EMPTY_WALK, 0.191, 11)
        await _stop("Jog", 3.4, 0.384, 15)
        await _stop("Sprint", 5.6, 0.873, 22)
        await _stop("Crouch", 1.65, 0.091, 8)
        await _press(KEY_P)
        await _stop("Walk", 1.998, 0.169, 12)
        await _press(KEY_P)
        await _stop("Walk", 1.80, 0.176, 13)
        await _stop("Jog", 2.788, 0.404, 19)
        await _stop("Sprint", 4.592, 0.916, 28)
    lab.queue_free()
    await process_frame
    # Fixed-fps runs can exit before the dummy driver mixes the last boot
    # and cloth stops. Give it real mix cycles after removing the voices.
    var deadline := Time.get_ticks_msec() + 150
    while Time.get_ticks_msec() < deadline:
        await process_frame
    print("MOVEMENT: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
