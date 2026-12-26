extends SceneTree
## Small real-renderer fixture for the actual animated sky shader. No gameplay
## geometry is hidden in the independent production-scene startup test.
const VISUAL = preload("res://assets/shaders/crossroads_visible_sky.gdshader")
const STATIC = preload("res://assets/shaders/crossroads_static_sky.gdshader")
const CROSSROADS = preload("res://scripts/levels/crossroads_scene.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool,why: String) -> void:
    if not value:
        failures.append(why)

func _frame() -> Image:
    await process_frame
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func _luminance(c: Color) -> float:
    return c.r*0.2126+c.g*0.7152+c.b*0.0722

func _check_cycle(camera: Camera3D, material: ShaderMaterial, light: DirectionalLight3D, env: Environment) -> void:
    # Keep cloud positions fixed and compare the same sky pixels all day.
    camera.look_at(Vector3(0.0,0.3,-1.0),Vector3.UP)
    var viewport_size := root.get_visible_rect().size
    var east := camera.unproject_position(Vector3(0.9,0.15,-1.0))/viewport_size
    var west := camera.unproject_position(Vector3(-0.9,0.15,-1.0))/viewport_size
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    var brightness: Array[float] = []
    for hour in [0,6,12,18,24]:
        CROSSROADS.apply_daylight(hour,material,light,env)
        if hour == 6 or hour == 18:
            check(light.light_energy < 0.001 and env.ambient_light_energy > 0.03,"Horizon handoff must use sky fill")
        var frame := await _frame()
        if frame == null or frame.is_empty():
            check(false,"Missing sky frame at hour %s" % hour)
            return
        var center := frame.get_size()/2
        brightness.append(_luminance(frame.get_pixelv(center)))
        if hour == 6 or hour == 18:
            var rising := frame.get_pixelv(Vector2i(east*Vector2(frame.get_size())))
            var setting := frame.get_pixelv(Vector2i(west*Vector2(frame.get_size())))
            var warm_side := rising if hour == 6 else setting
            var cool_side := setting if hour == 6 else rising
            check(warm_side.r > warm_side.b + 0.12 and warm_side.r > cool_side.r + 0.1,
                "Sunrise or sunset glow missing at hour %s" % hour)
        if not output.is_empty() and hour < 24:
            check(frame.save_png(output.path_join("sky-%02d.png" % hour))==OK,"Could not save sky cycle frame")
    print("ASHFALL_SKY_CYCLE: midnight, dawn, noon, dusk, midnight=",brightness)
    check(brightness[0] < 0.15 and brightness[2] > 0.4,"Day and night lack contrast")
    for i in [1,3]:
        check(brightness[i] > brightness[0]+0.06 and brightness[i] < brightness[2]-0.06,"Twilight blend missing")
    check(absf(brightness[0]-brightness[4]) < 0.01,"Sky does not loop at midnight")
    for hour in [5,7,12,17,19]:
        CROSSROADS.apply_daylight(hour,material,light,env)
        var is_day: bool = hour > 6 and hour < 18
        var disc: Vector3 = material.get_shader_parameter("sun_direction" if is_day else "moon_direction")
        check(light.global_basis.z.dot(disc)>0.9999 and disc.y>0.0,"Shadows do not follow the sky at hour %s" % hour)
        if hour == 7 or hour == 17:
            check(light.light_color.r > light.light_color.b+0.25 and light.light_energy > 0.1,"Missing warm low sun")

func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Sky acceptance requires a real renderer")
        quit(1)
        return
    var fixture := Node3D.new()
    root.add_child(fixture)
    var env_node := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    sky.radiance_size = Sky.RADIANCE_SIZE_64
    sky.process_mode = Sky.PROCESS_MODE_QUALITY
    var static_material := ShaderMaterial.new()
    static_material.shader = STATIC
    static_material.set_shader_parameter("night_mode",false)
    sky.sky_material = static_material
    environment.sky = sky
    env_node.environment = environment
    fixture.add_child(env_node)
    var camera := Camera3D.new()
    camera.far = 690.0
    camera.fov = 78.0
    fixture.add_child(camera)
    camera.make_current()
    var sun := Vector3(-0.366,0.5,-0.785).normalized()
    camera.look_at(sun,Vector3.UP)
    var visible := MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(2,2)
    var material := ShaderMaterial.new()
    material.shader = VISUAL
    material.set_shader_parameter("night_mode",false)
    material.set_shader_parameter("sun_direction",sun)
    quad.material = material
    visible.mesh = quad
    visible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visible.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    visible.extra_cull_margin = 2000.0
    fixture.add_child(visible)
    var first: Image = await _frame()
    if first==null or first.is_empty():
        push_error("Sky fixture produced no image")
        quit(1)
        return
    var width := first.get_width()
    var height := first.get_height()
    var center := Vector2i(floori(float(width)*0.5),floori(float(height)*0.5))
    var sunlight := _luminance(first.get_pixelv(center))
    var beside := _luminance(first.get_pixel(center.x+maxi(8,floori(float(width)/12.0)),center.y))
    check(sunlight>beside+0.035,"Visible sun not brighter than surrounding sky")
    material.set_shader_parameter("cloud_phase",Vector2(1.3,0.6))
    var shifted: Image = await _frame()
    if shifted==null or shifted.is_empty():
        push_error("Shifted cloud frame missing")
        quit(1)
        return
    var changes := 0
    for y in range(1,6):
        for x in range(1,9):
            var point := Vector2i(int(float(width)*x/9.0),int(float(height)*y/6.0))
            if absf(_luminance(first.get_pixelv(point))-_luminance(shifted.get_pixelv(point)))>0.012:
                changes += 1
    check(changes>=5,"Visible cloud phase did not change the rendered sky")
    # Check the fixed night palette independently of the animated orbit.
    material.set_shader_parameter("lunar_albedo",preload("res://assets/textures/sky/moon_lroc_512.jpg"))
    material.set_shader_parameter("night_mode",true)
    static_material.set_shader_parameter("night_mode",true)
    static_material.set_shader_parameter("sun_direction",sun)
    static_material.set_shader_parameter("lunar_albedo",preload("res://assets/textures/sky/moon_lroc_512.jpg"))
    material.set_shader_parameter("star_strength",0.0)
    var night: Image = await _frame()
    if night==null or night.is_empty():
        push_error("Night sky fixture produced no image")
        quit(1)
        return
    var moon := _luminance(night.get_pixelv(center))
    # Keep a visibly oversized moon at 0.024 radians, with a dark sky outside it.
    var moon_offset := maxi(1,roundi(float(height)*tan(0.018)/(2.0*tan(deg_to_rad(camera.fov)*0.5))))
    var moon_edge := _luminance(night.get_pixel(center.x+moon_offset,center.y))
    check(moon_edge>0.035,"Oversized full moon is missing inside its reduced disk")
    var outside_offset := maxi(moon_offset+1,roundi(float(height)*tan(0.034)/(2.0*tan(deg_to_rad(camera.fov)*0.5))))
    var outside := _luminance(night.get_pixel(center.x+outside_offset,center.y))
    check(outside<0.26 and moon_edge>outside+0.035,"Moon exceeds its reduced disk or lacks contrast with the night sky")
    # Sample the star field away from the moon, with fixed cloud phase.
    # Compare actual frames with stars on/off to distinguish stars from haze.
    camera.look_at(Vector3(0.7,0.65,0.3).normalized(),Vector3.UP)
    material.set_shader_parameter("cloud_speed",0.0)
    material.set_shader_parameter("star_strength",1.0)
    var stars: Image = await _frame()
    material.set_shader_parameter("star_strength",0.0)
    var starless: Image = await _frame()
    if stars==null or starless==null or stars.is_empty() or starless.is_empty():
        push_error("Star map fixture frames missing")
        quit(1)
        return
    var star_pixels := 0
    var black_pixels := 0
    var cloud_pixels := 0
    var brightest_cloud := 0.0
    var samples := 0
    for y in range(0,height,2):
        for x in range(0,width,2):
            var lit := _luminance(stars.get_pixel(x,y))
            var unlit := _luminance(starless.get_pixel(x,y))
            if lit-unlit>0.025:
                star_pixels += 1
            if unlit<0.015:
                black_pixels += 1
            if unlit>0.018:
                cloud_pixels += 1
            brightest_cloud = maxf(brightest_cloud,unlit)
            samples += 1
    check(star_pixels>=10,"No visible fixed star field")
    check(black_pixels>=int(samples*0.02),"Night sky has no dark gaps")
    check(cloud_pixels>=10 and brightest_cloud<0.26,"Night cloud banks absent or too bright")
    print("ASHFALL_STAR_MAP: visible_samples=",star_pixels," black_samples=",black_pixels,"/",samples)
    material.set_shader_parameter("star_strength",1.0)
    camera.look_at(sun,Vector3.UP)
    # Exercise the native background independently, as used in the editor.
    visible.hide()
    var native_night: Image = await _frame()
    if native_night==null or native_night.is_empty():
        push_error("Native night sky frame missing")
        quit(1)
        return
    check(_luminance(native_night.get_pixelv(center))>0.035 and _luminance(native_night.get_pixel(center.x+moon_offset,center.y))>0.035,"Native sky is missing the large full moon")
    camera.look_at(Vector3(0.7,0.65,0.3).normalized(),Vector3.UP)
    var native_stars: Image = await _frame()
    if native_stars==null or native_stars.is_empty():
        push_error("Native star map frame missing")
        quit(1)
        return
    var native_lit := 0
    for y in range(0,height,2):
        for x in range(0,width,2):
            if _luminance(native_stars.get_pixel(x,y))>0.025:
                native_lit+=1
    static_material.set_shader_parameter("star_strength",0.0)
    var native_starless: Image = await _frame()
    if native_starless==null or native_starless.is_empty():
        push_error("Native starless frame missing")
        quit(1)
        return
    var native_star_pixels := 0
    for y in range(0,height,2):
        for x in range(0,width,2):
            if _luminance(native_stars.get_pixel(x,y))-_luminance(native_starless.get_pixel(x,y))>0.025:
                native_star_pixels+=1
    check(native_star_pixels>=10,"Native preview star field absent")
    static_material.set_shader_parameter("star_strength",1.0)
    visible.show()
    var light := DirectionalLight3D.new()
    fixture.add_child(light)
    await _check_cycle(camera,material,light,environment)
    CROSSROADS.apply_daylight(12.0,material,light,environment)
    camera.look_at(sun,Vector3.UP)
    var foreground := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3.ONE*0.8
    var front_material := StandardMaterial3D.new()
    front_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    front_material.albedo_color = Color(0.75,0.06,0.04)
    box.material = front_material
    foreground.mesh = box
    fixture.add_child(foreground)
    foreground.position = sun*3.0
    var occluded: Image = await _frame()
    if occluded==null or occluded.is_empty():
        push_error("Occlusion frame missing")
        quit(1)
        return
    var pixel := occluded.get_pixelv(center)
    check(pixel.r>pixel.g+0.25 and pixel.r>pixel.b+0.25,"Far-depth sky overwrote foreground geometry")
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not output.is_empty():
        check(first.save_png(output.path_join("sky-fixture.png"))==OK,"Could not save sky fixture image")
        check(night.save_png(output.path_join("night-sky-fixture.png"))==OK,"Could not save night sky fixture image")
        check(stars.save_png(output.path_join("star-map-fixture.png"))==OK,"Could not save star map fixture image")
        check(native_night.save_png(output.path_join("native-night-sky-fixture.png"))==OK,"Could not save native sky fixture image")
        check(native_stars.save_png(output.path_join("native-star-map-fixture.png"))==OK,"Could not save native star fixture image")
        check(occluded.save_png(output.path_join("sky-occlusion.png"))==OK,"Could not save occlusion image")
    print("ASHFALL_SKY_PROBE: sun=",sunlight," surrounding=",beside," changed_samples=",changes)
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("ASHFALL_SKY_PROBE: PASS")
    fixture.queue_free()
    first = null
    night = null
    stars = null
    starless = null
    native_night = null
    native_stars = null
    native_starless = null
    shifted = null
    occluded = null
    static_material = null
    sky = null
    environment = null
    material = null
    quad = null
    box = null
    front_material = null
    await process_frame
    await process_frame
    call_deferred("quit",0 if failures.is_empty() else 1)
