extends SceneTree
## Run with a fresh, isolated user data directory and ASHFALL_INTRO_TEST=1.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
const PROGRESS = preload("res://scripts/levels/crossroads_progress.gd")
const POINTER := "user://ashfall_current_profile.txt"
const PLAYTEST_POINTER := "user://ashfall_playtest_current_profile.txt"
const PLAYTEST_LEGACY := "user://crossroads_playtest_progress_v1"
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, message: String) -> void:
    if not condition:
        push_error(message)
        failures += 1

func _run() -> void:
    if OS.get_environment("ASHFALL_INTRO_TEST") != "1" or FileAccess.file_exists(POINTER) or FileAccess.file_exists(PLAYTEST_POINTER) or \
            FileAccess.file_exists(PLAYTEST_LEGACY+".0.json") or FileAccess.file_exists(PLAYTEST_LEGACY+".1.json"):
        push_error("Intro test requires ASHFALL_INTRO_TEST=1 and a fresh isolated user directory")
        quit(1)
        return
    OS.set_environment("ASHFALL_PLAYTEST_PROFILE","0")
    var first := BOOT.instantiate()
    first.start_in_verbove=false
    var opened_at := Time.get_ticks_msec()
    root.add_child(first)
    current_scene = first
    var music = first.get_node("MenuMusic")
    _check(music.stream is AudioStreamOggVorbis and music.stream.resource_path=="res://assets/audio/music/dead_air.ogg"
        and not music.stream.loop and music.bus==&"MusicMix","Missing menu track, unexpected loop or wrong audio bus")
    _check(music.is_processing() and not music.playing and music.starts_at_ms >= opened_at+10000
        and music.starts_at_ms <= Time.get_ticks_msec()+10000,
        "Intro did not start silent with a ten-second countdown")
    var enter := first.get_node("Layout/Actions/Enter") as Button
    var load_button := first.get_node("Layout/Actions/Load") as Button
    if not await _wait_until_ready(first):
        quit(1)
        return
    _check(load_button.disabled,"Load must be disabled before the first game")
    var settings := first.get_node("Layout/Actions/Settings") as Button
    settings.pressed.emit()
    _check(not music.is_processing() and not music.playing,"Intro settings left music armed")
    var overlay = first.settings_overlay
    overlay.category_buttons[0].pressed.emit()
    _check(overlay.tabs.get_current_tab_control().name=="Display" and overlay.logo.is_visible_in_tree(),"Intro settings did not open Display")
    overlay.cancel_or_back()
    opened_at = Time.get_ticks_msec()
    overlay.cancel_or_back()
    _check(first.settings_overlay==null and settings.has_focus(),"Leaving settings did not restore intro focus")
    _check(music.is_processing() and music.starts_at_ms >= opened_at+10000,"Settings did not reset the intro delay")
    # Advance the deadline instead of sleeping for the entire intro.
    music.starts_at_ms = Time.get_ticks_msec()
    await process_frame
    await process_frame
    _check(music.playing and not music.is_processing(),"Intro music did not start exactly once")
    var dummy := PackedScene.new()
    var dummy_root := Node.new()
    dummy_root.name = "TestWorld"
    _check(dummy.pack(dummy_root)==OK,"Could not create test scene")
    dummy_root.free()
    first.prepared_level = dummy
    enter.pressed.emit()
    _check(music.playing and not music.is_processing(),"New Game cut off the track instead of fading")
    var prefix := str(get_meta("ashfall_profile_path",""))
    _check(not prefix.is_empty(),"New Game did not select a profile")
    enter.pressed.emit()
    _check(str(get_meta("ashfall_profile_path",""))==prefix,"Repeated activation replaced the in-flight profile")
    await create_timer(0.35).timeout
    _check(is_instance_valid(music) and music.playing and music.volume_linear>0.0 and music.volume_linear<1.0,
        "New Game removed the player before the music could fade")
    if not await _wait_for_world(first):
        quit(1)
        return
    _check(not is_instance_valid(music),"Intro music player survived the handoff")
    _check(FileAccess.get_file_as_string(POINTER)==prefix,"New Game did not publish the selected profile")
    var progress = PROGRESS.new()
    _check(progress.open_profile(prefix),"New profile could not be opened")
    _check(progress.begin_run({}),"Could not start test expedition")
    _check(progress.reserve_flashlight_charge()==10000,"Could not persist test progress")
    _check(progress.abandon_active(),"Could not finish test expedition")
    current_scene.queue_free()
    var second := BOOT.instantiate()
    second.start_in_verbove=false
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
    music = second.get_node("MenuMusic")
    _check(music.is_processing() and not music.playing,"Failed transition did not restore the music countdown")
    _check(not second_enter.disabled and not second_load.disabled,"Rejected transition left the menu locked")
    _check(not has_meta("ashfall_profile_path") and not has_meta("ashfall_start_at_police"),"Rejected transition left stale handoff metadata")
    _check(FileAccess.get_file_as_string(POINTER)==prefix,"Rejected New Game overwrote the working profile pointer")
    _check(second.current_profile==prefix,"Rejected New Game changed the current selection")
    second.prepared_level = dummy
    second_load.pressed.emit()
    _check(not music.is_processing() and not music.playing,"Load Game kept the music countdown")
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
    third.start_in_verbove=false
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
    await _check_playtest_profiles(dummy,replacement)
    if failures==0:
        print("INTRO_MENU_PROFILE: PASS")
    quit(0 if failures==0 else 1)

func _reopen_menu(playtest: bool,dummy: PackedScene) -> Node:
    current_scene.queue_free()
    OS.set_environment("ASHFALL_PLAYTEST_PROFILE","1" if playtest else "0")
    var menu := BOOT.instantiate()
    menu.start_in_verbove=false
    root.add_child(menu)
    current_scene = menu
    await _wait_until_ready(menu)
    menu.prepared_level = dummy
    return menu

func _check_playtest_profiles(dummy: PackedScene,regular: String) -> void:
    var menu := await _reopen_menu(true,dummy)
    _check(menu.load_button.disabled and menu.current_profile.is_empty(),"Playtest exposed the regular save")
    var legacy = PROGRESS.new()
    _check(legacy.open_profile() and legacy.prefix==PLAYTEST_LEGACY and legacy.reserve_flashlight_charge()==10000,"Playtest fixture failed")
    _check(not PROGRESS.valid_session_profile(regular) and not PROGRESS.valid_session_profile(PROGRESS.REGULAR_PROFILE),
        "Playtest accepted a regular handoff")
    menu = await _reopen_menu(true,dummy)
    _check(not menu.load_button.disabled and menu.current_profile==PLAYTEST_LEGACY,"Legacy playtest was not available")
    menu.enter_button.pressed.emit()
    var prefix := str(get_meta("ashfall_profile_path",""))
    _check(prefix.begins_with("user://ashfall_playtest_game_"),"New playtest used a regular save prefix")
    if not await _wait_for_world(menu):
        return
    _check(FileAccess.get_file_as_string(POINTER)==regular,"Playtest replaced the regular selection")
    _check(FileAccess.file_exists(PLAYTEST_POINTER) and FileAccess.get_file_as_string(PLAYTEST_POINTER)==prefix,"Playtest selection did not persist")
    var progress = PROGRESS.new()
    _check(progress.open_profile(prefix) and progress.reserve_flashlight_charge()==10000,"Could not save playtest progress")
    for playtest in [false,true]:
        menu = await _reopen_menu(playtest,dummy)
        var expected := prefix if playtest else regular
        _check(not menu.load_button.disabled and menu.current_profile==expected,"Menu crossed save modes")
        _check(not PROGRESS.valid_session_profile(regular if playtest else prefix),"Accepted a cross-mode game prefix")
        menu.load_button.pressed.emit()
        _check(get_meta("ashfall_profile_path","")==expected,"Load handed off the other mode's save")
        if not await _wait_for_world(menu):
            return
        _check(progress.open_profile(expected) and progress.data.equipment.flashlight_ms==(590000 if playtest else 600000),"Progress leaked across modes")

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
