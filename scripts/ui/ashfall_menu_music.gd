extends AudioStreamPlayer
## One countdown per visit to the intro or the root pause menu.
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
const FADE_SECONDS := 0.9
var starts_at_ms := 0
var _fade: Tween
var _playback_id := 0

func _ready() -> void:
    bus = MIX.route(MIX.MUSIC)
    get_parent().hidden.connect(fade_out)
    set_process(false)

func arm(seconds: int) -> void:
    # A quick return can start a new countdown while the previous visit fades.
    if is_processing() or (playing and _fade == null):
        return
    # Loading Crossroads can stall frames. Count real time on the menu.
    starts_at_ms = Time.get_ticks_msec() + seconds * 1000
    set_process(true)

func fade_out() -> void:
    set_process(false)
    if not playing:
        return
    if _fade != null:
        await _fade.finished
        return
    if AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)):
        stop()
        return
    # Fade only this player, leaving the saved mix and menu effects alone.
    _fade = create_tween().set_ignore_time_scale(true)
    _fade.tween_property(self,"volume_linear",0.0,FADE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    await _fade.finished
    stop()
    _fade = null

func finish_for_quit() -> void:
    await fade_out()
    # stop() queues work on the mixer. Let it release the last Vorbis buffer
    # before shutdown, but never block Quit if the audio driver stops responding.
    var deadline := Time.get_ticks_msec() + 250
    while _playback_id != 0 and is_instance_id_valid(_playback_id) and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame

func _process(_delta: float) -> void:
    if Time.get_ticks_msec() >= starts_at_ms:
        set_process(false)
        volume_db = 0.0
        play()
        _playback_id = get_stream_playback().get_instance_id()
