@tool
extends "res://scripts/levels/crossroads_scene.gd"
## Standalone settlement. Share the sky, player controller, field systems and
## loading handoff. All geometry and all map coordinates are local to Verbove.
const VerboveLand = preload("res://scripts/verbove/land.gd")
const Routes = VerboveLand.Roads
const Plan = Routes.Plan
const VERBOVE_CAMERAS := ["Player camera","Market bend","St Michael’s","Market  /  Interior",
    "Mill co-op","M08  /  Interior","The bell bridge","River  /  Sunset",
    "Church  /  Interior","Village from above","Granary street","Quarry ridge",
    "Mill fields  /  Aerial","Barley rise  /  Aerial","Pear orchard","Rye bank","West hay",
    "Long Stubble barn","Sled Way byre","Orchard barn","Barley hay barn",
    "Harness shed","Byre  /  Interior"]
const VIEWS := {
    1:[Vector3(73,1.63,34),Vector3(105,5.62,3),68.],
    2:[Vector3(71,1.75,-15),Vector3(102,6.,-22),60.],
    3:[Vector3(109.67,1.66,21.19),Vector3(106.5,1.36,14.2),74.],
    4:[Vector3(-321,1.63,-118),Vector3(-305,2.1,-125),57.],
    6:[Vector3(-108,1.57,146),Vector3(-80,1.5,146),55.],
    7:[Vector3(-76,1.68,43),Vector3(-127,4.,32),53.],
    8:[Vector3(95,1.8,-22),Vector3(106,3.,-22),70.],
    9:[Vector3(25,334,121),Vector3(3,1.,14),63.],
    10:[Vector3(319.46,1.68,237),Vector3(324,1.93,208),62.],
    11:[Vector3(231,1.6,-269),Vector3(249,8.,-260),59.],
    12:[Vector3(-405,204,208),Vector3(-322,2.,74),61.],
    13:[Vector3(267,206,565),Vector3(174,1.,423),62.],
    14:[Vector3(217,1.72,295),Vector3(260,1.46,278),61.],
    15:[Vector3(-355,1.73,-30),Vector3(-397,2.5,24),67.],
    16:[Vector3(-270,1.55,470),Vector3(-262,1.1,469),60.],
    17:[Vector3(-414.598,1.66,101.861),Vector3(-395.455,2.55,102.606),51.],
    18:[Vector3(-426.146,1.72,325.802),Vector3(-406.1,2.57,324.5),51.],
    19:[Vector3(-27.97,1.66,-388.726),Vector3(-44.06,2.55,-389.986),51.],
    20:[Vector3(283.482,1.66,354.878),Vector3(290.553,2.55,336.193),51.],
    21:[Vector3(-423.482,1.57,-135.107),Vector3(-416.468,1.54,-138.708),43.],
    22:[Vector3(-404.838,1.58,318.359),Vector3(-405.176,1.37,328.803),71.]}

const WeatherFront = preload("res://scripts/verbove/weather/front.gd")
const MudTrail = preload("res://scripts/verbove/weather/mud_trail.gd")
var mud_trail:MudTrail
var weather_front:=WeatherFront.new()
var weather
var _release_look: RefCounted
var _farm_finishes:Array[ShaderMaterial]=[]

func _init() -> void:
    land=VerboveLand.new()

func _enter_tree() -> void:
    if not Engine.is_editor_hint():
        PROFILE_STORE.verbove=true
        if OS.get_cmdline_user_args().has("--verbove-storm"):
            # Respect saved accessibility and audio preferences in the disposable playtest.
            OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
            if not get_tree().has_meta("ashfall_session_options"):
                var saved=preload("res://scripts/levels/crossroads_options.gd").new()
                saved.load_options(false)
                # These direct launches skip the title's display setup.
                if get_window().size==Vector2i(saved.DEFAULTS.width,saved.DEFAULTS.height):
                    saved.apply_display()
                get_tree().set_meta("ashfall_session_options",saved.snapshot())

func _ready() -> void:
    set_process(false)
    set_physics_process(false)
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    if not Engine.is_editor_hint():
        _begin_loading()
        mud_trail=MudTrail.new()
        mud_trail.name="MuddyBootprints"
        add_child(mud_trail)
        loading_layer.get_node("LoadingBackground/Status").text="ВЕРБОВЕ     /     VERBOVE      •      1980"
        DisplayServer.window_set_title(PROFILE_STORE.window_title())
    _apply_sky()
    _centre_lines()
    if not Engine.is_editor_hint():
        $Player/Head/Camera3D.make_current()
        _configure_positional_shadows()
        _atmosphere()
        await _construction_frame("Verbove  /  market and river")
    construction_stage="complete"
    if not Engine.is_editor_hint():
        # Publish only after this runtime build. The editor serializes node metadata.
        set_meta("construction_ready",true)
        if OS.get_cmdline_user_args().has("--verbove-storm"):
            weather_front.change(WeatherFront.Mode.STORM)
        if DisplayServer.get_name()!="headless":
            weather=preload("res://scripts/verbove/weather/weather.gd").new()
            weather.name="VerboveWeather"
            add_child(weather)
        await _finish_loading()
        set_physics_process(has_meta("play_ready"))
        if not has_node("PostLab"):
            # Keep the village grade and accessibility overrides in shipping
            # builds without exposing any developer controls.
            _release_look=load("res://scripts/post_lab/render_rig.gd").new(self)
            $FieldExpedition.presentation_changed.connect(_apply_release_look)
            _apply_release_look()
        print("VERBOVE_READY: homes=", $Houses.get_child_count()," roads=",route_meshes,
            " shops and public buildings=",$VillageDestinations.get_child_count())
    construction_ready.emit()

func _centre_lines() -> void:
    if $Roads.get_child_count()>0: return
    for key: String in Plan.STREETS:
        var path:=Path3D.new()
        path.name=key
        path.curve=Curve3D.new()
        path.set_meta("width",Plan.STREETS[key].width)
        path.set_meta("surface",["asphalt","gravel","footpath"][Plan.STREETS[key].kind])
        for point in Routes.path(key):
            path.curve.add_point(land.here(point,.045))
        $Roads.add_child(path)
        route_meshes+=1

func verbove_arrival(player: Node3D) -> void:
    var start:=Vector2(73,34)
    var direction:=Vector2(94,7)-start
    player.set_arrival(land.here(start,.09),atan2(-direction.x,-direction.y))
    player.pitch=.034
    player.head.rotation.x=player.pitch

func verbove_shot(index: int, camera: Camera3D) -> void:
    if index in [9,12,13]:
        camera.set_meta("verbove_survey",true)
        camera.far=1200.
    elif camera.has_meta("verbove_survey"):
        camera.remove_meta("verbove_survey")
        camera.far=$Player/Head/Camera3D.far
    if index==5:
        var plot: Node3D = $Houses/M08
        camera.global_position=plot.to_global(Vector3(4.89,1.52,5.75))
        camera.look_at(plot.to_global(Vector3(1.25,1.04,7.78)))
        camera.fov=68.
        return
    var shot: Array=VIEWS.get(index,VIEWS[1])
    var from: Vector3=shot[0]
    var target: Vector3=shot[1]
    camera.global_position=land.here(Vector2(from.x,from.z),from.y)
    camera.look_at(land.here(Vector2(target.x,target.z),target.y))
    camera.fov=shot[2]

func dread_exposure_at(at: Vector3) -> float:
    var pos:=Vector2(at.x,at.z)
    var nearest:=16.
    for edge: Array in Routes.nearby(pos):
        var d:=Routes.edge(pos,edge)
        nearest=minf(nearest,d+edge[3]+(0. if edge[4]==0 else 2.7))
    return DREAD_BRAIN.night_exposure(nearest)


var _lanterns: Array[OmniLight3D]=[]
var _windows: Array[OmniLight3D]=[]
var _street_level:=0.
var _window_level:=1.
var _phase:=-1.

func _atmosphere() -> void:
    var conifers: Array[Vector3]=[]
    var hardwoods: Array[Vector3]=[]
    for species: String in ["pines","broadleaf"]:
        var points: PackedVector3Array=$LocalNature.get_meta(species)
        var accepted: Array[Vector3]=conifers if species=="pines" else hardwoods
        for i in points.size():
            var p:=points[i]
            if i%5==0 or (absf(p.x)<393. and absf(p.z)<360.):
                accepted.append(p)
    $EnvironmentalAudio.install_woodland(conifers,hardwoods)
    $EnvironmentalAudio.falling_leaves.land=land
    if DisplayServer.get_name()=="headless": return
    # A few surviving fittings. Most streets stay dark after the power fails.
    for post in $EverydayWorld.get_children():
        if post.has_meta("lamp") and posmod(hash(post.name),3)==0:
            _lanterns.append(_light(post,post.get_meta("lamp"),Color("e8b778"),10.6,.476,2.72))
    # Broad, weak bounced daylight stays inside the shop and sanctuary.
    for b: Array in [["Market",-4.,1.96,2.79,4.89,.62],["Market",3.41,2.11,2.419,4.71,.63],
            ["MillCoop",-3.,1.86,2.,4.47,.53],["MillCoop",3.16,2.,1.35,4.153,.64],
            ["StMichael",-2.46,3.28,2.33,5.87,.748],["StMichael",2.542,3.15,-2.28,5.266,.716]]:
        _windows.append(_light($VillageDestinations.get_node(b[0]),Vector3(b[1],b[2],b[3]),Color("d1d3c1"),b[4],.283,b[5]))
    verbove_daylight(_visible_sky.get_shader_parameter("daylight"))

func _light(parent: Node3D,at: Vector3,tint: Color,reach: float,curve: float,energy: float) -> OmniLight3D:
    var point:=OmniLight3D.new()
    point.position=at
    point.light_color=tint
    point.omni_range=reach
    point.omni_attenuation=curve
    point.light_specular=.126
    point.distance_fade_enabled=true
    point.distance_fade_begin=54.
    point.distance_fade_length=21.
    point.set_meta("intensity",energy)
    parent.add_child(point)
    return point

func verbove_daylight(day: float) -> void:
    if absf(_phase-day)<.002: return
    _phase=day
    for points in [_lanterns,_windows]:
        var multiplier: float=_street_level*(1.-smoothstep(.061,.464,day)) if points==_lanterns else _window_level*day
        for point: OmniLight3D in points:
            point.visible=multiplier>.004
            point.light_energy=multiplier*float(point.get_meta("intensity"))

# Run once on the field clock, before patrol sensing and player noise.
# Presentation and headless play share the same front, even without a camera.
func _physics_process(delta: float) -> void:
    if $FieldExpedition.field_time_active():
        weather_front.advance(delta,$Player/Head.global_position,not $FieldExpedition.options.reduced_flash)

func _process(delta: float) -> void:
    super._process(delta)
    if weather: weather.advance(delta)
    if _release_look!=null:
        _release_look.tick(delta)
    if _visible_sky!=null:
        verbove_daylight(_visible_sky.get_shader_parameter("daylight"))

func _apply_release_look() -> void:
    const Looks = preload("res://scripts/post_lab/looks.gd")
    _release_look.apply(Looks.preset(Looks.VERBOVE_DEFAULT),0,-1.)

func _exit_tree() -> void:
    if _release_look!=null:_release_look.release()
    super._exit_tree()

func apply_verbove_style(state: Dictionary,reduced_motion: bool) -> void:
    var ground: ShaderMaterial=$Terrain.get_child(0).get_node("Soil").mesh.surface_get_material(0)
    var river: ShaderMaterial=$River.get_child(0).mesh.surface_get_material(0)
    for key: String in ["rain","road_wear","verge","autumn"]:
        ground.set_shader_parameter(key,state["vb_"+key])
    river.set_shader_parameter("ripples",0. if reduced_motion else state.vb_ripples)
    river.set_shader_parameter("reflection",state.vb_reflection)
    var meadow: ShaderMaterial=$AshfallGrassCoverage.material
    if meadow.shader!=null:
        meadow.set_shader_parameter("growth",state.vb_growth)
        meadow.set_shader_parameter("straw",state.vb_autumn)
        meadow.set_shader_parameter("sway",0. if reduced_motion else state.vb_sway)
    if _farm_finishes.is_empty():
        # Barn instances use their own materials. Collect the two palettes
        # once so slider edits never have to walk the geometry again.
        for building in $FieldBuildings.get_children():
            for part in building.get_children():
                if not part is MeshInstance3D:continue
                if part.name!=&"StructureMesh" and not part.has_meta(&"barn_finish"):continue
                var mesh:Mesh=part.mesh
                for i in mesh.get_surface_count():
                    var finish:=mesh.surface_get_material(i) as ShaderMaterial
                    if not finish or _farm_finishes.has(finish):continue
                    if finish.has_meta(&"barn_finish") or finish.shader==preload("res://assets/shaders/verbove_farm_finish.gdshader"):
                        _farm_finishes.append(finish)
    for finish in _farm_finishes:finish.set_shader_parameter("rain",state.vb_rain)
    _street_level=state.vb_lamps
    _window_level=state.vb_windows
    _phase=-1.
