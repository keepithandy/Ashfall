extends SceneTree
## Repeatable art review of the real level. Does not modify saved profiles.
## ASHFALL_SCREENSHOT_DIR is required; ASHFALL_REVIEW_DAY=1 adds neutral
## inspection lighting (explicitly labelled, never used by the shipped level).
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
var land = PROFILE.new()
var records: Array[Dictionary] = []
var output: String
var level: Node3D
var camera: Camera3D
var measurements: Dictionary = {}

func _measure() -> void:
    # Art-only renderer sample: frozen mission/player, live environmental
    # animation. Report wall-frame percentiles, not inferred gameplay FPS.
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    for i in range(30):
        await process_frame
    var times: Array[float] = []
    var last := Time.get_ticks_usec()
    for i in range(180):
        await process_frame
        var now := Time.get_ticks_usec()
        times.append(float(now-last)/1000.0)
        last = now
    times.sort()
    measurements = {"view":"01-arrival","frames":times.size(),"vsync":"disabled","scope":"art review; player and mission processing frozen","median_ms":times[90],"p95_ms":times[171],"p99_ms":times[178]}

func _initialize() -> void:
    call_deferred("_run")

func _ground(x: float,z: float,h: float=1.66) -> Vector3:
    return Vector3(x,land.surface_height_at(x,z)+h,z)

func _shot(label: String,at: Vector3,target: Vector3,torch: bool=false) -> void:
    var filter := OS.get_environment("ASHFALL_REVIEW_FILTER")
    if not filter.is_empty() and label not in filter.split(","):
        return
    camera.global_position = at
    camera.look_at(target)
    camera.get_node("ReviewTorch").visible = torch
    for i in range(4):
        await process_frame
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    if frame==null or frame.is_empty() or frame.save_png(output.path_join(label+".png"))!=OK:
        push_error("Review capture failed: "+label)
        quit(1)
        return
    records.append({"view":label,"camera":[at.x,at.y,at.z],"target":[target.x,target.y,target.z],"flashlight":torch,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
    print("ASHFALL_ASSET_REVIEW: captured ",label)

func _vehicle_views() -> void:
    for child in level.get_node("CivilianVehicles").get_children():
        var vehicle := child as Node3D
        var kind := str(vehicle.get_meta("vehicle_kind"))
        var name := str(vehicle.name)
        var front_camera := Vector3(-3.7,1.8,4.9) if kind=="tractor" else Vector3(3.7,1.8,4.9)
        await _shot("vehiclefront-"+name,vehicle.to_global(front_camera),vehicle.to_global(Vector3(0,0.95,0)),true)
        await _shot("vehiclerear-"+name,vehicle.to_global(Vector3(-3.7,1.8,-4.9)),vehicle.to_global(Vector3(0,0.95,0)),true)
        var side_camera := Vector3(-4.7,1.3,0.2) if name=="SouthParkedSaloon" else Vector3(4.7,1.3,0.2)
        await _shot("vehicleside-"+name,vehicle.to_global(side_camera),vehicle.to_global(Vector3(0,0.95,0)),true)
        var eye := Vector3(0.36,1.29,-0.10)
        var dash := Vector3(0.25,1.10,0.72)
        if kind=="tractor":
            eye = Vector3(0,1.7,-0.87)
            dash = Vector3(0,1.32,0.5)
        await _shot("vehiclecabin-"+name,vehicle.to_global(eye),vehicle.to_global(dash),true)
        var half := 2.35 if kind=="van" else (1.925 if kind=="hatch" else 2.225)
        var hub := Vector3(0.885 if kind=="van" else 0.795,0.35,half-0.75)
        if kind=="tractor":
            hub = Vector3(1.02,0.74,-0.85)
        await _shot("vehiclewheel-"+name,vehicle.to_global(hub+Vector3(1.1,0.35,0.70)),vehicle.to_global(hub),true)
        var overhead_camera := Vector3(0,4.9,-5.8) if kind=="tractor" else Vector3(3.8,3.6,4.9)
        await _shot("vehicleoverhead-"+name,vehicle.to_global(overhead_camera),vehicle.to_global(Vector3(0,0.95,0)),true)

func _public_views(day: bool) -> void:
    var locations: Dictionary = {}
    for site in DESTINATIONS.SITES:
        locations[site["name"]] = level.get_node("VillageDestinations/"+site["name"])
    locations["VillageCommunityHall"] = level.get_node("EverydayWorld/VillageCommunityHall")
    locations["SouthRoadSafehouse"] = level.get_node("FieldExpedition/ExpeditionProps/SouthRoadSafehouse")
    for label in locations:
        var building := locations[label] as Node3D
        var half: Vector2 = building.get_meta("interior_size")*0.5
        var front := Vector2(-half.x*0.68,half.y+5.6)
        var front_world := building.to_global(Vector3(front.x,0,front.y))
        await _shot("public-front-"+label,_ground(front_world.x,front_world.z),building.to_global(Vector3(0,1.85,half.y)),not day)
        var rear := building.to_global(Vector3(half.x+4.6,0,-half.y-3.8))
        await _shot("public-rear-"+label,_ground(rear.x,rear.z),building.to_global(Vector3(half.x*0.3,1.65,-half.y*0.68)),not day)
        await _shot("public-roof-"+label,building.to_global(Vector3(half.x+4.6,8.6,half.y+5.2)),building.to_global(Vector3(0,2.45,0)),false)
        await _shot("public-room-"+label,building.to_global(Vector3(-half.x*0.27,1.66,half.y-0.64)),building.to_global(Vector3(half.x*0.13,1.05,-half.y*0.61)),not day)
        await _shot("public-entry-"+label,building.to_global(Vector3(half.x*0.41,1.66,half.y+2.6)),building.to_global(Vector3(0,1.95,half.y)),not day)

func _save_manifest(day: bool,torch: SpotLight3D) -> void:
    var file := FileAccess.open(output.path_join("capture-manifest.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),"inspection_day":day,"sun_shadows_disabled":OS.get_environment("ASHFALL_REVIEW_NO_SUN_SHADOWS")=="1","torch_shadows_disabled":OS.get_environment("ASHFALL_REVIEW_NO_TORCH_SHADOWS")=="1","torch_bias":torch.shadow_bias,"torch_normal_bias":torch.shadow_normal_bias,"revision":OS.get_environment("ASHFALL_REVIEW_REVISION"),"resolution":[root.size.x,root.size.y],"art_frame_sample":measurements,"views":records},"  "))
    print("ASHFALL_ASSET_REVIEW: PASS views=",records.size()," inspection_day=",day)
    quit(0)

func _run() -> void:
    output = OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        push_error("Art review requires a real renderer and ASHFALL_SCREENSHOT_DIR")
        quit(1)
        return
    DirAccess.make_dir_recursive_absolute(output)
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    level = LEVEL.instantiate()
    # Hold the inspection lighting across every shot, including manual overrides below.
    level.set("sky_cycle_minutes",0.0)
    if OS.get_environment("ASHFALL_REVIEW_DAY")=="1":
        level.set("sky_hour",14.0)
    root.add_child(level)
    current_scene = level
    for i in range(12):
        await process_frame
    var player := level.get_node("Player")
    player.set_physics_process(false)
    player.set_process_input(false)
    level.get_node("FieldExpedition").set_process(false)
    for layer in level.find_children("*","CanvasLayer",true,false):
        (layer as CanvasLayer).hide()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    camera = Camera3D.new()
    camera.name = "AssetReviewCamera"
    camera.fov = 68.0
    camera.near = 0.08
    camera.far = 690.0
    level.add_child(camera)
    camera.make_current()
    var torch := level.get_node("Player/Head/Flashlight").duplicate() as SpotLight3D
    torch.name = "ReviewTorch"
    torch.shadow_enabled = OS.get_environment("ASHFALL_REVIEW_NO_TORCH_SHADOWS")!="1"
    if not OS.get_environment("ASHFALL_REVIEW_TORCH_BIAS").is_empty():
        torch.shadow_bias = float(OS.get_environment("ASHFALL_REVIEW_TORCH_BIAS"))
        torch.shadow_normal_bias = 2.0
    camera.add_child(torch)
    var day := OS.get_environment("ASHFALL_REVIEW_DAY")=="1"
    var architecture := OS.get_environment("ASHFALL_REVIEW_ARCHITECTURE")=="1"
    var public_places := OS.get_environment("ASHFALL_REVIEW_PUBLIC")=="1"
    if public_places:
        level.get_node("VisibleSky").get_active_material(0).set_shader_parameter("cloud_speed",0.0)
    if OS.get_environment("ASHFALL_REVIEW_NO_SUN_SHADOWS")=="1":
        level.get_node("OvercastDaylight").shadow_enabled = false
    if day:
        var env: Environment = level.get_node("Atmosphere").environment
        env.ambient_light_color = Color(0.71,0.75,0.80)
        env.ambient_light_energy = 0.65
        env.fog_light_color = Color(0.39,0.44,0.49)
        var sun := level.get_node("OvercastDaylight") as DirectionalLight3D
        sun.light_color = Color(1.0,0.95,0.85)
        sun.light_energy = 0.95
        level.get_node("VisibleSky").get_active_material(0).set_shader_parameter("night_mode",false)
    if OS.get_environment("ASHFALL_REVIEW_STAMPS")=="1":
        await _stamp_views(day)
        _save_manifest(day,torch)
        return
    if OS.get_environment("ASHFALL_REVIEW_ER03")=="1":
        await _er03_views(day)
        _save_manifest(day,torch)
        return
    await _shot("01-arrival",_ground(-2.4,174),_ground(-7,128,2))
    if OS.get_environment("ASHFALL_REVIEW_MEASURE")=="1":
        await _measure()
    if public_places:
        await _public_views(day)
        _save_manifest(day,torch)
        return
    if OS.get_environment("ASHFALL_REVIEW_VEHICLES")=="1":
        await _vehicle_views()
        _save_manifest(day,torch)
        return
    for site in PROFILE.HOMES:
        var home := level.get_node("Houses/"+str(site["name"])) as Node3D
        var half: Vector2 = land.house_dimensions(str(site["kind"]))*0.5
        await _shot("house-"+str(home.name),home.to_global(Vector3(0.7,1.85,half.y+9)),home.to_global(Vector3(0,2.0,0)))
        if architecture:
            await _shot("rear-"+str(home.name),home.to_global(Vector3(-0.7,1.85,-half.y-9)),home.to_global(Vector3(0,2.0,0)))
            await _shot("side-"+str(home.name),home.to_global(Vector3(-half.x-7,1.85,0.7)),home.to_global(Vector3(0,2.0,0)))
        if str(site["kind"]) in ["white","green","ochre","blue_sill","lane_brick"]:
            # One representative interior per design, and the benchmark.
            var idx := PROFILE.HOMES.find(site)
            if idx<5 or architecture:
                var room_x := 2.45 if str(site["kind"])=="lane_brick" else -(half.x+1.4)*0.5
                await _shot("interior-"+str(home.name),home.to_global(Vector3(room_x,1.85,half.y-1.6)),home.to_global(Vector3(room_x,0.9,-half.y+1.5)),true)
                if architecture:
                    await _shot("roof-"+str(home.name),home.to_global(Vector3(half.x+8,8.5,-half.y-8)),home.to_global(Vector3(0,3.3,0)))
                    var desk := home.get_node("InteriorFinish/Furnishings/WorkTable") as Node3D
                    await _shot("furniture-"+str(home.name),desk.to_global(Vector3(-1.4,1.30,-1.4)),desk.to_global(Vector3(0,0.70,0)),true)
                    var cabinet := home.get_node("InteriorFinish/Furnishings/StorageCabinet") as Node3D
                    # Stand behind the benchmark's bathroom partition, in the
                    # cabinet aisle, so its wall does not occlude the review.
                    var joinery_camera := Vector3(-0.75,1.45,1.0) if str(home.name)=="SouthWhiteYard" else Vector3(0.75,1.45,1.65)
                    await _shot("joinery-"+str(home.name),cabinet.to_global(joinery_camera),cabinet.to_global(Vector3(0,0.9,0)),true)
                    if str(home.name)=="SouthWhiteYard":
                        await _shot("bathroom-SouthWhiteYard",home.to_global(Vector3(3.52,1.80,-0.65)),home.to_global(Vector3(3.61,0.97,-2.24)),true)
    await _shot("02-vehicle",_ground(-18.1,154.2,1.35),_ground(-21.65,150.5,0.85),true)
    await _shot("03-woodland",_ground(-58,125),_ground(-71,115,3.2),true)
    await _shot("04-verge",_ground(-9.5,161,1.15),_ground(-12.5,151,0.15),true)
    await _shot("05-village-services",_ground(18,49),_ground(27,42,1.7),true)
    await _shot("06-countryside",_ground(-83,150,2),_ground(-130,40,3))
    _save_manifest(day,torch)

func _er03_views(day: bool) -> void:
    # Real Crossroads geometry; no inspection-only props are added.
    for idx in [0,2,4,9]:
        var site: Dictionary = PROFILE.HOMES[idx]
        var home := level.get_node("Houses/"+str(site["name"])) as Node3D
        var half: Vector2 = land.house_dimensions(str(site["kind"]))*0.5
        var label := str(home.name)
        await _shot("er03-foundation-"+label,home.to_global(Vector3(half.x+2.7,1.35,0.4)),home.to_global(Vector3(half.x,0.45,0.2)),not day)
        await _shot("er03-roof-"+label,home.to_global(Vector3(half.x+5.0,6.6,-half.y-4.0)),home.to_global(Vector3(0,3.1,0)),not day)
        for child in home.find_children("*","Node3D",true,false):
            var window := child as Node3D
            var original := window.has_node("WindowJamb") and window.has_node("FrameRail")
            var modular := window.has_node("PaintedSill") and window.has_node("OldGlazing")
            if not original and not modular:
                continue
            var y := -0.80 if original else 0.935
            await _shot("er03-sill-"+label,window.to_global(Vector3(0.6,y+0.5,2.6)),window.to_global(Vector3(0,y-0.3,0)),not day)
            break
        var boards := level.get_node_or_null("HomesteadBoundaries/Homesteads/"+label+"/WeatheredBoards") as MultiMeshInstance3D
        if boards!=null and boards.multimesh.instance_count>0:
            var board := boards.global_transform*boards.multimesh.get_instance_transform(0)
            var direction := board.basis.z.normalized()
            await _shot("er03-fence-"+label,board.origin+direction*2.4+Vector3.UP*0.65,board.origin,not day)

func _stamp_views(day: bool) -> void:
    # Sample actual placed stamps rather than arbitrary candidate positions.
    for layer_name in ["ER01VegetationStamps","ER02GroundDressing"]:
        var layer := level.get_node_or_null("LocalNature/"+layer_name)
        if layer==null or layer.get_child_count()==0:
            push_error("Missing production stamp layer "+layer_name)
            continue
        for stamp in layer.get_children():
            var at: Vector3 = stamp.global_position
            var view := _ground(at.x+2.8,at.z+2.5,1.65)
            await _shot("stamp-"+layer_name+"-"+str(stamp.name),view,_ground(at.x,at.z,0.2),not day)
