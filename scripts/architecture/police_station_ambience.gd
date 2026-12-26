extends Node3D
## Original quiet procedural sound, spatialized at the building. No AI
## hearing events or dependency on downloaded recordings.
const RATE := 22050
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
const CHIMES = preload("res://assets/audio/station/rear_chimes.ogg")
var chimes: AudioStreamPlayer3D
var hum: AudioStreamPlayer3D
var creak: AudioStreamPlayer3D
var elapsed := 0.0
var powered := true
var lamps: Array[OmniLight3D] = []

func _ready() -> void:
    for child in get_parent().get_children():
        if child is OmniLight3D and str(child.name).ends_with("TaskLight"):
            lamps.append(child)
    hum = _voice("ElectricalHum",Vector3(4.1,2.62,-3.15),-37.0,7.0,_clip(true))
    creak = _voice("BuildingCreak",Vector3(-4.0,2.72,-2.0),-32.0,9.0,_clip(false))
    hum.play()
    chimes = AudioStreamPlayer3D.new()
    chimes.name = "Ringing"
    chimes.bus = MIX.route(MIX.WORLD)
    chimes.stream = CHIMES.duplicate()
    chimes.stream.loop = true
    chimes.unit_size = 2.0
    chimes.max_distance = 10.0
    chimes.volume_db = -13.0
    $RearWindChimes.add_child(chimes)
    chimes.play()

func _voice(node_name: String,at: Vector3,volume: float,distance: float,clip: AudioStreamWAV) -> AudioStreamPlayer3D:
    var voice := AudioStreamPlayer3D.new()
    voice.name = node_name
    voice.position = at
    voice.volume_db = volume
    voice.max_distance = distance
    voice.unit_size = 1.0
    voice.stream = clip
    add_child(voice)
    return voice

func _clip(looping: bool) -> AudioStreamWAV:
    var seconds := 2.0 if looping else 0.85
    var samples := int(seconds*RATE)
    var bytes := PackedByteArray()
    bytes.resize(samples*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 42197
    var low := 0.0
    for i in range(samples):
        var t := float(i)/float(RATE)
        low = lerpf(low,rng.randf_range(-1.0,1.0),0.065)
        var value := 0.045*sin(TAU*60.0*t)+0.018*sin(TAU*120.0*t)
        if not looping:
            value = (0.17*low+0.085*sin(TAU*(82.0*t-24.0*t*t)))*sin(PI*t/seconds)*minf(1.0,(seconds-t)*30.0)
        bytes.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.data = bytes
    if looping:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = samples
    return stream

func _process(delta: float) -> void:
    powered = false
    for lamp in lamps:
        if lamp.visible:
            powered = true
            break
    if powered and not hum.playing:
        hum.volume_db = -60.0
        hum.play()
    if hum.playing:
        hum.volume_db = move_toward(hum.volume_db,-37.0 if powered else -60.0,maxf(delta,0.0)*40.0)
        if not powered and is_equal_approx(hum.volume_db,-60.0):
            hum.stop()
    elapsed += delta
    if elapsed>=17.0:
        elapsed = fmod(elapsed,17.0)
        creak.play()

func _exit_tree() -> void:
    if is_instance_valid(chimes):
        chimes.stop()
    if is_instance_valid(hum):
        hum.stop()
    if is_instance_valid(creak):
        creak.stop()
