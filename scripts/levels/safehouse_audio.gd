extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
const PLAYER_MIX = preload("res://scripts/levels/player_foley_mix.gd")
const PRESENCE = preload("res://scripts/levels/player_physical_foley.gd")
var presence: PRESENCE
## Physical cues reused from Crossroads and a shipped room recording.
## Optional review room audio can override the shipped bed.
const CUES = preload("res://scripts/levels/crossroads_field_cues.gd")
const RATE := 22050
var cues: Node3D
var vent: AudioStreamPlayer3D
var electrical: AudioStreamPlayer3D
var electrical_active := false
var indoor: AudioStreamPlayer
var wash_water: AudioStreamPlayer3D
var kitchen_water: AudioStreamPlayer3D
var played := 0
var foot: AudioStreamPlayer3D
var foot_clips: Dictionary = {}
var step_index := 0
var surface_indices: Dictionary = {}
var last_step_surface := ""
var last_step_variant := -1
var footsteps := 0
var last_position := Vector3.ZERO
var has_position := false
var walked := 0.0
var flush_clip: AudioStreamWAV
var flush_voice: AudioStreamPlayer3D
var flush_active := false
const SILENT_DB := -60.0
const FADE_RATE := 96.0
var loop_targets: Dictionary = {}
var loop_nominal: Dictionary = {}

func _ready() -> void:
    cues = CUES.new()
    add_child(cues)
    cues.call("set_room",1.0)
    vent = AudioStreamPlayer3D.new()
    vent.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    vent.name = "VentilationHum"
    vent.position = Vector3(-8.1,2.4,10.8)
    vent.max_distance = 12.0
    vent.unit_size = 2.0
    vent.volume_db = -26.0
    vent.stream = _hum()
    add_child(vent)
    electrical = AudioStreamPlayer3D.new()
    electrical.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    electrical.name = "DistributionHum"
    electrical.position = Vector3(-8.35,1.45,12.0)
    electrical.max_distance = 5.0
    electrical.unit_size = 0.9
    electrical.volume_db = -34.0
    electrical.stream = _electrical_loop()
    add_child(electrical)
    foot = AudioStreamPlayer3D.new()
    foot.name = "IndoorFootsteps"
    foot.max_distance = 9.0
    foot.unit_size = 1.4
    foot.bus = PLAYER_MIX.install_bus()
    PLAYER_MIX.set_indoor(1.0)
    add_child(foot)
    presence = PRESENCE.new()
    presence.name = "PlayerPhysicalFoley"
    add_child(presence)
    for surface in ["concrete","tile","rubber"]:
        var variants: Array[AudioStream] = []
        for variant in range(4):
            variants.append(_step_clip(surface,variant))
        foot_clips[surface] = variants
    flush_voice = AudioStreamPlayer3D.new()
    flush_voice.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    flush_voice.name = "ToiletFlush"
    flush_voice.position = Vector3(4.0,0.65,7.7)
    flush_voice.max_distance = 7.0
    flush_voice.unit_size = 1.4
    flush_voice.volume_db = -20.0
    flush_clip = _water_loop()
    flush_clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
    flush_voice.stream = flush_clip
    add_child(flush_voice)
    var water_stream := _water_loop()
    wash_water = _water_emitter("WashroomWater",Vector3(8.22,1.05,8.6),water_stream)
    kitchen_water = _water_emitter("KitchenWater",Vector3(8.22,1.05,11.1),water_stream)
    var selected := _optional_room()
    if selected==null:
        selected = preload("res://assets/audio/field_foley/room_bed.ogg")
    var loop := selected.duplicate() as AudioStreamOggVorbis
    loop.loop = true
    indoor = AudioStreamPlayer.new()
    indoor.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    indoor.stream = loop
    indoor.volume_db = -35.0
    add_child(indoor)
    indoor.play()

func bind_listener(body: CharacterBody3D) -> void:
    cues.call("bind_listener",body)

func _optional_room() -> AudioStreamOggVorbis:
    if OS.get_environment("ASHFALL_AUDIO_NO_PACK")=="1":
        return null
    var path := "res://assets/audio/recordings/indoor.ogg"
    if ResourceLoader.exists(path):
        var stream := ResourceLoader.load(path) as AudioStreamOggVorbis
        return stream
    return null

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

func _electrical_loop() -> AudioStreamWAV:
    # Restrained original transformer tone; periodic over the loop interval.
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = RATE
    var samples := RATE*2
    var data := PackedByteArray()
    data.resize(samples*2)
    for j in range(samples):
        var time := float(j)/float(RATE)
        var value := 0.055*sin(TAU*60.0*time)+0.027*sin(TAU*120.0*time)+0.012*sin(TAU*180.0*time)
        data.encode_s16(j*2,roundi(value*32767.0))
    wave.data = data
    wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wave.loop_begin = 0
    wave.loop_end = samples
    return wave

func set_power(running: bool) -> void:
    electrical_active = running
    _set_loop(electrical,running)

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
    emitter.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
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

func set_flush(running: bool) -> void:
    if running==flush_active:
        return
    flush_active = running
    _set_loop(flush_voice,running)

func _set_loop(emitter: AudioStreamPlayer3D,running: bool) -> void:
    if not is_instance_valid(emitter):
        return
    if not loop_nominal.has(emitter):
        loop_nominal[emitter] = emitter.volume_db
    loop_targets[emitter] = float(loop_nominal[emitter]) if running else SILENT_DB
    if running and not emitter.playing:
        emitter.volume_db = SILENT_DB
        emitter.play()

func _process(delta: float) -> void:
    for emitter in loop_targets:
        if not is_instance_valid(emitter) or not emitter.playing:
            continue
        var target := float(loop_targets[emitter])
        emitter.volume_db = move_toward(emitter.volume_db,target,maxf(delta,0.0)*FADE_RATE)
        if is_equal_approx(target,SILENT_DB) and is_equal_approx(emitter.volume_db,SILENT_DB):
            emitter.stop()

func set_ventilation(running: bool) -> void:
    _set_loop(vent,running)

static func surface_at(at: Vector3) -> String:
    if at.x>1.9 and at.z>7.1 and at.z<9.9:
        return "tile"
    if (absf(at.x)<1.25 and absf(at.z)<5.9) or (absf(at.x)<1.3 and absf(at.z-11.4)<1.1):
        return "rubber"
    return "concrete"

func _step_clip(surface: String,variant: int) -> AudioStreamWAV:
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = RATE
    var duration := 0.14
    var count := ceili(duration*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 9131+variant*317+surface.hash()
    var low := 0.0
    var hardness := 0.32 if surface=="tile" else (0.10 if surface=="rubber" else 0.21)
    for j in range(count):
        var time := float(j)/float(RATE)
        var raw := rng.randf_range(-1.0,1.0)
        low = lerpf(low,raw,0.16)
        var value := (0.38*low+hardness*raw+0.10*sin(TAU*(78.0+variant*6.0)*time))*exp(-time*30.0)
        var fade := minf(1.0,minf(time,duration-time)*160.0)
        data.encode_s16(j*2,roundi(clampf(value*fade,-1.0,1.0)*32767.0))
    clip.data = data
    return clip

func reset_walk() -> void:
    if is_instance_valid(presence):
        presence.reset()
    has_position = false
    walked = 0.0
    if is_instance_valid(foot):
        foot.stop()

func update_walk(at: Vector3,grounded: bool,enabled: bool,delta: float,stride_length: float=0.91,crouched: bool=false,sprinting: bool=false,stamina: float=100.0,burden: float=0.0) -> void:
    if not has_position:
        has_position = true
        last_position = at
        return
    var distance := Vector2(at.x-last_position.x,at.z-last_position.z).length()
    last_position = at
    # Teleports, modal movement and airborne frames never generate footsteps.
    if not enabled or distance>1.0 or delta<=0.0:
        presence.reset()
        walked = 0.0
        return
    presence.advance(delta,at,stamina,grounded and distance>=0.001,enabled)
    if not grounded:
        walked = 0.0
        return
    if distance<0.001:
        return
    walked += distance
    var stride := clampf(stride_length,0.4,1.5)
    if walked<stride:
        return
    walked = fmod(walked,stride)
    var variants: Array = foot_clips[surface_at(at)]
    var surface := surface_at(at)
    var variant := int(surface_indices.get(surface,0))%variants.size()
    surface_indices[surface] = (variant+1)%variants.size()
    last_step_surface = surface
    last_step_variant = variant
    foot.stream = variants[variant]
    step_index += 1
    foot.global_position = at+Vector3(0,0.08,0)
    foot.volume_db = PLAYER_MIX.step_db(surface,crouched,sprinting)
    foot.pitch_scale = PLAYER_MIX.step_pitch(crouched,sprinting)
    foot.play()
    footsteps += 1
    presence.on_step(at,crouched,sprinting,burden)

func play_landing(at: Vector3,impact: float,crouched: bool,enabled: bool) -> void:
    var variants: Array = foot_clips.get(surface_at(at),[])
    if not variants.is_empty():
        presence.on_land(at,impact,crouched,variants[0] as AudioStream,enabled)

func play_interaction(kind: String,at: Vector3) -> void:
    if is_instance_valid(cues):
        cues.call("play_at",kind,at,-17.0)
        played += 1

func silence() -> void:
    if is_instance_valid(cues):
        cues.call("silence")
    for emitter in [vent,electrical,wash_water,kitchen_water,flush_voice]:
        if is_instance_valid(emitter):
            emitter.stop()
            if loop_nominal.has(emitter):
                emitter.volume_db = float(loop_nominal[emitter])
    loop_targets.clear()
    loop_nominal.clear()
    electrical_active = false
    flush_active = false
    if is_instance_valid(indoor):
        indoor.stop()
    reset_walk()

func _exit_tree() -> void:
    silence()
    PLAYER_MIX.set_indoor(0.0)
    if is_instance_valid(cues):
        cues.call("set_room",0.0)
    if is_instance_valid(presence):
        presence.shutdown()
