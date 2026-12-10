extends Node3D
## Original procedural cues reused from Crossroads. Optional installed room
## recording is additive, never required for loading this independent scene.
const CUES = preload("res://scripts/levels/crossroads_field_cues.gd")
const RATE := 22050
var cues: Node3D
var vent: AudioStreamPlayer3D
var indoor: AudioStreamPlayer
var wash_water: AudioStreamPlayer3D
var kitchen_water: AudioStreamPlayer3D
var played := 0

func _ready() -> void:
    cues = CUES.new()
    add_child(cues)
    vent = AudioStreamPlayer3D.new()
    vent.name = "VentilationHum"
    vent.position = Vector3(-8.1,2.4,10.8)
    vent.max_distance = 12.0
    vent.unit_size = 2.0
    vent.volume_db = -26.0
    vent.stream = _hum()
    add_child(vent)
    vent.play()
    var water_stream := _water_loop()
    wash_water = _water_emitter("WashroomWater",Vector3(8.22,1.05,8.6),water_stream)
    kitchen_water = _water_emitter("KitchenWater",Vector3(8.22,1.05,11.1),water_stream)
    var path := "res://assets/audio/recordings/indoor.ogg"
    if ResourceLoader.exists(path):
        var stream := ResourceLoader.load(path) as AudioStreamOggVorbis
        if stream!=null:
            stream = stream.duplicate() as AudioStreamOggVorbis
            stream.loop = true
            indoor = AudioStreamPlayer.new()
            indoor.stream = stream
            indoor.volume_db = -32.0
            add_child(indoor)
            indoor.play()

func _hum() -> AudioStreamWAV:
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = RATE
    var samples := RATE*2
    var data := PackedByteArray()
    data.resize(samples*2)
    for i in range(samples):
        var t := float(i)/float(RATE)
        var value := (0.11*sin(TAU*55.0*t)+0.045*sin(TAU*110.0*t)+0.025*sin(TAU*165.0*t))*(0.87+0.13*sin(TAU*1.5*t))
        data.encode_s16(i*2,roundi(value*32767.0))
    wave.data = data
    wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wave.loop_begin = 0
    wave.loop_end = samples
    return wave

func _water_loop() -> AudioStreamWAV:
    # Original quiet running-water noise, not an imported recording.
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = RATE
    var samples := RATE*2
    var data := PackedByteArray()
    data.resize(samples*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 71384
    var filtered := 0.0
    for i in range(samples):
        var t := float(i)/float(RATE)
        var raw := rng.randf_range(-1.0,1.0)
        filtered = lerpf(filtered,raw,0.14)
        var fade := minf(1.0,minf(t,2.0-t)*120.0)
        var value := (0.09*raw+0.20*filtered)*fade
        data.encode_s16(i*2,roundi(value*32767.0))
    wave.data = data
    wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wave.loop_begin = 0
    wave.loop_end = samples
    return wave

func _water_emitter(label: String,at: Vector3,stream: AudioStreamWAV) -> AudioStreamPlayer3D:
    var emitter := AudioStreamPlayer3D.new()
    emitter.name = label
    emitter.position = at
    emitter.max_distance = 6.0
    emitter.unit_size = 1.0
    emitter.volume_db = -25.0
    emitter.stream = stream
    add_child(emitter)
    return emitter

func set_water(wash_running: bool,kitchen_running: bool) -> void:
    _set_loop(wash_water,wash_running)
    _set_loop(kitchen_water,kitchen_running)

func _set_loop(emitter: AudioStreamPlayer3D,running: bool) -> void:
    if not is_instance_valid(emitter):
        return
    if running and not emitter.playing:
        emitter.play()
    elif not running and emitter.playing:
        emitter.stop()

func set_ventilation(running: bool) -> void:
    if not is_instance_valid(vent):
        return
    if running and not vent.playing:
        vent.play()
    elif not running and vent.playing:
        vent.stop()

func play_interaction(kind: String,at: Vector3) -> void:
    if is_instance_valid(cues):
        cues.call("play_at",kind,at,-17.0)
        played += 1

func silence() -> void:
    if is_instance_valid(cues):
        cues.call("silence")
    if is_instance_valid(vent):
        vent.stop()
    if is_instance_valid(indoor):
        indoor.stop()
    set_water(false,false)

func _exit_tree() -> void:
    silence()
