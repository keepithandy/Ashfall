extends Control
## A lightweight first frame before loading and constructing Crossroads.
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
@onready var status: Label = $Center/Stack/Status
@onready var progress: ProgressBar = $Center/Stack/Progress
var loading := false

func _ready() -> void:
    status.text = "Preparing Crossroads..."
    # Give the loading screen a real frame before requesting the heavy scene.
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    var error := ResourceLoader.load_threaded_request(LEVEL_PATH, "PackedScene")
    if error != OK:
        _fail("Scene load request failed: "+str(error))
        return
    loading = true
    print("ASHFALL_STARTUP: loading Crossroads resources")

func _process(_delta: float) -> void:
    if not loading:
        return
    var fraction: Array = []
    var state := ResourceLoader.load_threaded_get_status(LEVEL_PATH,fraction)
    if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        if not fraction.is_empty():
            progress.value = float(fraction[0])*85.0
        return
    loading = false
    if state != ResourceLoader.THREAD_LOAD_LOADED:
        _fail("Crossroads resources failed to load: "+str(state))
        return
    var packed := ResourceLoader.load_threaded_get(LEVEL_PATH) as PackedScene
    if packed == null:
        _fail("Crossroads scene is not a PackedScene")
        return
    status.text = "Building terrain, homes and vegetation..."
    progress.value = 90.0
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    # Defer scene mutation out of the render callback.
    call_deferred("_enter_level",packed)

func _enter_level(packed: PackedScene) -> void:
    print("ASHFALL_STARTUP: constructing Crossroads")
    var error := get_tree().change_scene_to_packed(packed)
    if error != OK:
        _fail("Could not enter Crossroads: "+str(error))

func _fail(message: String) -> void:
    loading = false
    status.text = message+"\nSee Godot Output for details."
    status.modulate = Color(1.0,0.64,0.52)
    push_error("ASHFALL_STARTUP: "+message)
