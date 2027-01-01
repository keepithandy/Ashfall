extends Node3D
## The lab owns its kit, consumables and test range. Nothing is saved to a run.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Style = preload("res://dev/shared/lab_style.gd")
const Player = preload("res://scripts/levels/exploration_player.gd")
const Model = preload("res://scripts/player/player_presentation.gd")
const Kit = preload("res://dev/labs/equipment/field_kit.gd")
const TestRange = preload("res://dev/labs/equipment/test_range.gd")
const Isolate = preload("res://dev/labs/equipment/isolate.gd")
const CONTROLS := "O   Isolate     Wheel / G   Cycle     E   Use     H   Swap hands     J   Stow     V   Inspect     I   Lock pose     T   Watch     L   Lighting     Esc   Select gear\n1–3   Start / Wall / Edge     WASD   Move     C   Crouch     B   Body     U   Arms     K   Diagnostics     X   Restock"
const LIGHTS := ["Studio", "Dusk", "Blackout"]
const SUPPLIES := {"flare": 3, "decoy": 3, "water": 4, "canned_beans": 3}
const SWITCH = preload("res://assets/audio/field_foley/switch_01.ogg")

@onready var player: Player = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var beam: SpotLight3D = $Player/Head/Flashlight
@onready var presentation: Model = $Player/CharacterModel
@onready var hud := LabHud.new()
var gear := Kit.new()
var course := TestRange.new()
var click := AudioStreamPlayer.new()
var buttons: Array[Button] = []
var reticle: Label
var lighting_mode := 0
var diagnostics := false
var inspect_locked := false
var _refresh := 0.0
var _clock_minutes := 1427.0
var _start: Vector3
var supplies := SUPPLIES.duplicate()
var channel := 0
var light_level := 0
var uv_on := false
var bearing := -1
var _use_requested := false
var _radio_tick := 0.0
var _receiver := AudioStreamPlayer.new()

func _ready() -> void:
    _start = player.position
    camera.near = 0.06
    camera.cull_mask &= ~4
    presentation.equipment = gear
    add_child(course)
    add_child(click)
    click.stream = SWITCH
    click.volume_db = -14
    add_child(_receiver)
    _receiver.stream = preload("res://assets/audio/field_foley/switch_02.ogg")
    _receiver.volume_db = -20
    var floor_material := $Floor.material.duplicate() as StandardMaterial3D
    floor_material.albedo_color = Color("#737c7d")
    $Floor.material = floor_material
    add_child(hud)
    hud.setup("First-person equipment", CONTROLS)
    _build_rack()
    player.arrival_reset.connect(presentation.reset_pose)
    presentation.reset_pose()
    _readout()
    if "--isolate" in OS.get_cmdline_user_args():
        _isolate()

func _isolate() -> void:
    var viewer := Isolate.new()
    viewer.index = maxi(0,Kit.Tools.ITEMS.keys().find(gear.item()))
    viewer.equip_requested.connect(func(id: String): _choose(Kit.RACK.find(id)))
    add_child(viewer)

func _build_rack() -> void:
    var row := HBoxContainer.new()
    hud.add_child(row)
    row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    row.offset_top = 68
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 3)
    for i in Kit.RACK.size():
        var button := Style.button(Kit.LABELS[i], _choose.bind(i))
        button.focus_mode = Control.FOCUS_NONE
        button.add_theme_font_size_override("font_size",16)
        button.toggle_mode = true
        button.add_theme_color_override("font_pressed_color",Style.INK)
        row.add_child(button)
        buttons.append(button)
    reticle = Style.label("+",24,Style.GOLD)
    hud.add_child(reticle)
    reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    reticle.grow_horizontal = Control.GROW_DIRECTION_BOTH
    reticle.grow_vertical = Control.GROW_DIRECTION_BOTH

func _choose(slot: int) -> void:
    if not gear.attached:
        presentation.cycle_equipment()
    gear.choose(slot)
    _readout()

func _step(direction: int) -> void:
    _choose(gear.next_slot() + direction if gear.attached else gear.index)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        match event.button_index:
            MOUSE_BUTTON_WHEEL_UP: _step(-1)
            MOUSE_BUTTON_WHEEL_DOWN: _step(1)
            _: return
        get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.physical_keycode if event.physical_keycode else event.keycode:
        KEY_O: _isolate()
        KEY_1: player.set_arrival(_start, 0.0)
        KEY_2: player.set_arrival(Vector3(0, 0.04, 0.38), 0.0)
        KEY_3: player.set_arrival(Vector3(-1.88, 0.04, 0.38), 0.0)
        KEY_G: _step(-1 if event.shift_pressed else 1)
        KEY_E: _use_requested = gear.attached
        KEY_X:
            supplies = SUPPLIES.duplicate()
            click.play()
        KEY_H: presentation.swap_equipment_hand()
        KEY_J:
            _use_requested = false
            inspect_locked = false
            presentation.detach_equipment()
        KEY_I: inspect_locked = not inspect_locked
        KEY_K: diagnostics = not diagnostics
        KEY_B: presentation.set_body_visible(not presentation.body_visible)
        KEY_U: presentation.set_unified_arms(not presentation.unified_arms)
        KEY_L:
            lighting_mode = (lighting_mode + 1) % LIGHTS.size()
            $Key.light_energy = [1.25, 0.14, 0.0][lighting_mode]
            $Edge.light_energy = [0.75, 0.21, 0.0][lighting_mode]
            $WorldEnvironment.environment.ambient_light_energy = [0.54, 0.12, 0.018][lighting_mode]
        _: return
    _readout()
    get_viewport().set_input_as_handled()

func _heading() -> int:
    return posmod(roundi(-rad_to_deg(player.global_rotation.y)),360)

func _signal() -> int:
    var offset: Vector3 = TestRange.STATIONS[channel] - camera.global_position
    var alignment := maxf(0.0, -camera.global_basis.z.dot(offset.normalized()))
    return roundi(100.0 * alignment * clampf(1.1-offset.length()/14.0,0,1))

func _use() -> void:
    var id := gear.item()
    if not gear.attached or gear.action_time > 0:
        return
    match id:
        "flashlight": player.toggle_flashlight()
        "compass": bearing = _heading() if bearing < 0 else -1
        "radio": channel = (channel + 1) % TestRange.STATIONS.size()
        "uv_light": uv_on = not uv_on
        "lantern": light_level = (light_level + 1) % 3
        "flare", "decoy", "water", "canned_beans":
            if supplies[id] <= 0:
                return
            supplies[id] -= 1
            gear.action_time = 0.65
            if id in ["flare","decoy"]:
                course.deploy(id,camera,player.velocity,presentation.equipment_prop.get_child(0).global_transform)
    click.play()
    _readout()

func _physics_process(delta: float) -> void:
    if player.position.y < -1.0:
        player.reset_arrival()
    _clock_minutes = fmod(_clock_minutes + delta, 1440.0)
    presentation.set_watch_minutes(floori(_clock_minutes))
    var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    var watch := captured and Input.is_physical_key_pressed(KEY_T)
    presentation.inspect_item = inspect_locked or (captured and Input.is_physical_key_pressed(KEY_V))
    if _use_requested and not gear.pending_cycle and gear.blend >= 0.9:
        _use_requested = false
        _use()
    presentation.update_pose(delta, camera, beam, player.velocity, player.is_on_floor(), player.crouched, watch, player.sprinting)
    _update_tools(delta)
    _refresh += delta
    if _refresh >= 0.1:
        _refresh = 0.0
        _readout()

func _update_tools(delta: float) -> void:
    var lamp: SpotLight3D
    if gear.attached:
        var prop := presentation.equipment_prop.get_child(0) as Node3D
        if gear.item() not in ["flashlight","uv_light","canned_beans","compass"]:
            var side := -1.0 if gear.left_primary else 1.0
            prop.rotation.y = -side * lerpf(0.68,1.33,smoothstep(0.0,1.0,presentation.inspect_blend))
        match gear.item():
            "compass":
                # Cancel the grip yaw. East-facing players see north to their left.
                prop.rotation.y = 0.75 if gear.left_primary else -0.75
                prop.get_node("Rose").rotation.y = -player.global_rotation.y
            "radio":
                var strength := _signal()
                prop.get_node("Display").text = "CH " + TestRange.CHANNELS[channel]
                var bars := prop.get_node("Signal")
                for i in bars.get_child_count():
                    bars.get_child(i).visible = strength > i * 25
                _radio_tick -= delta
                if _radio_tick <= 0 and strength > 0:
                    _receiver.pitch_scale = 1.0 + strength * 0.012
                    _receiver.play()
                    _radio_tick = 1.4 - strength * 0.011
            "uv_light":
                lamp = prop.get_node("Lamp")
                lamp.visible = uv_on
                prop.get_node("Lens").mesh.material.emission_enabled = uv_on
            "lantern":
                prop.get_node("Lamp").visible = light_level > 0
                prop.get_node("Lamp").light_energy = [0.0,0.6,2.4][light_level]
                prop.get_node("Glass").mesh.material.emission_energy_multiplier = [0.0,0.6,2.0][light_level]
            "canned_beans":
                var opened: bool = supplies.canned_beans < SUPPLIES.canned_beans
                prop.get_node("Opening").visible = opened
                prop.get_node("Food").visible = opened and supplies.canned_beans > 0
            "water":
                var fraction := float(supplies.water) / SUPPLIES.water
                prop.set_fill(fraction)
                prop.get_node("Cap").visible = gear.action_time <= 0
            "flare", "decoy":
                var part := prop.get_node("Tip" if gear.item() == "flare" else "Pulse")
                part.mesh.material.emission_enabled = false
                prop.visible = supplies[gear.item()] > 0 and gear.action_time < 0.25
    course.illuminate(lamp)

func _prompt() -> String:
    var id := gear.item()
    match id:
        "flashlight": return "E / F   Beam   ·   " + ("On" if beam.visible else "Off")
        "compass":
            if bearing < 0:
                return "E   Mark bearing   ·   %03d°" % _heading()
            return "E   Clear %03d°   ·   %03d°   (%+d°)" % [bearing,_heading(),wrapi(_heading()-bearing,-180,180)]
        "radio": return "E   Tune relay   ·   %s   /   %d%%" % [TestRange.CHANNELS[channel],_signal()] + "\nTurn and move to maximize signal"
        "uv_light": return "E   UV scan   ·   " + ("Aim below targets" if uv_on else "Off") + "\nA / B / C    " + "   ".join(course.codes)
        "lantern": return "E   Brightness   ·   " + ["Off","Low","High"][light_level]
        "empty": return "G   Draw last item"
        _:
            if supplies[id] == 0:
                return "Empty   ·   X to restock"
            var action := "Throw"
            if id == "water": action = "Drink"
            if id == "canned_beans": action = "Eat"
            return "E   %s   ·   %d / %d" % [action,supplies[id],SUPPLIES[id]]

func _readout() -> void:
    for i in buttons.size():
        buttons[i].set_pressed_no_signal(gear.attached and gear.next_slot() == i)
    reticle.visible = gear.item() in ["flare","decoy","radio"]
    var hand := "Left" if gear.left_primary else "Right"
    var text := "%s   /   %s hand" % [Kit.LABELS[gear.index], hand] if gear.attached else "Hands free"
    text += "\n" + _prompt()
    text += "\n%s   ·   %s" % [LIGHTS[lighting_mode], "Inspection locked" if inspect_locked else "Free grip"]
    if gear.uses_left():
        text += "\nSwap hands to view the watch"
    if diagnostics:
        text += "\n%s   ·   %s" % ["Body on" if presentation.body_visible else "Body off", "Rig arms" if presentation.unified_arms else "View arms"]
        text += "\n" + presentation.diagnostic_summary().replace(" | Clearance", "\nClearance")
    hud.set_readout(text)
