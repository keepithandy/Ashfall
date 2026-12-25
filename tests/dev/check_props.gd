extends SceneTree
## godot --headless --path . --script res://tests/dev/check_props.gd
const Lab = preload("res://dev/labs/props/props.gd")
const SCENE = preload("res://dev/labs/props/props.tscn")
var errors := PackedStringArray()

func _initialize() -> void:
    _run.call_deferred()

func _expect(passed: bool, message: String) -> void:
    if not passed:
        errors.append(message)

func _key(code: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func _run() -> void:
    var lab := SCENE.instantiate() as Lab
    root.add_child(lab)
    await process_frame
    var count := lab.assets.item_count
    _expect(count >= 10, "Expected the Crossroads props, food, items and player equipment")
    _expect(lab.subject.scene_file_path == Lab.START, "Start on the register")
    _expect(lab.inspection.parts.size() > 30, "Capture runtime-built meshes")
    _key(KEY_M)
    _expect(lab.view.selected == 1, "Material shortcut")
    _key(KEY_M)
    _key(KEY_M)
    _expect(lab.view.selected == 0, "Original material shortcut")
    for row in count:
        lab._choose(row)
        var path := lab.paths[row]
        _expect(lab.subject.scene_file_path == path, "Load " + path)
        _expect(lab.table.get_child_count() == 1, "Previous prop remains in " + path)
        var data := lab.inspection
        _expect(data.triangles > 0 and data.surfaces > 0, "Missing geometry in " + path)
        _expect(data.bounds.size.is_finite() and data.bounds.has_volume(), "Invalid bounds for " + path)
        _check_frame(lab, path)
        var first := data.parts[0].instance
        var original := first.get_active_material(0)
        var shared := first.mesh.surface_get_material(0)
        lab._view_changed(1)
        _expect(first.get_active_material(0) == data.clay, "Clay view " + path)
        lab._view_changed(2)
        _expect(first.get_active_material(0) == data.colors[0], "Material IDs " + path)
        lab._view_changed(4)
        _expect(first.get_active_material(0) == original, "Isolate material " + path)
        for part in data.parts:
            if part.slots[0] != 0:
                _expect(part.instance.get_active_material(0) == data.muted, "Material isolation " + path)
                break
        lab._view_changed(0)
        _expect(first.mesh.surface_get_material(0) == shared, "Shared mesh modified " + path)
        for part in data.parts:
            _expect(part.instance.material_override == part.original, "Override mismatch " + path)
            for surface in part.slots.size():
                _expect(part.instance.get_active_material(surface) == data.materials[part.slots[surface]], "Material drift in " + path)

    lab._filter("CANNED BEANS")
    _expect(lab.assets.item_count == 1, "Case-insensitive filtering")
    lab._submit("CANNED BEANS")
    _expect(lab.subject.scene_file_path.ends_with("canned_beans.tscn"), "Filtered selection")
    _expect(is_equal_approx(lab.stage.grid_spacing, 0.01), "Grid should be 10 mm on the tin")
    lab._filter("no such prop")
    lab._browse(1)
    _expect(lab.assets.item_count == 0, "Empty results")
    lab._filter("")
    lab._choose(0)
    _key(KEY_LEFT)
    _expect(lab.subject.scene_file_path == lab.paths[-1], "Wrap to last model")
    _key(KEY_F1)
    _expect(not lab.get_node("Browser").visible and lab.orbit.right_inset == 0.0, "Hide UI and recenter")
    var initial := lab.stage.light_name
    _key(KEY_L)
    _expect(lab.stage.light_name != initial, "Change lighting")
    _key(KEY_G)
    _expect(not lab.stage.floor_material.get_shader_parameter("show_grid"), "Hide calibration grid")
    _key(KEY_SPACE)
    lab._process(0.1)
    _expect(lab.table.rotation.y > 0.0, "Turntable movement")
    _key(KEY_3)
    _expect(not lab.spinning and is_zero_approx(lab.table.rotation.y), "Axis views stop turntable")
    _expect(lab.orbit.projection == Camera3D.PROJECTION_ORTHOGONAL, "Flat view")
    _key(KEY_F)
    _expect(lab.orbit.projection == Camera3D.PROJECTION_PERSPECTIVE, "Frame resets perspective")
    lab.queue_free()
    await process_frame
    if errors.is_empty():
        print("PROP_STUDIO_OK models=", count)
    else:
        for message in errors:
            push_error(message)
    quit(0 if errors.is_empty() else 1)

func _check_frame(lab: Lab, path: String) -> void:
    var display := root.get_visible_rect().size
    var safe := Rect2(4, 57, display.x - lab.orbit.right_inset - 8, display.y - 132)
    var size := lab.inspection.bounds.size
    var box := AABB(Vector3(-size.x / 2, 0, -size.z / 2), size)
    for step in 12:
        for corner in 8:
            var point := box.get_endpoint(corner).rotated(Vector3.UP, step * TAU / 12.0)
            var pixel := lab.orbit.unproject_position(point)
            if not safe.has_point(pixel):
                errors.append("Framing %s at %s on %s" % [path, pixel, display])
                return
