extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## Presentation only. No gameplay noise signals or threat references.
const RATE := 16000
const SECONDS := 6
const CELL := 48.0
const RANGE := 46.0
const MAX_VOICES := 2
var zones: Array[Dictionary] = []
var voices: Array[AudioStreamPlayer3D] = []
var assignments: Array[int] = [-1,-1]
var loops: Array[AudioStreamWAV] = []
var creak: AudioStreamPlayer3D
var creak_clips: Array[AudioStreamWAV] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0
var wait := 18.0
var refresh := 0.0

static func build_zones(pines: Array[Vector3],broadleaf: Array[Vector3]) -> Array[Dictionary]:
    var cells: Dictionary = {}
    for species in range(2):
        var points: Array[Vector3] = pines if species==0 else broadleaf
        for at in points:
            if not at.is_finite():
                continue
            var key := Vector2i(floori(at.x/CELL),floori(at.z/CELL))
            if not cells.has(key):
                cells[key] = {"sum":Vector3.ZERO,"count":0,"pine":0}
            var cell: Dictionary = cells[key]
            cell["sum"] += at
            cell["count"] += 1
            cell["pine"] += 1 if species==0 else 0
    var result: Array[Dictionary] = []
    var keys := cells.keys()
    keys.sort_custom(func(a: Vector2i,b: Vector2i)->bool: return a.x<b.x if a.x!=b.x else a.y<b.y)
    for key in keys:
        var c: Dictionary = cells[key]
        if int(c["count"])<3:
            continue
        result.append({"at":Vector3(c["sum"])/float(c["count"])+Vector3.UP*2.0,"pine":float(c["pine"])/float(c["count"]),"count":int(c["count"])})
    return result

static func make_sound(pine: bool,one_shot: bool=false) -> AudioStreamWAV:
    var count := RATE*(2 if one_shot else SECONDS)
    var random := RandomNumberGenerator.new()
    random.seed = 813211+int(pine)*71+int(one_shot)*912
    var noise := PackedFloat32Array()
    noise.resize(count)
    for i in range(count):
        noise[i]=random.randf_range(-1.0,1.0)
    var slow := 0.0
    var mid := 0.0
    var fast := 0.0
    for i in range(count-2048,count):
        slow = lerpf(slow,noise[i],0.015)
        mid = lerpf(mid,noise[i],0.09)
        fast = lerpf(fast,noise[i],0.37)
    var data := PackedByteArray()
    data.resize(count*2)
    for i in range(count):
        slow = lerpf(slow,noise[i],0.015)
        mid = lerpf(mid,noise[i],0.09)
        fast = lerpf(fast,noise[i],0.37)
        var t := float(i)/float(RATE)
        var phase := float(i)/float(count)
        var envelope := 0.64+0.25*sin(TAU*2.0*phase)+0.11*sin(TAU*5.0*phase+0.8)
        var sample := (0.44*(mid-slow)+0.12*slow+0.10*(fast-mid))*envelope if pine else (0.26*(mid-slow)+0.32*(fast-mid))*envelope
        if one_shot:
            var edge := sin(PI*phase)*minf(1.0,t*28.0)*minf(1.0,(2.0-t)*28.0)
            var friction := 0.45+0.55*pow(absf(sin(TAU*2.7*t)),3.0)
            sample = (0.17*sin(TAU*(72.0*t+14.0*t*t))+0.07*sin(TAU*(139.0*t-9.0*t*t))+0.25*(mid-slow))*edge*friction
        data.encode_s16(i*2,roundi(clampf(sample,-0.8,0.8)*32767.0))
    var sound := AudioStreamWAV.new()
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    sound.mix_rate = RATE
    sound.data = data
    if not one_shot:
        sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
        sound.loop_end = count
    return sound

static func target_db(distance: float,inside: bool) -> float:
    if inside or distance>=RANGE:
        return -60.0
    return lerpf(-30.0,-60.0,smoothstep(5.0,RANGE,distance))

func install(pines: Array[Vector3],broadleaf: Array[Vector3]) -> void:
    if not voices.is_empty():
        return
    zones = build_zones(pines,broadleaf)
    rng.seed = 881203
    loops = [make_sound(true),make_sound(false)]
    creak_clips = [make_sound(true,true),make_sound(false,true)]
    for i in range(MAX_VOICES):
        var voice := AudioStreamPlayer3D.new()
        voice.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
        voice.name = "CanopyWind%d" % i
        voice.max_distance = RANGE
        voice.unit_size = 10.0
        voice.volume_db = -60.0
        add_child(voice)
        voices.append(voice)
    creak = AudioStreamPlayer3D.new()
    creak.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    creak.name = "WoodStress"
    creak.max_distance = 30.0
    creak.unit_size = 5.0
    creak.volume_db = -31.0
    add_child(creak)

func nearest(listener: Vector3) -> Array[int]:
    var candidates: Array[int] = []
    for i in range(zones.size()):
        if listener.distance_to(zones[i]["at"])<RANGE:
            candidates.append(i)
    candidates.sort_custom(func(a: int,b: int)->bool: return listener.distance_squared_to(zones[a]["at"])<listener.distance_squared_to(zones[b]["at"]))
    if candidates.size()>MAX_VOICES:
        candidates.resize(MAX_VOICES)
    return candidates

var _wanted: Array[int] = []
func advance(delta: float,listener: Vector3,inside: bool) -> void:
    if voices.is_empty():
        return
    clock += delta
    refresh -= delta
    if refresh<=0.0:
        refresh = 0.5
        if inside:
            _wanted.clear()
        else:
            _wanted = nearest(listener)
    if inside:
        _wanted.clear()
    for i in range(voices.size()):
        var voice := voices[i]
        var index := assignments[i]
        var active := index>=0 and index in _wanted
        var gain := target_db(listener.distance_to(voice.global_position),inside) if active else -60.0
        if active:
            gain -= 1.5*(1.0-sin(clock*0.55-voice.global_position.x*0.11))
        voice.volume_db = move_toward(voice.volume_db,gain,delta*12.0)
        if not active and voice.volume_db<=-59.9:
            voice.stop()
            assignments[i] = -1
            for candidate in _wanted:
                if candidate in assignments:
                    continue
                assignments[i] = candidate
                var zone: Dictionary = zones[candidate]
                voice.global_position = zone["at"]
                voice.stream = loops[0 if float(zone["pine"])>=0.5 else 1]
                voice.play(fposmod(float(candidate)*1.73,float(SECONDS)))
                break
    if inside and creak.playing:
        creak.stop()
    wait -= delta
    if wait<=0.0:
        wait = rng.randf_range(22.0,49.0)
        if not inside and not _wanted.is_empty() and not creak.playing:
            var zone: Dictionary = zones[_wanted[0]]
            var at: Vector3 = zone["at"]
            var distance := listener.distance_to(at)
            if distance>=5.0 and distance<26.0:
                creak.global_position = at
                creak.stream = creak_clips[0 if float(zone["pine"])>=0.5 else 1]
                creak.pitch_scale = rng.randf_range(0.91,1.08)
                creak.play()

func shutdown() -> void:
    for voice in voices:
        voice.stop()
        voice.stream = null
    if is_instance_valid(creak):
        creak.stop()
        creak.stream = null
    loops.clear()
    creak_clips.clear()
    _wanted.clear()
