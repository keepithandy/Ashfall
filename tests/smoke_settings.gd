extends SceneTree
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const SETTINGS = preload("res://scripts/ui/ashfall_settings_panel.gd")
var failures: Array[String] = []
var committed := {}
var dismissed := false

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,message: String) -> void:
    if not ok:
        failures.append(message)

func _commit(values: Dictionary) -> bool:
    committed = values
    return true

func _dismiss() -> void:
    dismissed = true

func _tap(key: Key,ctrl:=false) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.physical_keycode = key
    event.ctrl_pressed = ctrl
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func _exercise_scale(menu: SETTINGS) -> void:
    check(menu.settings_index.find_children("*","HSlider",true,false).is_empty()
        and not menu.actions.is_visible_in_tree(),"Settings home should only offer navigation")
    menu.category_buttons[0].pressed.emit()
    check(not menu.fields.ui_scale.is_visible_in_tree(),"UI scale appeared outside Interface")
    menu.sections[0][2].button.pressed.emit()
    await process_frame
    check(menu.fields.ui_scale.is_visible_in_tree() and menu.scale_buttons.size()==4
        and menu.scale_buttons[1].button_pressed,"Display > Interface should default to UI size 2")
    var sizes := [0.70,0.90,1.10,1.30]
    for i in sizes.size():
        var button := menu.scale_buttons[i]
        button.grab_focus()
        _tap(KEY_ENTER)
        await process_frame
        check(button.text==str(i+1) and button.button_pressed
            and is_equal_approx(root.content_scale_factor,sizes[i]),"Wrong preview for size "+str(i+1))
    check(menu.dirty and menu.current.ui_scale==0.90 and committed.is_empty(),"Preview saved a scale")
    menu.discard_preview()
    check(is_equal_approx(root.content_scale_factor,0.90),"Discard kept the scale preview")
    menu.undo_button.pressed.emit()
    check(not menu.dirty and menu.scale_buttons[1].button_pressed,"Undo lost the applied UI size")

    # Applying another preference must not round a saved slider value to a preset.
    menu.draft.assign_values({"ui_scale":1.0})
    menu._write_controls()
    menu.fields.music_volume.value = 0.4
    menu._read_controls()
    check(menu.saved_scale.is_visible_in_tree() and menu.draft.ui_scale==1.0
        and menu.scale_buttons[0].button_group.get_pressed_button()==null,"Old UI size was replaced")
    menu._undo()
    menu.cancel_or_back()

func _exercise_sections(menu: SETTINGS) -> void:
    var covered := {}
    menu._preset_selected(menu.preset.item_count-1)
    for page in menu.sections.size():
        menu.tabs.current_tab = page
        for section in menu.sections[page]:
            section.button.pressed.emit()
            await process_frame
            check(section.scroll.is_visible_in_tree(),"Unreachable section "+section.button.text)
            for key in menu.fields:
                if menu.fields[key].is_visible_in_tree():
                    covered[key] = true
    check(covered.size()==OPTIONS.DEFAULTS.size(),"Some preferences have no reachable field")
    _tap(KEY_F,true)
    check(menu.finder.query.has_focus(),"Ctrl+F did not open search")
    menu.finder.query.text = "flashlight sway"
    menu.finder.query.text_changed.emit(menu.finder.query.text)
    _tap(KEY_ENTER)
    await process_frame
    check(menu.fields.light_sway.has_focus() and not menu.finder.visible,"Search did not focus the matching slider")
    menu._set_motion(0.0)
    check(menu.fields.light_sway.value==0.0 and menu.fields.sprint_fov.value==0.0,"Steady view preset missed motion")
    menu._use_quality(0)
    check(not menu.fields.god_rays.button_pressed,"Fast preset should disable god rays")
    check(menu.fields.msaa.selected==0 and not menu.fields.torch_shadows.button_pressed,"Fast preset did not stage shadow and AA changes")
    menu.cancel_or_back()
    menu.cancel_or_back()
    check(menu.discard_box.is_visible_in_tree() and not dismissed,"Discarded edits without warning")
    menu.cancel_or_back()
    menu.undo_button.pressed.emit()
    check(menu.fields.light_sway.value==1.0 and not menu.dirty,"Undo did not restore applied values")
    menu.tabs.current_tab = 3
    for section in menu.sections[3]:
        if section.scroll.is_ancestor_of(menu.editor):
            section.button.pressed.emit()
    await process_frame
    var keys := menu.editor
    keys.controls.forward.pressed.emit()
    _tap(KEY_S)
    check(keys.keys.forward==KEY_W and not keys.pending_swap.is_empty(),"Conflicting key silently replaced another action")
    _tap(KEY_S)
    check(keys.keys.forward==KEY_S and keys.keys.back==KEY_W,"Confirmed key swap failed")
    keys.controls.pack.pressed.emit()
    _tap(KEY_ESCAPE)
    check(keys.capture.is_empty() and keys.keys.pack==KEY_TAB and keys.is_visible_in_tree(),"Escape failed to cancel only key capture")
    keys.controls.interact.pressed.emit()
    var mouse := InputEventMouseButton.new()
    mouse.button_index = MOUSE_BUTTON_XBUTTON1
    mouse.pressed = true
    root.push_input(mouse)
    check(keys.keys.interact==-MOUSE_BUTTON_XBUTTON1,"Mouse binding lost")
    menu._read_controls()
    check(menu.draft.bindings.interact==-MOUSE_BUTTON_XBUTTON1 and menu.current.bindings.interact==KEY_E,"Bindings escaped the draft")
    menu._undo()
    check(keys.keys==OPTIONS.BINDINGS.DEFAULTS,"Undo lost the original bindings")
    for section in menu.sections[3]:
        if section.scroll.is_ancestor_of(menu.pad_editor):
            section.button.pressed.emit()
    var pad := InputEventJoypadButton.new()
    pad.button_index = JOY_BUTTON_DPAD_RIGHT
    pad.pressed = true
    menu.pad_editor.controls.interact.pressed.emit()
    root.push_input(pad)
    menu._read_controls()
    check(menu.draft.pad_bindings.interact==JOY_BUTTON_DPAD_RIGHT and menu.current.pad_bindings.interact==JOY_BUTTON_X,"Gamepad remap did not stay in the draft")
    menu._undo()

func _exercise_scene_resolution() -> void:
    # Model a fixed-size editor host, then a resized and maximized desktop.
    var initial := root.size
    var model := OPTIONS.new()
    model.assign_values({"match_window":false,"width":1920,"height":1080,"window_mode":2})
    var saved := model.snapshot()
    model.assign_values(saved)
    root.size = Vector2i(1280,720)
    model.apply_scene_resolution(root)
    check(root.size==Vector2i(1280,720) and is_equal_approx(root.scaling_3d_scale,1.5),
        "1080p target left the editor viewport at 720p")
    for size in [Vector2i(1600,900),Vector2i(2560,1369),Vector2i(1280,720)]:
        root.size = size
        for factor in SETTINGS.UI_SCALES:
            root.content_scale_factor = factor
            check(OPTIONS.scene_pixels(root)==Vector2i(1920,1080),"UI or window resize changed the 3D target")
    model.apply_scene_resolution(root,0.75)
    check(OPTIONS.scene_pixels(root)==Vector2i(1440,810),"3D scale ignored the scene preset")
    model.width = 2560
    model.height = 1080
    model.apply_scene_resolution(root)
    check(OPTIONS.scene_pixels(root)==Vector2i(2560,1080),"Ultrawide target lost pixels to letterboxing")
    model.width = 3840
    model.height = 2160
    model.apply_scene_resolution(root)
    check(OPTIONS.scene_pixels(root)==Vector2i(2560,1440),"Readout exceeded the viewport scale limit")
    model.assign_values(saved)
    model.apply_scene_resolution(root)
    check(OPTIONS.scene_pixels(root)==Vector2i(1920,1080),"Reapplying the saved scene target failed")
    model.match_window = true
    check(model.display_differs(saved),"Switching to Match window skipped confirmation")
    model.apply_scene_resolution(root)
    root.size = Vector2i(1512,834)
    check(OPTIONS.scene_pixels(root)==root.size and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND,
        "Match window retained the fixed target on resize")
    root.size = initial
    root.content_scale_factor = 1.0

func _exercise_mixer() -> void:
    var mix := OPTIONS.new()
    mix.assign_values({"quiet_ambience":true,"ambience_volume":0.5,"mono":true,"night_audio":true,
        "threat_volume":0.0,"interaction_volume":0.3,"player_volume":0.4,"interface_volume":0.2,"music_volume":0.7,
        "idle_fps":1,"mute_unfocused":true,"fps_limit":75})
    mix.apply_global(root)
    var count := AudioServer.get_bus_effect_count(0)
    mix.apply_global(root)
    var world := AudioServer.get_bus_index(OPTIONS.MIX.WORLD)
    var db := float(OPTIONS.MIX.TRIMS[OPTIONS.MIX.WORLD])-6.0+linear_to_db(0.5)
    check(is_equal_approx(AudioServer.get_bus_volume_db(world),db),"Ambience trim compounded")
    var music := AudioServer.get_bus_index(OPTIONS.MIX.MUSIC)
    var ui := AudioServer.get_bus_index(OPTIONS.MIX.UI)
    check(music>0 and music!=ui and AudioServer.get_bus_send(music)==&"Master","Music needs a separate channel")
    check(is_equal_approx(AudioServer.get_bus_volume_db(music),OPTIONS.MIX.TRIMS[OPTIONS.MIX.MUSIC]+linear_to_db(0.7)),
        "Music level did not match the slider")
    mix.music_volume = 0.0
    mix.apply_global(root)
    check(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(ui),"Music mute changed menu sounds")
    mix.music_volume = 0.7
    mix.interface_volume = 0.0
    mix.apply_global(root)
    check(not AudioServer.is_bus_mute(music) and AudioServer.is_bus_mute(ui),"Menu mute changed music")
    check(AudioServer.is_bus_mute(AudioServer.get_bus_index(OPTIONS.MIX.THREAT)),"Threat channel mute failed")
    check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(OPTIONS.FOLEY.BUS)),linear_to_db(0.4)),"Foley volume lost")
    check(count==AudioServer.get_bus_effect_count(0) and AudioServer.get_bus_effect(0,count-1) is AudioEffectHardLimiter,"Duplicate effects or missing final limiter")
    mix.apply_focus(false)
    check(AudioServer.is_bus_mute(0) and Engine.max_fps==15,"Background preferences lost")
    mix.apply_focus(true)
    check(not AudioServer.is_bus_mute(0) and Engine.max_fps==75,"Focus failed to restore sound or frame cap")
    mix.assign_values({})
    mix.apply_global(root)
    check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(OPTIONS.MIX.THREAT)),"Default mix did not unmute threat cues")

func _run() -> void:
    if DisplayServer.get_name()=="headless":
        _exercise_scene_resolution()
    var model := OPTIONS.new()
    model.load_options(true)
    check(model.memory_only and model.snapshot()==OPTIONS.DEFAULTS,"Isolated defaults incorrect")
    check(model.god_rays,"Missing setting should retain the default")
    model.assign_values({"god_rays":false})
    var rays_copy := OPTIONS.new()
    rays_copy.assign_values(model.snapshot())
    check(not rays_copy.god_rays,"God rays off should round trip")
    model.assign_values({"width":3440,"height":1440,"window_mode":1,"vsync":false,"fps_limit":144,"msaa":3,"sensitivity":1.55,"invert_y":true,"volume":0.4,"mute":true,"fov":90.0,"grass_range":0.75,"reduced_flash":true,"telemetry":true,"field_brightness":1.25,"quiet_ambience":true,"extended_feedback":true})
    var values := model.snapshot()
    var copy := OPTIONS.new()
    copy.assign_values(values)
    check(copy.snapshot()==values,"Settings round trip failed")
    check(copy.fit_window(Vector2i(3840,2160),Vector2i(1920,1040))==Vector2i(1920,1040),"Window fitting failed")
    check(copy.display_differs(OPTIONS.DEFAULTS),"Display changes not detected")
    copy.assign_values({"width":-1,"height":99999,"window_mode":"bad","fps_limit":73,"msaa":99,"sensitivity":INF,"volume":-1.0,"mute":"true"})
    check(copy.width==960 and copy.height==4320 and copy.window_mode==0,"Invalid display values not bounded")
    check(copy.fps_limit==0 and copy.msaa==3 and copy.sensitivity==1.0 and copy.volume==0.0 and not copy.mute,"Invalid settings not sanitized")
    var menu := SETTINGS.new()
    root.add_child(menu)
    menu.configure(model,_commit,_dismiss)
    await process_frame
    await _exercise_scale(menu)
    var expected_keys := OPTIONS.DEFAULTS.keys()
    var actual_keys := menu.fields.keys()
    expected_keys.sort()
    actual_keys.sort()
    check(menu.tabs.get_tab_count()==5 and actual_keys==expected_keys,"Settings categories or controls missing")
    var categories := ["Display","Graphics","Audio","Controls","Accessibility"]
    for index in categories.size():
        menu.category_buttons[index].pressed.emit()
        await process_frame
        var page := menu.tabs.get_current_tab_control()
        check(page.name==categories[index] and page.is_visible_in_tree() and menu.logo.is_visible_in_tree(),"Wrong settings page for "+categories[index])
        check(menu.tabs.get_tab_bar().has_focus(),"No keyboard focus on "+categories[index])
        menu.back_button.pressed.emit()
        check(menu.category_buttons[index].has_focus() and not dismissed,"Back lost the active category")
    menu.category_buttons[1].pressed.emit()
    (menu.fields["msaa"] as OptionButton).select(1)
    var right := InputEventKey.new()
    right.keycode = KEY_RIGHT
    right.pressed = true
    root.push_input(right)
    right.pressed = false
    root.push_input(right)
    check(menu.tabs.current_tab==2,"Right arrow did not open Audio from Graphics")
    menu.sections[2][1].button.pressed.emit()
    var music := menu.fields.music_volume as HSlider
    check(music.is_visible_in_tree() and music.accessibility_name=="Music" and music.min_value==0.0
        and music.max_value==1.0 and is_equal_approx(music.step,0.01),"Missing 0–100% Music slider under Sound levels")
    (menu.fields["mute"] as CheckButton).button_pressed = false
    menu.cancel_or_back()
    check(menu.category_buttons[2].has_focus(),"Back did not remember the last tab")
    menu.category_buttons[1].pressed.emit()
    check(menu.fields["msaa"].selected==1 and menu.fields["mute"].text=="Off","Switching categories lost edits")
    check(model.snapshot()==values and committed.is_empty(),"Navigation applied draft settings")
    check(is_equal_approx(float((menu.fields["field_brightness"] as HSlider).value),1.25) and (menu.fields["quiet_ambience"] as CheckButton).button_pressed and (menu.fields["extended_feedback"] as CheckButton).button_pressed,"D14 controls display committed preferences")
    copy.assign_values({"field_brightness":9.0,"quiet_ambience":"invalid","extended_feedback":true})
    check(is_equal_approx(copy.field_brightness,1.30) and not copy.quiet_ambience and copy.extended_feedback,"D14 bounded typed preferences")
    copy.assign_values({"field_brightness":NAN})
    check(is_equal_approx(copy.field_brightness,1.0) and not copy.extended_feedback,"D14 old settings and invalid values use defaults")
    copy.assign_values({"bindings":{"forward":KEY_S},"mono":1,"render_scale":NAN,"key_speed":999,"reticle":-1})
    check(copy.bindings==OPTIONS.BINDINGS.DEFAULTS and not copy.mono and copy.render_scale==1.0 and copy.key_speed==240 and copy.reticle==0,"Malformed options accepted")
    # Original field keys must upgrade without taking controls away from
    # existing players who remapped their flashlight, watch or interaction.
    var legacy: Dictionary = OPTIONS.BINDINGS.DEFAULTS.duplicate()
    for action in ["jog","sidearm","shotgun","rifle","reload","aim","bolt"]:
        legacy.erase(action)
    legacy.stow = KEY_J
    legacy.arrival = KEY_R
    copy.assign_values({"bindings":legacy})
    check(copy.bindings==OPTIONS.BINDINGS.DEFAULTS,"Stock pre-weapon controls did not upgrade")
    legacy.interact = KEY_X
    legacy.watch = KEY_B
    legacy.flashlight = -MOUSE_BUTTON_RIGHT
    legacy.swap = KEY_2
    legacy.arrival = KEY_N
    copy.assign_values({"bindings":legacy})
    var upgraded: Dictionary = copy.bindings
    check(upgraded.interact==KEY_X and upgraded.watch==KEY_B and upgraded.flashlight==-MOUSE_BUTTON_RIGHT
        and upgraded.swap==KEY_2 and upgraded.arrival==KEY_N and upgraded.reload==KEY_R and upgraded.jog==KEY_J,
        "Migration overwrote existing custom controls")
    for code in upgraded.values():
        check(upgraded.values().count(code)==1,"Duplicate after key migration")
    check(OPTIONS.BINDINGS.validated(upgraded)==upgraded,"Reopening settings changed upgraded controls")
    var isolated := copy.snapshot()
    isolated.bindings.forward = KEY_B
    check(copy.bindings.forward==KEY_W,"Binding snapshots share mutable input state")
    await _exercise_sections(menu)
    if DisplayServer.get_name()=="headless":
        _exercise_mixer()
    menu.call("_reset")
    menu._read_controls()
    check(model.snapshot()==values and committed.is_empty(),"Reset mutated committed settings")
    if DisplayServer.get_name()=="headless":
        check((menu.fields["width"] as SpinBox).get_line_edit().text=="1280" and (menu.fields["height"] as SpinBox).get_line_edit().text=="720","D16 Reset immediately synchronizes dimension text")
        menu.call("_apply")
        check(committed==OPTIONS.DEFAULTS,"Apply did not submit defaults: "+str(committed))
        # Apply edited values through the same controls, including discrete slider steps.
        music.value = 0.37
        (menu.fields["field_brightness"] as HSlider).value = 1.25
        (menu.fields["quiet_ambience"] as CheckButton).button_pressed = true
        (menu.fields["extended_feedback"] as CheckButton).button_pressed = true
        menu.call("_apply")
        var expected := OPTIONS.DEFAULTS.duplicate(true)
        expected["music_volume"] = 0.37
        expected["field_brightness"] = 1.25
        expected["quiet_ambience"] = true
        expected["extended_feedback"] = true
        check(committed==expected,"D16 Apply preserves edited accessibility values: "+str(committed))
        menu.scale_buttons[2].pressed.emit()
        expected["ui_scale"] = 1.10
        menu.call("_preset_selected",SETTINGS.PRESETS.find(Vector2i(1920,1080))+1)
        menu.call("_apply")
        expected["width"] = 1920
        expected["height"] = 1080
        expected["match_window"] = false
        check(committed==expected,"Apply lost the selected resolution or UI size")
        menu._preset_selected(menu.preset.item_count-1)
        (menu.fields["width"] as SpinBox).get_line_edit().text = "1600"
        (menu.fields["height"] as SpinBox).get_line_edit().text = "900"
        menu.call("_apply")
        expected["width"] = 1600
        expected["height"] = 900
        check(committed==expected,"D16 typed dimensions remain authoritative")
        menu._preset_selected(0)
        menu._apply()
        check(committed.match_window and not menu.custom_row.visible,"Match window kept a fixed resolution")
    if menu.dirty:
        menu._undo()
    menu.cancel_or_back()
    menu.cancel_or_back()
    check(dismissed,"Back did not close settings")
    check(model.save_options(),"Isolated save should succeed without disk writes")
    menu.queue_free()
    await process_frame
    for failure in failures:
        push_error(failure)
    print("ASHFALL_SETTINGS: ","PASS" if failures.is_empty() else "FAIL")
    print("AF03_D14_SETTINGS: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
