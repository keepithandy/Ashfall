extends SceneTree
## Renderer test. Use --fixed-fps 60 --script res://tests/smoke_verbove_sun.gd -- --verbove --verbove-storm
## Compare actual frames with only the strength slider changed. Use matching
## solar and lunar elevations to compare the two discs behind the same trees.
var failures:=0
var checks:=0
var rig
var weather
var camera:Camera3D
var look:Dictionary
var sun:Vector3

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    run.call_deferred()

func check(ok:bool, note:String) -> void:
    checks+=1
    if ok:print("PASS ",note)
    else:
        failures+=1
        push_error("FAIL "+note)

func frame() -> Image:
    await process_frame
    await RenderingServer.frame_post_draw
    return root.get_texture().get_image()

func measure(strength:float=1., hour:float=10.) -> float:
    look.shafts=0.
    rig.apply(look,0,hour)
    var before:Image=await frame()
    look.shafts=strength
    rig.apply(look,0,hour)
    var after:Image=await frame()
    # Sample the whole frame. The small number of moving leaf edges mostly
    # cancels out in the signed mean, unlike an absolute pixel difference.
    var step:=maxi(1,after.get_width()/180)
    var samples:=0
    var gain:=0.
    for y in range(0,after.get_height(),step):
        for x in range(0,after.get_width(),step):
            gain+=after.get_pixel(x,y).r-before.get_pixel(x,y).r
            samples+=1
    return gain/samples

func run() -> void:
    if DisplayServer.get_name()=="headless":
        print("SKIP Verbove sunlight requires a rendered viewport")
        quit()
        return
    var world=load("res://scenes/levels/verbove.tscn").instantiate()
    world.sky_cycle_minutes=0.
    world.sky_hour=10.
    root.add_child(world)
    current_scene=world
    await world.construction_ready
    var field=world.get_node("FieldExpedition")
    var lab=world.get_node("PostLab")
    rig=lab.rig
    weather=world.weather
    world.process_mode=Node.PROCESS_MODE_DISABLED
    lab.set_process(false)
    world.get_node("Interface").hide()
    field.ui.hide()
    if weather.preview:weather._status.hide()
    weather.front.change(weather.Front.Mode.DRY,0.,false)
    weather.shelter=0.
    field.options.reduced_flash=true
    field.options.god_rays=false
    rig.sky.set_shader_parameter("cloud_speed",0.)
    look=lab.look.duplicate()
    look.ash=0.
    look.grain=0.
    look.overcast=-.55
    look.shafts=1.
    # Keep a known amount of manual scattering material after dawn burns off.
    look.mist=.122
    rig.apply(look,0,10.)
    camera=Camera3D.new()
    camera.fov=76.
    camera.far=650.
    world.add_child(camera)
    camera.global_position=world.land.here(Vector2(87.,24.),1.66)
    camera.make_current()
    sun=rig.sky.get_shader_parameter("sun_direction")
    # A movable opaque screen behind the viewer tests occlusion independently
    # of both the player depth buffer and the baked rain cover.
    var screen:=AnimatableBody3D.new()
    screen.sync_to_physics=false
    world.get_node("EverydayWorld").add_child(screen)
    var panel:=MeshInstance3D.new()
    var box:=BoxMesh.new()
    box.size=Vector3(175.,175.,.25)
    panel.mesh=box
    screen.add_child(panel)
    screen.global_transform=Transform3D(Basis.looking_at(-sun),camera.global_position+sun*145.)
    await frame()
    field.options.god_rays=true
    var map:Texture2D
    var full:=0.
    for yaw in range(0,360,45):
        var ray:=sun.rotated(Vector3.UP,deg_to_rad(yaw))
        ray.y=.16
        camera.look_at(camera.global_position+ray)
        var gain:=await measure()
        check(gain>.006,"Yaw %d° adds %.2f levels of sunlight"%[yaw,gain*255.])
        if yaw==0:map=rig.depth.get_shader_parameter("solar_map")
        check(rig.depth.get_shader_parameter("solar_map")==map,"Turning keeps the same light map")
        if yaw==180:full=gain
    camera.look_at(camera.global_position-sun+Vector3.UP*.58)
    var partial:=await measure(.34)
    check(partial>.003 and partial<full*.65,"Slider strength with injury flashes suppressed")
    screen.global_position=camera.global_position+sun*83.
    var blocked:=await measure()
    check(absf(blocked)<.002,"Offscreen occluder blocks light behind the viewer")
    screen.global_position=camera.global_position+sun*220.
    check(await measure()>.006,"Moving the blocker restores sunlight")
    # Keep the distant haze and the maximum slider. Clear air near the eye
    # must not produce a shaft once the last layer is gone.
    var preset_mist:float=look.mist
    look.mist=0.
    check(absf(await measure())<.002 and rig.depth.get_shader_parameter("shafts")==0.,"Distance fog alone leaves nearby air clear")
    camera.global_position=world.land.here(Vector2(84.4,22.4),1.66)
    var forward:=Vector3(sun.x,0.,sun.z).normalized()
    camera.look_at(camera.global_position+forward)
    rig.fog_center=world.land.here(Vector2(86.18,18.16))
    rig.fog_slope=Vector2(.039,-.048)
    look.vb_local_fog=.06
    var thin:=await measure()
    look.vb_local_fog=.26
    var dense:=await measure()
    check(thin>.003 and dense>thin*1.1,"The same sun lights thin and dense patches in the local bank")
    camera.look_at(camera.global_position-forward)
    check(await measure()>.003,"Looking away from the sun still shows the mist around the camera")
    rig.fog_center+=forward*10.
    check(absf(await measure())<.002,"A fog bank behind the eye cannot brighten clear air ahead")
    camera.look_at(camera.global_position+forward)
    check(await measure()>.002,"Facing back toward the bank restores the beams")
    look.vb_local_fog=0.
    look.mist=.5
    look.mist_height=-2.
    check(absf(await measure())<.002,"Mist below the view adds no rays in clear air")
    look.mist_height=10.
    check(await measure()>.006,"Raising the mist through the light produces beams")
    look.mist=preset_mist
    camera.global_position=world.land.here(Vector2(87.,24.),1.66)
    camera.look_at(camera.global_position-sun+Vector3.UP*.58)
    # At 07:21 and 19:21 the two discs follow the same path through the trees.
    look.mist=0.
    camera.global_position=world.land.here(Vector2(-89.,146.),1.66)
    camera.look_at(camera.global_position+Vector3(.14,.075,-1.))
    var morning:=await measure(1.,7.35)
    var evening:=await measure(1.,19.35)
    var moon:Vector3=rig.sky.get_shader_parameter("moon_direction")
    check(evening>.002 and evening<morning,"Moonbeams are visible and softer than the sun at the same elevation (%.4f vs %.4f)"%[evening,morning])
    check(rig.depth.get_shader_parameter("bank_sun")==Vector3.ZERO and weather._volume._sun.is_equal_approx(moon),"The lunar shadow map follows the actual moon")
    check(absf(await measure(1.,18.))<.002,"Direct rays fade out at the horizon")
    look.overcast=.65
    check(absf(await measure(1.,19.35))<.002,"A closed cloud field masks the moon")
    look.overcast=-.55
    weather.shelter=1.
    check(absf(await measure(1.,19.35))<.002,"Shelter blocks lunar rays")
    weather.shelter=0.
    camera.global_position=world.land.here(Vector2(87.,24.),1.66)
    camera.look_at(camera.global_position-sun+Vector3.UP*.58)
    look.mist=preset_mist
    weather.shelter=1.
    check(absf(await measure())<.002,"Solid roof suppresses shafts")
    weather.shelter=0.
    for mode in [weather.Front.Mode.LIGHT,weather.Front.Mode.RAIN,weather.Front.Mode.HEAVY,weather.Front.Mode.STORM]:
        weather.front.change(weather.Front.Mode.DRY,0.,false)
        weather.front.change(mode,1.,false)
        weather.front.advance(.7,camera.global_position,false)
        rig.tick(.0)
        check(weather.front.rain==0. and rig.depth.get_shader_parameter("shafts")==0.,"Clouds block shafts before the first drops in weather %d"%mode)
        weather.front.advance(.4,camera.global_position,false)
        check(weather.front.rain>0. and absf(await measure())<.002,"Closed sky suppresses sunlight in weather %d"%mode)
        check(absf(await measure(1.,19.35))<.002 and rig.depth.get_shader_parameter("shafts")==0.,"Closed sky suppresses moonlight in weather %d"%mode)
    weather.front.change(weather.Front.Mode.DRY,0.,false)
    field.options.god_rays=false
    check(absf(await measure())<.002 and not weather._volume,"Graphics Off releases the volume")
    field.options.god_rays=true
    check(await measure()>.006 and field.options.reduced_flash,"Re-enable without changing flash preference")
    world.queue_free()
    await process_frame
    await process_frame
    print("VERBOVE_SUNLIGHT checks=",checks," failures=",failures)
    quit(1 if failures else 0)
