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
const DEPTH_KEYS := ["ao","bounce","contact","dof","motion","mist","ssr","shafts","vb_cloud_shadow"]
const FINISH_KEYS := ["temperature","tint","vibrance","lift","gamma","gain","shadows","highlights","shadow_tint","highlight_tint","local","meter","wood","greens","cyan","bleach","fxaa","sharp","clarity","fringe","distortion","zoom_blur","vignette","bloom","halation","streak","flare","dirt","grain","dither","fade","sepia","gate","bars","scan","chroma_bleed","tracking","dust"]
const SCENE = preload("res://scripts/levels/crossroads_scene.gd")

var world: Node3D
var weather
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
var _cloud_seconds := .0
var frozen := false
var _last_hour := -1.
var _survey := false
var _full_map := false
var fog_center := Vector3.INF
var fog_slope := Vector2.ZERO
var _depth_settings := []
var _finish_settings := []

func _init(scene: Node3D) -> void:
    world = scene
    weather = scene.get_node_or_null("VerboveWeather")
    viewport = world.get_viewport()
    field = world.get_node("FieldExpedition")
    env = world.get_node("Atmosphere").environment
    sky = world.get_node("VisibleSky").material_override
    sky.set_shader_parameter("village_sky",weather!=null)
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

# The anchor belongs to this session. Changing views or bypassing a look
# must not drag the bank along with the camera.
func place_fog() -> void:
    var camera: Camera3D = field.camera
    var forward := -camera.global_basis.z
    forward.y = 0.
    var point := camera.global_position + forward.normalized() * 12.
    var land = world.land
    var x := point.x
    var z := point.z
    fog_center = Vector3(x,land.surface_height_at(x,z),z)
    # Approximate the local grade over the footprint, sampled only at placement.
    fog_slope = Vector2(
        land.surface_height_at(x+5.,z) - land.surface_height_at(x-5.,z),
        land.surface_height_at(x,z+5.) - land.surface_height_at(x,z-5.)
    ) / 10.

func apply(values: Dictionary, debug_view: int, preview_time: float) -> void:
    state = values.duplicate()
    view = debug_view
    hour = preview_time
    var opts = field.options
    if not opts.god_rays:
        state.shafts = 0.
    if opts.reduced_motion:
        for k in LOOKS.MOTION_KEYS: state[k] = 0.
    if opts.reduced_flash:
        for k in LOOKS.FLASH_KEYS: state[k] = 0.
        state.bloom = minf(.18,state.bloom)
        state.torch = minf(1.,state.torch)
        state.grain_rate = 0.
    if world.has_method("apply_verbove_style"):
        world.apply_verbove_style(state,opts.reduced_motion)
    else:
        state.vb_cloud_shadow = 0.
    active = view!=0 or hour>=0. or values!=base
    var depth_debug := view in [1,2,3,4,5,6,7,13]
    var native_ao: bool = view in [0,8,9,10,11,12] and state.ao_mode==1 and state.ao>0.
    env.ssao_enabled = native_ao or (original.ao and state.ao==0.)
    env.ssao_radius = state.radius if native_ao else original.radius
    env.ssao_intensity = state.ao if native_ao else original.strength
    if native_ao:
        state.ao = 0.
    var fog_density: float = state.vb_local_fog if world.has_method("apply_verbove_style") else 0.
    if fog_density > 0. and not fog_center.is_finite():
        place_fog()
    var needs_depth := depth_debug or _changed(DEPTH_KEYS) or fog_density > 0.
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
            if state.vb_cloud_shadow > 0. or state.shafts > 0.:
                depth.set_shader_parameter("cloud_speed",sky.get_shader_parameter("cloud_speed"))
                depth.set_shader_parameter("cloud_phase",sky.get_shader_parameter("cloud_phase"))
            depth.set_shader_parameter("bank_density",fog_density)
            if fog_density > 0.:
                depth.set_shader_parameter("bank_center",fog_center)
                depth.set_shader_parameter("bank_slope",fog_slope)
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
    opts.apply_scene_resolution(world.get_window(),opts.render_scale if state.scale==0 else SCALES[state.scale])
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
    # The visible disc, its cloud mask and the fog's shadow map must agree.
    # Keep Verbove's cloud cover continuous when the night grade fades in.
    var cover: float = state.overcast if weather else state.overcast*weight
    sky.set_shader_parameter("cover_offset",cover)
    var solar: Vector3 = sky.get_shader_parameter("sun_direction")
    var moonlit: bool = weather!=null and solar.y<0.
    var source: Vector3 = sky.get_shader_parameter("moon_direction") if moonlit else solar
    if weather: weather.apply_light(self,solar.y,source)
    if _full_map: env.fog_density = 0.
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
        depth.set_shader_parameter("fog_light_dir",source)
        var tint := sun.light_color
        var direct := sun.light_energy if source.y > 0. else 0.
        var energy := Vector3(tint.r,tint.g,tint.b)*direct
        depth.set_shader_parameter("bank_sun",Vector3.ZERO if moonlit else energy)
        depth.set_shader_parameter("bank_moon",energy if moonlit else Vector3.ZERO)
        var shade: float = state.vb_cloud_shadow*smoothstep(0.,.7,direct)*smoothstep(-.55,-.15,cover)
        depth.set_shader_parameter("cloud_strength",shade)
        depth.set_shader_parameter("cloud_cover",cover)
        depth.set_shader_parameter("cloud_fog_density",env.fog_density if env.fog_enabled else 0.)
        depth.set_shader_parameter("mist_color",Vector3(env.fog_light_color.r,env.fog_light_color.g,env.fog_light_color.b))
        depth.set_shader_parameter("mist",0. if _full_map else state.mist*(1. if weather else weight)*(.05 if _survey else 1.))
    if plane.visible: finish.set_shader_parameter("grade_weight",weight)
    if flakes.visible:
        if not weather: motes.set_shader_parameter("intensity",sqrt(state.ash))
        motes.set_shader_parameter("daylight",day)

# Preview swaps in its own SpotLight3D. Follow whichever light is active,
# including the hand sway and aim lag applied after the camera moves.
func _fog_beam() -> void:
    var lit := beam.is_visible_in_tree() and beam.light_energy > 0. and beam.light_cull_mask != 0
    depth.set_shader_parameter("lamp_range",beam.spot_range if lit else 0.)
    if not lit: return
    var tint := beam.light_color
    var strength := beam.light_energy * (.033 if field.options.reduced_flash else .052)
    depth.set_shader_parameter("lamp_light",Vector3(tint.r,tint.g,tint.b)*strength)
    depth.set_shader_parameter("lamp_origin",beam.global_position)
    depth.set_shader_parameter("lamp_axis",-beam.global_basis.z.normalized())
    depth.set_shader_parameter("lamp_cos",cos(deg_to_rad(beam.spot_angle)))
    depth.set_shader_parameter("lamp_edge",beam.spot_angle_attenuation)
    depth.set_shader_parameter("lamp_falloff",beam.spot_attenuation)

func tick(delta: float) -> void:
    if not frozen:
        seconds += delta
        # Changing Drift speed should never move a shadow to a different field.
        _cloud_seconds += delta*state.drift
    var camera := viewport.get_camera_3d()
    if camera==null: return
    # The high survey cameras need a longer view through valley mist.
    var survey := camera.has_meta("verbove_survey")
    var full_map := bool(camera.get_meta("full_map",false))
    var range_changed := survey!=_survey or full_map!=_full_map
    if _last_hour!=effective_hour() or range_changed or weather!=null:
        if range_changed:
            _full_map=full_map
            _survey=survey
            if world.has_method("verbove_shot"):world.get_node("LocalNature").survey(survey,full_map)
        _daylight()
    var pose := camera.global_transform
    if depth!=null:
        if quad.visible:
            if delta<=0. or pose.origin.distance_to(previous.origin)>2.: previous = pose
            depth.set_shader_parameter("last_from_view",Projection(previous.affine_inverse()*pose))
            depth.set_shader_parameter("seconds",seconds)
            if state.vb_cloud_shadow > 0.:
                depth.set_shader_parameter("cloud_seconds",_cloud_seconds)
            if state.vb_local_fog > 0. or (weather and (weather.front.rain>.0 or weather.ground_fog.x>.0)):
                _fog_beam()
        if plane.visible: finish.set_shader_parameter("fixed_time",seconds)
        if flakes.visible: motes.set_shader_parameter("seconds",seconds*state.drift)
    previous = pose

func release() -> void:
    if is_instance_valid(viewport) and is_instance_valid(field):
        viewport.msaa_3d = field.options.msaa as Viewport.MSAA
        field.options.apply_scene_resolution(world.get_window())
