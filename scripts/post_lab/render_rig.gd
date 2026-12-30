extends RefCounted
## A visual override above the scene clock and player settings. No writes to options or saves.
const LOOKS = preload("res://scripts/post_lab/looks.gd")
const TABLES = preload("res://scripts/post_lab/color_tables.gd")
var tables := TABLES.new()
const DEPTH = preload("res://assets/shaders/post_depth.gdshader")
const FINISH = preload("res://assets/shaders/post_finish.gdshader")
const ASH = preload("res://assets/shaders/post_ash.gdshader")
const SCALES := [1.,.67,.85,1.,1.25,1.5,2.]
const ASPECTS := [0.,1.85,2.,2.39,4./3.]
const DEPTH_KEYS := ["ao","bounce","contact","dof","motion","mist","ssr","shafts"]
const FINISH_KEYS := ["temperature","tint","vibrance","lift","gamma","gain","shadows","highlights","shadow_tint","highlight_tint","local","meter","wood","greens","cyan","bleach","fxaa","sharp","clarity","fringe","distortion","zoom_blur","vignette","bloom","halation","streak","flare","dirt","grain","dither","fade","sepia","gate","bars","scan","chroma_bleed","tracking","dust"]
const SCENE = preload("res://scripts/levels/crossroads_scene.gd")

var world: Node3D
var viewport: Viewport
var field
var env: Environment
var sky: ShaderMaterial
var sun: DirectionalLight3D
var beam: SpotLight3D
var original := {}
var base := LOOKS.defaults()
var state := {}
var depth: ShaderMaterial
var finish: ShaderMaterial
var motes: ShaderMaterial
var quad: MeshInstance3D
var plane: ColorRect
var overlay: CanvasLayer
var flakes: MultiMeshInstance3D
var previous := Transform3D.IDENTITY
var hour := -1.
var view := 0
var active := false
var seconds := .0
var frozen := false
var _last_hour := -1.
var _survey := false
var _depth_settings := []
var _finish_settings := []

func _init(scene: Node3D) -> void:
    world = scene
    viewport = world.get_viewport()
    field = world.get_node("FieldExpedition")
    env = world.get_node("Atmosphere").environment
    sky = world.get_node("VisibleSky").material_override
    sun = world.get_node("OvercastDaylight")
    beam = world.get_node("Player/Head/Flashlight")
    original = {"exposure":env.tonemap_exposure,"tone":env.tonemap_mode,"white":env.tonemap_white,
        "fog":env.fog_density,"energy":beam.light_energy,"color":beam.light_color,
        "cone":beam.spot_angle,"range":beam.spot_range,"edge":beam.spot_angle_attenuation,
        "falloff":beam.spot_attenuation,"stars":sky.get_shader_parameter("star_strength"),
        "moon":sky.get_shader_parameter("night_moon_radius"),"ao":env.ssao_enabled,
        "radius":env.ssao_radius,"strength":env.ssao_intensity}
    previous = viewport.get_camera_3d().global_transform
    state = base.duplicate()

func _create_passes() -> void:
    depth = ShaderMaterial.new()
    depth.shader = DEPTH
    quad = MeshInstance3D.new()
    quad.name = "PostDepth"
    var mesh := QuadMesh.new()
    mesh.size = Vector2.ONE*2.
    quad.mesh = mesh
    quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    quad.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    quad.ignore_occlusion_culling = true
    quad.extra_cull_margin = 4096.
    quad.material_override = depth
    quad.hide()
    world.add_child(quad)

    finish = ShaderMaterial.new()
    finish.shader = FINISH
    overlay = CanvasLayer.new()
    overlay.layer = -20
    overlay.name = "PostFinish"
    world.add_child(overlay)
    plane = ColorRect.new()
    plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
    plane.material = finish
    plane.hide()
    overlay.add_child(plane)
    plane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    flakes = MultiMeshInstance3D.new()
    flakes.name = "PostAsh"
    var clouds := MultiMesh.new()
    clouds.transform_format = MultiMesh.TRANSFORM_3D
    clouds.mesh = QuadMesh.new()
    clouds.instance_count = 2100
    for i in clouds.instance_count:
        clouds.set_instance_transform(i,Transform3D.IDENTITY)
    flakes.multimesh = clouds
    motes = ShaderMaterial.new()
    motes.shader = ASH
    motes.render_priority = 110
    flakes.material_override = motes
    flakes.extra_cull_margin = 4096.
    flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    flakes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    flakes.hide()
    world.add_child(flakes)
    for spec in DEPTH.get_shader_uniform_list():
        if base.has(spec.name): _depth_settings.append(spec.name)
    for spec in FINISH.get_shader_uniform_list():
        if base.has(spec.name): _finish_settings.append(spec.name)

func _changed(keys: Array) -> bool:
    for key in keys:
        if not is_equal_approx(float(state[key]),float(base[key])): return true
    return false

func apply(values: Dictionary, debug_view: int, preview_time: float) -> void:
    state = values.duplicate()
    view = debug_view
    hour = preview_time
    var opts = field.options
    if opts.reduced_motion:
        for k in LOOKS.MOTION_KEYS: state[k] = 0.
    if opts.reduced_flash:
        for k in LOOKS.FLASH_KEYS: state[k] = 0.
        state.bloom = minf(.18,state.bloom)
        state.torch = minf(1.,state.torch)
        state.grain_rate = 0.
    if world.has_method("apply_verbove_style"):
        world.apply_verbove_style(state,opts.reduced_motion)
    active = view!=0 or hour>=0. or values!=base
    var depth_debug := view in [1,2,3,4,5,6,7,13]
    var native_ao: bool = view in [0,8,9,10,11,12] and state.ao_mode==1 and state.ao>0.
    env.ssao_enabled = native_ao or (original.ao and state.ao==0.)
    env.ssao_radius = state.radius if native_ao else original.radius
    env.ssao_intensity = state.ao if native_ao else original.strength
    if native_ao:
        state.ao = 0.
    var needs_depth := depth_debug or _changed(DEPTH_KEYS)
    var needs_finish: bool = view in [8,9,10,11,12] or (view==0 and (state.lut>0 or _changed(FINISH_KEYS)))
    if depth==null and (needs_depth or needs_finish or state.ash>0.):
        _create_passes()
    if depth!=null:
        quad.visible = needs_depth
        depth.render_priority = 126 if depth_debug else -126
        plane.visible = needs_finish
        flakes.visible = state.ash>0. and not depth_debug
        flakes.multimesh.visible_instance_count = roundi(state.ash*flakes.multimesh.instance_count)
        if needs_depth:
            for key in _depth_settings: depth.set_shader_parameter(key,state[key])
            depth.set_shader_parameter("debug_view",view if depth_debug else 0)
            depth.set_shader_parameter("taps",8*(state.quality+1))
        if needs_finish:
            for key in _finish_settings: finish.set_shader_parameter(key,state[key])
            var table: Texture2D = tables.load_table(state.lut) if state.lut>0 else null
            finish.set_shader_parameter("table_tex",table)
            finish.set_shader_parameter("table_size",float(table.get_height()) if table!=null else 0.)
            finish.set_shader_parameter("debug_view",view)
            finish.set_shader_parameter("aspect",ASPECTS[state.bars])
            finish.set_shader_parameter("reduced_motion",opts.reduced_motion)
            finish.set_shader_parameter("freeze",true)
    # Player settings are the baseline on every edit, including changes made while the lab is closed.
    viewport.msaa_3d = (opts.msaa if state.msaa==0 else state.msaa-1) as Viewport.MSAA
    viewport.scaling_3d_scale = opts.render_scale if state.scale==0 else SCALES[state.scale]
    env.tonemap_mode = (original.tone if state.tonemap==0 else state.tonemap-1) as Environment.ToneMapper
    env.tonemap_white = original.white*state.white
    sky.set_shader_parameter("star_strength",original.stars*state.stars)
    sky.set_shader_parameter("night_moon_radius",original.moon*state.moon/base.moon)
    beam.light_energy = original.energy*state.torch
    beam.light_color = original.color*_heat(state.torch_heat)
    beam.spot_range = original.range*state.beam_range/base.beam_range
    beam.spot_angle = original.cone*state.cone/base.cone
    beam.spot_attenuation = original.falloff*state.falloff/base.falloff
    beam.spot_angle_attenuation = original.edge*state.edge/base.edge
    _last_hour = -1.
    tick(0.)

func _heat(amount: float) -> Color:
    return Color(1.+amount*.2,1.+amount*.018,1.-amount*.31)

func effective_hour() -> float:
    return hour if hour>=0. else float(world.get("sky_hour"))

func _daylight() -> void:
    var now := effective_hour()
    _last_hour = now
    # Always derive from the authored orbit, never compound yesterday's multipliers.
    SCENE.apply_daylight(now,sky,sun,env)
    var day: float = sky.get_shader_parameter("daylight")
    if world.has_method("verbove_daylight"): world.verbove_daylight(day)
    var weight := lerpf(1.,day,state.night_blend)
    sun.light_energy *= lerpf(1.,state.sun,weight)
    sun.light_color *= _heat(state.sun_heat*weight)
    sun.light_specular *= lerpf(1.,state.specular,weight)
    env.ambient_light_energy *= lerpf(1.,state.fill,weight)
    env.fog_density = original.fog*lerpf(1.,state.fog,weight)*(.085 if _survey else 1.)
    env.fog_light_color *= _heat(-state.fog_tint*weight)
    env.tonemap_exposure = original.exposure*lerpf(1.,state.exposure,weight)
    sky.set_shader_parameter("sky_gain",lerpf(1.,state.sky,weight))
    sky.set_shader_parameter("cover_offset",state.overcast*weight)
    field.options.apply_field_brightness(env)
    if view in [0,8,9,10,11,12] and (state.contrast!=1. or state.saturation!=1.):
        env.adjustment_enabled = true
        env.adjustment_contrast *= lerpf(1.,state.contrast,weight)
        env.adjustment_saturation *= lerpf(1.,state.saturation,weight)
    if depth==null: return
    if quad.visible:
        # In GLES3 a neutral BCS pass moves tone mapping out of each material.
        # Otherwise drawing the screen copy would apply the film curve twice.
        env.adjustment_enabled = true
        depth.set_shader_parameter("scene_exposure",env.tonemap_exposure)
        depth.set_shader_parameter("key_dir",sun.global_basis.z)
        depth.set_shader_parameter("key_energy",sun.light_energy)
        depth.set_shader_parameter("sun_up",day)
        depth.set_shader_parameter("mist_color",Vector3(env.fog_light_color.r,env.fog_light_color.g,env.fog_light_color.b))
        depth.set_shader_parameter("mist",state.mist*weight*(.05 if _survey else 1.))
    if plane.visible: finish.set_shader_parameter("grade_weight",weight)
    if flakes.visible:
        motes.set_shader_parameter("intensity",sqrt(state.ash))
        motes.set_shader_parameter("daylight",day)

func tick(delta: float) -> void:
    if not frozen: seconds += delta
    var camera := viewport.get_camera_3d()
    if camera==null: return
    # The high survey cameras need a longer view through valley mist.
    var survey := camera.has_meta("verbove_survey")
    if _last_hour!=effective_hour() or survey!=_survey:
        if _survey!=survey:
            _survey=survey
            if world.has_method("verbove_shot"):world.get_node("LocalNature").survey(survey)
        _daylight()
    var pose := camera.global_transform
    if depth!=null:
        if quad.visible:
            if delta<=0. or pose.origin.distance_to(previous.origin)>2.: previous = pose
            depth.set_shader_parameter("last_from_view",Projection(previous.affine_inverse()*pose))
            depth.set_shader_parameter("seconds",seconds)
        if plane.visible: finish.set_shader_parameter("fixed_time",seconds)
        if flakes.visible: motes.set_shader_parameter("seconds",seconds*state.drift)
    previous = pose

func release() -> void:
    if is_instance_valid(viewport) and is_instance_valid(field):
        viewport.msaa_3d = field.options.msaa as Viewport.MSAA
        viewport.scaling_3d_scale = field.options.render_scale
