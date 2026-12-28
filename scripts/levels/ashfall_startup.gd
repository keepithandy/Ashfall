extends Control
const INTRO_MUSIC_DELAY := 10
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const SETTINGS_PANEL = preload("res://scripts/ui/ashfall_settings_panel.gd")
const PROFILE_STORE = preload("res://scripts/levels/crossroads_progress.gd")
var options := OPTIONS.new()
var settings_overlay: SETTINGS_PANEL
var prepared_level: PackedScene
var current_profile := ""
var transitioning := false
@onready var enter_button: Button = $Layout/Actions/Enter
@onready var load_button: Button = $Layout/Actions/Load

func _ready() -> void:
    options.load_options(OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1" or DisplayServer.get_name()=="headless")
    options.apply_global(get_tree().root,true)
    get_window().focus_exited.connect(_window_focus.bind(false))
    get_window().focus_entered.connect(_window_focus.bind(true))
    DisplayServer.window_set_title("Ashfall")
    var selection := PROFILE_STORE.selection_path()
    var legacy := PROFILE_STORE.default_profile()
    if FileAccess.file_exists(selection):
        var path := FileAccess.get_file_as_string(selection).strip_edges()
        if PROFILE_STORE.valid_session_profile(path):
            current_profile = path
    elif FileAccess.file_exists(legacy+".0.json") or FileAccess.file_exists(legacy+".1.json"):
        current_profile = legacy
    load_button.disabled = true
    enter_button.pressed.connect(_new_game)
    load_button.pressed.connect(_load_game)
    $Layout/Actions/Settings.pressed.connect(_show_settings)
    $Layout/Actions/Quit.pressed.connect(_quit_game)
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_request_level")

func _window_focus(focused: bool) -> void:
    options.apply_focus(focused)

func _request_level() -> void:
    var started := Time.get_ticks_msec()
    prepared_level = ResourceLoader.load(LEVEL_PATH,"PackedScene") as PackedScene
    print_verbose("ASHFALL_STARTUP_RESOURCE_LOAD: main_thread ms=", Time.get_ticks_msec() - started)
    if prepared_level == null:
        push_error("Unable to load the game scene")
        return
    enter_button.disabled = false
    load_button.disabled = current_profile.is_empty()
    if not is_instance_valid(settings_overlay):
        enter_button.grab_focus()

func _quit_game() -> void:
    if transitioning or is_instance_valid(settings_overlay):
        return
    transitioning = true
    await $MenuMusic.finish_for_quit()
    get_tree().quit()

func _new_game() -> void:
    var prefix := PROFILE_STORE.game_prefix()+"%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
    _enter_level(prefix,true)

func _load_game() -> void:
    if not current_profile.is_empty():
        _enter_level(current_profile,false)

func _enter_level(prefix: String, is_new: bool) -> void:
    if transitioning or is_instance_valid(settings_overlay) or prepared_level == null:
        return
    transitioning = true
    enter_button.disabled = true
    load_button.disabled = true
    var tree := get_tree()
    tree.set_meta("ashfall_profile_path",prefix)
    # Changing scenes removes the intro player, so finish any audible tail first.
    await $MenuMusic.fade_out()
    await tree.process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_change_level",prefix,is_new)

func _change_level(prefix: String, is_new: bool) -> void:
    var tree := get_tree()
    if prepared_level == null or not prepared_level.can_instantiate():
        _reject_transition(tree,"Unable to instantiate game scene")
        return
    var selection_temp := ""
    if is_new and OS.get_environment("ASHFALL_EPHEMERAL_PROFILE") != "1":
        # Keep the existing Load Game selection until the scene accepts the handoff.
        selection_temp = prefix+".selection.tmp"
        var pointer := FileAccess.open(selection_temp,FileAccess.WRITE)
        if pointer == null:
            _reject_transition(tree,"Unable to prepare game profile selection")
            return
        pointer.store_string(prefix)
        pointer.flush()
        var write_error := pointer.get_error()
        pointer.close()
        if write_error != OK:
            DirAccess.remove_absolute(ProjectSettings.globalize_path(selection_temp))
            _reject_transition(tree,"Unable to write game profile selection")
            return
    tree.set_meta("ashfall_start_at_police",true)
    var error := tree.change_scene_to_packed(prepared_level)
    if error != OK:
        if not selection_temp.is_empty():
            DirAccess.remove_absolute(ProjectSettings.globalize_path(selection_temp))
        _reject_transition(tree,"Unable to enter game: "+str(error))
        return
    if not selection_temp.is_empty():
        var temp_abs := ProjectSettings.globalize_path(selection_temp)
        var pointer_abs := ProjectSettings.globalize_path(PROFILE_STORE.selection_path())
        if DirAccess.rename_absolute(temp_abs,pointer_abs)!=OK:
            DirAccess.remove_absolute(temp_abs)
            push_error("Unable to select the new game as the Load Game profile; previous selection preserved")
    current_profile = prefix
    prepared_level = null

func _reject_transition(tree: SceneTree, message: String) -> void:
    tree.remove_meta("ashfall_start_at_police")
    tree.remove_meta("ashfall_profile_path")
    transitioning = false
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    push_warning(message)
    enter_button.disabled = false
    load_button.disabled = current_profile.is_empty()
    enter_button.grab_focus()



func _show_settings() -> void:
    if transitioning:
        return
    if is_instance_valid(settings_overlay):
        return
    $MenuMusic.fade_out()
    settings_overlay = SETTINGS_PANEL.new()
    add_child(settings_overlay)
    settings_overlay.configure(options,_commit_settings,_hide_settings)

func _commit_settings(values: Dictionary) -> bool:
    options.assign_values(values)
    options.apply_global(get_tree().root)
    get_tree().set_meta("ashfall_session_options",options.snapshot())
    return options.save_options()

func _hide_settings() -> void:
    settings_overlay.hide()
    settings_overlay.queue_free()
    settings_overlay = null
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    $Layout/Actions/Settings.grab_focus()
