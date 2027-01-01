extends Node3D
## Installed only in Verbove. Simulation runs on the field clock. The render
## rig applies our lighting after calculating the current time of day and look.
const Front = preload("res://scripts/verbove/weather/front.gd")
const Rain = preload("res://scripts/verbove/weather/rainfall.gd")
const Soundscape = preload("res://scripts/verbove/weather/storm_audio.gd")
const GroveShader = preload("res://assets/shaders/verbove_groves.gdshader")
const SunVolume = preload("res://scripts/verbove/weather/sun_volume.gd")
var _volume:SunVolume
var front:Front
var rain:=Rain.new()
var mix:=Soundscape.new()
var shelter:=0.
var ground_fog:=Vector2.ZERO
var preview:=false
var _world
var _field
var _audio
var _ground: ShaderMaterial
var _river: ShaderMaterial
var _meadow: ShaderMaterial
var _groves: Array[ShaderMaterial]=[]
var _glass:=ShaderMaterial.new()
var _windows: Array[MeshInstance3D]=[]
var _depth: ShaderMaterial
var _beam: SpotLight3D
var _status:=Label.new()
var _hint_time:=0.
var _lab_lightning:=false
var _active:=false

func _ready() -> void:
    _world=get_parent()
    front=_world.weather_front
    _field=_world.get_node("FieldExpedition")
    _audio=_world.get_node("EnvironmentalAudio")
    _beam=_world.get_node("Player/Head/Flashlight")
    _ground=_world.get_node("Terrain").get_child(0).get_node("Soil").mesh.surface_get_material(0)
    _river=_world.get_node("River").get_child(0).mesh.surface_get_material(0)
    _meadow=_world.get_node("AshfallGrassCoverage").material
    for sector in _world.get_node("LocalNature").get_children():
        for tree in sector.get_children():
            if tree is MultiMeshInstance3D:
                var m:=tree.material_override as ShaderMaterial
                if m and m.shader==GroveShader and not _groves.has(m):_groves.append(m)
    _glass.shader=preload("res://assets/shaders/verbove/window_rain.gdshader")
    _glass.render_priority=24
    for district in ["Houses","VillageDestinations"]:
        for building in _world.get_node(district).get_children():
            for part in building.get_children():
                if part is MeshInstance3D and str(part.name).ends_with("Glass") and not part.material_overlay:
                    if not str(part.name).begins_with("Household"):_windows.append(part)
    rain.name="Rainfall"
    add_child(rain)
    rain.install(_world)
    for mat in [_ground,_river]:mat.set_shader_parameter("rain_cover",rain.cover_texture)
    mix.name="WeatherAudio"
    add_child(mix)
    front.discharge.connect(func(at:Vector3,_distance:float):mix.thunder(at,front.rolls.back()))
    preview=OS.get_cmdline_user_args().has("--verbove-storm")
    if preview:
        var ui:=CanvasLayer.new()
        ui.layer=3
        add_child(ui)
        ui.add_child(_status)
        _status.position=Vector2(24,22)
        _status.mouse_filter=Control.MOUSE_FILTER_IGNORE
        _status.add_theme_color_override("font_shadow_color",Color.BLACK)
        _status.add_theme_constant_override("shadow_outline_size",4)
        _status.add_theme_font_size_override("font_size",15)
        _hint_time=9.
    else:
        _status.free()
        set_process_input(false)

func _input(event:InputEvent) -> void:
    if not preview or not event is InputEventKey or not event.pressed or event.echo:return
    if not _field.ready_for_play or not _field.open_view.is_empty() or get_tree().paused:return
    match event.keycode:
        KEY_F5:front.change(Front.Mode.DRY)
        KEY_F6:
            match front.mode:
                Front.Mode.RAIN:front.change(Front.Mode.HEAVY)
                Front.Mode.HEAVY:front.change(Front.Mode.LIGHT)
                _:front.change(Front.Mode.RAIN)
        KEY_F7:front.change(Front.Mode.STORM)
        KEY_F8:front.change(front.mode,3.,true)
        KEY_F10:_lab_lightning=true
        _ :return
    _hint_time=4.
    get_viewport().set_input_as_handled()

func advance(delta:float) -> void:
    var camera:=get_viewport().get_camera_3d()
    if not camera:return
    var dt:=delta if _field.field_time_active() else 0.
    var eye:=camera.global_position
    var opts=_field.options
    mix.pause_thunder(dt<=0.)
    if _lab_lightning:
        if front.mode==Front.Mode.STORM and front.can_test_strike():
            front.strike(eye,-camera.global_basis.z,540.,not opts.reduced_flash)
        _lab_lightning=false
    if preview:
        _hint_time-=dt
        _status.visible=_hint_time>0. and _field.open_view.is_empty()
        if _status.visible:
            _status.position.y=58. if opts.hud_captions else 22.
            _status.text="VERBOVE    /    %s    %s\nF5  Clear     F6  Cycle rain     F7  Storm     F8  Auto     F10  Lightning + thunder"%[
                ["Clear","Steady rain","Thunderstorm","Light rain","Heavy rain"][front.mode],"Auto" if front.automatic else "Manual"]
            _status.text+="\nOpen ground    /    Sight range %d%%     Footstep range %d%%"%[
                roundi(100.*(1.-front.sight_loss*(1.-front.lightning))),roundi(100.*(1.-front.footstep_mask))]
    shelter=move_toward(shelter,Rain.shelter(eye),dt*1.85)
    if not _active and front.state.x<=.0:return
    # A forced clear must still advance the final ballistic drops and audio fade.
    _active=front.state.x>.0 or front.film>.0 or front.thunder_due>=0. or rain.settling() or mix.gutter.playing
    for pane in _windows:
        var near:=eye.distance_squared_to(pane.global_position)<26.*26.
        var visible_glass:Material=_glass if near and front.film>.01 else null
        if pane.material_overlay!=visible_glass:pane.material_overlay=visible_glass
    var day:float=_world._visible_sky.get_shader_parameter("daylight")
    var light:=.092+day*(.96-.14*front.state.x)+front.flash*.67
    var wind:=front.wind*(.32 if opts.reduced_motion else 1.)
    rain.update_rain(dt,eye,front.rain,front.film,wind,light,front.flash,_beam,opts.reduced_motion)
    if rain.footfall(_audio,front.film,front.seconds,opts.reduced_motion):
        mix.wet_step(_audio.FIELD_FOLEY.shallow_water,rain.step_gain)
    mix.update_mix(dt,front.rain,front.film,front.gust,shelter,rain.nearest_drip)

func _surface(material:ShaderMaterial, amount:float) -> void:
    material.set_shader_parameter("film",front.film)
    material.set_shader_parameter("shower",amount)
    material.set_shader_parameter("rain_clock",front.seconds)
    var still:bool=_field.options.reduced_motion
    material.set_shader_parameter("left_wake",Vector4.ZERO if still else rain.left_wake)
    material.set_shader_parameter("right_wake",Vector4.ZERO if still else rain.right_wake)

func apply_light(rig,sun_y:float,source:Vector3) -> void:
    var opts=_field.options
    var state:Dictionary=rig.state
    var sky:ShaderMaterial=rig.sky
    var sun:DirectionalLight3D=rig.sun
    var env:Environment=rig.env
    var day:float=sky.get_shader_parameter("daylight")
    var cloud:=front.state.x
    var rain_rate:=front.rain
    var flash:=front.flash if not opts.reduced_flash else 0.
    var damp:=front.film
    var wind:=Vector2.ZERO if opts.reduced_motion else front.wind
    var animation:=0. if opts.reduced_motion else rain_rate
    var dusk:float=sky.get_shader_parameter("twilight")
    _glass.set_shader_parameter("beads",damp)
    _glass.set_shader_parameter("slide",0. if opts.reduced_motion else front.seconds)
    _glass.set_shader_parameter("wind",wind)
    _glass.set_shader_parameter("daylight",.09+.85*day+flash)
    var thunder:=smoothstep(.69,1.,cloud)
    var daylight_haze:=Color(.445,.513,.571).lerp(Color(.235,.277,.331),thunder)
    var horizon:=Color(.045,.053,.073).lerp(daylight_haze,day)+Color(.08,.04,.018,0.)*dusk*(1.-thunder)
    var sun_open:=1.-smoothstep(.10,.60,cloud)
    sun.light_energy*=sun_open
    # The moon is the same shadow-casting key. A little sky bounce keeps
    # the fog readable as twilight falls away, gated by the actual deck.
    var moonrise:=smoothstep(.0,.14,-sun_y)
    var moon_fill:=sun_open*moonrise
    sun.light_energy*=1.+.75*moonrise
    # Keep the moving reflection on the river below the disc's luminance.
    sun.light_specular*=1.-.86*moonrise
    env.fog_light_color+=Color(.088,.120,.168,0.)*moon_fill
    env.ambient_light_energy+=.024*moon_fill
    if rig.finish:
        rig.finish.set_shader_parameter("flare",state.flare*sun_open)
        rig.finish.set_shader_parameter("streak",state.streak*sun_open)
    sun.light_color=sun.light_color.lerp(Color(.76,.83,.94),cloud*.77)
    # Briefly aim the shadow light from the discharge. The rig restores the
    # solar orbit every frame, including the first frame after the flash.
    if flash>.02:
        sun.global_basis=Basis.looking_at(-(front.bearing+Vector3.UP*.65).normalized(),Vector3.UP)
        sun.light_color=Color(.81,.87,1.)
        sun.light_energy+=flash*1.42
    env.ambient_light_energy=env.ambient_light_energy*(1.-.16*cloud)+flash*(.27+.21*day)+cloud*(1.-day)*.02
    env.ambient_light_color=env.ambient_light_color.lerp(Color(.79,.85,.94),cloud*.63)
    env.fog_density+=(.0017*front.state.y+.0049*rain_rate)*(.06 if rig._survey else 1.-.76*shelter)
    env.fog_light_color=env.fog_light_color.lerp(horizon,cloud)+Color(.27,.33,.41,0.)*flash
    sky.set_shader_parameter("storm_cover",cloud)
    sky.set_shader_parameter("storm_phase",front.phase if not opts.reduced_motion else Vector2.ZERO)
    sky.set_shader_parameter("storm_horizon",Vector3(horizon.r,horizon.g,horizon.b))
    sky.set_shader_parameter("storm_flash",flash)
    sky.set_shader_parameter("strike_direction",front.bearing)
    sky.set_shader_parameter("strike_seed",front.bolt_seed)
    sky.set_shader_parameter("strike_channel",front.channel)
    if rig.motes:
        rig.motes.set_shader_parameter("intensity",sqrt(state.ash)*(1.-cloud))
    if rig.depth:
        if _depth!=rig.depth:
            if _volume:
                _volume.queue_free()
                _volume=null
            _depth=rig.depth
            _depth.set_shader_parameter("village_fog",true)
            _depth.set_shader_parameter("rain_cover",rain.cover_texture)
            _depth.set_shader_parameter("wet_routes",_ground.get_shader_parameter("street_field"))
            _depth.set_shader_parameter("wet_ground",_meadow.get_shader_parameter("ground"))
        # Both discs follow the sky. Never aim a volume from the lightning key.
        var transmission:float=sun_open*smoothstep(.0,.14,source.y)
        transmission*=1.-smoothstep(.04,.70,shelter)
        var eye:=get_viewport().get_camera_3d().global_position
        # Sample the visual clock even in dry weather and during F4 previews.
        ground_fog=Vector2.ZERO if rig._survey or rig._full_map else front.ground_fog(rig.effective_hour(),sun_y)
        _depth.set_shader_parameter("ground_fog",ground_fog)
        if ground_fog.x>0.:
            # The front integrates wind on the field clock, including pauses.
            var flow:=Vector2(.23,.078)*front.seconds+front.phase*12.
            _depth.set_shader_parameter("fog_flow",Vector2.ZERO if opts.reduced_motion else flow)
        # Distance haze alone cannot scatter a nearby beam.
        var in_mist:bool=state.mist>0. and eye.y<state.mist_height+3.+60.
        var near_bank:bool=state.vb_local_fog>0. and eye.distance_squared_to(rig.fog_center)<70.*70.
        var lit:bool=rig.view==0 and sun.light_energy>0. and rain_rate<=0. and flash==0. and (ground_fog.x>0. or in_mist or near_bank)
        var strength:float=state.shafts*transmission if lit else 0.
        _depth.set_shader_parameter("shafts",strength)
        if strength>0. and rig.quad.visible:
            if not _volume:
                _volume=SunVolume.new(_world)
                add_child(_volume)
            _volume.update_light(eye,source,_depth)
        elif _volume and (not opts.god_rays or (ground_fog.x<=0. and state.mist<=0. and state.vb_local_fog<=0.)):
            # A passing shadow can reuse the maps. Free them once the last
            # scattering layer burns off or the player disables god rays.
            _depth.set_shader_parameter("solar_map",null)
            _depth.set_shader_parameter("prior_map",null)
            _depth.set_shader_parameter("solar_span",0.)
            _volume.queue_free()
            _volume=null
        _surface(_depth,animation)
        _depth.set_shader_parameter("squall_drift",front.phase)
        _depth.set_shader_parameter("open_sky",1.-shelter)
        _depth.set_shader_parameter("ao",state.ao*(1.-.31*cloud) if state.ao_mode!=1 else 0.)
    _surface(_ground,animation)
    _surface(_river,animation)
    var sky_tint:=Vector3(horizon.r,horizon.g,horizon.b)+Vector3(.53,.68,.86)*flash
    _ground.set_shader_parameter("reflected_sky",sky_tint)
    var saturation:=lerpf(state.vb_rain,1.,damp)
    _ground.set_shader_parameter("rain",state.vb_rain)
    _river.set_shader_parameter("ripples",0. if opts.reduced_motion else state.vb_ripples+front.gust*.72)
    _meadow.set_shader_parameter("storm_wind",wind)
    _meadow.set_shader_parameter("soaked",damp)
    for tree in _groves:
        tree.set_shader_parameter("storm_wind",wind)
        tree.set_shader_parameter("soaked",damp)
    for mat in _world._farm_finishes:
        mat.set_shader_parameter("rain",saturation)
        mat.set_shader_parameter("shower",animation)
        mat.set_shader_parameter("rain_clock",front.seconds)
