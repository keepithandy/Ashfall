extends SceneTree
## Run with Godot --headless --script res://tests/dev/check_foley.gd
const LAB = preload("res://dev/labs/foley/foley.tscn")
const Foley = preload("res://dev/labs/foley/foley.gd")
const Mix = preload("res://scripts/levels/player_foley_mix.gd")
const Acoustics = preload("res://scripts/levels/field_acoustics.gd")
var failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        push_error(description)

func _key(key: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.pressed = true
    root.push_input(event)

func _run() -> void:
    var buses := AudioServer.get_bus_count()
    var master_db := AudioServer.get_bus_volume_db(0)
    var muted := AudioServer.is_bus_mute(0)
    var lab: Foley = LAB.instantiate()
    root.add_child(lab)
    await process_frame
    var bus := AudioServer.get_bus_index(lab.bus_name)
    _check(bus == buses and lab.foot.bus == lab.bus_name, "Audition bus must be private")
    _check(not lab.foot.playing and not lab.looping, "Lab must open silently")
    _check(lab.cards[0].size.y > 210 and lab.cards[0].size.x > 530, "Waveform panels must fit")
    _key(KEY_F1)
    _check(not lab.get_node("Bench/Transport").visible and lab.cards[0].is_visible_in_tree(), "Focus on waveforms")
    _key(KEY_F1)
    _check(lab.get_node("Bench/Transport").visible, "Restore controls")
    for surface in Foley.SURFACES.size():
        _key(KEY_1 + surface)
        for i in 4:
            var clip := lab.cards[0].clip
            var file := "%s_%d.ogg" % [Foley.SURFACES[surface], Foley.ORDER[i] + 1]
            _check(lab.foot.stream == clip and clip.resource_path.get_file() == file, file)
            _check(clip.get_length() > 0 and clip.get_length() <= Foley.Waveform.WINDOW, "Time axis for " + file)
            _check(Array(lab.cards[0].peaks).max() > 0.001, "Decoded envelope for " + file)
            _check(is_equal_approx(lab.foot.volume_db, Mix.step_db(Foley.SURFACES[surface], false, false)), "Gain for " + file)
            _key(KEY_E)
    _check(lab.cache.size() == 24, "All shipped takes should decode once")
    _key(KEY_Q)
    _key(KEY_C)
    _check(lab.active == 1 and lab.cards[0].clip == lab.cards[1].clip and lab.take == 3, "Matched A/B comparison")
    _key(KEY_R)
    var room := AudioServer.get_bus_effect(bus, 0) as AudioEffectReverb
    _check(is_equal_approx(room.wet, Acoustics.ROOM_WET), "Indoor reverb")
    _key(KEY_G)
    _key(KEY_D)
    _check(is_equal_approx(lab.foot.pitch_scale, Mix.step_pitch(true, false)), "Crouch pitch")
    _check(is_equal_approx(lab.foot.position.length(), 3.0), "Set distance")
    lab.cards[0].pressed.emit()
    _check(lab.active == 0 and lab.decks[0].gait == 0 and is_zero_approx(room.wet), "A restores dry walk")
    _check(is_equal_approx(lab.foot.position.length(), 1.5), "A retains its distance")
    _key(KEY_B)
    _key(KEY_G)
    _check(is_equal_approx(lab.foot.pitch_scale, Mix.step_pitch(false, true)), "Sprint pitch")
    _check(lab.intervals[1] > lab.intervals[0] and lab.intervals[0] > lab.intervals[2], "Controller cadence")
    _key(KEY_SPACE)
    lab._process(lab.countdown + 0.01)
    _check(lab.looping and lab.take == 0 and is_equal_approx(lab.countdown, lab.intervals[2] - 0.01), "Timed wrap")
    _key(KEY_SPACE)
    _check(not lab.looping and not lab.foot.playing, "Stop loop")
    _key(KEY_A)
    _key(KEY_1)
    _key(KEY_ENTER)
    _check(lab.foot.playing and not lab.looping, "Single step")
    var deadline := Time.get_ticks_msec() + 550
    while Time.get_ticks_msec() < deadline:
        await process_frame
    _check(lab.output_peak > lab.meter.min_value and lab.output_peak < 0, "Audition bus must carry a step")
    print("FOLEY_METER: %.1f dBFS" % lab.output_peak)
    _key(KEY_SPACE)
    lab.queue_free()
    await process_frame
    _check(AudioServer.get_bus_count() == buses, "Remove preview bus on exit")
    _check(is_equal_approx(master_db, AudioServer.get_bus_volume_db(0)) and muted == AudioServer.is_bus_mute(0), "Preserve Master")
    print("FOLEY_LAB: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)
