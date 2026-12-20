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
    while enter.disabled:
        await process_frame
    _check(load_button.disabled,"Load must be disabled before the first game")
    var dummy := PackedScene.new()
    var dummy_root := Node.new()
    dummy_root.name = "TestWorld"
    _check(dummy.pack(dummy_root)==OK,"Could not create test scene")
    dummy_root.free()
    first.prepared_level = dummy
    enter.pressed.emit()
    var prefix := str(get_meta("ashfall_profile_path",""))
    _check(not prefix.is_empty(),"New Game did not select a profile")
    _check(FileAccess.get_file_as_string(POINTER)==prefix,"New Game did not save the selected profile")
    while current_scene == first:
        await process_frame
    var progress = PROGRESS.new()
    _check(progress.open_profile(prefix),"New profile could not be opened")
    _check(progress.begin_run({}),"Could not start test expedition")
    _check(progress.reserve_flashlight_charge()==10000,"Could not persist test progress")
    _check(progress.abandon_active(),"Could not finish test expedition")
    current_scene.queue_free()
    var second := BOOT.instantiate()
    root.add_child(second)
    current_scene = second
    var second_enter := second.get_node("Layout/Actions/Enter") as Button
    var second_load := second.get_node("Layout/Actions/Load") as Button
    while second_enter.disabled:
        await process_frame
    _check(not second_load.disabled,"Load was not enabled after New Game")
    _check(second.current_profile==prefix,"The selected profile did not survive restart")
    second.prepared_level = dummy
    second_load.pressed.emit()
    var loaded_prefix := str(get_meta("ashfall_profile_path",""))
    _check(loaded_prefix==prefix,"Load Game selected the wrong profile")
    var reloaded = PROGRESS.new()
    _check(reloaded.open_profile(loaded_prefix),"Saved profile could not be reopened")
    _check(int(reloaded.data["equipment"]["flashlight_ms"])==590000,"Saved progress was not restored")
    if failures==0:
        print("INTRO_MENU_PROFILE: PASS")
    quit(0 if failures==0 else 1)

