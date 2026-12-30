extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## Spatial river recording candidate; original procedural generator retained.
## Presentation only, never emits gameplay hearing signals.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const RATE := 22050
const SECONDS := 8
const START_DISTANCE := 44.0
const STOP_DISTANCE := 51.0
var voices: Array[AudioStreamPlayer3D] = []
var land = PROFILE.new()
const RIVER_RECORDING = preload("res://assets/audio/field_foley/river_bed.ogg")
var stream: AudioStreamOggVorbis

static func make_loop() -> AudioStreamWAV:
    # Circular filtered noise: warm the filters with the end of the same
    # deterministic noise sequence so the loop boundary is continuous.
    var count := RATE*SECONDS
    var random := RandomNumberGenerator.new()
    random.seed = 671023
    var samples := PackedFloat32Array()
    samples.resize(count)
    for i in range(count):
        samples[i] = random.randf_range(-1.0,1.0)
    var slow := 0.0
    var medium := 0.0
    var quick := 0.0
    for i in range(count-4096,count):
        slow = lerpf(slow,samples[i],0.012)
        medium = lerpf(medium,samples[i],0.085)
        quick = lerpf(quick,samples[i],0.34)
    var pcm := PackedByteArray()
    pcm.resize(count*2)
    for i in range(count):
        var t := float(i)/float(count)
        slow = lerpf(slow,samples[i],0.012)
        medium = lerpf(medium,samples[i],0.085)
        quick = lerpf(quick,samples[i],0.34)
        var pulse := 0.78+0.14*sin(TAU*3.0*t)+0.08*sin(TAU*7.0*t+0.8)
        var value := (0.54*(medium-slow)+0.24*(quick-medium)+0.10*slow)*pulse
        pcm.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
    var loop := AudioStreamWAV.new()
    loop.format = AudioStreamWAV.FORMAT_16_BITS
    loop.mix_rate = RATE
    loop.stereo = false
    loop.data = pcm
    loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
    loop.loop_begin = 0
    loop.loop_end = count
    return loop

func install() -> void:
    stream = RIVER_RECORDING.duplicate() as AudioStreamOggVorbis
    stream.loop = true
    var reach := 750 if land.has_method("refuge") else 300
    for z in range(-reach,reach+1,50):
        var station := float(z)
        var voice := AudioStreamPlayer3D.new()
        voice.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
        voice.name = "CreekReach_%d" % z
        voice.stream = stream
        voice.position = Vector3(land.creek_x(station),land.creek_water_y(station)+0.20,station)
        voice.unit_size = 7.0
        voice.max_distance = 54.0
        voice.volume_db = -60.0
        add_child(voice)
        voices.append(voice)

static func target_db(distance: float,inside: bool) -> float:
    var distance_gain := lerpf(-25.0,-57.0,smoothstep(8.0,STOP_DISTANCE,distance))
    return maxf(-60.0,distance_gain-23.0) if inside else distance_gain

func advance(delta: float,listener: Vector3,inside: bool) -> void:
    for i in range(voices.size()):
        var voice := voices[i]
        var distance := listener.distance_to(voice.global_position)
        if distance<START_DISTANCE and not voice.playing:
            # Different phase per reach without touching the footstep RNG.
            voice.play(fposmod(float(i)*1.71,maxf(0.1,stream.get_length())))
        var target := target_db(distance,inside) if distance<STOP_DISTANCE else -60.0
        voice.volume_db = move_toward(voice.volume_db,target,delta*20.0)
        if distance>=STOP_DISTANCE and voice.volume_db<=-59.9 and voice.playing:
            voice.stop()

func shutdown() -> void:
    for voice in voices:
        voice.stop()
        voice.stream = null
    stream = null
