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

func _run() -> void:
    var model := OPTIONS.new()
    model.load_options(true)
    check(model.memory_only and model.snapshot()==OPTIONS.DEFAULTS,"Isolated defaults incorrect")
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
    menu.call("_reset")
    check(model.snapshot()==values and committed.is_empty(),"Reset mutated committed settings")
    if DisplayServer.get_name()=="headless":
        check((menu.fields["width"] as SpinBox).get_line_edit().text=="1280" and (menu.fields["height"] as SpinBox).get_line_edit().text=="720","D16 Reset immediately synchronizes dimension text")
        menu.call("_apply")
        check(committed==OPTIONS.DEFAULTS,"Apply did not submit defaults: "+str(committed))
        # Apply edited values through the same controls, including discrete slider steps.
        (menu.fields["field_brightness"] as HSlider).value = 1.25
        (menu.fields["quiet_ambience"] as CheckButton).button_pressed = true
        (menu.fields["extended_feedback"] as CheckButton).button_pressed = true
        menu.call("_apply")
        var expected := OPTIONS.DEFAULTS.duplicate(true)
        expected["field_brightness"] = 1.25
        expected["quiet_ambience"] = true
        expected["extended_feedback"] = true
        check(committed==expected,"D16 Apply preserves edited accessibility values: "+str(committed))
        menu.call("_preset_selected",SETTINGS.PRESETS.find(Vector2i(1920,1080))+1)
        menu.call("_apply")
        expected["width"] = 1920
        expected["height"] = 1080
        check(committed==expected,"D16 immediate preset Apply retains selected resolution")
        (menu.fields["width"] as SpinBox).get_line_edit().text = "1600"
        (menu.fields["height"] as SpinBox).get_line_edit().text = "900"
        menu.call("_apply")
        expected["width"] = 1600
        expected["height"] = 900
        check(committed==expected,"D16 typed dimensions remain authoritative")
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
