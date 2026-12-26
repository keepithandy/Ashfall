extends SceneTree
## Run with a fresh, isolated user data directory and ASHFALL_INTRO_TEST=1.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
const PROGRESS = preload("res://scripts/levels/crossroads_progress.gd")
const POINTER := "user://ashfall_current_profile.txt"
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, message: String) -> void:
    if not condition:
        push_error(message)
        failures += 1

func _run() -> void:
    if OS.get_environment("ASHFALL_INTRO_TEST") != "1" or FileAccess.file_exists(POINTER):
        push_error("Intro test requires ASHFALL_INTRO_TEST=1 and a fresh isolated user directory")
        quit(1)
        return
    var first := BOOT.instantiate()
    root.add_child(first)
    current_scene = first
    var enter := first.get_node("Layout/Actions/Enter") as Button
    var load_button := first.get_node("Layout/Actions/Load") as Button
    if not await _wait_until_ready(first):
        quit(1)
        return
    _check(load_button.disabled,"Load must be disabled before the first game")
    var settings := first.get_node("Layout/Actions/Settings") as Button
    settings.pressed.emit()
    var overlay = first.settings_overlay
    overlay.category_buttons[0].pressed.emit()
    _check(overlay.tabs.get_current_tab_control().name=="Display" and overlay.logo.is_visible_in_tree(),"Intro settings did not open Display")
    overlay.cancel_or_back()
    overlay.cancel_or_back()
    _check(first.settings_overlay==null and settings.has_focus(),"Leaving settings did not restore intro focus")
    var dummy := PackedScene.new()
    var dummy_root := Node.new()
    dummy_root.name = "TestWorld"
    _check(dummy.pack(dummy_root)==OK,"Could not create test scene")
    dummy_root.free()
    first.prepared_level = dummy
    enter.pressed.emit()
    var prefix := str(get_meta("ashfall_profile_path",""))
    _check(not prefix.is_empty(),"New Game did not select a profile")
    enter.pressed.emit()
    _check(str(get_meta("ashfall_profile_path",""))==prefix,"Repeated activation replaced the in-flight profile")
    if not await _wait_for_world(first):
        quit(1)
        return
    _check(FileAccess.get_file_as_string(POINTER)==prefix,"New Game did not publish the selected profile")
    var progress = PROGRESS.new()
    _check(progress.open_profile(prefix),"New profile could not be opened")
    _check(progress.begin_run({}),"Could not start test expedition")
    _check(progress.reserve_flashlight_charge()==10000,"Could not persist test progress")
    _check(progress.abandon_active(),"Could not finish test expedition")
    current_scene.queue_free()
    var second := BOOT.instantiate()
    root.add_child(second)
    current_scene = second
    if not await _wait_until_ready(second):
        quit(1)
        return
    var second_enter := second.get_node("Layout/Actions/Enter") as Button
    var second_load := second.get_node("Layout/Actions/Load") as Button
    _check(not second_load.disabled,"Load was not enabled after New Game")
    _check(second.current_profile==prefix,"The selected profile did not survive restart")
    # Cause a rejected transition after menu activation without touching real saves.
    second.prepared_level = dummy
    second_enter.pressed.emit()
    second.prepared_level = PackedScene.new()
    for frame in range(6):
        await process_frame
    _check(current_scene==second,"Rejected scene displaced the menu")
    _check(not second_enter.disabled and not second_load.disabled,"Rejected transition left the menu locked")
    _check(not has_meta("ashfall_profile_path") and not has_meta("ashfall_start_at_police"),"Rejected transition left stale handoff metadata")
    _check(FileAccess.get_file_as_string(POINTER)==prefix,"Rejected New Game overwrote the working profile pointer")
    _check(second.current_profile==prefix,"Rejected New Game changed the current selection")
    second.prepared_level = dummy
    second_load.pressed.emit()
    var loaded_prefix := str(get_meta("ashfall_profile_path",""))
    _check(loaded_prefix==prefix,"Load Game selected the wrong profile")
    if not await _wait_for_world(second):
        quit(1)
        return
    var reloaded = PROGRESS.new()
    _check(reloaded.open_profile(loaded_prefix),"Saved profile could not be reopened")
    _check(int(reloaded.data["equipment"]["flashlight_ms"])==590000,"Saved progress was not restored")
    current_scene.queue_free()
    var third := BOOT.instantiate()
    root.add_child(third)
    current_scene = third
    if not await _wait_until_ready(third):
        quit(1)
        return
    third.prepared_level = dummy
    (third.get_node("Layout/Actions/Enter") as Button).pressed.emit()
    var replacement := str(get_meta("ashfall_profile_path",""))
    _check(replacement!=prefix and not replacement.is_empty(),"Second successful New Game reused the old profile")
    if not await _wait_for_world(third):
        quit(1)
        return
    _check(FileAccess.get_file_as_string(POINTER)==replacement,"Second successful New Game did not replace the old selection")
    _check(FileAccess.file_exists(prefix+".0.json") or FileAccess.file_exists(prefix+".1.json"),"Replacing the selection deleted the previous snapshots")
    if failures==0:
        print("INTRO_MENU_PROFILE: PASS")
    quit(0 if failures==0 else 1)

func _wait_until_ready(menu: Node) -> bool:
    var button := menu.get_node("Layout/Actions/Enter") as Button
    var deadline := Time.get_ticks_msec()+45000
    while button.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    _check(not button.disabled,"Intro did not become ready")
    return not button.disabled

func _wait_for_world(menu: Node) -> bool:
    var deadline := Time.get_ticks_msec()+10000
    while (current_scene==null or current_scene==menu) and Time.get_ticks_msec()<deadline:
        await process_frame
    var entered := current_scene!=null and current_scene!=menu and current_scene.name=="TestWorld"
    _check(entered,"Menu did not transition to the test scene")
    return entered
