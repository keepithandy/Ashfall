extends SceneTree
## Drive the playable lab through its ordinary key and mouse events.
const Movement = preload("res://dev/labs/movement/movement.gd")
const Scene = preload("res://dev/labs/movement/movement.tscn")
var lab: Movement
var failures := 0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    _run.call_deferred()

func _check(ok: bool, detail: String) -> void:
    if not ok:
        failures += 1
        push_error(detail)

func _ticks(n: int) -> void:
    for i in n:
        await physics_frame

func _key(code: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func _mouse(button: MouseButton, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.pressed = down
    event.position = root.get_visible_rect().size / 2
    root.push_input(event)

func _click() -> void:
    _mouse(MOUSE_BUTTON_LEFT, true)
    _mouse(MOUSE_BUTTON_LEFT, false)

func _wrist() -> Vector3:
    var side := lab.sidearm
    return side.sight.to_local(side.hands.to_global(side.hands.PISTOL_RIGHT))

func _check_balance() -> void:
    var p := lab.player
    var side := lab.sidearm
    var still := _wrist()
    Input.action_press("ashfall_right")
    await _ticks(12)
    var trailing := _wrist()
    Input.action_release("ashfall_right")
    Input.action_press("ashfall_left")
    await _ticks(18)
    _check(trailing.x < still.x - 0.001 and _wrist().x > still.x + 0.001,
        "Wrist must lag the actual direction change")
    Input.action_release("ashfall_left")
    await _ticks(45)
    _check(_wrist().distance_to(still) < 0.0004, "The hand settles at rest")
    _key(KEY_C)
    await _ticks(24)
    _check(p.crouched and _wrist().z > still.z + 0.002, "Bring the wrist in with the crouch")
    _key(KEY_C)
    await _ticks(38)
    _check(not p.crouched and _wrist().distance_to(still) < 0.0005, "Release the crouch pose")
    Input.action_press("ashfall_jump")
    await _ticks(11)
    Input.action_release("ashfall_jump")
    _check(not p.is_on_floor() and _wrist().z > still.z + 0.002 and side.reticle.blocked,
        "Jumping draws the pistol in and blocks the trigger")
    _click()
    await _ticks(22)
    _check(p.is_on_floor() and side.recovery > 0 and p._feedback._landing_quiet > 0,
        "Land with a single boot contact and a firing lock")
    _check(_wrist().y < still.y - 0.001, "The wrist compresses on landing")
    await _ticks(32)
    _check(_wrist().distance_to(still) < 0.0005 and side.ammo == 7, "Recovery cannot buffer a shot")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    Input.action_press("ashfall_right")
    await _ticks(22)
    var hands := side.hands
    var front := side.sight.to_local(hands.to_global(Vector3(0, 0.0225, -0.144)))
    _check(Vector2(front.x, front.y).length() < 0.0001, "Held sights stay aligned during a sidestep")
    Input.action_release("ashfall_right")
    await _ticks(24)

func _check_reload() -> void:
    var side := lab.sidearm
    var hands := side.hands
    var left := hands.support.get_node("Pistol") as MeshInstance3D
    var clips: Array[AudioStream] = []
    var record := func(node: Node) -> void:
        if node is AudioStreamPlayer:
            clips.append(node.stream)
    side.sound.child_entered_tree.connect(record)
    var before := _wrist()
    _click()
    await _ticks(3)
    _check(hands.rotation.x > 0.04 and absf(_wrist().y - before.y) < 0.002,
        "Recoil pivots at the wrist without dragging the glove down")
    await _ticks(20)
    _key(KEY_R)
    await _ticks(45)
    _check(hands.support.visible and left.get_blend_shape_value(1) > 0.9, "Guide the replacement magazine")
    var grip: Transform3D = hands.parts.Mag.transform.affine_inverse() * hands.support.transform
    await _ticks(11)
    _check(left.get_blend_shape_value(2) > 0.9 and hands.parts.Mag.transform.is_equal_approx(Transform3D.IDENTITY),
        "Open the fingers as the magazine seats")
    _check(grip.origin.distance_to(hands.support.position) < 0.006, "Keep the palm attached through insertion")
    for i in 29:
        await physics_frame
        _check(is_zero_approx(hands.parts.Slide.position.z), "A partial reload leaves the slide closed")
        if side.reload_t > 0.0:
            _click()
    await _ticks(8)
    _check(side.ammo == 7 and side.aim == 1.0 and hands.support.transform.is_equal_approx(Transform3D.IDENTITY),
        "Held aim rejoins without a delayed shot")
    _check(clips.count(side.Sound.SEAT) == 1 and not clips.has(side.Sound.RACK),
        "A partial reload has a single seat and no slide cue")
    side.sound.child_entered_tree.disconnect(record)
    _mouse(MOUSE_BUTTON_RIGHT, false)
    _click()
    await _ticks(20)
    _key(KEY_R)
    await _ticks(46)
    _key(KEY_F)
    await _ticks(30)
    _check(not side.pivot.visible and side.ammo == 6, "Stowing during insertion cannot grant ammunition")
    _key(KEY_F)
    await _ticks(36)
    _check(side.pivot.visible and not hands.support.visible and hands.parts.Mag.transform.is_equal_approx(Transform3D.IDENTITY),
        "A cancelled reload must leave no support hand or displaced magazine")

func _run() -> void:
    # The headless window defaults to a square. Use the playable 16:9 view.
    root.size = Vector2i(1280, 720)
    lab = Scene.instantiate()
    root.add_child(lab)
    var p := lab.player
    var side := lab.sidearm
    var cross := side.reticle
    var torch := p.head.get_node("WalkingGear") as Node3D
    side._rng.seed = 1911
    await _ticks(12)
    _check(lab.course.pistol.is_visible_in_tree() and cross.hint.visible and p.camera.current,
        "The 1911 should be reachable at the 10 m start")
    _check(not side.hands.is_visible_in_tree() and not torch.visible, "Start empty handed")
    p.rotation.y = PI
    _key(KEY_E)
    _check(not side.held, "Cannot collect behind the player")
    p.rotation.y = 0.0
    _key(KEY_E)
    _click()
    await _ticks(6)
    _check(side.held and not lab.course.pistol.visible and side.raised > 0.0 and side.raised < 1.0,
        "Picking up removes the tabletop copy and raises the grip")
    await _ticks(14)
    _check(side.ammo == 7 and side.sight.current and side.raised == 1.0 and not p.flashlight.visible,
        "Drawing cannot fire or turn on the beam")
    var resting := cross.radius
    _check(resting > 0.0 and not cross.blocked, "Hip reticle at rest")
    Input.action_press("ashfall_forward")
    await _ticks(42)
    var walking := cross.radius
    _key(KEY_J)
    await _ticks(38)
    var jogging := cross.radius
    var jog_angle := side.hands.rotation.x
    _check(cross.blocked and jog_angle > 0.5, "Jog tucks the gun with its muzzle up")
    _click()
    await _ticks(3)
    _check(side.ammo == 7, "Cannot fire with the muzzle raised during a jog")
    Input.action_press("ashfall_sprint")
    await _ticks(40)
    var running := cross.radius
    _check(p.sprinting and cross.blocked and resting < walking and walking < jogging and jogging < running,
        "Reticle must widen with measured speed")
    _check(is_equal_approx(running, tan(side.spread()) * cross.size.y * 0.5 / tan(deg_to_rad(side.sight.fov * 0.5))),
        "The displayed radius must match the projected shot cone")
    var glove := side.hands.grip.get_node("Pistol") as MeshInstance3D
    _check(side.hands.rotation.x > jog_angle and side.hands.rotation.x > 0.9, "Sprinting brings the muzzle higher")
    _check(glove.get_blend_shape_value(1) == 1.0 and glove.get_blend_shape_value(0) == 0.0,
        "Straighten the right index finger clear of the guard")
    var left := INF
    var right := -INF
    var lowest := INF
    var highest := -INF
    var wrist_left := INF
    var wrist_right := -INF
    for i in 22:
        await physics_frame
        var muzzle := side.sight.to_local(side.hands.to_global(Vector3(0, 0, -0.165)))
        _check(muzzle.y > 0.0 and muzzle.x > 0.03, "Keep the running muzzle above and beside center")
        left = minf(left, muzzle.x)
        right = maxf(right, muzzle.x)
        lowest = minf(lowest, muzzle.y)
        highest = maxf(highest, muzzle.y)
        var wrist := side.sight.to_local(side.hands.to_global(side.hands.PISTOL_RIGHT))
        wrist_left = minf(wrist_left, wrist.x)
        wrist_right = maxf(wrist_right, wrist.x)
    _check(right - left < 0.003, "The arm must not lurch sideways between feet")
    _check(highest - lowest < 0.001 and wrist_right - wrist_left > right - left,
        "Let the wrist travel without bouncing the muzzle on each footfall")
    print("1911 reticle in pixels, still / walk / jog / sprint    %.1f / %.1f / %.1f / %.1f" % [
        resting, walking, jogging, running])
    _mouse(MOUSE_BUTTON_RIGHT, true)
    _click()
    await _ticks(5)
    _check(side.ammo == 7 and side.aim == 0.0, "No shooting or ADS during sprint")
    _mouse(MOUSE_BUTTON_RIGHT, false)
    Input.action_release("ashfall_forward")
    Input.action_release("ashfall_sprint")
    await _ticks(9)
    _check(cross.blocked and not p.sprinting, "Braking should not instantly restore accuracy")
    _mouse(MOUSE_BUTTON_LEFT, true)
    for i in 54:
        await physics_frame
        if side.recovery > 0.0 and side.recovery <= 1.0 / Engine.physics_ticks_per_second:
            _mouse(MOUSE_BUTTON_LEFT, false)
            _mouse(MOUSE_BUTTON_LEFT, true) # Last blocked tick before the lock expires.
    _check(not cross.blocked and is_equal_approx(resting, cross.radius) and side.ammo == 7,
        "A blocked click must expire while settling, even if held")
    _mouse(MOUSE_BUTTON_LEFT, false)
    _check(side.hands.high_carry == 0.0 and glove.get_blend_shape_value(1) == 0.0,
        "Finish lowering before restoring the firing grip")
    _key(KEY_E)
    _check(side.held, "Cannot return the gun from downrange")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _ticks(16)
    _check(side.aim == 1.0 and side.hands.support.is_visible_in_tree() and cross.radius == 0.0,
        "Two hands and unobstructed iron sights in ADS")
    var before := p.position
    _click()
    await _ticks(3)
    _check(side.ammo == 6 and side.hands.pistol_flash.visible and side.sight.rotation.x > 0,
        "Single shot must recoil and flash")
    _check(side.marks.size() == 1, "Aimed shot should hit the physical course")
    _mouse(MOUSE_BUTTON_RIGHT, false)
    _key(KEY_R)
    await _ticks(30)
    _check(side.reload_t > 0 and side.hands.parts.Mag.position.y < 0 and p.position.distance_to(before) < 0.01,
        "R should reload the pistol without resetting the run")
    _click()
    await _ticks(64)
    _check(side.ammo == 7 and side.reload_t == 0.0 and side.marks.size() == 1, "Reload cannot fire")
    _key(KEY_F)
    await _ticks(6)
    _check(side.raised > 0.0 and side.raised < 1.0 and not torch.visible, "Ease the pistol out before raising the torch")
    await _ticks(11)
    _check(p.flashlight.visible and torch.visible and not side.pivot.visible and p.camera.current,
        "F should stow the pistol for the flashlight")
    _click()
    _key(KEY_F)
    for i in 38:
        await physics_frame
        _check(not (torch.visible and side.pivot.visible), "Overlapping right hands")
    _check(side.sight.current and side.pivot.visible and side.ammo == 7, "F restores the pistol safely")
    _key(KEY_BACKSPACE)
    await _ticks(12)
    _check(side.held and absf(p.position.z - 10.0) < 0.01, "Retry at the starting stripe with the pistol")
    if p.jog_requested:
        _key(KEY_J)
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _ticks(44)
    _mouse(MOUSE_BUTTON_RIGHT, true)
    Input.action_release("ashfall_sprint")
    Input.action_release("ashfall_forward")
    var blending := false
    for i in 38:
        await physics_frame
        if side.aim > 0.1 and side.aim < 0.9:
            blending = true
            _check(side.hands.high_carry > 0.0 and side.recovery > 0.0, "Blend straight from running to aim")
            _click()
    _check(blending and side.aim == 1.0 and side.ammo == 7, "Held aim must settle without buffered fire")
    _mouse(MOUSE_BUTTON_RIGHT, false)
    _key(KEY_BACKSPACE)
    await _ticks(24)
    await _check_balance()
    await _check_reload()
    _key(KEY_BACKSPACE)
    await _ticks(20)
    p.rotation.y = 0.74
    _key(KEY_E)
    await _ticks(5)
    _check(side.raised > 0.0 and side.raised < 1.0 and not lab.course.pistol.visible,
        "Lower the pistol before restoring the tabletop copy")
    await _ticks(13)
    _check(not side.held and not side.pivot.visible and p.camera.current and lab.course.pistol.visible,
        "Returning the gun must restore normal movement")
    _key(KEY_R)
    _check(is_zero_approx(p.rotation.y), "Unarmed R should still retry")
    lab.queue_free()
    await process_frame
    var deadline := Time.get_ticks_msec() + 150
    while Time.get_ticks_msec() < deadline:
        await process_frame
    print("MOVEMENT_PISTOL: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
