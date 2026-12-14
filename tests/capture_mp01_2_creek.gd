extends SceneTree
## Full Crossroads scene, real renderer, read-only art review.
## Daylight and moon review are controlled lighting, not shipped gameplay.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var land = PROFILE.new()
var output := ""
var records: Array[Dictionary] = []
var failed := false
var level: Node3D
var camera: Camera3D
var torch: SpotLight3D
var atmosphere: WorldEnvironment
var sun: DirectionalLight3D
var sky: MeshInstance3D
var production_env: Environment
var production_sun_transform: Transform3D
var production_sun_color: Color
var production_sun_energy: float
var production_sky_visible: bool

func _initialize() -> void:
    call_deferred("_run")

func _hide_ui(node: Node) -> void:
    if node is CanvasLayer:
        (node as CanvasLayer).hide()
    for child in node.get_children():
        _hide_ui(child)

func _ground(x: float,z: float) -> float:
    return land.surface_height_at(x,z)

func _run() -> void:
    output = OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name()=="headless" or OS.get_environment("ASHFALL_REVIEW_REVISION").is_empty():
        push_error("MP01.2 review requires a real renderer, output and revision")
        quit(1)
        return
    if DirAccess.make_dir_recursive_absolute(output)!=OK:
        quit(1)
        return
    # Set before scene construction: no persistent progression writes.
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    level = LEVEL.instantiate() as Node3D
    root.add_child(level)
    await process_frame
    await process_frame
    var creek = level.get_node_or_null("WesternCreek")
    if creek==null or not creek.has_node("Water"):
        push_error("MP01.2 review: live creek missing")
        quit(1)
        return
    level.process_mode = Node.PROCESS_MODE_DISABLED
    _hide_ui(level)
    var player := level.get_node("Player") as Node3D
    player.hide()
    var player_torch := player.get_node("Head/Flashlight") as SpotLight3D
    player_torch.hide()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    atmosphere = level.get_node("Atmosphere") as WorldEnvironment
    sun = level.get_node("OvercastDaylight") as DirectionalLight3D
    sky = level.get_node("VisibleSky") as MeshInstance3D
    production_env = atmosphere.environment
    production_sun_transform = sun.transform
    production_sun_color = sun.light_color
    production_sun_energy = sun.light_energy
    production_sky_visible = sky.visible
    camera = Camera3D.new()
    camera.fov = 67.0
    camera.far = 1800.0
    root.add_child(camera)
    camera.make_current()
    torch = SpotLight3D.new()
    torch.light_energy = player_torch.light_energy
    torch.light_color = player_torch.light_color
    torch.spot_range = player_torch.spot_range
    torch.spot_attenuation = player_torch.spot_attenuation
    torch.spot_angle_attenuation = player_torch.spot_angle_attenuation
    torch.spot_angle = player_torch.spot_angle
    torch.shadow_enabled = player_torch.shadow_enabled
    camera.add_child(torch)
    var bridge: Vector3 = creek.bridge_center
    var views: Array[Dictionary] = [
        {"id":"bridge_east_approach","eye":Vector3(bridge.x+11.0,_ground(bridge.x+11.0,bridge.z)+1.65,bridge.z),"target":bridge+Vector3.UP*0.35},
        {"id":"bridge_upstream","eye":bridge+Vector3.UP*1.65,"target":Vector3(land.creek_x(0.0),land.creek_water_y(0.0)+0.3,0.0)},
        _bank_view("north_rocky_bend",-112.0,-1.0),
        _bank_view("south_flood_terrace",104.0,1.0),
        {"id":"creek_corridor_oblique","eye":Vector3(-210.0,85.0,128.0),"target":Vector3(-130.0,0.0,-28.0)},
        {"id":"north_up_masterplan","eye":Vector3(0.0,220.0,0.0),"target":Vector3.ZERO,"ortho":true}
    ]
    for mode in ["day","moon_review","production_torch"]:
        _lighting(mode)
        for view in views:
            if mode=="production_torch" and (view.has("ortho") or view["id"]=="creek_corridor_oblique"):
                continue
            await _capture(view,mode)
    var manifest := FileAccess.open(output.path_join("mp01_2_review.json"),FileAccess.WRITE)
    if manifest==null:
        quit(1)
        return
    manifest.store_string(JSON.stringify({
        "revision":OS.get_environment("ASHFALL_REVIEW_REVISION"),
        "engine":Engine.get_version_info().string,
        "renderer":RenderingServer.get_current_rendering_method(),
        "resolution":[root.size.x,root.size.y],
        "scope":"actual Crossroads scene; frozen gameplay; controlled day/moon lighting and unchanged production night with review flashlight; not a traversal test",
        "water_segments":creek.water_segments,"bank_clumps":creek.bank_clumps,
        "stones":creek.creek_stones,"rejected_shore_rows":creek.shoreline_rejected_rows,
        "core_missing_rows":creek.core_water_missing_rows,"views":records
    },"  "))
    manifest.close()
    if failed or records.size()!=16 or creek.core_water_missing_rows!=0:
        quit(1)
        return
    print("MP01_2_CAPTURE: PASS views=",records.size())
    quit(0)

func _bank_view(label: String,z: float,side: float) -> Dictionary:
    var x: float = land.creek_x(z)+side*(land.creek_bank_width(z,side)+1.8)
    var look_z := z+9.0
    return {"id":label,"eye":Vector3(x,_ground(x,z)+1.65,z),"target":Vector3(land.creek_x(look_z),land.creek_water_y(look_z)+0.25,look_z)}

func _lighting(mode: String) -> void:
    torch.visible = mode=="production_torch"
    if mode=="production_torch":
        atmosphere.environment = production_env
        sun.transform = production_sun_transform
        sun.light_color = production_sun_color
        sun.light_energy = production_sun_energy
        sky.visible = production_sky_visible
        return
    sky.hide()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    if mode=="day":
        env.background_color = Color(0.59,0.65,0.68)
        env.ambient_light_color = Color(0.70,0.75,0.78)
        env.ambient_light_energy = 0.65
        sun.light_color = Color(1.0,0.94,0.82)
        sun.light_energy = 0.9
        sun.rotation_degrees = Vector3(-48,-42,0)
    else:
        env.background_color = Color(0.035,0.044,0.065)
        env.ambient_light_color = Color(0.48,0.53,0.60)
        env.ambient_light_energy = 0.22
        sun.light_color = Color(0.66,0.76,1.0)
        sun.light_energy = 0.33
        sun.rotation_degrees = Vector3(-37,-35,0)
    atmosphere.environment = env

func _capture(view: Dictionary,mode: String) -> void:
    var eye: Vector3 = view["eye"]
    var target: Vector3 = view["target"]
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL if view.has("ortho") else Camera3D.PROJECTION_PERSPECTIVE
    camera.size = 1000.0
    camera.global_position = eye
    camera.look_at(target,Vector3(0,0,-1) if view.has("ortho") else Vector3.UP)
    for i in range(5):
        await RenderingServer.frame_post_draw
    var label: String = view["id"]+"-"+mode
    var shot := root.get_texture().get_image()
    if shot==null or shot.is_empty() or shot.save_png(output.path_join(label+".png"))!=OK:
        push_error("MP01.2 capture failed: "+label)
        failed = true
        return
    records.append({"view":label,"lighting":mode,"eye":[eye.x,eye.y,eye.z],"target":[target.x,target.y,target.z],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
    print("MP01_2_CAPTURE: ",label)
