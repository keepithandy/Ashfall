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
    model.assign_values({"width":3440,"height":1440,"window_mode":1,"vsync":false,"fps_limit":144,"msaa":3,"sensitivity":1.55,"invert_y":true,"volume":0.4,"mute":true,"fov":90.0,"grass_range":0.75,"reduced_flash":true,"telemetry":true})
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
    check(menu.tabs.get_tab_count()==5 and menu.fields.size()==14,"Settings categories or controls missing")
    menu.call("_reset")
    check(model.snapshot()==values and committed.is_empty(),"Reset mutated committed settings")
    if DisplayServer.get_name()=="headless":
        menu.call("_apply")
        check(committed==OPTIONS.DEFAULTS,"Apply did not submit defaults")
    menu.dismiss()
    check(dismissed,"Back did not close settings")
    check(model.save_options(),"Isolated save should succeed without disk writes")
    menu.queue_free()
    await process_frame
    for failure in failures:
        push_error(failure)
    print("ASHFALL_SETTINGS: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
