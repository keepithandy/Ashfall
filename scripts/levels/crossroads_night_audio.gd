extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## Original procedural environmental sound prototypes. These voices never
## emit field_noise or invoke threat perception. Separate RNG from footsteps.
const RATE := 22050
var rng := RandomNumberGenerator.new()
var emitters: Array[AudioStreamPlayer3D] = []
var clips: Array[AudioStreamWAV] = []
var wait := 12.0
var events_played := 0

func install(houses: Node) -> void:
    rng.randomize()
    clips.append(_clip(false))
    clips.append(_clip(true))
    for home_name in ["SouthWhiteYard","LonghouseNorthGarden","OchreOrchard","GreenWellsYard","OchreCollapsedFence","LastGreenCottage"]:
        var home := houses.get_node_or_null(home_name) as Node3D
        if home==null:
            continue
        var voice := AudioStreamPlayer3D.new()
        voice.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
        voice.name = "UnattendedHouse_"+home_name
        voice.unit_size = 2.5
        voice.max_distance = 26.0
        voice.volume_db = -23.0
        add_child(voice)
        voice.global_position = home.to_global(Vector3(0,1.9,0))
        emitters.append(voice)

func _clip(metal: bool) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    var seconds := 1.1 if metal else 1.7
    var count := ceili(seconds*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var random := RandomNumberGenerator.new()
    random.seed = 8137 if metal else 29411
    var filtered := 0.0
    for i in range(count):
        var t := float(i)/RATE
        var raw := random.randf_range(-1.0,1.0)
        filtered = lerpf(filtered,raw,0.045)
        var env := sin(PI*t/seconds)
        var value := 0.0
        if metal:
            var decay := exp(-t*5.4)
            value = (0.11*sin(TAU*391.0*t)+0.06*sin(TAU*647.0*t)+0.035*raw)*decay
        else:
            var pulse := 0.55+0.45*sin(TAU*3.2*t)
            value = (0.30*filtered+0.065*sin(TAU*(67.0*t+20.0*t*t)))*pulse*env
        var ramp := minf(1.0,t*90.0)*minf(1.0,(seconds-t)*100.0)
        data.encode_s16(i*2,roundi(clampf(value*ramp,-1.0,1.0)*32767.0))
    stream.data = data
    return stream

func advance(delta: float,listener: Vector3,inside: bool) -> void:
    wait -= delta
    if wait>0.0:
        return
    # Infrequent events with quiet gaps, limited to nearby houses.
    wait = rng.randf_range(19.0,48.0)
    var eligible: Array[AudioStreamPlayer3D] = []
    for voice in emitters:
        var distance := listener.distance_to(voice.global_position)
        if distance>=4.0 and distance<=24.0 and not voice.playing:
            eligible.append(voice)
    if eligible.is_empty() or clips.is_empty():
        return
    var chosen := eligible[rng.randi_range(0,eligible.size()-1)]
    chosen.stream = clips[rng.randi_range(0,clips.size()-1)]
    chosen.pitch_scale = rng.randf_range(0.88,1.08)
    chosen.volume_db = -29.0 if inside else -22.0
    chosen.play()
    events_played += 1

func shutdown() -> void:
    for voice in emitters:
        voice.stop()
        voice.stream = null
    clips.clear()
