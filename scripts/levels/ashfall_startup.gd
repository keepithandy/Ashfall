extends Control
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const SETTINGS_PANEL = preload("res://scripts/ui/ashfall_settings_panel.gd")
const PROFILE_POINTER := "user://ashfall_current_profile.txt"
var options := OPTIONS.new()
var settings_overlay: SETTINGS_PANEL
var prepared_level: PackedScene
var current_profile := ""
@onready var enter_button: Button = $Layout/Actions/Enter
@onready var load_button: Button = $Layout/Actions/Load

func _ready() -> void:
    options.load_options(OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1" or DisplayServer.get_name()=="headless")
    options.apply_global(get_tree().root,true)
    DisplayServer.window_set_title("Ashfall")
    if FileAccess.file_exists(PROFILE_POINTER):
        current_profile = FileAccess.get_file_as_string(PROFILE_POINTER).strip_edges()
    elif FileAccess.file_exists("user://crossroads_progress_v1.0.json") or FileAccess.file_exists("user://crossroads_progress_v1.1.json"):
        current_profile = "user://crossroads_progress_v1"
    load_button.disabled = true
    enter_button.pressed.connect(_new_game)
    load_button.pressed.connect(_load_game)
    $Layout/Actions/Settings.pressed.connect(_show_settings)
    $Layout/Actions/Quit.pressed.connect(get_tree().quit)
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_request_level")

func _request_level() -> void:
    prepared_level = ResourceLoader.load(LEVEL_PATH,"PackedScene") as PackedScene
    if prepared_level == null:
        push_error("Unable to load the game scene")
        return
    enter_button.disabled = false
    load_button.disabled = current_profile.is_empty()
    if not is_instance_valid(settings_overlay):
        enter_button.grab_focus()

func _new_game() -> void:
    var prefix := "user://ashfall_game_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
    if OS.get_environment("ASHFALL_EPHEMERAL_PROFILE") != "1":
        var pointer := FileAccess.open(PROFILE_POINTER,FileAccess.WRITE)
        if pointer == null:
            push_error("Unable to create game profile")
            return
        pointer.store_string(prefix)
        pointer.close()
    current_profile = prefix
    _enter_level(prefix)

func _load_game() -> void:
    if not current_profile.is_empty():
        _enter_level(current_profile)

func _enter_level(prefix: String) -> void:
    if is_instance_valid(settings_overlay) or prepared_level == null:
        return
    enter_button.disabled = true
    load_button.disabled = true
    get_tree().set_meta("ashfall_profile_path",prefix)
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_change_level")

func _change_level() -> void:
    get_tree().set_meta("ashfall_start_at_police",true)
    var error := get_tree().change_scene_to_packed(prepared_level)
    if error != OK:
        get_tree().remove_meta("ashfall_start_at_police")
        get_tree().remove_meta("ashfall_profile_path")
        push_error("Unable to enter game: "+str(error))
        enter_button.disabled = false
        load_button.disabled = current_profile.is_empty()
    else:
        prepared_level = null

func _show_settings() -> void:
    if is_instance_valid(settings_overlay):
        return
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
    $Layout/Actions/Settings.grab_focus()

