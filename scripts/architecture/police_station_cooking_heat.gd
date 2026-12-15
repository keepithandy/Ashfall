extends Node3D
## Original visual and audio synthesis for Ashfall; no downloaded samples.
## Bounded reusable meshes sampled from the accepted recipe clock. No stock,
## AI noise events, independent simulation timer or particle emitter.
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
const RATE := 22050
const WISP_COUNT := 6
const BUBBLE_COUNT := 8
var wisps: Array[MeshInstance3D] = []
var bubbles: Array[MeshInstance3D] = []
var simmer: AudioStreamPlayer3D
var cue: AudioStreamPlayer3D
var clips: Dictionary = {}
var heat_level := 0.0
var last_cue := ""
var water_only := false
var active := false
var reduced_motion := false

func _ready() -> void:
    var gradient := Gradient.new()
    gradient.set_color(0,Color(0.83,0.86,0.85,1.0))
    gradient.set_color(1,Color(0.83,0.86,0.85,0.0))
    gradient.add_point(0.48,Color(0.83,0.86,0.85,0.35))
    var texture := GradientTexture2D.new()
    texture.width = 32
    texture.height = 32
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5,0.5)
    texture.fill_to = Vector2(1.0,0.5)
    var quad := QuadMesh.new()
    quad.size = Vector2(0.10,0.17)
    for i in range(WISP_COUNT):
        var mat := StandardMaterial3D.new()
        mat.albedo_texture = texture
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color = Color(0.42,0.44,0.43,0.0)
        var wisp := MeshInstance3D.new()
        wisp.name = "SteamWisp%d" % i
        wisp.mesh = quad
        wisp.material_override = mat
        wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(wisp)
        wisps.append(wisp)
    var sphere := SphereMesh.new()
    sphere.radius = 0.007
    sphere.height = 0.014
    sphere.radial_segments = 12
    sphere.rings = 6
    var foam := StandardMaterial3D.new()
    foam.albedo_color = Color(0.62,0.57,0.47)
    foam.roughness = 0.35
    for i in range(BUBBLE_COUNT):
        var bubble := MeshInstance3D.new()
        bubble.name = "SurfaceBubble%d" % i
        bubble.mesh = sphere
        bubble.material_override = foam
        bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(bubble)
        bubbles.append(bubble)
    simmer = _voice("SimmerLoop",-27.0,4.0)
    cue = _voice("CookwareCue",-24.0,3.5)
    stop_job()

func _voice(node_name: String,gain: float,distance: float) -> AudioStreamPlayer3D:
    var voice := AudioStreamPlayer3D.new()
    voice.name = node_name
    voice.volume_db = gain
    voice.max_distance = distance
    voice.unit_size = 0.7
    voice.bus = MIX.route(MIX.INTERACTIONS)
    # Local electrical appliance; roll off distant high frequencies naturally.
    voice.attenuation_filter_cutoff_hz = 6500.0
    voice.attenuation_filter_db = -12.0
    add_child(voice)
    return voice

func begin_job(is_water: bool) -> void:
    stop_job()
    active = true
    water_only = is_water
    var foam := bubbles[0].material_override as StandardMaterial3D
    foam.albedo_color = Color(0.67,0.74,0.73) if water_only else Color(0.62,0.57,0.47)
    _play_cue("start")

func sample_heat(elapsed: float,left: float,surface_y: float) -> void:
    if not active:
        return
    heat_level = smoothstep(2.8,5.5,elapsed)*smoothstep(0.25,1.8,left)
    for i in range(wisps.size()):
        var wisp := wisps[i]
        var age := fposmod(elapsed*0.48+float(i)/float(WISP_COUNT),1.0)
        var alpha := sin(PI*age)*heat_level*(0.12 if water_only else 0.08)
        wisp.visible = not reduced_motion and alpha>0.002
        wisp.position = Vector3(0.043*sin(float(i)*2.4+age*1.7)+0.023*age,surface_y+0.025+0.25*age,0.036*cos(float(i)*2.4))
        wisp.scale = Vector3.ONE*lerpf(0.48,1.25,age)
        (wisp.material_override as StandardMaterial3D).albedo_color.a = alpha
    for i in range(bubbles.size()):
        var bubble := bubbles[i]
        var phase := fposmod(elapsed*(1.6 if water_only else 0.95)+float(i)*0.381,1.0)
        var pulse := sin(PI*phase)*heat_level
        bubble.visible = not reduced_motion and pulse>0.06
        var angle := float(i)*2.39996
        var radius := 0.018+0.045*float(i%4)/3.0
        bubble.position = Vector3(cos(angle)*radius,surface_y-0.003+0.004*pulse,sin(angle)*radius)
        bubble.scale = Vector3(1.0,0.60,1.0)*maxf(0.05,pulse)
    if heat_level>0.03:
        if not simmer.playing:
            simmer.stream = _clip("boil" if water_only else "simmer")
            simmer.play()
        simmer.volume_db = lerpf(-45.0,-25.0 if water_only else -28.0,heat_level)
    elif simmer.playing:
        simmer.stop()

func stop_job() -> void:
    active = false
    heat_level = 0.0
    last_cue = ""
    for wisp in wisps:
        wisp.hide()
    for bubble in bubbles:
        bubble.hide()
    if is_instance_valid(simmer):
        simmer.stop()
    if is_instance_valid(cue):
        cue.stop()

# Called only after the real crafting transaction reports success.
func complete_job() -> void:
    stop_job()
    _play_cue("complete")

func _play_cue(kind: String) -> void:
    last_cue = kind
    cue.stream = _clip(kind)
    cue.play()

func _clip(kind: String) -> AudioStreamWAV:
    if clips.has(kind):
        return clips[kind] as AudioStreamWAV
    var looping := kind in ["boil","simmer"]
    var seconds := 2.0 if looping else 0.32
    var count := int(seconds*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 28143 if kind=="boil" else (20173 if kind=="simmer" else 77111)
    var low := 0.0
    for i in range(count):
        var t := float(i)/float(RATE)
        var raw := rng.randf_range(-1.0,1.0)
        low = lerpf(low,raw,0.095)
        var value := 0.0
        if looping:
            var rate := 9.0 if kind=="boil" else 4.5
            var pulse := pow(absf(sin(TAU*rate*t+0.55*sin(TAU*1.5*t))),4.0)
            var texture := low*0.27+(raw-low)*0.035
            var bubbling := sin(TAU*(145.0*t+0.42*sin(TAU*rate*t)))*0.07*pulse
            # Fade noise at the loop boundary; periodic 50 Hz electrical hum
            # remains continuous. No gas-flame sound on an electric plate.
            var seam := minf(1.0,minf(t,seconds-t)*30.0)
            value = (texture*(0.48+0.52*pulse)+bubbling)*seam+0.022*sin(TAU*50.0*t)
        else:
            var frequency := 450.0 if kind=="start" else 620.0
            value = (0.19*sin(TAU*frequency*t)+0.09*sin(TAU*frequency*1.61*t)+0.045*raw)*exp(-t*22.0)
            value *= minf(1.0,t*450.0)*minf(1.0,(seconds-t)*100.0)
        data.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.data = data
    if looping:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = count
    clips[kind] = stream
    return stream

func _exit_tree() -> void:
    stop_job()
