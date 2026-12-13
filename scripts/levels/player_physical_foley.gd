extends Node3D
## Presentation only. No movement, stamina or AI hearing mutations.
const MIX = preload("res://scripts/levels/player_foley_mix.gd")
const CLOTH = [preload("res://assets/audio/field_foley/cloth_1.ogg"),preload("res://assets/audio/field_foley/cloth_2.ogg"),preload("res://assets/audio/field_foley/cloth_3.ogg")]
const GEAR = [preload("res://assets/audio/field_foley/gear_1.ogg"),preload("res://assets/audio/field_foley/gear_2.ogg")]
const RATE := 22050
var cloth: AudioStreamPlayer3D
var gear: AudioStreamPlayer3D
var breath: AudioStreamPlayer3D
var landing: AudioStreamPlayer3D
var breath_clips: Array[AudioStreamWAV] = []
var step_index := 0
var cloth_index := 0
var gear_index := 0
var breath_index := 0
var breath_wait := 0.0
var recovery_left := 0.0
var cloth_events := 0
var gear_events := 0
var breath_events := 0
var landing_events := 0

func _ready() -> void:
    cloth = _voice("Clothing")
    gear = _voice("Equipment")
    breath = _voice("Exertion")
    landing = _voice("Landing")
    breath_clips = [_breath_clip(0),_breath_clip(1)]

func _voice(label: String) -> AudioStreamPlayer3D:
    var voice := AudioStreamPlayer3D.new()
    voice.name = label
    voice.bus = MIX.install_bus()
    voice.unit_size = 1.0
    voice.max_distance = 8.0
    voice.volume_db = -60.0
    add_child(voice)
    return voice

static func cloth_interval(crouched: bool,sprinting: bool) -> int:
    return 4 if crouched else (2 if sprinting else 3)

static func gear_interval(crouched: bool,sprinting: bool,burden: float) -> int:
    if crouched:
        return 0
    return 5 if sprinting else (7 if burden>=0.55 else 0)

static func breath_intensity(stamina: float) -> float:
    return clampf((35.0-stamina)/35.0,0.0,1.0)

static func landing_gain(impact: float,crouched: bool) -> float:
    return lerpf(-28.0,-21.0,clampf((impact-3.0)/8.0,0.0,1.0))-(3.0 if crouched else 0.0)

func on_step(at: Vector3,crouched: bool,sprinting: bool,burden: float) -> void:
    step_index += 1
    if step_index%cloth_interval(crouched,sprinting)==0 and not cloth.playing:
        _play(cloth,CLOTH[cloth_index%CLOTH.size()],at+Vector3.UP*0.75,-43.0 if crouched else (-34.0 if sprinting else -39.0),1.0)
        cloth_index += 1
        cloth_events += 1
    var interval := gear_interval(crouched,sprinting,burden)
    if interval>0 and step_index%interval==0 and not gear.playing:
        _play(gear,GEAR[gear_index%GEAR.size()],at+Vector3.UP*0.95,-38.0 if sprinting else -43.0,0.98)
        gear_index += 1
        gear_events += 1

func advance(delta: float,at: Vector3,stamina: float,moving: bool,enabled: bool) -> void:
    if not enabled:
        reset()
        return
    if cloth.playing:
        cloth.global_position = at+Vector3.UP*0.75
    if gear.playing:
        gear.global_position = at+Vector3.UP*0.95
    var intensity := breath_intensity(stamina)
    # No normal idle breath; only winded movement and a bounded recovery tail.
    if moving and intensity>0.0:
        recovery_left = 5.0
    else:
        recovery_left = maxf(0.0,recovery_left-delta)
    if intensity<=0.0 or recovery_left<=0.0:
        breath_wait = 0.0
        if breath.playing:
            breath.stop()
            breath.stream = null
        return
    breath.global_position = at+Vector3.UP*1.15
    breath_wait = maxf(0.0,breath_wait-delta)
    if breath_wait<=0.0 and not breath.playing and not breath_clips.is_empty():
        _play(breath,breath_clips[breath_index%breath_clips.size()],at+Vector3.UP*1.15,lerpf(-46.0,-35.0,intensity),1.0)
        breath_index += 1
        breath_events += 1
        breath_wait = lerpf(3.3,1.8,intensity)

func on_land(at: Vector3,impact: float,crouched: bool,contact: AudioStream,enabled: bool) -> void:
    if not enabled or impact<3.0 or contact==null:
        return
    _play(landing,contact,at+Vector3.UP*0.12,landing_gain(impact,crouched),lerpf(0.94,0.84,clampf((impact-3.0)/8.0,0.0,1.0)))
    landing_events += 1

func _play(voice: AudioStreamPlayer3D,clip: AudioStream,at: Vector3,db: float,pitch: float) -> void:
    voice.stop()
    voice.stream = clip
    voice.global_position = at
    voice.volume_db = db
    voice.pitch_scale = pitch
    voice.play()

static func _breath_clip(variant: int) -> AudioStreamWAV:
    # Original unvoiced airflow prototype, not a human recording.
    var seconds := 0.8+float(variant)*0.12
    var count := ceili(seconds*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 18637+variant*73
    var low := 0.0
    var mid := 0.0
    for i in range(count):
        var t := float(i)/float(count)
        var raw := rng.randf_range(-1.0,1.0)
        low = lerpf(low,raw,0.035)
        mid = lerpf(mid,raw,0.16)
        var envelope := pow(sin(PI*t),2.0)*(0.65+0.35*sin(PI*t))
        var sample := (0.45*(mid-low)+0.12*low)*envelope
        data.encode_s16(i*2,roundi(clampf(sample,-0.5,0.5)*32767.0))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = RATE
    clip.data = data
    return clip

func reset() -> void:
    step_index = 0
    breath_wait = 0.0
    recovery_left = 0.0
    for voice in [cloth,gear,breath,landing]:
        if is_instance_valid(voice):
            voice.stop()
            voice.stream = null

func shutdown() -> void:
    reset()
    breath_clips.clear()
