extends Node3D
## Reports and mechanisms follow the listener. Impacts originate on the surface.
const Specs = preload("res://scripts/firearms/specs.gd")
const Reload = preload("res://scripts/firearms/pistol_reload.gd")
const SHOTS := [preload("res://assets/audio/firearms/pistol.wav"),
    preload("res://assets/audio/firearms/double.wav"), preload("res://assets/audio/firearms/rifle.wav")]
const DRY = preload("res://assets/audio/firearms/dry.wav")
const SEAT = preload("res://assets/audio/firearms/seat.wav")
const RACK = preload("res://assets/audio/firearms/rack.wav")
const BRASS = preload("res://assets/audio/firearms/brass.wav")
const STEEL = preload("res://assets/audio/firearms/plate.wav")
const CLOTH = preload("res://assets/audio/field_foley/cloth_2.ogg")
const WOOD = preload("res://assets/audio/field_foley/wood_3.ogg")
const STEPS := [preload("res://assets/audio/field_foley/concrete_1.ogg"),
    preload("res://assets/audio/field_foley/concrete_2.ogg"), preload("res://assets/audio/field_foley/concrete_3.ogg")]
var channel := &"Master"
var _stride := 0.0
var _take := 0
var _random := RandomNumberGenerator.new()

func play(clip: AudioStream, db: float, pitch := 1.0) -> void:
    var voice := AudioStreamPlayer.new()
    voice.bus = channel
    voice.stream = clip
    voice.volume_db = db
    voice.pitch_scale = pitch * _random.randf_range(0.97, 1.03)
    add_child(voice)
    voice.finished.connect(voice.queue_free)
    voice.play()

func shot(slot: int) -> void:
    play(SHOTS[slot], -6 if slot == 1 else -7)
    if slot == 0:
        get_tree().create_timer(0.39).timeout.connect(play.bind(BRASS, -19.0, 1.0))

func pistol_reload(before: float, now: float, empty: bool) -> void:
    if before < Reload.RELEASE and now >= Reload.RELEASE:
        play(DRY, -13, 0.85)
    if before < Reload.FETCH and now >= Reload.FETCH:
        play(CLOTH, -19, 1.1)
    if before < Reload.SEAT and now >= Reload.SEAT:
        play(SEAT, -6)
    if empty and before < Reload.CLOSE and now >= Reload.CLOSE:
        play(RACK, -6, 1.2)

func impact(hit: Dictionary, distance: float) -> void:
    var plate: bool = hit.get("steel",hit.collider.has_meta("steel"))
    var voice := AudioStreamPlayer3D.new()
    voice.bus = channel
    voice.stream = STEEL if plate else WOOD
    voice.unit_size = 11.0
    voice.max_db = -7
    voice.volume_db = -9 if plate else -15
    voice.pitch_scale = _random.randf_range(0.94, 1.07) * (1.0 if plate else 1.9)
    add_child(voice)
    voice.global_position = hit.position
    voice.finished.connect(voice.queue_free)
    get_tree().create_timer(distance / 343.0, false).timeout.connect(voice.play)

func steps(travel: float, stride: float, crouched: bool) -> void:
    _stride += travel
    if _stride >= stride:
        _stride = fmod(_stride, stride)
        play(STEPS[_take], -20 if crouched else -14)
        _take = (_take + 1) % STEPS.size()


func reload_cues(slot: int, rounds: int, spent: bool, before: float, reload_t: float) -> void:
    if slot == Specs.RIFLE:
        if before < 0.07 and reload_t >= 0.07:
            play(RACK, -7, 0.78)
        if spent and before < 0.24 and reload_t >= 0.24:
            play(BRASS, -14)
        for i in 5 - rounds:
            var insert := 0.32 + 0.092 * i
            if before < insert and reload_t >= insert:
                play(SEAT, -11, 1.3)
        if before < 0.78 and reload_t >= 0.78:
            play(RACK, -7, 1.12)
    elif slot == Specs.DOUBLE:
        if before < 0.12 and reload_t >= 0.12:
            play(RACK, -10, 0.85)
        if before < 0.35 and reload_t >= 0.35:
            play(BRASS, -14, 0.68)
        for i in 2 - rounds:
            var seat := 0.53 + 0.16 * i
            if before < seat and reload_t >= seat:
                play(SEAT, -8)
        if before < 0.84 and reload_t >= 0.84:
            play(SEAT, -5, 0.65)
    else:
        pistol_reload(before, reload_t, rounds == 0)

func bolt_cues(before: float, bolt_t: float) -> void:
    if before < 0.2 and bolt_t >= 0.2:
        play(RACK, -7, 0.86)
    if before < 0.56 and bolt_t >= 0.56:
        play(BRASS, -13)
    if before < 0.81 and bolt_t >= 0.81:
        play(SEAT, -8, 0.86)
