extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tests/dev/check_character.gd

const Studio = preload("res://dev/labs/character/character.gd")
const Scene = preload("res://dev/labs/character/character.tscn")
var lab: Studio
var failures := 0
var checks := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, description: String) -> void:
    checks += 1
    if not ok:
        push_error(description)
        failures += 1

func _press(key: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.keycode = key
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func _drag(button: MouseButton, relative: Vector2, at := Vector2(512, 360)) -> void:
    var click := InputEventMouseButton.new()
    click.position = at
    click.global_position = at
    click.button_index = button
    click.pressed = true
    root.push_input(click)
    if not relative.is_zero_approx():
        var move := InputEventMouseMotion.new()
        move.position = at + relative
        move.global_position = move.position
        move.relative = relative
        move.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
        root.push_input(move)
        click.position = move.position
    click.pressed = false
    root.push_input(click)

func _click(button: Button) -> void:
    _drag(MOUSE_BUTTON_LEFT, Vector2.ZERO, button.get_global_rect().get_center())

func _check_center() -> void:
    var camera := lab.camera
    var center := root.get_visible_rect().size * 0.5 - Vector2(camera.right_inset * 0.5, 0)
    _check(camera.unproject_position(camera.target).distance_to(center) < 0.5, "Target shifted outside usable center")

func _check_landmarks() -> void:
    var usable := Rect2(0, 55, 1280 - lab.camera.right_inset, 595)
    var rig := lab.model.rig
    var suffix := "_l" if lab.left else "_r"
    var bones := [["head", "foot" + suffix], ["upper_arm" + suffix], ["forearm" + suffix],
        ["hand" + suffix, "middle_3" + suffix], ["foot" + suffix, "toe" + suffix]]
    for bone in bones[lab.focus]:
        var at := rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)
        var pixel := lab.camera.unproject_position(at)
        _check(usable.has_point(pixel) and not lab.camera.is_position_behind(at), "%s cropped in %s at %s" % [bone, Studio.POSES[lab.pose], pixel])

func _check_camera() -> void:
    var camera := lab.camera
    _check(camera.current, "Eye took over the orbit camera")
    _check_center()
    _drag(MOUSE_BUTTON_LEFT, Vector2(73, 24))
    _check(camera.global_basis.z.y > 0.2, "No elevation")
    _check_center()
    _drag(MOUSE_BUTTON_RIGHT, Vector2(8, 19))
    var after_pan := camera.unproject_position(camera.target)
    _press(KEY_F)
    _check((after_pan - camera.unproject_position(camera.target)).distance_to(Vector2(8, 19)) < 0.5, "Pan drift")
    _check_center()
    var before := camera.distance
    _drag(MOUSE_BUTTON_WHEEL_UP, Vector2.ZERO)
    _check(camera.distance < before, "Wheel dolly failed")
    _check_center()
    camera.axis_view(180.0)
    _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Elevation view was not orthographic")
    var same_point := camera.target + Vector3.BACK
    _check(camera.unproject_position(same_point).distance_to(camera.unproject_position(camera.target)) < 0.5, "Front view off axis")
    _check_center()
    camera.axis_view(0.0, 90.0)
    _check(camera.global_basis.z.is_equal_approx(Vector3.UP), "Top view off axis")
    _check_center()
    _press(KEY_F1)
    _check(not lab.get_node("Tools").visible and camera.right_inset == 0.0, "HUD did not recenter")
    _check_center()
    _press(KEY_F1)
    _press(KEY_F)
    _check(camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Failed to restore perspective")
    _check_center()

func _run() -> void:
    root.size = Vector2i(1280, 720)
    lab = Scene.instantiate()
    root.add_child(lab)
    await process_frame
    await process_frame
    var panel := lab.get_node("Tools/Panel") as PanelContainer
    print("Character controls ", panel.get_global_rect(), " in ", root.get_visible_rect())
    _check(panel.get_global_rect().end.y <= 720.0 - 84.0, "Controls overlap footer")
    _check(not lab.model.equipment.attached, "Equipment leaked into character studio")
    _check(lab.model.rig.get_node("HeadGeometry").is_visible_in_tree(), "Third-person head missing")
    _check_camera()
    _click(lab._views[Studio.Focus.HAND])
    _check(lab.focus == Studio.Focus.HAND, "Hand button did not focus the wrist")
    _click(lab._rate_button)
    _check(lab.rate == 1, "Speed button failed")
    _press(KEY_P)
    _press(KEY_SPACE)
    await physics_frame
    await physics_frame
    var gait := lab.model.locomotion
    var phase := gait.phase
    _check(gait.state == "walk" and not lab.playing, "Walk did not pause")
    await physics_frame
    _check(is_equal_approx(phase, gait.phase), "Paused pose changed")
    _press(KEY_PERIOD)
    await physics_frame
    _check(not is_equal_approx(phase, gait.phase), "Frame step failed")
    phase = gait.phase
    await physics_frame
    _check(is_equal_approx(phase, gait.phase), "Step advanced more than one sample")
    _press(KEY_K)
    _check(lab.lines.visible, "Missing rig overlay")
    _press(KEY_F1)
    _check(not lab.lines.visible, "Rig overlay remained on a clean frame")
    _press(KEY_F1)
    _check(lab.lines.visible, "Rig overlay selection lost")
    _press(KEY_L)
    _press(KEY_G)
    _check(lab.stage.light_name != "Studio" and not lab.stage.grid_visible, "Stage controls failed")
    for i in Studio.POSES.size():
        lab._poses.item_selected.emit(i)
        await physics_frame
        _check(lab.pose == i, "Pose selection failed")
        for bone in lab.model.rig.get_bone_count():
            _check(lab.model.rig.get_bone_global_pose(bone).is_finite(), "Invalid bone in " + Studio.POSES[i])
        for side in [true, false]:
            _press(KEY_X)
            _check(lab.left == side, "Side selection failed")
            for key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]:
                _press(key)
                _check(lab.focus == key - KEY_1, "Focus shortcut failed")
                _check_center()
                _check_landmarks()
        if i == Studio.Pose.CROUCH:
            _check(gait.stance > 0.99, "Incomplete crouch")
        if i == Studio.Pose.REST:
            _check(lab._step_button.disabled, "Bind pose transports still active")
    lab.queue_free()
    await process_frame
    print("CHARACTER_LAB: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
    quit(1 if failures > 0 else 0)
