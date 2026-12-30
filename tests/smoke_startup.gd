extends SceneTree
## Exercise the actual F5 entry path and reject a uniform or entirely unlit world frame.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var terrain = PROFILE.new()
var first_ready_frame: Image

func _initialize() -> void:
    call_deferred("_run")

func _capture_first_ready_frame() -> void:
    if first_ready_frame!=null or current_scene==null or current_scene.name!="Crossroads":
        return
    var field := current_scene.get_node_or_null("FieldExpedition")
    if field==null or not bool(field.get("ready_for_play")) or root.get_camera_3d()==null:
        return
    first_ready_frame = root.get_texture().get_image()
    if first_ready_frame!=null and not first_ready_frame.is_empty():
        RenderingServer.frame_post_draw.disconnect(_capture_first_ready_frame)
    else:
        first_ready_frame = null

func _run() -> void:
    RenderingServer.frame_post_draw.connect(_capture_first_ready_frame)
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    var start_ms := Time.get_ticks_msec()
    var boot := BOOT.instantiate()
    boot.start_in_verbove=false
    root.add_child(boot)
    current_scene = boot
    var deadline := Time.get_ticks_msec()+180000
    var enter_button := boot.get_node("Center/Stack/Actions/Enter") as Button
    while enter_button.disabled:
        if Time.get_ticks_msec()>deadline:
            push_error("Intro did not finish loading")
            quit(1)
            return
        await process_frame
    var version := str(ProjectSettings.get_setting("application/config/version"))
    var version_label := boot.get_node("Center/Stack/Version") as Label
    if version.is_empty() or not version_label.text.contains(version) or current_scene!=boot or root.get_camera_3d()!=null:
        push_error("Intro version missing or world entered before confirmation")
        quit(1)
        return
    await RenderingServer.frame_post_draw
    var intro_output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not intro_output.is_empty() and root.get_texture().get_image().save_png(intro_output.path_join("00-intro.png"))!=OK:
        push_error("Could not save intro screenshot")
        quit(1)
        return
    print("ASHFALL_INTRO: PASS version=",version," waits_for_enter=true")
    enter_button.pressed.emit()
    while current_scene == null or current_scene.name != "Crossroads":
        if Time.get_ticks_msec()>deadline:
            push_error("Startup did not reach Crossroads")
            quit(1)
            return
        await process_frame
    print("ASHFALL_STARTUP: scene entered at ",Time.get_ticks_msec()-start_ms," ms")
    # Physics grounding is independently exercised by the headless level gate.
    # Wait for actual deferred scene construction, then sample one real frame
    # instead of rendering twelve redundant frames on software rasterization.
    var field := current_scene.get_node_or_null("FieldExpedition")
    while field==null or not bool(field.get("ready_for_play")):
        if Time.get_ticks_msec()>deadline:
            push_error("Startup scene construction did not finish")
            quit(1)
            return
        await process_frame
        field = current_scene.get_node_or_null("FieldExpedition")
    if root.get_camera_3d()==null:
        push_error("Startup has no active camera")
        quit(1)
        return
    var hub := field.get_node_or_null("ExpeditionProps/SouthRoadSafehouse") as Node3D
    var startup_player := current_scene.get_node_or_null("Player") as CharacterBody3D
    if hub==null or startup_player==null:
        push_error("Normal launch did not construct the live police safehouse and player")
        quit(1)
        return
    var reception_arrival: Vector3 = hub.call("arrival_position")
    var saved_arrival: Vector3 = startup_player.get("spawn_position")
    if saved_arrival.distance_to(reception_arrival)>0.01 or startup_player.global_position.distance_to(reception_arrival)>0.75 or not is_equal_approx(float(startup_player.get("spawn_yaw")),float(hub.call("arrival_yaw"))):
        push_error("Normal launch did not start at police reception")
        quit(1)
        return
    if hub.get_node_or_null("PoliceStation/Interiors/PublicLobby/ReceptionCounter")==null or field.get_node_or_null("FieldInterface/FieldScreen/SurvivalHUD")==null or str(field.get("installation_stage"))!="complete":
        push_error("Live police station or V7 HUD not installed on F5 launch")
        quit(1)
        return
    print("ASHFALL_POLICE_ARRIVAL: PASS position=",startup_player.global_position)
    var sky_mesh := current_scene.get_node_or_null("VisibleSky") as MeshInstance3D
    var atmosphere := current_scene.get_node_or_null("Atmosphere") as WorldEnvironment
    if sky_mesh==null or atmosphere==null or atmosphere.environment.sky.process_mode!=Sky.PROCESS_MODE_QUALITY:
        push_error("Animated visual sky and static lighting sky not separated")
        quit(1)
        return
    var visual_material := sky_mesh.get_active_material(0) as ShaderMaterial
    if visual_material==null or not visual_material.shader.code.contains("TIME*cloud_speed") or not atmosphere.environment.sky.sky_material is ShaderMaterial:
        push_error("Visible cloud animation material missing")
        quit(1)
        return
    var lighting_material := atmosphere.environment.sky.sky_material as ShaderMaterial
    if not bool(visual_material.get_shader_parameter("night_mode")) or not bool(lighting_material.get_shader_parameter("night_mode")):
        push_error("Production nighttime sky is not enabled")
        quit(1)
        return
    if not is_equal_approx(float(visual_material.get_shader_parameter("night_moon_radius")),0.06) or float(visual_material.get_shader_parameter("star_strength"))<0.99:
        push_error("Production full moon or star map has reverted")
        quit(1)
        return
    var moonlight := current_scene.get_node_or_null("OvercastDaylight") as DirectionalLight3D
    if moonlight==null or not is_equal_approx(moonlight.light_energy,0.16) or not moonlight.shadow_enabled or not is_equal_approx(atmosphere.environment.ambient_light_energy,0.030) or atmosphere.environment.ambient_light_sky_contribution>0.001 or atmosphere.environment.reflected_light_source!=Environment.REFLECTION_SOURCE_DISABLED:
        push_error("Production restrained moonlight settings are not active")
        quit(1)
        return
    if not is_equal_approx(float(lighting_material.get_shader_parameter("night_moon_radius")),0.06) or float(lighting_material.get_shader_parameter("star_strength"))<0.99:
        push_error("Native editor/fallback sky is missing the new preset")
        quit(1)
        return
    if lighting_material.shader.code.contains("TIME*"):
        push_error("Lighting cubemap has a time dependency")
        quit(1)
        return
    print("ASHFALL_STARTUP: requesting first rendered frame")
    # The first post-draw callback may have already sampled Crossroads while
    # the scene-change await resumed. Do not force a second expensive render.
    while first_ready_frame==null:
        await RenderingServer.frame_post_draw
        if Time.get_ticks_msec()>start_ms+360000 and first_ready_frame==null:
            push_error("No qualifying Crossroads frame rendered")
            quit(1)
            return
    var image := first_ready_frame
    print("ASHFALL_STARTUP: sampled visible frame at ",Time.get_ticks_msec()-start_ms," ms")
    if image==null or image.is_empty():
        push_error("Startup produced no rendered frame")
        quit(1)
        return
    var light := 0
    var low := 1.0
    var high := 0.0
    # Interior screen region excludes HUD and window edges.
    for row in range(1,9):
        for col in range(1,13):
            var p := image.get_pixel(int(image.get_width()*float(col)/13.0),int(image.get_height()*float(row)/9.0))
            var value := p.r*0.2126+p.g*0.7152+p.b*0.0722
            low=minf(low,value)
            high=maxf(high,value)
            if value>0.055:
                light+=1
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not output.is_empty():
        if image.save_png(output.path_join("00-startup.png"))!=OK:
            push_error("Could not save startup screenshot")
            quit(1)
            return
    print("ASHFALL_STARTUP_FRAME: lit_samples=",light,"/96 range=",high-low)
    # Deep interior shadows are allowed with the flashlight off. Still
    # require a real, nonuniform illuminated view from the active player.
    if light<1 or high-low<0.045:
        var flashlight := current_scene.get_node("Player/Head/Flashlight") as SpotLight3D
        var was_visible := flashlight.visible
        flashlight.visible = true
        await process_frame
        await RenderingServer.frame_post_draw
        var lit_frame := root.get_texture().get_image()
        flashlight.visible = was_visible
        if lit_frame==null or lit_frame.is_empty():
            push_error("Flashlight probe produced no frame")
            quit(1)
            return
        var lit_low := 1.0
        var lit_high := 0.0
        var increased := 0
        for row in range(1,9):
            for col in range(1,13):
                var x := int(lit_frame.get_width()*float(col)/13.0)
                var y := int(lit_frame.get_height()*float(row)/9.0)
                var p := lit_frame.get_pixel(x,y)
                var value := p.get_luminance()
                lit_low=minf(lit_low,value)
                lit_high=maxf(lit_high,value)
                if value-image.get_pixel(x,y).get_luminance()>0.02:
                    increased+=1
        if lit_high-lit_low<0.045 or increased<1:
            push_error("Flashlight probe did not reveal visible world detail")
            quit(1)
            return
        print("ASHFALL_FLASHLIGHT_PROBE: increased_samples=",increased)
        lit_frame = null
    var vehicles := current_scene.get_node_or_null("CivilianVehicles")
    var everyday := current_scene.get_node_or_null("EverydayWorld")
    if vehicles==null or everyday==null or int(vehicles.get("vehicles"))!=6 or int(everyday.get("sheds"))!=3:
        push_error("Civilian vehicle or everyday yard generation incomplete")
        quit(1)
        return
    if int(vehicles.get("weathered_vehicles"))!=6 or int(vehicles.get("windshield_wipers"))!=10:
        push_error("Vehicle realism pass incomplete")
        quit(1)
        return
    if int(everyday.get("abandoned_yards"))<10 or int(everyday.get("debris_pieces"))<40 or (everyday.get("shed_searchables") as Dictionary).size()!=3:
        push_error("Exterior abandonment or shed loot generation incomplete")
        quit(1)
        return
    if int(everyday.get("shaped_bins"))!=int(everyday.get("bins")) or int(everyday.get("shaped_bins"))<1:
        push_error("Missing shaped household props")
        quit(1)
        return
    if int(everyday.get("public_story_scenes"))!=2:
        push_error("Missing public abandonment scenes")
        quit(1)
        return
    var living := current_scene.get_node_or_null("LivingLandscape")
    if living==null:
        push_error("Living landscape missing from Crossroads")
        quit(1)
        return
    if int(living.get("verge_growth_attempts"))!=1600 or int(living.get("verge_growth_placements"))<400 or int(current_scene.get("sidewalk_joint_meshes"))!=2 or int(current_scene.get("crown_variants_used"))!=0:
        push_error("Landscape realism pass incomplete")
        quit(1)
        return
    var grass := int(living.get("grass_placements"))
    var orchards := int(living.get("orchard_canopies"))
    var gardens := int(living.get("vegetable_gardens"))
    var stores := int(living.get("wood_stores"))
    print("CROSSROADS_LIVING_RECEIPT: grass=",grass," orchard=",orchards," gardens=",gardens," wood_stores=",stores)
    if grass<3500 or int(living.get("understory_count"))<400 or orchards!=0 or gardens!=4 or stores!=4 or int(living.get("verge_stones"))<400 or int(living.get("verge_batches"))<8:
        push_error("Living landscape generation incomplete")
        quit(1)
        return
    var field_light := current_scene.get_node("Player/Head/Flashlight") as SpotLight3D
    if root.positional_shadow_atlas_size<4096 or root.positional_shadow_atlas_16_bits or root.positional_shadow_atlas_quad_0!=Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1:
        push_error("Flashlight shadow atlas precision preset missing")
        quit(1)
        return
    if not field_light.shadow_enabled or not is_equal_approx(field_light.shadow_bias,0.40) or not is_equal_approx(field_light.shadow_normal_bias,3.0) or not is_equal_approx(field_light.spot_range,15.0) or not is_equal_approx(field_light.spot_attenuation,2.0):
        push_error("Flashlight shadow bias, range or attenuation preset missing")
        quit(1)
        return
    var interiors := current_scene.get_node("InteriorFinishing")
    var homes := int(interiors.get("household_count"))
    var chairs := int(interiors.get("chairs"))
    var ranges := int(interiors.get("cooking_ranges"))
    var curtains := int(interiors.get("curtained_windows"))
    print("CROSSROADS_HOUSEHOLD_RECEIPT: homes=",homes," chairs=",chairs," ranges=",ranges," windows=",curtains)
    var v2 := current_scene.get_node_or_null("Houses/WornWhiteHouse")
    if v2==null or not bool(v2.get_meta("residential_v2_active",false)) or not v2.has_node("BuiltCottage/KitchenDining/KitchenChair") or not v2.has_node("BuiltCottage/Bedroom/HalfPackedCase"):
        push_error("Default residential V2 did not install")
        quit(1)
        return
    # Legacy counts exclude the separately authored V2 house.
    if homes!=12 or chairs!=11 or ranges!=5 or curtains<18 or int(interiors.get("electrical_fixtures"))!=33 or (interiors.get("operable_cabinets") as Dictionary).size()!=12:
        push_error("Residential identity generation incomplete")
        quit(1)
        return
    if int(interiors.get("realistic_houses"))!=11 or int(interiors.get("rounded_textiles"))!=55 or int(interiors.get("drainage_runs"))!=20 or int(interiors.get("aged_wall_faces"))<44 or int(interiors.get("window_repairs"))<12:
        push_error("Residential realism pass incomplete")
        quit(1)
        return
    if int(interiors.get("porch_lights"))!=3 or int(interiors.get("abandoned_rooms"))!=11:
        push_error("Night residential dressing incomplete")
        quit(1)
        return
    var services := current_scene.get_node_or_null("VillageInfrastructure")
    if services==null:
        push_error("Village services node missing")
        quit(1)
        return
    if int(services.get("evacuation_landmarks"))!=1:
        push_error("Missing southern evacuation landmark")
        quit(1)
        return
    var expected := {"poles":14,"wire_spans":13,"mailboxes":12,"benches":4,"barrels":4,"wells":1,"clotheslines":1,"wheelbarrows":2,"shelters":1,"signs":1}
    for key in expected:
        if int(services.get(key))!=int(expected[key]):
            push_error("Incomplete village infrastructure: "+str(key))
            quit(1)
            return
    if int(services.get("drains"))<90:
        push_error("Incomplete roadside runoff")
        quit(1)
        return
    print("CROSSROADS_SERVICES_RECEIPT: ",expected," drainage_segments=",services.get("drains"))
    var wayfinding := current_scene.get_node_or_null("VillageInfrastructure/VillageServices/VillageWayfinding")
    if wayfinding==null or int(services.get("address_plates"))!=12:
        push_error("Missing physical wayfinding")
        quit(1)
        return
    var navigation_counts := {"direction_posts":4,"sign_panels":6,"public_boards":1,"map_residences":12,"map_destinations":5,"public_notices":1}
    for key in navigation_counts:
        if int(wayfinding.get(key))!=int(navigation_counts[key]):
            push_error("Incomplete wayfinding: "+str(key))
            quit(1)
            return
    print("CROSSROADS_WAYFINDING_RECEIPT: ",navigation_counts," addresses=12")
    var destinations := current_scene.get_node_or_null("VillageDestinations")
    if destinations==null or int(destinations.get("buildings"))!=5 or int(destinations.get("entrances"))!=5 or int(destinations.get("shelving_units"))!=6 or int(destinations.get("stock_crates"))!=19 or int(destinations.get("trucks"))!=1 or int(destinations.get("repair_bays"))!=1 or int(destinations.get("utility_cabinets"))!=3 or int(destinations.get("equipment_racks"))!=2:
        push_error("Incomplete village destinations")
        quit(1)
        return
    var detail_counts := {"destination_dressings":5,"shop_stock":30,"sack_stacks":6,"workshop_equipment":4,"notice_boards":5,"service_labels":14,"agricultural_trailers":1,"detailed_roofs":10}
    for key in detail_counts:
        if int(destinations.get(key))!=int(detail_counts[key]):
            push_error("Missing destination detail: "+str(key))
            quit(1)
            return
    print("CROSSROADS_DETAIL_RECEIPT: ",detail_counts)
    print("CROSSROADS_DESTINATION_RECEIPT: buildings=5 entrances=5 shelves=6 crates=19 trucks=1 repair_bays=1 cabinets=3 equipment_racks=2")
    var expedition := current_scene.get_node_or_null("FieldExpedition")
    if expedition==null or not bool(expedition.get("ready_for_play")):
        push_error("Field expedition did not initialize")
        quit(1)
        return
    var expedition_props = expedition.get("props")
    if expedition_props==null or int(expedition_props.get("spawned"))!=6 or int(expedition_props.get("item_visual_count"))!=20:
        push_error("Expedition supply cases or contents missing")
        quit(1)
        return
    print("CROSSROADS_EXPEDITION_STARTUP: sources=6 stock_visuals=20")
    # The release gate needs the production frame, not every art-review angle.
    # Full screenshot collection is separately available for manual runs.
    if not output.is_empty() and OS.get_environment("ASHFALL_FULL_ART_REVIEW")=="1":
        var photo := Camera3D.new()
        photo.fov = 70.0
        photo.far = 690.0
        current_scene.add_child(photo)
        photo.make_current()
        # Render the actual level from fixed eye-height art-review viewpoints.
        # These are not claims of a completed player traversal.
        var views := [
            ["05-garden",Vector2(40.5,128.6),Vector2(37.8,131.2),0.6],
            ["06-firewood",Vector2(-45.0,79.0),Vector2(-42.0,82.0),0.5],
            ["07-orchard",Vector2(39.0,61.0),Vector2(42.0,59.4),3.5],
            ["08-road-and-verge",Vector2(5.1,157.0),Vector2(0.0,127.0),1.25],
            ["11-village-shelter",Vector2(2.0,161.0),Vector2(8.4,158.0),1.30],
            ["12-powerline",Vector2(-5.0,185.0),Vector2(-11.0,159.0),5.2],
            ["13-well",Vector2(39.0,3.5),Vector2(40.3,0.0),0.9],
            ["14-wheelbarrow",Vector2(-42.0,46.0),Vector2(-39.7,49.2),0.5],
            ["15-general-store",Vector2(7.0,97.0),Vector2(18.0,95.0),1.9],
            ["16-agricultural-depot",Vector2(-83.0,68.0),Vector2(-66.0,65.0),2.0],
            ["17-workshop",Vector2(8.0,-18.0),Vector2(20.0,-20.0),1.9],
            ["18-utility-station",Vector2(8.0,-80.0),Vector2(18.0,-83.0),1.6],
            ["19-equipment-shed",Vector2(-83.0,95.0),Vector2(-66.0,92.0),1.8],
            ["20-farm-trailer",Vector2(-72.0,75.0),Vector2(-66.0,74.0),0.8],
            ["21-community-map",Vector2(8.6,35.0),Vector2(11.5,35.0),1.52],
            ["22-south-fingerpost",Vector2(5.5,183.5),Vector2(8.5,186.0),1.80],
            ["23-depot-fingerpost",Vector2(-92.0,73.0),Vector2(-88.0,69.8),1.95],
            ["24-field-board",Vector2(1.0,170.5),Vector2(4.3,169.0),1.45]
        ]
        for view in views:
            var eye: Vector2 = view[1]
            var aim: Vector2 = view[2]
            photo.global_position = Vector3(eye.x,terrain.surface_height_at(eye.x,eye.y)+1.68,eye.y)
            photo.look_at(Vector3(aim.x,terrain.surface_height_at(aim.x,aim.y)+float(view[3]),aim.y))
            await process_frame
            await RenderingServer.frame_post_draw
            var shot := root.get_texture().get_image()
            if shot==null or shot.is_empty() or shot.save_png(output.path_join(str(view[0])+".png"))!=OK:
                push_error("Missing living countryside review image: "+str(view[0]))
                quit(1)
                return
        # Photograph every house entrance using the gameplay flashlight pose.
        # These are visual review receipts, not a claim of artifact detection.
        var inspection_light := SpotLight3D.new()
        var player_light := current_scene.get_node("Player/Head/Flashlight") as SpotLight3D
        inspection_light.light_color = player_light.light_color
        inspection_light.light_energy = player_light.light_energy
        inspection_light.shadow_enabled = player_light.shadow_enabled
        inspection_light.shadow_bias = player_light.shadow_bias
        inspection_light.shadow_normal_bias = player_light.shadow_normal_bias
        inspection_light.spot_range = player_light.spot_range
        inspection_light.spot_attenuation = player_light.spot_attenuation
        inspection_light.spot_angle = player_light.spot_angle
        inspection_light.spot_angle_attenuation = player_light.spot_angle_attenuation
        photo.add_child(inspection_light)
        inspection_light.position = player_light.position
        for site in PROFILE.HOMES:
            var name := str(site["name"])
            var home := current_scene.get_node("Houses/"+name) as Node3D
            var entry: Vector3 = home.get_meta("entry_local")
            photo.global_position = home.to_global(entry+Vector3(0,1.60,-0.50))
            photo.look_at(home.to_global(Vector3(entry.x,entry.y+1.38,-entry.z+0.6)),Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            var hallway := root.get_texture().get_image()
            if hallway==null or hallway.is_empty() or hallway.save_png(output.path_join("11-flashlight-hall-"+name+".png"))!=OK:
                push_error("Missing flashlight hallway image: "+name)
                quit(1)
                return
            # Paired diagnostic only; never ship a shadowless flashlight.
            inspection_light.shadow_enabled = false
            await process_frame
            await RenderingServer.frame_post_draw
            var reference := root.get_texture().get_image()
            inspection_light.shadow_enabled = player_light.shadow_enabled
            if reference==null or reference.is_empty() or reference.save_png(output.path_join("12-hall-shadow-off-"+name+".png"))!=OK:
                push_error("Missing shadow isolation reference: "+name)
                quit(1)
                return
        photo.remove_child(inspection_light)
        inspection_light.queue_free()
        # Three local-space compositions show the new assets in their actual
        # residential rooms. Do not interpret these as traversal evidence.
        for name in ["SouthWhiteYard","BrickAndLeanTo","OchreOrchard"]:
            var home := current_scene.get_node("Houses/"+name) as Node3D
            var table := home.get_node("InteriorFinish/Furnishings/WorkTable") as Node3D
            var center := table.position
            photo.global_position = home.to_global(center+Vector3(-1.0,1.65,-0.90))
            photo.look_at(home.to_global(center+Vector3(0,0.86,0)))
            await process_frame
            await RenderingServer.frame_post_draw
            var shot := root.get_texture().get_image()
            if shot==null or shot.is_empty() or shot.save_png(output.path_join("09-household-"+name+".png"))!=OK:
                push_error("Missing household review image: "+name)
                quit(1)
                return
        var kitchen := current_scene.get_node("Houses/SouthWhiteYard") as Node3D
        var cooker := kitchen.get_node("InteriorFinish/HouseholdDetails/EnamelCookingRange") as Node3D
        photo.global_position = kitchen.to_global(cooker.position+Vector3(0.65,1.65,-1.55))
        photo.look_at(kitchen.to_global(cooker.position+Vector3(0,0.68,0)))
        await process_frame
        await RenderingServer.frame_post_draw
        var stove_shot := root.get_texture().get_image()
        if stove_shot==null or stove_shot.is_empty() or stove_shot.save_png(output.path_join("10-kitchen-range.png"))!=OK:
            push_error("Missing cooking range review image")
            quit(1)
            return
    # Unlike the dummy headless renderer, this real renderer can read back
    # MultiMesh colors. Retain the ER-03 variation gate for every residence.
    var plots := current_scene.get_node("HomesteadBoundaries")
    for site in PROFILE.HOMES:
        var boards := plots.get_node_or_null("Homesteads/"+str(site["name"])+"/WeatheredBoards") as MultiMeshInstance3D
        if boards==null or boards.multimesh==null or not boards.multimesh.use_colors or boards.multimesh.instance_count<=4:
            push_error("ER-03 fence finish missing: "+str(site["name"]))
            quit(1)
            return
        var first_color := boards.multimesh.get_instance_color(0)
        var varied := false
        for j in range(1,mini(boards.multimesh.instance_count,32)):
            if not boards.multimesh.get_instance_color(j).is_equal_approx(first_color):
                varied = true
                break
        if not varied:
            push_error("ER-03 fence boards lack finish variation: "+str(site["name"]))
            quit(1)
            return
    print("ASHFALL_ER03_RENDERER: PASS houses=",PROFILE.HOMES.size())
    print("ASHFALL_STARTUP_FRAME: PASS")
    var completed_scene := current_scene
    current_scene = null
    completed_scene.queue_free()
    image = null
    visual_material = null
    lighting_material = null
    terrain = null
    await process_frame
    await process_frame
    call_deferred("quit",0)
