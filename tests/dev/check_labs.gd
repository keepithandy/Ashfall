extends SceneTree
## Exercise the same keyboard and scene-change paths used in the lab directory.
## Run with --headless --fixed-fps 60 --script res://tests/dev/check_labs.gd
const HOME := "res://dev/labs.tscn"
const Catalog = preload("res://dev/catalog.gd")

const Rules = preload("res://scripts/levels/crossroads_run_rules.gd")

var failures := 0
var visited := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, detail: String) -> bool:
    if not ok:
        failures += 1
        push_error(detail)
    return ok

func _press(key: Key, ctrl := false, echo := false) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.keycode = key
    event.ctrl_pressed = ctrl
    event.echo = echo
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    event.echo = false
    root.push_input(event)

func _arrive(path: String, previous_id := 0) -> bool:
    # A swallowed shortcut should fail the check instead of waiting forever
    # for scene_changed. Give deferred input and queued frees time to settle.
    for i in 30:
        await process_frame
        if current_scene and current_scene.scene_file_path == path and current_scene.get_instance_id() != previous_id:
            for tick in 4:
                await process_frame
            _check(not is_instance_id_valid(previous_id), "Old scene survived the transition to " + path)
            return true
    var actual := current_scene.scene_file_path if current_scene else "<no current scene>"
    return _check(false, "Expected a new instance of %s, found %s" % [path, actual])

func _shortcut(key: Key, path: String) -> bool:
    var previous := current_scene.get_instance_id()
    _press(key)
    return await _arrive(path, previous)

func _catalog_valid() -> bool:
    var paths := {}
    _check(Catalog.ENTRIES.size() == Catalog.GROUPS.size(), "One collection per directory tab")
    for entries in Catalog.ENTRIES:
        _check(not entries.is_empty(), "Empty directory tab")
        for entry in entries:
            var path: String = entry.path
            _check(not entry.title.strip_edges().is_empty() and not entry.description.strip_edges().is_empty(), "Missing directory text for " + path)
            _check(not paths.has(path), "Duplicate directory entry " + path)
            paths[path] = true
            _check(not entry.controls.is_empty(), "Missing controls for " + path)
            _check(path.simplify_path().begins_with("res://dev/labs/") or path.simplify_path().begins_with("res://dev/reviews/"), "Non-isolated entry " + path)
            _check(ResourceLoader.exists(path, "PackedScene"), "Missing scene " + path)
    _check(paths.size() >= 14, "Missing development scenes")
    return failures == 0

func _check_lab_controls(scene: Node) -> void:
    match scene.name:
        &"Movement":
            for tick in 8:
                await physics_frame
            _check(scene.player.is_on_floor(), "Movement start is not grounded")
            for grams in [Rules.PACK_GRAMS / 2, Rules.PACK_GRAMS, 0]:
                _press(KEY_P)
                _check(is_equal_approx(scene.player.mobility_scale, Rules.mobility(grams)), "Pack mobility differs from Crossroads")
                _check(is_equal_approx(scene.player.sprint_cost_scale, Rules.stamina_cost(grams)), "Pack stamina cost differs from Crossroads")
            scene.player.position.x += 2.0
            _press(KEY_R)
            _check(scene.player.position.is_equal_approx(scene.player.spawn_position), "Return to start failed")
            scene.player.position.x = 31.0
            for tick in 55:
                await physics_frame
            _check(scene.player.is_on_floor() and scene.player.position.distance_to(scene.player.spawn_position) < 0.1, "Falling off the grid did not reset the player")
        &"Threat":
            _press(KEY_P)
            for tick in 3:
                await physics_frame
            var distance: float = scene._distance
            _check(distance > 0.0, "Walking pose did not advance")
            _press(KEY_SPACE)
            for tick in 3:
                await physics_frame
            _check(scene._distance == distance, "Paused pose still advancing")
        &"Lighting":
            var stage: Node = scene.stage
            var preset: String = stage.light_name
            var shadows: bool = stage.key.shadow_enabled
            _press(KEY_L)
            _check(preset != stage.light_name, "Lighting preset did not change")
            var angle: float = stage.key.rotation_degrees.y
            _press(KEY_RIGHT)
            _check(is_equal_approx(stage.key.rotation_degrees.y, angle + 5.0), "Key light did not rotate")
            _press(KEY_S)
            _check(stage.key.shadow_enabled != shadows, "Shadow switch failed")

func _tour() -> void:
    if not _catalog_valid():
        return
    if not _check(change_scene_to_file(HOME) == OK, "Could not open directory"):
        return
    if not await _arrive(HOME):
        return
    var orphans := Node.get_orphan_node_ids().size()
    _press(KEY_LEFT)
    _check(current_scene.group == Catalog.GROUPS.size() - 1, "Left should wrap to the last tab")
    _press(KEY_RIGHT)
    _press(KEY_UP)
    _check(current_scene.selected == Catalog.ENTRIES[0].size() - 1, "Up should wrap to the last scene")
    _press(KEY_DOWN)
    for group in Catalog.ENTRIES.size():
        if group > 0:
            _press(KEY_RIGHT)
        var entries: Array = Catalog.ENTRIES[group]
        for index in entries.size():
            if index > 0:
                _press(KEY_DOWN)
            await process_frame
            var path: String = entries[index].path
            if not _check(current_scene.group == group and current_scene.selected == index, "Keyboard selection missed " + path):
                return
            _check(current_scene.get_node("%Title").text == entries[index].title, "Incorrect selected title for " + path)
            _check(current_scene.path.text == path, "Incorrect source path for " + path)
            _check(current_scene.shortcuts.get_child_count() == 2 * entries[index].controls.size(), "Controls not updated for " + path)
            if not await _shortcut(KEY_ENTER, path):
                return
            if current_scene is Node3D:
                var camera := root.get_camera_3d()
                _check(camera != null and camera.current and current_scene.is_ancestor_of(camera), "Missing active camera in " + path)
            if path.begins_with("res://dev/labs/"):
                var hud := current_scene.get_node_or_null("LabHUD") as CanvasLayer
                if not _check(hud != null and hud.visible, "No lab controls in " + path):
                    return
                _press(KEY_F1)
                _check(not hud.visible, "F1 failed to hide controls in " + path)
                _press(KEY_F1)
                _check(hud.visible, "F1 failed to restore controls in " + path)
                await _check_lab_controls(current_scene)
                if not await _shortcut(KEY_F4, path):
                    return
            if path.ends_with("/cooking_playtest.tscn"):
                _check(current_scene.profile.ephemeral, "Kitchen must run with an in-memory profile")
            # Both navigation implementations should ignore modified or held F9.
            if index == 0:
                var scene := current_scene
                _press(KEY_F9, true)
                _press(KEY_F9, false, true)
                await process_frame
                await process_frame
                if not _check(is_instance_valid(scene) and scene == current_scene, "Modified or held F9 left " + path):
                    return
            if not await _shortcut(KEY_F9, HOME):
                return
            _check(current_scene.group == group and current_scene.selected == index, "F9 lost selection for " + path)
            _check(not paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Directory controls still locked after " + path)
            _check(root.get_camera_3d() == null, "3D camera left active after " + path)
            _check(Node.get_orphan_node_ids().size() == orphans, "Orphaned nodes after leaving " + path)
            visited += 1

func _run() -> void:
    await _tour()
    print("Directory round trips: ", visited, ", failures: ", failures)
    print("ASHFALL_LABS: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
