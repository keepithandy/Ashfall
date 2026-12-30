extends SceneTree
## Run with --headless --script res://tests/smoke_verbove_startup.gd.
## The menu reads the selected profile, but no files are created or modified.
const Boot=preload("res://scenes/levels/ashfall_startup.tscn")
const Store=preload("res://scripts/levels/crossroads_progress.gd")
var menu
var passed:=0
var errors:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_PLAYTEST_PROFILE","")
    run.call_deferred()

func check(ok:bool,label:String) -> void:
    if ok:
        print("PASS ",label)
        passed+=1
    else:
        push_error(label)
        errors+=1

func switch_key() -> void:
    for pressed in [true,false]:
        var key:=InputEventKey.new()
        key.pressed=pressed
        key.keycode=KEY_F2
        root.push_input(key,true)
        await process_frame

func wait_ready() -> void:
    var start:=Time.get_ticks_msec()
    var frames:=0
    while menu.enter_button.disabled and Time.get_ticks_msec()-start<60000:
        await process_frame
        frames+=1
    print("MEASURE ",frames," frames over ",Time.get_ticks_msec()-start," ms")
    check(not menu.preparing and not menu.enter_button.disabled and menu.prepared_level!=null,"A complete map is ready")
    if Store.verbove:check(frames>3,"Village preparation yields between batches")

func run() -> void:
    menu=Boot.instantiate()
    root.add_child(menu)
    current_scene=menu
    check(Store.verbove and menu.switcher.text.contains("VERBOVE"),"Default game location")
    var selection:=Store.selection_path()
    var prefix:=Store.game_prefix()
    var fallback:=Store.default_profile()
    check(Store.valid_session_profile(prefix+"1234_5678") and not Store.valid_session_profile(Store.PLAYTEST_PROFILE),"Village accepts its own games only")
    for frame in 5:await process_frame
    check(menu.preparing,"Map selector is present during the initial load")
    check(menu.switcher.tooltip_text.is_empty() and menu.switcher.text.contains("F2") and menu.switcher.get_global_rect().end.y<=menu.enter_button.get_global_rect().position.y,"Map shortcut stays above New Game")
    await switch_key()
    await wait_ready()
    check(not Store.verbove and Store.desk_playtest() and menu.switcher.text.contains("CROSSROADS") and menu.prepared_level.resource_path==menu.LEVEL_PATH,"F2 interrupts initial load and selects Crossroads")
    check(Store.selection_path()!=selection and Store.default_profile()!=fallback and not Store.valid_session_profile(prefix+"1234_5678"),"Test range does not consume village saves")
    menu.switcher.pressed.emit()
    await wait_ready()
    check(Store.verbove and not Store.desk_playtest() and menu.prepared_level.resource_path==menu.VERBOVE_PATH and Store.selection_path()==selection,"Button returns to the correct village and save slot")
    menu._show_settings()
    await switch_key()
    check(Store.verbove,"Settings cannot switch maps")
    menu._hide_settings()
    await process_frame
    await switch_key()
    await wait_ready()
    check(menu.prepared_level.resource_path==menu.LEVEL_PATH and not Store.verbove,"A fully prepared village can be replaced by the test map")
    menu.queue_free()
    for i in 4:await process_frame
    print("VERBOVE STARTUP ",passed," passed, ",errors," failed")
    quit(0 if errors==0 else 1)
