extends Control
## A lightweight first frame before loading and constructing Crossroads.
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const SETTINGS_PANEL = preload("res://scripts/ui/ashfall_settings_panel.gd")
var options := OPTIONS.new()
var settings_overlay: SETTINGS_PANEL
@onready var status: Label = $Center/Stack/Status
@onready var progress: ProgressBar = $Center/Stack/Progress
@onready var enter_button: Button = $Center/Stack/Actions/Enter
@onready var version_label: Label = $Center/Stack/Version
var loading := false
var prepared_level: PackedScene
var _load_progress := PackedFloat32Array([0.0])
var _load_requested := false

func _ready() -> void:
    options.load_options(OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1" or DisplayServer.get_name()=="headless")
    options.apply_global(get_tree().root,true)
    $Center/Stack/Actions/Settings.pressed.connect(_show_settings)
    var version := str(ProjectSettings.get_setting("application/config/version"))
    version_label.text = "v"+version+"  /  INTERNAL PLAYTEST"
    DisplayServer.window_set_title("Ashfall v"+version+" | Crossroads")
    enter_button.pressed.connect(_enter_level)
    $Center/Stack/Actions/Quit.pressed.connect(get_tree().quit)
    print("ASHFALL_BUILD: ",version," project=",ProjectSettings.globalize_path("res://")," entry=",scene_file_path," level=",LEVEL_PATH)
    status.text = "Preparing Crossroads..."
    # Give the loading screen a real frame before requesting the heavy scene.
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    loading = true
    progress.value = 0.0
    status.text = "Loading Crossroads resources..."
    call_deferred("_request_level")

func _request_level() -> void:
    if not loading or not is_inside_tree():
        return
    var error := ResourceLoader.load_threaded_request(LEVEL_PATH,"PackedScene",true)
    if error != OK:
        _fail("Crossroads threaded load could not start: "+str(error))
        return
    _load_requested = true

func _process(_delta: float) -> void:
    if not loading or not _load_requested:
        return
    var status_code := ResourceLoader.load_threaded_get_status(LEVEL_PATH,_load_progress)
    progress.value = clampf(_load_progress[0]*100.0,0.0,99.0)
    if status_code == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        return
    _load_requested = false
    if status_code != ResourceLoader.THREAD_LOAD_LOADED:
        _fail("Crossroads scene could not be loaded (status "+str(status_code)+")")
        return
    prepared_level = ResourceLoader.load_threaded_get(LEVEL_PATH) as PackedScene
    loading = false
    if prepared_level == null:
        _fail("Crossroads scene returned no PackedScene")
        return
    print("ASHFALL_STARTUP_RESOURCE_LOAD: threaded status=loaded")
    status.text = "Ready. Enter the police safehouse to prepare your expedition."
    progress.value = 100.0
    enter_button.disabled = false
    if not is_instance_valid(settings_overlay):
        enter_button.grab_focus()

func _enter_level() -> void:
    if is_instance_valid(settings_overlay) or prepared_level == null or enter_button.disabled:
        return
    enter_button.disabled = true
    status.text = "Building terrain, village infrastructure and vegetation..."
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    # Defer scene mutation out of the render callback.
    call_deferred("_change_level")

func _change_level() -> void:
    print("ASHFALL_STARTUP: constructing Crossroads")
    # Normal launch uses the live station, not the isolated F6 review.
    get_tree().set_meta("ashfall_start_at_police",true)
    var error := get_tree().change_scene_to_packed(prepared_level)
    if error != OK:
        get_tree().remove_meta("ashfall_start_at_police")
        _fail("Could not enter Crossroads: "+str(error))
    else:
        # SceneTree now owns the instantiated scene. Do not retain the
        # packed scene in the outgoing intro across the deferred swap.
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
    $Center/Stack/Actions/Settings.grab_focus()

func _fail(message: String) -> void:
    loading = false
    status.text = message+"\nSee Godot Output for details."
    status.modulate = Color(1.0,0.64,0.52)
    push_error("ASHFALL_STARTUP: "+message)
