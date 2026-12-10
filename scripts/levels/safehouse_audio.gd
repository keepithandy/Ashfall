extends Node3D
## Original procedural cues reused from Crossroads. Optional installed room
## recording is additive, never required for loading this independent scene.
const CUES = preload("res://scripts/levels/crossroads_field_cues.gd")
const RATE := 22050
var cues: Node3D
var vent: AudioStreamPlayer3D
var indoor: AudioStreamPlayer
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

func _exit_tree() -> void:
    silence()
