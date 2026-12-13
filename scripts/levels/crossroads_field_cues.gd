extends Node3D
## Recorded interaction contacts plus original threat/injury/distraction cues.
## Spatial cues do not create AI hearing by themselves; gameplay emits explicit noise.
const RATE := 22050
const RECORDED := {
    "door": [preload("res://assets/audio/field_foley/door_open.ogg")],
    "door_close": [preload("res://assets/audio/field_foley/door_close_01.ogg"), preload("res://assets/audio/field_foley/door_close_03.ogg")],
    "drawer": [preload("res://assets/audio/field_foley/drawer_slide.ogg"), preload("res://assets/audio/field_foley/drawer_stop.ogg")],
    "case": [preload("res://assets/audio/field_foley/wooded_box_open.ogg")],
    "pickup": [preload("res://assets/audio/field_foley/item_pickup.ogg")],
    "switch": [preload("res://assets/audio/field_foley/switch_01.ogg"), preload("res://assets/audio/field_foley/switch_02.ogg")],
    "blocked": [preload("res://assets/audio/field_foley/blocked_latch.ogg")]
}
var next_variant: Dictionary = {}

var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer3D] = []
var next_voice := 0

func _ready() -> void:
    clips["case"] = _make("case",0.24)
    clips["door"] = _make("door",0.55)
    clips["door_close"] = clips["door"]
    clips["drawer"] = _make("drawer",0.30)
    clips["blocked"] = _make("blocked",0.13)
    clips["pickup"] = _make("pickup",0.16)
    clips["switch"] = _make("switch",0.085)
    clips["stone"] = _make("stone",0.32)
    clips["warning"] = _make("warning",0.54)
    clips["injury"] = _make("injury",0.24)
    for i in range(4):
        var voice := AudioStreamPlayer3D.new()
        voice.name = "FieldCue%d" % i
        voice.max_distance = 30.0
        voice.unit_size = 2.2
        add_child(voice)
        voices.append(voice)

func _make(kind: String,seconds: float) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    var samples := ceili(seconds*RATE)
    var bytes := PackedByteArray()
    bytes.resize(samples*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 60421+kind.hash()
    var filtered := 0.0
    for i in range(samples):
        var t := float(i)/RATE
        var raw := rng.randf_range(-1.0,1.0)
        filtered = lerpf(filtered,raw,0.08)
        var value := 0.0
        match kind:
            "case":
                value = (0.44*raw+0.18*sin(t*TAU*290.0))*exp(-t*34.0)
                if t>0.10:
                    value += 0.30*raw*exp(-(t-0.10)*42.0)
            "door":
                # Quiet dry hinge creak and a restrained latch at the end.
                value = (0.28*filtered+0.12*sin(TAU*(94.0*t+80.0*t*t)))*sin(PI*t/seconds)
                if t>0.43:
                    value += 0.15*raw*exp(-(t-0.43)*48.0)
            "drawer":
                value = (0.32*filtered+0.10*raw)*sin(PI*t/seconds)
                if t>0.23:
                    value += 0.19*raw*exp(-(t-0.23)*45.0)
            "blocked":
                value = (0.24*raw+0.15*sin(TAU*150.0*t))*exp(-t*43.0)
            "switch":
                value = (0.36*raw+0.16*sin(TAU*740.0*t))*exp(-t*80.0)
            "pickup":
                value = (0.34*filtered+0.06*raw)*sin(PI*t/seconds)*exp(-t*4.0)
            "stone":
                value = (0.32*raw+0.30*sin(t*TAU*510.0))*exp(-t*30.0)
                if t>0.13:
                    value += 0.20*raw*exp(-(t-0.13)*40.0)
            "warning":
                value = (filtered*0.75+0.14*sin(TAU*(95.0*t-23.0*t*t)))*sin(PI*t/seconds)*0.9
            "injury":
                value = (filtered*0.65+0.13*sin(t*TAU*75.0))*exp(-t*18.0)
        var envelope := minf(1.0,t*180.0)*minf(1.0,(seconds-t)*100.0)
        bytes.encode_s16(i*2,roundi(clampf(value*envelope,-1.0,1.0)*32767.0))
    stream.data = bytes
    return stream

func play_at(kind: String,at: Vector3,db: float=-12.0) -> void:
    if not clips.has(kind) or voices.is_empty():
        return
    var voice := voices[next_voice]
    next_voice = (next_voice+1)%voices.size()
    voice.stop()
    voice.global_position = at
    var choices: Array = RECORDED.get(kind,[])
    if choices.is_empty():
        voice.stream = clips[kind] as AudioStream
    else:
        var index := int(next_variant.get(kind,0))%choices.size()
        next_variant[kind] = (index+1)%choices.size()
        voice.stream = choices[index] as AudioStream
    # Preserve the requested spatial gain and existing gameplay noise rules.
    voice.volume_db = db
    voice.play()

func silence() -> void:
    for voice in voices:
        voice.stop()
        voice.stream = null

func shutdown() -> void:
    silence()
    clips.clear()
    next_variant.clear()
