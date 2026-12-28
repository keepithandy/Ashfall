extends AudioStreamPlayer
## One countdown per visit to the intro or the root pause menu.
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
var starts_at_ms := 0

func _ready() -> void:
    bus = MIX.route(MIX.UI)
    get_parent().hidden.connect(cancel)
    set_process(false)

func arm(seconds: int) -> void:
    if is_processing() or playing:
        return
    # Loading Crossroads can stall frames. Count real time on the menu.
    starts_at_ms = Time.get_ticks_msec() + seconds * 1000
    set_process(true)

func cancel() -> void:
    set_process(false)
    stop()

func _process(_delta: float) -> void:
    if Time.get_ticks_msec() >= starts_at_ms:
        set_process(false)
        play()
