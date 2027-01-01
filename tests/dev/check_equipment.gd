extends SceneTree
## --headless --fixed-fps 60 --script res://tests/dev/check_equipment.gd
const SCENE := "res://dev/labs/equipment/equipment.tscn"
var failures := 0
var lab: Node

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _wait(count := 24) -> void:
    for tick in count:
        await physics_frame

func _key(code: Key, shift := false) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = true
    event.shift_pressed = shift
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func _run() -> void:
    change_scene_to_file(SCENE)
    await scene_changed
    lab = current_scene
    await _wait()
    var kit = lab.gear
    var model = lab.presentation
    _check(kit.item() == "flashlight" and lab.buttons.size() == 9, "Missing rack or flashlight")
    _key(KEY_2)
    await _wait()
    _check(model.equipment_clearance < 0.5, "Wall clearance")
    _key(KEY_1)
    await _wait()
    _key(KEY_O)
    await _wait(2)
    var viewer := lab.get_node("Isolate")
    _check(paused and viewer.buttons.size() == 7, "Isolated kit")
    for id in kit.Tools.ITEMS:
        _check(viewer.item.scene_file_path == kit.Tools.ITEMS[id].resource_path, "Isolated scene " + id)
        if id == "water":
            _check(viewer.item.scene_file_path == "res://scenes/items/water_bottle.tscn", "Default bottle")
            for state in ["empty_bottle","untreated_water","potable_water","water"]:
                _key(KEY_W)
                _check(viewer.item.item_id == state, "Water state " + state)
                _check(viewer.item.get_node("Liquid").visible == (state != "empty_bottle"), "Fill visibility")
        _key(KEY_RIGHT)
    _key(KEY_ESCAPE)
    await _wait(2)
    _check(not paused and kit.item() == "flashlight", "Preserve current gear")
    for slot in kit.RACK.size():
        var id: String = kit.RACK[slot]
        _check(kit.item() == id and lab.buttons[slot].button_pressed, "Wrong slot " + id)
        _check(model.equipment_prop.visible, id + " invisible")
        _key(KEY_E)
        await _wait(4)
        match id:
            "flashlight": _check(model.held_flashlight.get_node("Emitter").visible, "Torch did not light")
            "compass":
                _check(lab.bearing == 0, "Bearing lock")
                var rose := model.equipment_prop.get_child(0).get_node("Rose") as Node3D
                for quarter in range(4):
                    lab.player.rotation.y = -quarter * PI/2
                    await _wait(2)
                    _check(lab._heading() == quarter*90, "Bearing rotation")
                    var north := rose.basis * Vector3.FORWARD
                    _check(north.is_equal_approx([Vector3.FORWARD,Vector3.LEFT,Vector3.BACK,Vector3.RIGHT][quarter]), "North needle " + str(quarter))
                _key(KEY_1)
            "radio":
                var radio := model.equipment_prop.get_child(0) as Node3D
                _check(lab.channel == 1 and lab._signal() > 0, "Relay tuning")
                _check(radio.get_node("Display").text == "CH B", "Radio channel")
                _check(radio.get_node("Signal/Bar0").visible, "Radio reception")
                lab.player.rotate_y(PI)
                await _wait(3)
                _check(not radio.get_node("Signal/Bar0").visible, "Radio lost signal")
                _key(KEY_1)
                _key(KEY_E)
                await _wait(3)
                _key(KEY_E)
                await _wait(3)
                _check(radio.get_node("Display").text == "CH A" and radio.get_node("Signal/Bar3").visible, "Radio full signal")
            "uv_light":
                _check(lab.uv_on and lab.course.marks[0].visible, "UV did not reveal code")
                _key(KEY_E)
                await _wait(2)
                _check(not lab.course.marks[0].visible, "UV marking stayed visible")
                _check(lab.course.codes[0] == "07", "Lost scanned code")
            "lantern":
                _check(lab.light_level == 1 and model.equipment_prop.get_child(0).get_node("Lamp").visible, "Lantern")
            "flare","decoy":
                _check(lab.course.thrown.size() > 0 and lab.supplies[id] == 2, "Throw " + id)
                _check(lab.course.thrown.back().linear_velocity.length() > 0, "Static throw")
            "water","canned_beans":
                _check(lab.supplies[id] == lab.SUPPLIES[id]-1, "Consume " + id)
                if id == "water":
                    var bottle := model.equipment_prop.get_child(0) as Node3D
                    var liquid := bottle.get_node("Liquid") as MeshInstance3D
                    _check(bottle.scene_file_path == "res://scenes/items/water_bottle.tscn", "Held shared bottle")
                    _check(is_equal_approx(liquid.scale.y,0.75) and not bottle.get_node("Cap").visible, "Drink animation")
                    for sip in 3:
                        await _wait(42)
                        _key(KEY_E)
                        await _wait(3)
                    _check(not liquid.visible, "Last sip")
                    _key(KEY_X)
                    await _wait(2)
                    _check(liquid.visible and is_equal_approx(liquid.scale.y,1.0), "Bottle refill")
        await _wait(42)
        _key(KEY_H)
        _key(KEY_I)
        await _wait()
        _check(kit.uses_left() and model.inspect_blend > 0.9, "Left inspection " + id)
        _key(KEY_H)
        _key(KEY_I)
        await _wait()
        _check(kit.uses_right() and model.inspect_blend == 0, "Right hand " + id)
        _key(KEY_G)
        await _wait()
    _check(kit.index == 0, "Wrap")
    _key(KEY_G,true)
    await _wait()
    _check(kit.item() == "canned_beans", "Reverse")
    _key(KEY_J)
    await _wait()
    _check(not model.equipment_prop.visible and not kit.attached, "Stow")
    _key(KEY_G)
    await _wait()
    _check(kit.item() == "canned_beans", "Draw")
    _key(KEY_X)
    _check(lab.supplies == lab.SUPPLIES, "Restock")
    lab.buttons[kit.RACK.find("compass")].pressed.emit()
    await _wait()
    _check(kit.item() == "compass", "Direct selection")
    _key(KEY_G)
    _key(KEY_G)
    await _wait()
    _check(kit.item() == "uv_light", "Rapid stepping")
    # A queued action should land on the selected item, even during the draw.
    _key(KEY_G)
    _key(KEY_E)
    await _wait()
    _check(kit.item() == "lantern" and lab.light_level == 2, "Buffered lantern action")
    await _wait(900)
    _check(lab.course.thrown.is_empty(), "Expired flare and decoy")
    _key(KEY_2)
    lab.buttons[kit.RACK.find("flare")].pressed.emit()
    await _wait()
    for i in 3:
        _key(KEY_E)
        await _wait(3)
        _check(lab.course.thrown.back().position.z > 0, "Throw crossed clearance wall")
        await _wait(40)
    _check(lab.supplies.flare == 0, "Flare stock")
    _key(KEY_E)
    await _wait(3)
    _check(lab.supplies.flare == 0 and lab.course.thrown.size() == 3, "Empty throw")
    _key(KEY_X)
    _key(KEY_1)
    await _wait()
    for i in 5:
        _key(KEY_E)
        await _wait(42)
        _key(KEY_X)
    _check(lab.course.thrown.size() == 6, "Throw limit")
    await _wait(900)
    _check(lab.course.thrown.is_empty(), "Expired props")
    _key(KEY_O)
    await _wait(2)
    _key(KEY_RIGHT)
    _key(KEY_ENTER)
    await _wait()
    _check(not paused and kit.item() == "decoy", "Equip isolated item")
    print("Equipment lab: %d failures" % failures)
    quit(1 if failures else 0)
