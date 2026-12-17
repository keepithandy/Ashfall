extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## D06: sparse, local environmental tension. No gameplay noise signal,
## threat reference, camera effect, or player-condition modification.
const RATE := 22050
const MIN_DISTANCE := 6.0
const MAX_DISTANCE := 24.0
const MIN_QUIET := 28.0
const MAX_QUIET := 72.0
const SITE_COOLDOWN := 100.0
const RETRY_SECONDS := 5.0
const CLASSIFICATION := "cosmetic"
# Only surviving authored props. Anchor paths resolve after deferred world
# construction; absent anchors never create phantom sound sources.
const SITES := [
    {"id":"north_shelter_roof","path":"NorthBusStop","offset":Vector3(0,2.17,0),"kind":"metal"},
    {"id":"north_shelter_timber","path":"NorthBusStop","offset":Vector3(-1.5,1.15,-0.65),"kind":"timber"},
    {"id":"meeting_green_bench","path":"VillageMeetingGreen/PublicBench","offset":Vector3(0,0.55,0),"kind":"timber"}
]
var rng := RandomNumberGenerator.new()
var emitters: Array[AudioStreamPlayer3D] = []
var clips: Dictionary = {}
var sites: Array[Dictionary] = []
var wait := 18.0
var clock := 0.0
var events_played := 0
var last_site := ""
var last_kind := ""
var last_event: Dictionary = {}
var active_voice: AudioStreamPlayer3D
var active_until := 0.0
var installed := false
var run_seed := -1

func install(world: Node,seed_override: int=-1) -> void:
    if installed or not is_instance_valid(world):
        return
    installed = true
    if seed_override>=0:
        rng.seed = seed_override
    elif run_seed>=0:
        rng.seed = run_seed
    else:
        rng.randomize()
    wait = rng.randf_range(18.0,34.0)
    clips["timber"] = _clip(false)
    clips["metal"] = _clip(true)
    for spec in SITES:
        var anchor := world.get_node_or_null(NodePath(spec["path"])) as Node3D
        if anchor==null:
            continue
        var voice := AudioStreamPlayer3D.new()
        voice.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
        voice.name = "Ambient_"+str(spec["id"])
        voice.unit_size = 2.0
        voice.max_distance = MAX_DISTANCE+2.0
        voice.volume_db = -28.0
        add_child(voice)
        voice.global_position = anchor.to_global(spec["offset"])
        emitters.append(voice)
        sites.append({"id":spec["id"],"kind":spec["kind"],"anchor":weakref(anchor),"voice":voice,"next_allowed":0.0})
    print("AF03_D06_SITES: ",JSON.stringify({"count":sites.size(),"classification":CLASSIFICATION,"source":"existing_props"}))

# Reset run-local timing and history without rebuilding clips or emitters.
# A delayed install also honors the seed; no prior run cooldown can leak.
func begin_run(seed_value: int) -> void:
    _stop_voice()
    run_seed = seed_value
    rng.seed = seed_value
    wait = rng.randf_range(18.0,34.0)
    clock = 0.0
    events_played = 0
    last_site = ""
    last_kind = ""
    last_event.clear()
    for i in range(sites.size()):
        sites[i]["next_allowed"] = 0.0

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
            # Two subdued, irregular flex/rattle transients, not footsteps.
            var second := maxf(0.0,t-0.24)
            var decay := exp(-t*7.2)+ (0.30*exp(-second*10.0) if t>=0.24 else 0.0)
            value = (0.11*sin(TAU*391.0*t)+0.06*sin(TAU*647.0*t)+0.035*raw)*decay
        else:
            var pulse := 0.72+0.28*sin(TAU*1.7*t)
            value = (0.30*filtered+0.065*sin(TAU*(67.0*t+20.0*t*t)))*pulse*env
        var ramp := minf(1.0,t*90.0)*minf(1.0,(seconds-t)*100.0)
        data.encode_s16(i*2,roundi(clampf(value*ramp,-1.0,1.0)*32767.0))
    stream.data = data
    return stream

func _stop_voice() -> void:
    if is_instance_valid(active_voice):
        active_voice.stop()
        active_voice.stream = null
    active_voice = null
    active_until = 0.0

func advance(delta: float,listener: Vector3,inside: bool,eligible_field: bool=true) -> void:
    if not installed or not is_finite(delta) or delta<=0.0 or not listener.is_finite():
        return
    # Interior/recovery/modal time is deliberately quiet, not an accrued
    # backlog of cues that fires when the player resumes control.
    if inside or not eligible_field:
        _stop_voice()
        wait = maxf(wait,MIN_QUIET)
        return
    clock += delta
    if is_instance_valid(active_voice):
        if clock>=active_until or listener.distance_to(active_voice.global_position)>MAX_DISTANCE:
            _stop_voice()
        else:
            return
    wait = maxf(0.0,wait-delta)
    if wait>0.0:
        return
    var eligible: Array[int] = []
    for i in range(sites.size()):
        var site: Dictionary = sites[i]
        if site["anchor"].get_ref()==null or clock<float(site["next_allowed"]):
            continue
        var voice: AudioStreamPlayer3D = site["voice"]
        var distance := listener.distance_to(voice.global_position)
        if distance>=MIN_DISTANCE and distance<=MAX_DISTANCE:
            eligible.append(i)
    if eligible.is_empty():
        wait = RETRY_SECONDS
        return
    # Prefer a different source and material when available. Never force
    # the player to hear a cue, even at an eligible location.
    var alternatives: Array[int] = []
    for i in eligible:
        if sites[i]["id"]!=last_site and sites[i]["kind"]!=last_kind:
            alternatives.append(i)
    if alternatives.is_empty():
        for i in eligible:
            if sites[i]["id"]!=last_site:
                alternatives.append(i)
    var pool: Array[int] = alternatives if not alternatives.is_empty() else eligible
    if rng.randf()<0.25:
        wait = rng.randf_range(MIN_QUIET,MAX_QUIET)
        return
    var index := pool[rng.randi_range(0,pool.size()-1)]
    var chosen: Dictionary = sites[index]
    var voice: AudioStreamPlayer3D = chosen["voice"]
    var kind := str(chosen["kind"])
    voice.stream = clips[kind]
    voice.pitch_scale = rng.randf_range(0.93,1.06)
    voice.volume_db = rng.randf_range(-32.0,-27.0)
    voice.play()
    active_voice = voice
    active_until = clock+voice.stream.get_length()/voice.pitch_scale
    wait = rng.randf_range(MIN_QUIET,MAX_QUIET)
    chosen["next_allowed"] = clock+SITE_COOLDOWN
    sites[index] = chosen
    last_site = str(chosen["id"])
    last_kind = kind
    events_played += 1
    last_event = {"site":last_site,"kind":kind,"classification":CLASSIFICATION,"time":clock,"quiet":wait}

func shutdown() -> void:
    _stop_voice()
    for voice in emitters:
        if is_instance_valid(voice):
            voice.stop()
            voice.stream = null
            voice.queue_free()
    emitters.clear()
    sites.clear()
    clips.clear()
    last_event.clear()
    installed = false
