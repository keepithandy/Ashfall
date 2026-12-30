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
    if field==null or not bool(field.get("ready_for_play")) or not bool(current_scene.get_meta("play_ready",false)) or root.get_camera_3d()==null:
        return
    first_ready_frame = root.get_texture().get_image()
    if first_ready_frame!=null and not first_ready_frame.is_empty():
        RenderingServer.frame_post_draw.disconnect(_capture_first_ready_frame)
    else:
        first_ready_frame = null

func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("A04 startup requires a real renderer")
        quit(1)
        return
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
    var enter_button := boot.get_node("Layout/Actions/Enter") as Button
    while enter_button.disabled:
        if Time.get_ticks_msec()>deadline:
            push_error("Intro did not finish loading")
            quit(1)
            return
        await process_frame
    var version := str(ProjectSettings.get_setting("application/config/version"))
    if version.is_empty() or current_scene!=boot or root.get_camera_3d()!=null:
        push_error("World entered before confirmation")
        quit(1)
        return
    await RenderingServer.frame_post_draw
    var intro_output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not intro_output.is_empty() and root.get_texture().get_image().save_png(intro_output.path_join("00-intro.png"))!=OK:
        push_error("Could not save intro screenshot")
        quit(1)
        return
    print("ASHFALL_INTRO: PASS version=",version," waits_for_enter=true")
    # Ignore desktop mouse motion during scripted captures so every comparison
    # faces the spawn road, including when another window gains focus.
    root.gui_disable_input = true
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
    while not bool(current_scene.get_meta("construction_ready",false)) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not bool(current_scene.get_meta("construction_ready",false)):
        push_error("Full Crossroads construction timed out")
        quit(1)
        return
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
    # The current playtest starts New Game on the southern stretch of the
    # road. The desk route separately walks from here to police reception.
    var x_start: float = terrain.main_road_x(450.0)
    var arrival := Vector3(x_start,terrain.surface_height_at(x_start,450.0)+0.15,450.0)
    var saved_arrival: Vector3 = startup_player.get("spawn_position")
    if saved_arrival.distance_to(arrival)>0.01 or startup_player.global_position.distance_to(arrival)>0.75 or not is_equal_approx(float(startup_player.get("spawn_yaw")),0.0):
        push_error("New Game missed the southern road")
        quit(1)
        return
    if hub.get_node_or_null("PoliceStation/Interiors/PublicLobby/ReceptionCounter")==null or field.get_node_or_null("FieldInterface/FieldScreen/SurvivalHUD")==null or str(field.get("installation_stage"))!="complete":
        push_error("Live police station or V7 HUD not installed on F5 launch")
        quit(1)
        return
    print("ASHFALL_COUNTRYSIDE_ARRIVAL: PASS position=",startup_player.global_position)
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
        push_error("Visible sky cycle or native night preset is disabled")
        quit(1)
        return
    if not is_equal_approx(float(visual_material.get_shader_parameter("night_moon_radius")),0.024) or float(visual_material.get_shader_parameter("star_strength"))<0.99:
        push_error("Production full moon or star map has reverted")
        quit(1)
        return
    var moonlight := current_scene.get_node_or_null("OvercastDaylight") as DirectionalLight3D
    if (moonlight==null or not is_equal_approx(moonlight.light_energy,0.12) or not moonlight.shadow_enabled
        or not (atmosphere.environment.ambient_light_energy >= 0.029 and atmosphere.environment.ambient_light_energy < 0.10)
        or atmosphere.environment.ambient_light_sky_contribution>0.001 or atmosphere.environment.reflected_light_source!=Environment.REFLECTION_SOURCE_DISABLED):
        push_error("Production predawn lighting settings are not active")
        quit(1)
        return
    if not is_equal_approx(float(lighting_material.get_shader_parameter("night_moon_radius")),0.024) or float(lighting_material.get_shader_parameter("star_strength"))<0.99:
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
    # Deep nighttime shadows are allowed with the flashlight off. Still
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
    # Keep the first world frame above. Aim the player's flashlight at the
    # road instead of the night sky for both brightness comparisons.
    var torch := startup_player.get_node("Head/Flashlight") as SpotLight3D
    var head := startup_player.get_node("Head") as Node3D
    var original_angle := head.rotation.x
    var prior := torch.visible
    # Freeze the actual scene simulation for both frames. No player sway,
    # settling, input, or flashlight controller update between captures.
    var previous_process := current_scene.process_mode
    current_scene.process_mode = Node.PROCESS_MODE_DISABLED
    head.rotation.x = deg_to_rad(-40.0)
    torch.visible = true
    await process_frame
    await RenderingServer.frame_post_draw
    var reference_camera := root.get_camera_3d().global_transform
    var torch_frame := root.get_texture().get_image()
    # Keep the same light state for the matched accessibility capture.
    if torch_frame==null or torch_frame.is_empty() or (not output.is_empty() and torch_frame.save_png(output.path_join("01-arrival-flashlight.png"))!=OK):
        push_error("Arrival flashlight capture failed")
        quit(1)
        return
    if not PROFILE.plot_layout_matches(current_scene.get_node_or_null("Houses"),current_scene.get_node_or_null("ResidentialPlotStakes")):
        push_error("Startup did not load current plot-reservation layout")
        quit(1)
        return
    # Render the actual Crossroads presentation adjustment and restore the
    # prior preference before the existing teardown / startup receipt.
    var saved_access: Dictionary = field.options.snapshot()
    var original_fill := atmosphere.environment.ambient_light_energy
    field.options.field_brightness = 1.30
    field.call("_apply_options")
    await process_frame
    await RenderingServer.frame_post_draw
    var access_frame := root.get_texture().get_image()
    var access_ok := atmosphere.environment.adjustment_enabled and is_equal_approx(atmosphere.environment.adjustment_brightness,1.30) and is_equal_approx(atmosphere.environment.ambient_light_energy,original_fill) and access_frame!=null and not access_frame.is_empty()
    # Sample the same world pixels, excluding the HUD, with identical torch
    # state. A property assignment alone does not establish visible benefit.
    var compared := 0
    var brighter := 0
    var gain := 0.0
    var camera_shift := reference_camera.origin.distance_to(root.get_camera_3d().global_position)
    var same_basis := reference_camera.basis.is_equal_approx(root.get_camera_3d().global_basis)
    var matched := access_frame!=null and access_frame.get_size()==torch_frame.get_size() and torch.visible and camera_shift<0.05 and same_basis
    if access_ok and matched:
        # Road surface above the notification and below the status display.
        for row in range(3,6):
            for col in range(4,21):
                var x := int(torch_frame.get_width()*float(col)/25.0)
                var y := int(torch_frame.get_height()*float(row)/9.0)
                var base := torch_frame.get_pixel(x,y).get_luminance()
                if base<0.025 or base>0.75:
                    continue
                var difference := access_frame.get_pixel(x,y).get_luminance()-base
                compared += 1
                gain += difference
                if difference>0.005:
                    brighter += 1
    access_ok = access_ok and matched and compared>=3 and brighter>=3 and gain>0.005*float(compared)
    print("AF03_D14_MATCHED_RENDER: ",JSON.stringify({"samples":compared,"brighter":brighter,"mean_gain":gain/float(maxi(1,compared)),"same_torch":torch.visible,"camera_shift":camera_shift,"same_basis":same_basis,"matched":matched,"adjustment_enabled":atmosphere.environment.adjustment_enabled,"brightness":atmosphere.environment.adjustment_brightness,"pass":access_ok}))
    # Retain the actual adjusted image even if the comparison fails.
    if access_frame!=null and not access_frame.is_empty() and not output.is_empty():
        var saved_image := access_frame.save_png(output.path_join("02-accessibility-brightness.png"))==OK
        access_ok = access_ok and saved_image
    access_frame = null
    field.options.assign_values(saved_access)
    field.call("_apply_options")
    torch.visible = prior
    head.rotation.x = original_angle
    current_scene.process_mode = previous_process
    if not access_ok:
        push_error("D14 accessibility renderer probe failed")
        quit(1)
        return
    print("AF03_D14_RENDER: PASS")
    print("ASHFALL_STARTUP_FRAME: PASS")
    if root.disable_3d or not startup_player.is_physics_processing() or not startup_player.is_processing_unhandled_input() or not field.is_processing_input() or bool(startup_player.get("controls_locked")):
        push_error("Loading handoff did not restore rendering and player controls")
        quit(1)
        return
    print("ASHFALL_LOADING_HANDOFF: PASS renderer_and_controls_restored=true")
    # Advance only the sky clock. Use the same road and camera as the first world frame.
    current_scene.process_mode = Node.PROCESS_MODE_DISABLED
    var half_day := float(current_scene.get("sky_cycle_minutes"))*30.0
    var native_axis: Vector3 = lighting_material.get_shader_parameter("sun_direction")
    current_scene.set("sky_hour",0.0)
    current_scene.call("_process",half_day)
    var noon_axis: Vector3 = visual_material.get_shader_parameter("sun_direction")
    var sunlit: bool = (moonlight.global_basis.z.dot(noon_axis)>0.9999 and moonlight.shadow_enabled
        and moonlight.light_energy>0.8 and atmosphere.environment.ambient_light_energy>0.25
        and atmosphere.environment.fog_light_color.get_luminance()>0.25
        and lighting_material.get_shader_parameter("sun_direction")==native_axis
        and bool(lighting_material.get_shader_parameter("night_mode")))
    if not current_scene.is_processing() or not is_equal_approx(current_scene.get("sky_hour"),12.0) or not sunlit:
        push_error("Noon light, fog or sun alignment failed")
        quit(1)
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var noon_frame := root.get_texture().get_image()
    if noon_frame==null or noon_frame.get_size()!=image.get_size() or (not output.is_empty() and noon_frame.save_png(output.path_join("03-noon.png"))!=OK):
        push_error("Noon frame capture failed")
        quit(1)
        return
    var lit_ground := 0
    for row in range(6,9):
        for col in range(2,11):
            var point := Vector2i(image.get_width()*col/12,image.get_height()*row/10)
            if noon_frame.get_pixelv(point).get_luminance()>image.get_pixelv(point).get_luminance()+0.08:
                lit_ground += 1
    if lit_ground < 18:
        push_error("Daylight did not reach the road and surrounding ground")
        quit(1)
        return
    current_scene.call("_process",half_day)
    var midnight_axis: Vector3 = visual_material.get_shader_parameter("moon_direction")
    if (not is_zero_approx(current_scene.get("sky_hour")) or moonlight.global_basis.z.dot(midnight_axis)<0.9999
        or not is_equal_approx(moonlight.light_energy,0.12) or not is_equal_approx(atmosphere.environment.ambient_light_energy,0.030)
        or atmosphere.environment.fog_light_color!=Color.BLACK):
        push_error("Midnight did not restore the moonlit world")
        quit(1)
        return
    print("ASHFALL_SKY_CLOCK: PASS ground_samples=",lit_ground,"/27")
    var level := current_scene as Node3D
    image = null
    torch_frame = null
    first_ready_frame = null
    visual_material = null
    lighting_material = null
    await _shutdown(level)
    call_deferred("_finish")

func _shutdown(level: Node3D) -> void:
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    var field = level.get_node("FieldExpedition")
    if field.cues!=null:
        field.cues.silence()
        for voice in field.cues.voices:
            voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await create_timer(0.5).timeout
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await create_timer(0.5).timeout
    if is_instance_valid(level):
        push_error("Startup scene still alive after teardown")
        quit(1)
        return

func _finish() -> void:
    # The caller has returned; flush real renderer work after scene removal,
    # not just headless-style process/physics ticks. Retain strict leak checks.
    if RenderingServer.frame_post_draw.is_connected(_capture_first_ready_frame):
        RenderingServer.frame_post_draw.disconnect(_capture_first_ready_frame)
    terrain = null
    for i in range(3):
        await process_frame
        await RenderingServer.frame_post_draw
    await create_timer(0.5).timeout
    await RenderingServer.frame_post_draw
    print("AF00_A04_RENDER_DRAIN: PASS")
    var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    print("AF00_A04_STARTUP_TEARDOWN: orphan_nodes=",orphans)
    print("AF00_A04_STARTUP: ","PASS" if orphans==0 else "FAIL")
    quit(0 if orphans==0 else 1)
