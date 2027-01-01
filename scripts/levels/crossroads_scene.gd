@tool
extends Node3D
## Scene composition only: existing assets, terrain-matched routes and seeded vegetation.
signal construction_ready
const FOREST_FLOOR = preload("res://scripts/environment/woodland/forest_floor.gd")
const WOODLAND_STORY = preload("res://scripts/environment/woodland/woodland_story.gd")
const GROUND_DRESSING = preload("res://scripts/levels/crossroads_ground_dressing.gd")
const GRASS_LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const LIVING_TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const VEGETATION_STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const PROFILE_STORE = preload("res://scripts/levels/crossroads_progress.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const CREEK = preload("res://scripts/levels/crossroads_creek.gd")
const AGRICULTURE = preload("res://scripts/levels/crossroads_agriculture.gd")
const NIGHT_VISUAL = preload("res://assets/shaders/crossroads_visible_sky.gdshader")
const NIGHT_LUNAR = preload("res://assets/textures/sky/moon_lroc_512.jpg")
const NIGHT_MOON_RADIUS := 0.024
const DREAD_BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const SKY_REVISION := "vis-04-world-lighting"
const GRAVEL = preload("res://scripts/terrain/crossroads_gravel.gd")
const ROAD_ALBEDO = preload("res://assets/materials/concrete_floor_worn_001/albedo.jpg")
const ROAD_NORMAL = preload("res://assets/materials/concrete_floor_worn_001/normal.jpg")
const PINE = preload("res://scenes/nature/forest_pine.tscn")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const BATCH_SOURCES := {
    "Grass": null,
    "Shrub": null,
    "Fern": null,
    "Bramble": preload("res://scenes/nature/dry_bramble.tscn"),
    "Stones": preload("res://scenes/nature/extra/stone_scatter.tscn")
}
@export_group("Visible Sky")
## Starting hour on the local scene. Scrub the current hour in the Remote Inspector.
@export_range(0.0,24.0,0.01) var sky_hour := 5.0:
    set(value):
        sky_hour = fposmod(value,24.0)
        if _visible_sky != null and not Engine.is_editor_hint():
            apply_daylight(sky_hour,_visible_sky,$OvercastDaylight,$Atmosphere.environment)
## Real minutes per full day. Zero holds the selected hour.
@export_range(0.0,120.0,0.1,"or_greater") var sky_cycle_minutes := 24.0
var _visible_sky: ShaderMaterial

var land = PROFILE.new()
var rng := RandomNumberGenerator.new()
var er01_vegetation_stamps := 0
var er02_ground_stamps := 0
var trees_placed := 0
var living_pines := 0
var living_broadleaf := 0
var bare_trees := 0
var vegetation_placed := 0
var route_meshes := 0
var shoulder_meshes := 0
var pedestrian_meshes := 0
var sidewalk_joint_meshes := 0
var crown_variants_used := 0
var woodland_grass_placements := 0
var village_edge_trees := 0
var batches: Dictionary = {}
# Former woodland positions retain floor debris and story landmarks, not trees.
var former_woodland_anchors: Array[Vector2] = []
var construction_stage := "waiting"
var loading_layer: CanvasLayer
var loading_viewport: Viewport
var loading_prior_disable_3d := false

func _ready() -> void:
    set_process(false)
    # Keep the coverage node for settings and to suppress the legacy meadow.
    if not PROFILE.LOW_VEGETATION:
        $AshfallGrassCoverage.set_process(false)
    construction_stage = "grounding houses"
    _ground_houses()
    if Engine.is_editor_hint() and DisplayServer.get_name() == "headless":
        return
    if not Engine.is_editor_hint():
        _begin_loading()
    # Capture the normal-launch handoff before the deferred expedition
    # installer consumes the tree metadata. The scene build yields below;
    # without this snapshot it can overwrite the New Game arrival with
    # the legacy road start when it resumes later in the same frame.
    var desk_test := PROFILE_STORE.desk_playtest()
    var start_at_police := get_tree().has_meta("ashfall_start_at_police") or desk_test
    if desk_test:
        # Give the desktop playtest a daylight start with the normal clock.
        sky_hour = 8.5
    await _construction_frame("sky")
    _apply_sky()
    var start_ms := Time.get_ticks_msec()
    var z := 174.0
    var x: float = land.main_road_x(z)
    var arrival := Vector3(x, land.surface_height_at(x, z) + 0.08, z)
    if Engine.is_editor_hint():
        $Player.position = arrival
    elif not start_at_police:
        $Player.set_arrival(arrival, 0.0)
        $Player.get_node("Head/Camera3D").make_current()
        _configure_positional_shadows()
        print("ASHFALL_STARTUP: arrival camera ready at ",arrival)
    else:
        $Player.get_node("Head/Camera3D").make_current()
        _configure_positional_shadows()
        print("ASHFALL_STARTUP: preserving New Game arrival")
    if not $Roads.has_node("VillageRoad"):
        _build_routes()
    await _construction_frame("routes")
    if not has_node("WesternCreek"):
        var creek := CREEK.new()
        creek.name = "WesternCreek"
        add_child(creek)
    if not has_node("ResidentialPlotStakes"):
        _build_plots()
    await _construction_frame("creek and residential plots")
    if not $LocalNature.has_node("TreeStands"):
        await _build_nature()
    await _construction_frame("nature")
    var grass := get_node_or_null("AshfallGrassCoverage")
    if grass!=null:
        var country_mask: Image = $Countryside.get("grass_woodland_mask")
        if country_mask!=null and grass.has_method("set_country_woodland_mask"):
            grass.call("set_country_woodland_mask",country_mask)
        var ground := $Terrain/WalkableTerrainVisual as MeshInstance3D
        var earth := ground.get_active_material(0) as ShaderMaterial
        if earth!=null:
            earth.set_shader_parameter("grass_enabled",PROFILE.LOW_VEGETATION)
            earth.set_shader_parameter("grass_ground_integration",float(grass.get("ground_integration")))
    if not has_node("ForestFloor"):
        var floor_layer := FOREST_FLOOR.new()
        floor_layer.name = "ForestFloor"
        floor_layer.ecology_enabled = true
        floor_layer.protect_trunks = false
        floor_layer.saplings_enabled = false
        add_child(floor_layer)
        var anchors: Array[Vector2] = former_woodland_anchors.duplicate()
        var background := get_node_or_null("DistantLandscape")
        if background!=null and background.has_method("forest_floor_anchors"):
            anchors.append_array(background.call("forest_floor_anchors"))
        var countryside := get_node_or_null("Countryside")
        var country_image: Image
        if countryside!=null:
            if countryside.has_method("forest_floor_anchors"):
                anchors.append_array(countryside.call("forest_floor_anchors"))
            country_image = countryside.get("grass_woodland_mask")
        # The local woodland crowns are already grounded and accepted.
        var local_trees := get_node_or_null("LocalNature/TreeStands")
        if local_trees!=null:
            for child in local_trees.get_children():
                if child is Node3D and child.has_node("LivingCrown"):
                    anchors.append(Vector2(child.position.x,child.position.z))
        floor_layer.rebuild(anchors,country_image)
    await _construction_frame("forest floor")
    if not Engine.is_editor_hint():
        _install_woodland_atmosphere()
    if not has_node("AgriculturalLandscape"):
        var agriculture := AGRICULTURE.new()
        agriculture.name = "AgriculturalLandscape"
        add_child(agriculture)
    await _construction_frame("agriculture")
    er02_ground_stamps = GROUND_DRESSING.build($LocalNature,land,_clear)
    await _construction_frame("ground dressing")
    if not has_node("WoodlandStories"):
        _build_woodland_stories()
    await _construction_frame("woodland stories")
    # The terrain-wide layer owns grass. Keep the legacy telemetry at zero.
    er01_vegetation_stamps = 0
    if not Engine.is_editor_hint():
        print("ASHFALL_ER01: vegetation stamps=",er01_vegetation_stamps)
        print("ASHFALL_ER02: ground stamps=",er02_ground_stamps)
        print("ASHFALL_STARTUP: routes and vegetation built in ",Time.get_ticks_msec()-start_ms," ms")
    construction_stage = "complete"
    if not Engine.is_editor_hint():
        # Publish only after this runtime build. The editor serializes node metadata.
        set_meta("construction_ready",true)
        await _finish_loading()
    construction_ready.emit()

const Briefing = preload("res://scripts/ui/briefing.gd")
var briefing: Briefing

func _begin_loading() -> void:
    # An opaque CanvasLayer does not stop the renderer drawing the world
    # underneath it. Avoid rendering incomplete forests/terrain every yield.
    loading_viewport = get_viewport()
    loading_prior_disable_3d = loading_viewport.disable_3d
    loading_viewport.disable_3d = true
    $Player.set_physics_process(false)
    $Player.set_process_unhandled_input(false)
    $FieldExpedition.set_process_input(false)
    loading_layer = CanvasLayer.new()
    loading_layer.name = "CrossroadsLoading"
    loading_layer.layer = 100
    add_child(loading_layer)
    var background := ColorRect.new()
    background.color = Color(0.025,0.035,0.03,1.0)
    background.name = "LoadingBackground"
    loading_layer.add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var label := Label.new()
    label.name = "Status"
    label.text = "Preparing game..."
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    background.add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if get_tree().has_meta("verbove_briefing"):
        var mapless:=bool(get_tree().get_meta("verbove_briefing"))
        get_tree().remove_meta("verbove_briefing")
        $FieldExpedition.set_physics_process(false)
        briefing=Briefing.new()
        background.add_child(briefing)
        briefing.play(label,mapless)

func _finish_loading() -> void:
    var field := $FieldExpedition
    var deadline := Time.get_ticks_msec()+60000
    while not bool(field.get("ready_for_play")) and not bool(field.get("installation_failed")) and Time.get_ticks_msec()<deadline:
        await get_tree().process_frame
    if not bool(field.get("ready_for_play")):
        if briefing:
            briefing.cancel()
        loading_layer.get_node("LoadingBackground/Status").text = "The game could not start. Please close the game and check the log."
        push_error("Crossroads handoff failed after construction")
        return
    if briefing:
        while not briefing.done:
            await get_tree().process_frame
        briefing.status.hide()
    # Let the camera and rendering server consume the station transform
    # behind the opaque loading screen before exposing the first world frame.
    await get_tree().physics_frame
    _restore_loading_renderer()
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
    $Player.set_physics_process(true)
    $Player.set_process_unhandled_input(true)
    if briefing:
        field.set_physics_process(true)
    field.set_process_input(true)
    loading_layer.hide()
    loading_layer.queue_free()
    set_meta("play_ready",true)
    set_process(true)
    if OS.is_debug_build() or OS.has_feature("crossroads_playtest"):
        var lab = load("res://scripts/post_lab/post_lab.gd").new()
        lab.name = "PostLab"
        add_child(lab)
    print("ASHFALL_PLAY_READY: station handoff and construction complete")

func _process(delta: float) -> void:
    if sky_cycle_minutes > 0.0 and $FieldExpedition.field_time_active():
        sky_hour += delta * 24.0 / (sky_cycle_minutes * 60.0)

func _restore_loading_renderer() -> void:
    if is_instance_valid(loading_viewport):
        loading_viewport.disable_3d = loading_prior_disable_3d
        loading_viewport = null

func _exit_tree() -> void:
    _restore_loading_renderer()

func _construction_frame(next_stage: String) -> void:
    construction_stage = next_stage
    if not Engine.is_editor_hint():
        print("ASHFALL_CONSTRUCTION_STAGE: ",next_stage)
    await get_tree().process_frame

func _configure_positional_shadows() -> void:
    if DisplayServer.get_name()=="headless":
        return
    # The moving flashlight fills much of the screen. Give its shadow map
    # a full quadrant instead of sharing all high-resolution slots.
    # Set the game viewport only: do not rewrite project.godot or editor settings.
    var viewport := get_viewport()
    viewport.positional_shadow_atlas_size = maxi(viewport.positional_shadow_atlas_size,4096)
    viewport.positional_shadow_atlas_16_bits = false
    viewport.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
    print("ASHFALL_FLASHLIGHT_SHADOWS: atlas=",viewport.positional_shadow_atlas_size," depth_16_bits=",viewport.positional_shadow_atlas_16_bits," large_slot=",viewport.positional_shadow_atlas_quad_0)

# Authored road-to-verge exposure proxy, not measured pixel luminance.
# Smooth bands follow the current main road, independent of graphics options,
# grass render distance, renderer, accessibility and monitor settings.
func dread_exposure_at(at: Vector3) -> float:
    return DREAD_BRAIN.night_exposure(at.x-land.main_road_x(at.z))

# Evaluate one orbit for the visible discs and the shadow-casting light.
static func apply_daylight(hour: float, sky: ShaderMaterial, light: DirectionalLight3D, env: Environment) -> void:
    var angle := TAU * (hour - 6.0) / 24.0
    var elevation := sin(angle)
    var sun := Vector3(0.84*cos(angle),0.58*elevation,-1.0).normalized()
    var moon := Vector3(-sun.x,-sun.y,sun.z)
    var day := smoothstep(-0.25,0.52,elevation)
    var twilight := smoothstep(-0.23,0.03,elevation) * (1.0-smoothstep(0.06,0.52,elevation))
    sky.set_shader_parameter("sun_direction",sun)
    sky.set_shader_parameter("moon_direction",moon)
    sky.set_shader_parameter("daylight",day)
    sky.set_shader_parameter("twilight",twilight)

    # Fade direct light to zero before switching between opposite horizons.
    # Only the sky fill and haze carry the light through that handoff.
    if elevation > 0.0:
        light.global_basis = Basis.looking_at(-sun,Vector3.UP)
        light.light_color = Color(1.0,0.59,0.32).lerp(Color(1.0,0.95,0.86),smoothstep(0.0,0.64,elevation))
        light.light_energy = smoothstep(0.0,0.24,elevation) * lerpf(0.85,1.15,elevation)
    else:
        light.global_basis = Basis.looking_at(-moon,Vector3.UP)
        light.light_color = Color(0.78,0.84,0.95)
        light.light_energy = 0.12 * smoothstep(0.0,0.22,-elevation)
    light.light_specular = lerpf(0.5,0.28,day)
    # Replace some of the lost moonlight on horizontal surfaces as the moon sets.
    var night_fill := lerpf(0.085,0.030,smoothstep(0.0,1.0,-elevation))
    var sky_fill := Color(0.65,0.72,0.84).lerp(Color(0.73,0.81,0.92),day)
    env.ambient_light_color = sky_fill.lerp(Color(0.81,0.73,0.76),twilight)
    env.ambient_light_energy = lerpf(night_fill,0.40,day)
    env.fog_light_color = Color.BLACK.lerp(Color(0.47,0.55,0.64),day) + Color(0.28,0.15,0.11,0.0)*twilight

func _apply_sky() -> void:
    var sky_mesh := $VisibleSky as MeshInstance3D
    var light := $OvercastDaylight as DirectionalLight3D
    var atmosphere := $Atmosphere as WorldEnvironment
    var direction := light.transform.basis.z.normalized()
    # The editor preview and radiance cubemap keep the authored moonlit sky.
    _visible_sky = _night_material(NIGHT_VISUAL,direction)
    sky_mesh.material_override = _visible_sky
    sky_mesh.visible = not Engine.is_editor_hint()
    var env := atmosphere.environment.duplicate() as Environment
    # Each map already owns a static night sky. Keep it alive through the first
    # draw and only animate the separate visible material and local environment.
    atmosphere.environment = env
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_sky_contribution = 0.0
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    env.fog_sky_affect = 0.0
    light.light_indirect_energy = 0.0
    light.light_volumetric_fog_energy = 0.0
    if not Engine.is_editor_hint():
        apply_daylight(sky_hour,_visible_sky,light,env)
    if not Engine.is_editor_hint() and DisplayServer.get_name()!="headless":
        DisplayServer.window_set_title(PROFILE_STORE.window_title())
    print("ASHFALL_SKY_REVISION: ",SKY_REVISION," mode=","editor" if Engine.is_editor_hint() else "game"," moon_radius=",_visible_sky.get_shader_parameter("night_moon_radius")," stars=",_visible_sky.get_shader_parameter("star_strength")," project=",ProjectSettings.globalize_path("res://")," scene=",scene_file_path)

func _night_material(shader: Shader,direction: Vector3) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = shader
    material.set_shader_parameter("night_mode",true)
    material.set_shader_parameter("night_moon_radius",NIGHT_MOON_RADIUS)
    material.set_shader_parameter("star_strength",1.0)
    material.set_shader_parameter("lunar_albedo",NIGHT_LUNAR)
    material.set_shader_parameter("sun_direction",direction)
    material.set_shader_parameter("cloud_speed",0.0096)
    material.set_shader_parameter("cloud_phase",Vector2.ZERO)
    return material

func _ground_houses() -> void:
    for site in PROFILE.HOMES:
        var house := $Houses.get_node_or_null(str(site["name"])) as Node3D
        if house == null:
            push_error("Crossroads residence missing: " + str(site["name"]))
            continue
        if site.has("floor_y"):
            house.position.y = float(site.floor_y)
            continue
        house.position.y = land.site_floor_height(site) + 0.04
        # Finish only actual existing foundation meshes; the modular
        # houses have no such node and keep their original architecture.
        var foundation := house.get_node_or_null("Foundation/Surface") as MeshInstance3D
        if foundation != null:
            var finish := ShaderMaterial.new()
            finish.shader = preload("res://assets/shaders/residential_foundation.gdshader")
            var tint := Color(0.49,0.46,0.40)
            match str(site["kind"]):
                "green": tint = Color(0.43,0.43,0.37)
                "ochre": tint = Color(0.53,0.46,0.36)
            finish.set_shader_parameter("stone_tint",tint)
            foundation.material_override = finish

func _material(tint: Color, color_map: Texture2D, normal_map: Texture2D) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.albedo_texture = color_map
    mat.vertex_color_use_as_albedo = true
    mat.normal_enabled = true
    mat.normal_texture = normal_map
    mat.normal_scale = 0.65
    # Dry roads and paths must not behave like polished concrete. The
    # texture provides grain, not a variable low-roughness reflection mask.
    mat.roughness = 0.96
    mat.metallic = 0.0
    mat.metallic_specular = 0.0
    mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    mat.clearcoat_enabled = false
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    return mat

func _build_routes() -> void:
    var asphalt := preload("res://assets/materials/production/asphalt.tres")
    var track := GRAVEL.material_for(GRAVEL.Surface.FARM_TRACK)
    _route("VillageRoad", PROFILE.MAIN_ROAD, PROFILE.MAIN_WIDTH, asphalt, 0.0, 0.072)
    _route("WestBackTrack", PROFILE.WEST_CART_TRACK, PROFILE.TRACK_WIDTH, track, 0.0, 0.052)
    _route("EastBackTrack", PROFILE.EAST_FARM_LANE, PROFILE.TRACK_WIDTH, track, 0.0, 0.052)
    for i in range(PROFILE.DISTRICT_LANES.size()):
        var spec: Dictionary = PROFILE.DISTRICT_LANES[i]
        _route(str(spec["id"]),land.district_lane_path(i),float(spec["width"]),track,0.0,0.058)
    _route("WestRoadShoulder", PROFILE.MAIN_ROAD, 1.30, GRAVEL.material_for(GRAVEL.Surface.SHOULDER,1.0), -3.48, 0.043, false)
    _route("EastRoadShoulder", PROFILE.MAIN_ROAD, 1.30, GRAVEL.material_for(GRAVEL.Surface.SHOULDER,-1.0), 3.48, 0.043, false)
    # Keep sidewalks between the existing shoulder and roadside drainage.
    var concrete := _material(Color(0.66,0.65,0.60), ROAD_ALBEDO, ROAD_NORMAL)
    concrete.normal_scale = 0.42
    _route("WestSidewalk", land.village_sidewalk_path(), 1.0, concrete, -4.65, 0.09, false, true)
    _route("EastSidewalk", land.village_sidewalk_path(), 1.0, concrete, 4.65, 0.09, false, true)
    # Packed grit marks the continuous walk through the cottage yard.
    var yard_grit := GRAVEL.material_for(GRAVEL.Surface.YARD_WALK)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        var spec: Dictionary = PROFILE.DISTRICT_WALKS[i]
        _route(str(spec["id"]),land.district_walk_path(i),float(spec["width"]),yard_grit,0.0,0.056)
    for i in range(PROFILE.HOMES.size()):
        var path := land.residential_approach_path(i)
        if path.is_empty():
            push_error("Missing access for "+str(PROFILE.HOMES[i].name))
            continue
        var width := float(PROFILE.HOMES[i].get("access_width",1.25))
        _route("HouseApproach%02d" % i,path,width,yard_grit,0.0,0.055,false)
    # Legacy private yard walks are no longer placed.

func _build_plots() -> void:
    var root := Node3D.new()
    root.name = "ResidentialPlotStakes"
    add_child(root)
    var wood := preload("res://assets/materials/shared/wood.tres")
    var sign_mat := StandardMaterial3D.new()
    sign_mat.albedo_color = Color(0.65,0.62,0.50)
    sign_mat.roughness = 0.95
    var grit := GRAVEL.material_for(GRAVEL.Surface.YARD_WALK)
    for site in PROFILE.BUILD_PLOTS:
        var id := str(site["id"])
        if PROFILE.plot_occupied(id):
            continue
        var at: Vector2 = site["at"]
        var road: Vector2 = site["road"]
        var half: Vector2 = site["half"]
        var forward := (road-at).normalized()
        var across := Vector2(-forward.y,forward.x)
        var front: Vector2 = land.plot_front(site)
        # Both strips follow the physical terrain, including the graded entrances.
        _route("PlotAccess_"+id,land.plot_access_path(site),2.3,grit,0.0,0.055,false)
        var pad: Array[Vector2] = [at-forward*half.y,front]
        _route("PlotPad_"+id,pad,half.x*2.0,grit,0.0,0.037,false)
        var plot := Node3D.new()
        plot.name = id
        plot.set_meta("reserved_footprint_m",half*2.0)
        root.add_child(plot)
        for i in [-1.0,1.0]:
            for j in [-1.0,1.0]:
                var corner := at+across*half.x*float(i)+forward*half.y*float(j)
                var stake := MeshInstance3D.new()
                var mesh := BoxMesh.new()
                mesh.size = Vector3(0.09,0.65,0.09)
                mesh.material = wood
                stake.mesh = mesh
                stake.position = Vector3(corner.x,_ground(corner.x,corner.y)+0.30,corner.y)
                plot.add_child(stake)
        var sign_at := front+across*(half.x-0.55)
        var sign_root := Node3D.new()
        sign_root.name = "PlotNumber"
        sign_root.position = Vector3(sign_at.x,_ground(sign_at.x,sign_at.y)+0.75,sign_at.y)
        sign_root.rotation.y = atan2(forward.x,forward.y)
        plot.add_child(sign_root)
        var post := MeshInstance3D.new()
        var post_mesh := BoxMesh.new()
        post_mesh.size = Vector3(0.075,0.78,0.075)
        post_mesh.material = wood
        post.mesh = post_mesh
        post.position.y = -0.36
        sign_root.add_child(post)
        var plate := MeshInstance3D.new()
        var plate_mesh := BoxMesh.new()
        plate_mesh.size = Vector3(0.38,0.21,0.035)
        plate_mesh.material = sign_mat
        plate.mesh = plate_mesh
        sign_root.add_child(plate)
        var label := Label3D.new()
        label.text = id
        label.font_size = 48
        label.pixel_size = 0.0024
        label.modulate = Color(0.13,0.15,0.12)
        label.outline_size = 0
        label.position.z = 0.021
        sign_root.add_child(label)
    print("CROSSROADS_MP04_PLOTS: reserved=",root.get_child_count())

func _route(label: String, path: Array, width: float, material: Material, offset: float = 0.0, elevation: float = 0.058, main_route: bool = true, pedestrian: bool = false) -> void:
    var points: Array[Vector2] = []
    points.append(path[0])
    for i in range(path.size() - 1):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i + 1]
        # Fit the road strips more closely to the 2 m ground triangles on the hill.
        var step := 0.55 if minf(a.y,b.y)<172.0 and maxf(a.y,b.y)>90.0 else 1.0
        var count := maxi(1, ceili(a.distance_to(b) / step))
        for j in range(1, count + 1):
            points.append(a.lerp(b, float(j) / float(count)))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var bands := maxi(2, ceili(width / 0.9))
    var gravel := material is ShaderMaterial
    var district_index := -1
    for i in range(PROFILE.DISTRICT_LANES.size()):
        if label==str(PROFILE.DISTRICT_LANES[i]["id"]):
            district_index = i
            break
    if district_index>=0:
        bands = maxi(bands,8)
    var distances := PackedFloat32Array()
    if gravel:
        distances.resize(points.size())
        for i in range(1,points.size()):
            distances[i] = distances[i-1]+points[i-1].distance_to(points[i])
    for i in range(points.size()):
        var side := _side(points,i)
        var to_end := minf(distances[i],distances[-1]-distances[i]) if gravel else 0.0
        for j in range(bands+1):
            var across := float(j)/bands-0.5
            var actual_width := width
            if label in ["WestBackTrack","EastBackTrack"]:
                actual_width += land.junction_flare(points[i])*2.0
            elif district_index>=0:
                actual_width = land.district_lane_half_width(district_index,points[i])*2.0
            var p := points[i]+side*(offset+actual_width*across)
            var wear := 0.93+0.055*sin(p.x*0.73+p.y*0.27)+0.025*sin(p.y*1.9-p.x*1.4)
            var gray := clampf(wear-0.30*across*across,0.78,1.0)
            var lift := _sidewalk_lift(p,offset,elevation) if pedestrian else elevation
            st.set_color(Color(gray,gray,gray*0.985))
            st.set_uv(p/4.0)
            if gravel:
                st.set_uv2(Vector2(across*2.0,to_end))
            st.add_vertex(Vector3(p.x,_ground(p.x,p.y)+lift,p.y))
    var stride := bands+1
    for i in range(points.size()-1):
        for j in range(bands):
            var a := i*stride+j
            var c := a+stride
            for index in [a,c,a+1,a+1,c,c+1]:
                st.add_index(index)
    st.generate_normals()
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    $Roads.add_child(mesh)
    if pedestrian:
        mesh.create_trimesh_collision()
        pedestrian_meshes += 1
        _sidewalk_joints(label,points,offset,elevation)
    elif main_route:
        route_meshes += 1
    else:
        shoulder_meshes += 1

func _sidewalk_lift(at: Vector2,offset: float,standard_lift: float) -> float:
    # The signed mesh offset points west for positive values on this route.
    # Lower both affected driveway crossings flush to the graded approach.
    var gate_z := 143.0 if offset>0.0 else 122.0
    var existing := lerpf(0.008,standard_lift,smoothstep(2.2,5.0,absf(at.y-gate_z)))
    return lerpf(existing,0.008,maxf(maxf(land.junction_crossing_weight(at),land.frontage_crossing_weight(at)),land.district_lane_mouth_weight(at)))

func _sidewalk_joints(label: String,points: Array[Vector2],offset: float,elevation: float) -> void:
    # Subtle slab joints follow the same sampled ground. One mesh per walk,
    # no new colliders and no raised curb across accessible entrances.
    var seam := StandardMaterial3D.new()
    seam.albedo_color = Color(0.19,0.18,0.16)
    seam.roughness = 1.0
    seam.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(seam)
    var count := 0
    for i in range(1,points.size()-1):
        var p := points[i]
        if absf(p.y)>185.0 or i%3!=0:
            continue
        var normal := _side(points,i)
        var forward := (points[i+1]-points[i-1]).normalized()
        var middle := p+normal*offset
        if land.frontage_crossing_weight(middle)>0.5 or land.junction_crossing_weight(middle)>0.5 or land.district_lane_mouth_weight(middle)>0.5:
            continue
        var half_gap := 0.009+0.005*absf(sin(float(i)*0.77))
        for corner in [middle-normal*0.495-forward*half_gap,middle-normal*0.495+forward*half_gap,middle+normal*0.495-forward*half_gap,middle+normal*0.495-forward*half_gap,middle-normal*0.495+forward*half_gap,middle+normal*0.495+forward*half_gap]:
            var at: Vector2 = corner
            st.set_normal(Vector3.UP)
            st.add_vertex(Vector3(at.x,_ground(at.x,at.y)+_sidewalk_lift(at,offset,elevation)+0.003,at.y))
        count += 1
    if count>0:
        var visual := MeshInstance3D.new()
        visual.name = label+"SlabJoints"
        visual.mesh = st.commit()
        visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        visual.visibility_range_end = 65.0
        $Roads.add_child(visual)
        sidewalk_joint_meshes += 1

func _side(points: Array[Vector2], i: int) -> Vector2:
    var a := (points[i] - points[maxi(i - 1, 0)]).normalized()
    var b := (points[mini(i + 1, points.size() - 1)] - points[i]).normalized()
    if a.is_zero_approx():
        a = b
    if b.is_zero_approx():
        b = a
    var left := Vector2(-a.y, a.x)
    var right := Vector2(-b.y, b.x)
    var joined := (left + right).normalized()
    return right if joined.is_zero_approx() else joined * minf(1.3, 1.0 / maxf(0.7, joined.dot(right)))

func _clear(x: float, z: float, margin: float) -> bool:
    if land.plot_reserved(Vector2(x,z),margin):
        return false
    if land.agriculture_reserved(Vector2(x,z),margin) or land.farm_access_reserved(Vector2(x,z),margin) or land.farm_service_reserved(Vector2(x,z),margin) or land.farm_turnout_reserved(Vector2(x,z),margin) or land.farm_fixture_reserved(Vector2(x,z),margin):
        return false
    if land.terrace_wall_reserved(Vector2(x,z),margin) or land.terrace_access_reserved(Vector2(x,z),margin) or land.garden_swale_reserved(Vector2(x,z),margin):
        return false
    if land.creek_excludes_planting(Vector2(x,z),margin):
        return false
    # Large vegetation stays out of the small bank openings; ground
    # cover and ordinary low grass can still grow there.
    if margin>=2.0 and land.creek_clearing_weight(Vector2(x,z),margin)>0.0:
        return false
    if land.distance_to_line(Vector2(x,z),PROFILE.MAIN_ROAD)<5.65+margin:
        return false
    if EVERYDAY.blocks_planting(Vector2(x,z),margin):
        return false
    if VEHICLES.blocks_planting(land,Vector2(x,z),margin):
        return false
    if DESTINATIONS.blocks_planting(Vector2(x,z),margin):
        return false
    if SERVICES.blocks_planting(land,Vector2(x,z)):
        return false
    if land.is_thoroughfare(x, z, margin):
        return false
    for site in PROFILE.HOMES:
        var hx := float(site["x"])
        var hz := float(site["z"])
        if Vector2(x - hx, z - hz).length() < 10.0 + margin:
            return false
    return not land.residential_approach_reserved(Vector2(x,z),margin+2.675)

func initial_woodland_poses() -> Array[Dictionary]:
    rng.seed = 120519
    var result: Array[Dictionary] = []
    var occupied: Array[Vector2] = []
    for i in range(232):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(52.0, 153.0)
        var z := rng.randf_range(-194.0, 194.0)
        if not _clear(x, z, 2.5):
            continue
        # Consume exactly the old pose draws even if the trunk is rejected.
        var yaw := rng.randf_range(-PI,PI)
        var size := rng.randf_range(0.85,1.35)
        var at := Vector2(x,z)
        var clear := true
        for other in occupied:
            if at.distance_squared_to(other)<3.24:
                clear = false
                break
        if not clear:
            continue
        occupied.append(at)
        result.append({"i":i,"at":at,"yaw":yaw,"scale":size})
    return result

func _build_nature() -> void:
    var trees := Node3D.new()
    trees.name = "TreeStands"
    $LocalNature.add_child(trees)
    # Retain the seeded survey for ground dressing and the existing shrub RNG.
    former_woodland_anchors.clear()
    for spec in initial_woodland_poses():
        former_woodland_anchors.append(spec["at"])
    await _woodland_floor(trees)
    for i in range(2100):
        var x := rng.randf_range(-132.0, 132.0)
        var z := rng.randf_range(-202.0, 202.0)
        if i % 3 != 0:
            var side := -1.0 if i % 2 == 0 else 1.0
            x = land.main_road_x(z) + side * rng.randf_range(6.2, 24.0)
        if not _clear(x, z, 0.25):
            continue
        var kind := "Grass"
        if i % 11 == 0:
            kind = "Stones"
        elif i % 7 == 0:
            kind = "Fern"
        elif i % 17 == 0:
            kind = "Shrub"
        elif i % 3 == 0:
            kind = "Shrub"
        # Preserve the random stream so non-grass dressing stays in place.
        if kind=="Grass" or (not PROFILE.LOW_VEGETATION and kind!="Stones"):
            rng.randf_range(-PI,PI)
            rng.randf_range(0.7,1.3)
            continue
        var cell := Vector2i(floori(x / 55.0), floori(z / 55.0))
        var key := "%s|%d|%d" % [kind, cell.x, cell.y]
        if not batches.has(key):
            batches[key] = []
        var transforms: Array = batches[key]
        var grass_basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
        transforms.append(Transform3D(grass_basis, Vector3(x, _ground(x, z) - 0.015, z)))
        vegetation_placed += 1
        if i%128==127:
            await get_tree().process_frame
    # Terrain-wide streamed grass now supplies the woodland floor geometry.
    await _create_batches()

# Additional physical trees in the existing woodland belt, outside home
# yards and back tracks. Separate seed preserves all previous placements.
func _fill_village_woodland(trees: Node3D) -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 867149
    var occupied: Array[Vector2] = []
    for child in trees.get_children():
        occupied.append(Vector2(child.position.x,child.position.z))
    for i in range(108):
        var side := -1.0 if i%2==0 else 1.0
        var x := side*random.randf_range(61.0,162.0)
        var z := random.randf_range(-188.0,188.0)
        if not _clear(x,z,5.5):
            continue
        var at := Vector2(x,z)
        var near_existing := false
        var overlap := false
        for other in occupied:
            var d := at.distance_squared_to(other)
            if d<40.96:
                overlap = true
                break
            if d<625.0:
                near_existing = true
        if overlap or not near_existing:
            continue
        var center := _ground(x,z)
        if absf(_ground(x+2.0,z)-center)>0.8 or absf(_ground(x,z+2.0)-center)>0.8:
            continue
        var deciduous := i%3==0
        var packed: PackedScene = BARE if deciduous else PINE
        var tree := packed.instantiate() as Node3D
        tree.name = "WoodlandInfill%03d" % i
        tree.position = Vector3(x,center,z)
        tree.rotation.y = random.randf_range(-PI,PI)
        tree.scale = Vector3.ONE*random.randf_range(0.82,1.15)
        LIVING_TREES.dress_mature_tree(tree,"broadleaf" if deciduous else "pine",LIVING_TREES.stand_variant(at,i))
        VEGETATION_STYLE.apply(tree)
        trees.add_child(tree)
        LIVING_TREES.ground_roots(tree,land)
        occupied.append(at)
        trees_placed += 1
        village_edge_trees += 1
        if deciduous:
            living_broadleaf += 1
        else:
            living_pines += 1
        if village_edge_trees>=44:
            break
    print("CROSSROADS_VILLAGE_WOODLAND: extra_trees=",village_edge_trees)

# Distinct irregular groves on the outer slopes; never blanket the village.
func _fill_ridge_woodland(trees: Node3D) -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 918263
    var occupied: Array[Vector2] = []
    for child in trees.get_children():
        occupied.append(Vector2(child.position.x,child.position.z))
    var accepted := 0
    for i in range(420):
        var ridge: Vector4 = PROFILE.LOCAL_RIDGES[i%PROFILE.LOCAL_RIDGES.size()]
        var angle := random.randf_range(0.0,TAU)
        var radius := sqrt(random.randf())*0.94
        var at := Vector2(ridge.x+cos(angle)*ridge.z*radius,ridge.y+sin(angle)*ridge.w*radius)
        if not _clear(at.x,at.y,3.0):
            continue
        var overlap := false
        for other in occupied:
            if at.distance_squared_to(other)<31.36:
                overlap = true
                break
        if overlap:
            continue
        var h := _ground(at.x,at.y)
        if absf(_ground(at.x+1.0,at.y)-h)>0.7 or absf(_ground(at.x,at.y+1.0)-h)>0.7:
            continue
        var deciduous := i%4!=0
        var packed: PackedScene = BARE if deciduous else PINE
        var tree := packed.instantiate() as Node3D
        tree.name = "RidgeTree%03d" % i
        tree.position = Vector3(at.x,h,at.y)
        tree.rotation.y = random.randf_range(-PI,PI)
        tree.scale = Vector3.ONE*random.randf_range(0.77,1.17)
        LIVING_TREES.dress_mature_tree(tree,"broadleaf" if deciduous else "pine",LIVING_TREES.stand_variant(at,i))
        VEGETATION_STYLE.apply(tree)
        trees.add_child(tree)
        LIVING_TREES.ground_roots(tree,land)
        occupied.append(at)
        trees_placed += 1
        if deciduous:
            living_broadleaf += 1
        else:
            living_pines += 1
        accepted += 1
        if accepted>=60:
            break
    print("CROSSROADS_RIDGE_WOODLAND: trees=",accepted)

func _woodland_floor(trees: Node3D) -> void:
    var span := Vector2(PROFILE.WIDTH,PROFILE.DEPTH)
    var origin := Vector2(global_position.x,global_position.z)-span*0.5
    var map := Image.create_empty(roundi(span.x),roundi(span.y),false,Image.FORMAT_R8)
    var tree_index := 0
    for node in trees.get_children():
        var tree := node as Node3D
        var crown := tree.get_node_or_null("LivingCrown") as MeshInstance3D
        if crown==null:
            continue
        var bounds := crown.mesh.get_aabb()
        var center := Vector2(tree.global_position.x,tree.global_position.z)-origin
        var radius := Vector2(bounds.size.x,bounds.size.z)*tree.scale.x*0.64
        var extent := maxf(radius.x,radius.y)*1.11
        for row in range(maxi(0,floori(center.y-extent)),mini(map.get_height(),ceili(center.y+extent))):
            for col in range(maxi(0,floori(center.x-extent)),mini(map.get_width(),ceili(center.x+extent))):
                var offset := (Vector2(col+0.5,row+0.5)-center).rotated(tree.rotation.y)/radius
                var edge := 0.10*sin(offset.x*8.0+offset.y*5.0)
                var amount := 1.0-smoothstep(0.30,1.08,offset.length()+edge)
                if amount>map.get_pixel(col,row).r:
                    map.set_pixel(col,row,Color(amount,0,0))
        tree_index += 1
        if tree_index%12==0:
            await get_tree().process_frame
    var terrain := $Terrain/WalkableTerrainVisual as MeshInstance3D
    var surface := terrain.get_active_material(0) as ShaderMaterial
    surface.set_shader_parameter("woodland_map_rect",Vector4(origin.x,origin.y,span.x,span.y))
    surface.set_shader_parameter("woodland_mask",ImageTexture.create_from_image(map))
    var grass := get_node_or_null("AshfallGrassCoverage")
    if grass!=null and grass.has_method("set_woodland_mask"):
        grass.call("set_woodland_mask",map,Rect2(origin,span))

func _create_batches() -> void:
    var parent := Node3D.new()
    parent.name = "VegetationBatches"
    $LocalNature.add_child(parent)
    var alternate_shrub := LIVING_TREES.crown("shrub",false,false,1)
    var alternate_fern := UNDERSTORY.fern(1)
    var distant_grass := GRASS_LIBRARY.build(1,true)
    var shared := {"Grass":GRASS_LIBRARY.build(1),"Shrub":LIVING_TREES.crown("shrub"),"Fern":UNDERSTORY.fern()}
    for kind in BATCH_SOURCES.keys():
        var prefab: PackedScene = BATCH_SOURCES[kind]
        var sample: Node3D = Node3D.new() if prefab==null else prefab.instantiate() as Node3D
        if shared.has(kind):
            var plant := MeshInstance3D.new()
            plant.mesh = shared[kind]
            sample.add_child(plant)
        var sources := sample.find_children("*", "MeshInstance3D", true, false)
        if sample is MeshInstance3D:
            sources.push_front(sample)
        for key in batches.keys():
            if not str(key).begins_with(str(kind) + "|"):
                continue
            var placements: Array = batches[key]
            for i in range(sources.size()):
                var source := sources[i] as MeshInstance3D
                if source.mesh == null:
                    continue
                var local := source.transform
                var ancestor := source.get_parent()
                while ancestor is Node3D and ancestor != sample:
                    local = (ancestor as Node3D).transform * local
                    ancestor = ancestor.get_parent()
                var mm := MultiMesh.new()
                mm.transform_format = MultiMesh.TRANSFORM_3D
                mm.mesh = source.mesh
                if posmod(str(key).hash(),2)==1:
                    if kind=="Shrub":
                        mm.mesh = alternate_shrub
                    elif kind=="Fern":
                        mm.mesh = alternate_fern
                mm.instance_count = placements.size()
                for j in range(placements.size()):
                    var placement: Transform3D = placements[j]
                    mm.set_instance_transform(j, placement * local)
                var visual := MultiMeshInstance3D.new()
                visual.name = "%s_%d" % [str(key).replace("|", "_"), i]
                visual.multimesh = mm
                if source.material_override != null:
                    visual.material_override = VEGETATION_STYLE.material_for(source.material_override)
                visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                visual.visibility_range_end = 96.0 if kind=="Grass" else 175.0
                parent.add_child(visual)
                if kind in ["Shrub","Grass"]:
                    visual.visibility_range_end = 32.0
                    var low := MultiMeshInstance3D.new()
                    low.name = str(visual.name)+"Distance"
                    # Explicit allocation also works with the headless dummy
                    # renderer, whose MultiMesh buffer cannot be duplicated.
                    var low_mm := MultiMesh.new()
                    low_mm.transform_format = MultiMesh.TRANSFORM_3D
                    low_mm.mesh = LIVING_TREES.crown("shrub",true,false,posmod(str(key).hash(),2)) if kind=="Shrub" else distant_grass
                    low_mm.instance_count = placements.size()
                    for j in range(placements.size()):
                        var placement: Transform3D = placements[j]
                        low_mm.set_instance_transform(j,placement*local)
                    low.multimesh = low_mm
                    low.visibility_range_begin = 32.0
                    low.visibility_range_end = 175.0 if kind=="Shrub" else 96.0
                    low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    parent.add_child(low)
        sample.free()
        await get_tree().process_frame

func _ground(x: float, z: float) -> float:
    return land.surface_height_at(x,z)


func _install_woodland_atmosphere() -> void:
    var audio := get_node_or_null("EnvironmentalAudio")
    if audio==null or not audio.has_method("install_woodland"):
        return
    var pines: Array[Vector3] = []
    var broadleaf: Array[Vector3] = []
    var background := get_node_or_null("DistantLandscape")
    if background!=null and background.has_method("woodland_species_anchors"):
        pines.append_array(background.call("woodland_species_anchors","Pine"))
        broadleaf.append_array(background.call("woodland_species_anchors","Broadleaf"))
    var countryside := get_node_or_null("Countryside")
    if countryside!=null and countryside.has_method("woodland_species_anchors"):
        pines.append_array(countryside.call("woodland_species_anchors","Pine"))
        broadleaf.append_array(countryside.call("woodland_species_anchors","Broadleaf"))
    for path in ["LocalNature/TreeStands"]:
        var stand := get_node_or_null(path)
        if stand==null:
            continue
        for child in stand.get_children():
            if child is Node3D:
                var kind := str(child.get_meta("woodland_species",""))
                if kind=="pine":
                    pines.append(child.global_position)
                elif kind=="broadleaf":
                    broadleaf.append(child.global_position)
    audio.call("install_woodland",pines,broadleaf)

func _build_woodland_stories() -> void:
    var layer := WOODLAND_STORY.new()
    layer.name = "WoodlandStories"
    layer.production_enabled = true
    add_child(layer)
    var tree_anchors: Array[Vector2] = former_woodland_anchors.duplicate()
    for path in ["DistantLandscape","Countryside"]:
        var source := get_node_or_null(path)
        if source!=null and source.has_method("forest_floor_anchors"):
            tree_anchors.append_array(source.call("forest_floor_anchors"))
    var local := get_node_or_null("LocalNature/TreeStands")
    if local!=null:
        for tree in local.get_children():
            if tree is Node3D:
                tree_anchors.append(Vector2(tree.position.x,tree.position.z))
    var obstacles: Array[Vector3] = []
    var floor_layer := get_node_or_null("ForestFloor")
    if floor_layer!=null:
        var groups: Dictionary = floor_layer.get("placements")
        for key in groups:
            var kind := int(str(key).get_slice("|",0))
            for value in groups[key]:
                var pose: Transform3D = value
                var radius := FOREST_FLOOR.footprint(kind,pose.basis.get_scale().x)
                obstacles.append(Vector3(pose.origin.x,pose.origin.z,radius))
    # Include previously omitted shrub/stone/fern batch roots, country
    # understory and accepted ER02 stamps using CPU placement data.
    for key in batches:
        var kind := str(key).get_slice("|",0)
        var base_radius := 1.10 if kind=="Shrub" else 0.75
        for value in batches[key]:
            var pose: Transform3D = value
            obstacles.append(Vector3(pose.origin.x,pose.origin.z,base_radius*pose.basis.get_scale().x))
    var distant := get_node_or_null("DistantLandscape")
    if distant!=null:
        var groups: Dictionary = distant.get("placements")
        for key in groups:
            var kind := str(key).get_slice("|",0)
            if kind in ["Pine","Broadleaf","Grass"]:
                continue
            for value in groups[key]:
                var pose: Transform3D = value
                obstacles.append(Vector3(pose.origin.x,pose.origin.z,0.90*pose.basis.get_scale().x))
    var country := get_node_or_null("Countryside")
    if country!=null and country.has_method("woodland_obstacles"):
        obstacles.append_array(country.call("woodland_obstacles"))
    var stamps := get_node_or_null("LocalNature/ER02GroundDressing")
    if stamps!=null:
        for stamp in stamps.get_children():
            if stamp is Node3D:
                var footprint: Vector2 = stamp.get_meta("er02_footprint",Vector2.ZERO)
                obstacles.append(Vector3(stamp.position.x,stamp.position.z,footprint.length()*0.5+0.65))
    layer.rebuild(tree_anchors,obstacles)
    var grass := get_node_or_null("AshfallGrassCoverage") as Node3D
    if grass!=null:
        # Small irregular openings in existing grass along the old foot
        # traces. No continuous path, terrain modification or new grass.
        var exclusions: Array[Rect2] = grass.get("exclusion_rects")
        for site in layer.sites:
            var trail: Array[Vector2] = site["trail"]
            for i in range(trail.size()):
                if i%5==4:
                    continue
                var local_point := grass.to_local(Vector3(trail[i].x,0,trail[i].y))
                var center := Vector2(local_point.x,local_point.z)
                var size := Vector2(0.48,0.48)
                var rectangle := Rect2(center-size*0.5,size)
                if not exclusions.has(rectangle):
                    exclusions.append(rectangle)
        grass.set("exclusion_rects",exclusions)
