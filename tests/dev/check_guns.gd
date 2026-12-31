extends SceneTree
## Exercise the same input, collisions and animations as the playable range.
const Scene = preload("res://dev/labs/guns/guns.gd")
const Audio = preload("res://scripts/firearms/range_audio.gd")
var lab: Scene
var failures := 0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    _run.call_deferred()

func _check(ok: bool, detail: String) -> void:
    if not ok:
        push_error(detail)
        failures += 1

func _frames(count: int) -> void:
    for tick in count:
        await physics_frame

func _key(key: Key, down := true) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.keycode = key
    event.pressed = down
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
    await _frames(2)

func _check_pistol_grip(aimed: bool) -> void:
    var right := lab.hands.grip
    var left := lab.hands.support
    var primary := right.get_node("Pistol") as MeshInstance3D
    var secondary := left.get_node("Pistol") as MeshInstance3D
    _check(primary.is_visible_in_tree() and secondary.is_visible_in_tree() == aimed, "1911 glove visibility")
    _check(not right.get_node("LongGun").visible and not left.get_node("LongGun").visible, "No overlapping gloves")
    for key in ["cuff", "arm"]:
        var r: Node3D = right.get_meta(key)
        var l: Node3D = left.get_meta(key)
        _check(r.is_visible_in_tree() and l.is_visible_in_tree() == aimed, "1911 sleeve visibility")
        if aimed:
            _check(l.position.x < 0 and r.position.x > 0, "Sleeves should approach the grip from opposite sides")
    if aimed:
        _check(primary.mesh != secondary.mesh and left.transform.is_equal_approx(right.transform),
            "Both fitted gloves must share the pistol pose through recoil")
        _check(secondary.get_aabb().end.y < 0, "Support hand must clear the sight line")
        _check(is_zero_approx(secondary.get_blend_shape_value(0)), "Close the support fingers in aim")

func _check_1911_movement() -> void:
    lab.player.reset_arrival()
    await _frames(20)
    var rest := lab.pivot.transform
    Input.action_press("ashfall_forward")
    await _frames(36)
    _check(lab.player.natural and lab.hands.field_carry and lab.hands.high_carry == 0.0
        and not rest.is_equal_approx(lab.pivot.transform), "Walk follows the field 1911 wrist motion")
    _key(KEY_J)
    await _frames(28)
    var jog := lab.hands.high_carry
    _check(lab.player.jogging and is_equal_approx(jog, 0.64), "Jog uses partial high carry")
    Input.action_press("ashfall_sprint")
    await _frames(32)
    var glove := lab.hands.grip.get_node("Pistol") as MeshInstance3D
    _check(lab.player.sprinting and lab.hands.high_carry == 1.0 and lab.hands.rotation.x > 0.9
        and glove.get_blend_shape_value(1) == 1.0, "Sprint raises the 1911 and clears the index finger")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _click()
    _check(lab.aim == 0.0 and lab.ammo[0] == 7, "Sprint prevents aim and fire")
    Input.action_release("ashfall_sprint")
    Input.action_release("ashfall_forward")
    _key(KEY_J)
    var blended := false
    for i in 40:
        await physics_frame
        if lab.aim > 0.0 and lab.hands.high_carry > 0.0:
            blended = true
    _check(blended and lab.aim == 1.0 and lab.hands.high_carry == 0.0, "Sprint blends directly into aim")
    _check_pistol_grip(true)
    _mouse(MOUSE_BUTTON_RIGHT, false)
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _frames(25)
    _key(KEY_2)
    await _frames(2)
    _check(not lab.hands.field_carry and lab.hands.high_carry == 0.0
        and lab.pivot.transform.is_equal_approx(Transform3D.IDENTITY), "Weapon swap clears the pistol pose")
    Input.action_release("ashfall_sprint")
    Input.action_release("ashfall_forward")
    _key(KEY_1)
    await _frames(40)
    _check(lab.player.natural and lab.hands.high_carry == 0.0, "Back to a steady 1911 after switching")


func _run() -> void:
    change_scene_to_file("res://dev/labs/guns/guns.tscn")
    await scene_changed
    lab = current_scene
    lab._rng.seed = 302
    await _frames(8)
    _check(lab.player.is_on_floor() and lab.sight.current, "Stand on the firing line with active sights")
    _check(lab.ammo == [7, 2, 5], "Initial loadout")
    _check_pistol_grip(false)
    for clip in Audio.SHOTS:
        _check(clip.get_length() > 0.8 and not clip.data.is_empty(), "Missing shot recording")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(5)
    _check(lab.hands.support.visible and lab.hands.support.position.x < 0, "Support glove reaches in from the left")
    var glove := lab.hands.support.get_node("Pistol") as MeshInstance3D
    _check(glove.get_blend_shape_value(0) > 0, "Open support fingers on approach")
    await _frames(13)
    _check(lab.aim == 1 and lab.sight.fov < 50, "Aim down sights")
    _check_pistol_grip(true)
    for z in [-0.144, 0.019]:
        var sight: Vector3 = lab.hands.transform * Vector3(0, 0.0225, z)
        _check(Vector2(sight.x, sight.y).length() < 0.0001, "Sight tops align on the camera axis")
    _mouse(MOUSE_BUTTON_LEFT, true)
    await _frames(3)
    _check(lab.hands.parts.Slide.position.z > 0 and lab.sight.rotation.x > 0, "1911 slide travel and recoil")
    var flash := lab.hands.pistol_flash
    _check(flash.is_visible_in_tree() and not lab.hands.flame.visible and not lab.hands.blast.visible,
        "1911 uses the short muzzle plume without the old sphere")
    _check(flash.global_position.distance_to(lab.hands.global_position) < 0.35, "Flash detached from muzzle")
    _check_pistol_grip(true)
    _check(lab.hands.parts.Hammer.rotation.x > 0 and lab.hands.parts.Trigger.position.z > 0, "1911 action movement")
    var trigger_glove := lab.hands.grip.get_node("Pistol") as MeshInstance3D
    _check(trigger_glove.get_blend_shape_value(0) > 0, "Index finger tracks trigger")
    var deadline := Time.get_ticks_msec() + 200
    var peak := -100.0
    while Time.get_ticks_msec() < deadline:
        await process_frame
        peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))
    _check(peak > -55 and peak < 0, "1911 output should be audible without clipping")
    print("1911 peak %.1f dBFS" % peak)
    await _frames(22)
    _check(not flash.visible, "Muzzle smoke must clear between shots")
    _check(lab.ammo[0] == 6 and lab.plot.hits == 1 and lab.plot.card == 12, "One 1911 press, one paper hit")
    _mouse(MOUSE_BUTTON_LEFT, false)
    _mouse(MOUSE_BUTTON_RIGHT, false)
    _key(KEY_R)
    await _click()
    _check(lab.reload_t > 0 and lab.ammo[0] == 6, "No firing during reload")
    await _frames(14)
    _check_pistol_grip(false)
    _check(lab.hands.parts.Mag.position.y < 0, "1911 magazine clears the support glove")
    _key(KEY_2)
    await _frames(22)
    _check(lab.hands.support.get_node("LongGun").is_visible_in_tree()
        and not lab.hands.support.get_node("Pistol").visible, "Restore the long gun hold on swap")
    for part in ["Body", "Breech"]:
        var piece: MeshInstance3D = lab.hands.parts[part]
        _check(piece.mesh.get_surface_count() == 2, "Double barrel has wood and steel on " + part)
        for surface in piece.mesh.get_surface_count():
            var finish := piece.get_active_material(surface) as StandardMaterial3D
            _check(finish != null and finish.albedo_texture != null, "Packed double-barrel texture on " + part)
    _check(lab.ammo[0] == 6 and lab.reload_t == 0, "Cancelled reload granted ammo")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(18)
    await _click()
    _check(lab.ammo[1] == 1 and lab.gallery.marks.size() == 9 and lab.plot.points.size() == 9, "One shell casts nine independent rays")
    _check(lab.plot.diameter() > 5, "Pellets should spread")
    await _frames(21)
    await _click()
    await _frames(21)
    await _click()
    _check(lab.ammo[1] == 0 and lab.plot.shots == 2, "No third barrel")
    _key(KEY_R)
    await _frames(54)
    _check(lab.hands.parts.Breech.rotation.x < -0.5, "Break action opens")
    await _frames(88)
    _check(lab.ammo[1] == 2 and is_zero_approx(lab.hands.parts.Breech.rotation.x), "Break action closes")
    _key(KEY_3)
    await _frames(22)
    _key(KEY_V)
    await _frames(20)
    await _click()
    _check(lab.inspect == 1 and lab.ammo[2] == 5, "Inspect without firing")
    _key(KEY_V, false)
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(22)
    await _click()
    await _frames(40)
    await _click()
    _check(lab.spent and lab.ammo[2] == 4 and lab.plot.shots == 1, "Rifle must be cycled between shots")
    _key(KEY_B)
    await _frames(25)
    _check(lab.hands.parts.Bolt.position.z > 0.1, "Bolt retracts")
    await _click()
    _check(lab.ammo[2] == 4, "No firing with bolt open")
    await _frames(34)
    _check(not lab.spent and is_zero_approx(lab.hands.parts.Bolt.position.z), "Bolt returns to battery")
    lab.player.rotation.y = atan2(-4.8, 8.0)
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(20)
    await _click()
    _check(lab.ammo[2] == 3 and lab.plot.last.begins_with("Steel"), "Live steel plate")
    var gong: Node3D = lab.gallery.gong
    _check(gong.rotation.x > 0, "Plate reacted to impact")
    _key(KEY_R)
    await _frames(165)
    _check(lab.ammo[2] == 5 and not lab.spent, "Rifle reload clears spent chamber")
    _key(KEY_T)
    _check(lab.plot.shots == 0 and lab.gallery.marks.is_empty(), "Clear group")
    lab.player.rotation.y = PI
    await _click()
    _check(lab.gallery.marks.size() == 1 and lab.plot.hits == 0, "Wall stops shot without scoring")
    _key(KEY_1)
    await _frames(40)
    lab.player.controls_locked = true
    await _click()
    _check(lab.ammo[0] == 6, "Suspended controls block fire")
    _key(KEY_G)
    _check(lab.plot.show_group, "Optional shot plot")
    lab.player.controls_locked = false
    _check_pistol_grip(false)
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(17)
    _check_pistol_grip(true)
    for i in 6:
        await _click()
        await _frames(11)
    _check(lab.ammo[0] == 0 and lab.hands.parts.Slide.position.z > 0.036, "Empty 1911 stays open")
    _check_pistol_grip(true)
    var sounds: Array[AudioStream] = []
    var record := func(node: Node) -> void:
        if node is AudioStreamPlayer:
            sounds.append(node.stream)
    lab.sound.child_entered_tree.connect(record)
    _key(KEY_R)
    await _frames(24)
    _check_pistol_grip(false)
    await _frames(21)
    _check(glove.is_visible_in_tree() and glove.get_blend_shape_value(1) > 0.9,
        "Bring in the replacement magazine with the support hand")
    await _frames(11)
    _check(glove.get_blend_shape_value(2) > 0.9 and lab.hands.parts.Slide.position.z > 0.036,
        "The slide stays open as the palm seats the magazine")
    await _frames(14)
    _check(is_zero_approx(lab.hands.parts.Slide.position.z) and lab.reload_t > 0, "Slide releases before presentation")
    _check(sounds.count(Audio.SEAT) == 1 and sounds.count(Audio.RACK) == 1 and sounds.find(Audio.SEAT) < sounds.find(Audio.RACK),
        "An empty reload has one seating cue followed by the slide")
    lab.sound.child_entered_tree.disconnect(record)
    await _frames(26)
    _check_pistol_grip(true)
    _check(lab.ammo[0] == 7 and is_zero_approx(lab.hands.parts.Slide.position.z)
        and is_zero_approx(lab.hands.parts.Hammer.rotation.x), "1911 reload returns the slide and hammer")
    _mouse(MOUSE_BUTTON_RIGHT, true)
    await _frames(17)
    _check_pistol_grip(true)
    _mouse(MOUSE_BUTTON_RIGHT, false)
    await _frames(18)
    _check_pistol_grip(false)
    await _check_1911_movement()
    # The dummy audio driver runs on a separate real-time mix clock.
    deadline = Time.get_ticks_msec() + 2300
    while lab.sound.get_child_count() > 0 and Time.get_ticks_msec() < deadline:
        await process_frame
    _check(lab.sound.get_child_count() == 0, "One-shot players must retire after playback")
    lab.queue_free()
    await _frames(12)
    print("ASHFALL_GUNS: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
