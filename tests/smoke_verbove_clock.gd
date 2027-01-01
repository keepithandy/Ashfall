extends SceneTree
## --fixed-fps 60 --script res://tests/smoke_verbove_clock.gd -- --verbove
## Headless runs exercise the weather curve. The desktop run also advances
## the regular field clock without a weather preview or any manual fog.
const Front=preload("res://scripts/verbove/weather/front.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    run.call_deferred()

func check(ok:bool,note:String) -> void:
    checks+=1
    if ok:print("PASS ",note)
    else:
        failures+=1
        push_error("FAIL "+note)

func curve() -> void:
    var f:=Front.new()
    var before:=f.rng.state
    var early:=f.ground_fog(5.5,-.06)
    var peak:=f.ground_fog(6.15,.017)
    var late:=f.ground_fog(8.,.228)
    check(early.x>0. and early.x<peak.x and peak.y>early.y,"Fog gathers and deepens before sunrise")
    check(peak.x>.99 and late.x<peak.x and late.y<peak.y,"Sunrise reduces density and depth")
    check(f.ground_fog(8.,.31).x<late.x,"Higher sun clears more fog at the same hour")
    check(f.ground_fog(9.5,.38)==Vector2.ZERO,"Clear morning burns off completely")
    var dusk:=f.ground_fog(17.,.116)
    var sunset:=f.ground_fog(18.,0.)
    var evening:=f.ground_fog(19.,-.116)
    var midnight:=f.ground_fog(0.,-.5)
    for hour in [10.5,12.,14.,15.5]:
        check(f.ground_fog(hour,.38)==Vector2.ZERO,"Clear midday at hour %.2f"%hour)
    check(dusk.x>0. and dusk.x<sunset.x and sunset.x<evening.x,"Fog gathers across sunset")
    check(f.ground_fog(17.,.18).x<dusk.x,"Lower evening sun deepens the bank")
    check(midnight.x>0. and midnight.x<evening.x and midnight.x<early.x,"Overnight mist thickens again toward dawn")
    check(f.ground_fog(23.999,-.5).distance_to(midnight)<.0001,"No discontinuity at midnight")
    f.state.x=.7
    check(f.ground_fog(17.,.116).x>dusk.x,"Cloud cover brings mist in earlier")
    check(f.ground_fog(8.,.228).x>late.x,"Overcast slows burn-off")
    f.state=Vector3.ZERO
    f.film=.9
    var damp:=f.ground_fog(8.,.228)
    check(damp.x>late.x and damp.y>late.y,"Wet ground feeds deeper, longer-lived fog")
    f.state.z=.55
    check(f.ground_fog(8.,.228).x<late.x,"Sustained wind disperses damp fog")
    check(f.ground_fog(19.,-.116).x<evening.x,"Night fog responds to wind")
    f.state=Front.TARGETS[Front.Mode.STORM]
    check(f.ground_fog(6.,0.)==Vector2.ZERO,"The storm displaces calm morning fog")
    check(f.ground_fog(21.,-.33)==Vector2.ZERO,"A night storm clears ground fog")
    check(f.rng.state==before and f.seconds==0.,"Sampling the sky leaves the forecast untouched")

func frames(n:int) -> void:
    for i in n:await process_frame
    await RenderingServer.frame_post_draw

func field_clock() -> void:
    create_timer(120.).timeout.connect(func():push_error("Weather clock test timed out");quit(2))
    var world=load("res://scenes/levels/verbove.tscn").instantiate()
    world.sky_hour=4.8
    world.sky_cycle_minutes=0.
    root.add_child(world)
    current_scene=world
    await world.construction_ready
    var field=world.get_node("FieldExpedition")
    var w=world.weather
    var rig=world.get_node("PostLab").rig if world.has_node("PostLab") else world._release_look
    field.options.god_rays=true
    field.options.reduced_flash=true
    field.options.reduced_motion=false
    field.presentation_changed.emit()
    await frames(3)
    check(w.front.automatic and not w.preview,"Ordinary Verbove forecast is active")
    check(rig.state.mist==0. and rig.state.vb_local_fog==0. and w.ground_fog.x>0.,"Overnight mist requires no preset or manual fog bank")
    var overnight:float=w.ground_fog.x
    world.sky_cycle_minutes=.24
    while world.sky_hour<5.6:await process_frame
    var forming:Vector2=rig.depth.get_shader_parameter("ground_fog")
    check(forming.x>overnight and forming.x<.99 and rig.depth.get_shader_parameter("bank_sun")==Vector3.ZERO,"Predawn fog without direct sunlight")
    paused=true
    await frames(2)
    var hour:float=world.sky_hour
    var still:Vector2=rig.depth.get_shader_parameter("fog_flow")
    await frames(4)
    check(world.sky_hour==hour and still==rig.depth.get_shader_parameter("fog_flow"),"Pausing holds the sky and the drifting layer")
    paused=false
    while world.sky_hour<6.12:await process_frame
    check(w.ground_fog.x>.97 and still!=rig.depth.get_shader_parameter("fog_flow"),"The mist moves and peaks around sunrise")
    while world.sky_hour<7.25:await process_frame
    check(w.ground_fog.x>.5 and rig.depth.get_shader_parameter("shafts")>0. and w._volume!=null,"Sunlight reaches automatic fog with injury flashes disabled")
    field.options.god_rays=false
    field.options.reduced_motion=true
    field.presentation_changed.emit()
    await frames(2)
    check(w.ground_fog.x>0. and rig.depth.get_shader_parameter("shafts")==0. and w._volume==null,"Graphics Off keeps fog and removes sun scattering")
    check(rig.depth.get_shader_parameter("fog_flow")==Vector2.ZERO,"Reduced motion stops fog drift")
    field.options.god_rays=true
    field.presentation_changed.emit()
    while world.sky_hour<9.5:await process_frame
    world.sky_cycle_minutes=0.
    await frames(2)
    check(rig.depth.get_shader_parameter("ground_fog")==Vector2.ZERO and rig.depth.get_shader_parameter("shafts")==0.,"The normal sky clock clears fog and rays together")
    check(w._volume==null and rig.depth.get_shader_parameter("solar_span")==0.,"Burn-off releases the sunlight maps")
    world.sky_hour=16.
    await frames(2)
    check(w.ground_fog==Vector2.ZERO,"Afternoon remains clear")
    world.sky_cycle_minutes=.24
    while world.sky_hour<17.25:await process_frame
    var dusk:float=w.ground_fog.x
    check(dusk>.1 and dusk<.6 and rig.depth.get_shader_parameter("bank_sun").x>0.,"Clock brings in mist before sunset")
    world.sky_cycle_minutes=0.
    world.sky_hour=18.
    await frames(2)
    check(w.ground_fog.x>dusk and is_zero_approx(rig.depth.get_shader_parameter("shafts")),"Mist stays as direct light crosses zero")
    world.sky_cycle_minutes=.24
    while world.sky_hour<19.5:await process_frame
    world.sky_cycle_minutes=0.
    await frames(2)
    var lunar:Vector3=rig.depth.get_shader_parameter("bank_moon")
    check(lunar.z>lunar.x and lunar.x>0. and rig.depth.get_shader_parameter("bank_sun")==Vector3.ZERO,"Cool moonlight takes over from the sun")
    check(rig.depth.get_shader_parameter("fog_light_dir")==rig.sky.get_shader_parameter("moon_direction"),"The visible moon sets the shaft direction")
    check(w.ground_fog.x>.8 and rig.depth.get_shader_parameter("shafts")>0.,"The moon lights fog in ordinary gameplay")
    world.sky_hour=23.99
    world.sky_cycle_minutes=.24
    await frames(4)
    world.sky_cycle_minutes=0.
    check(world.sky_hour<.3 and is_equal_approx(w.ground_fog.x,.66),"Field clock rolls over midnight without resetting the mist")
    world.sky_hour=6.1
    await frames(2)
    check(w.ground_fog.x>.98,"The next morning forms a fresh layer")
    world.queue_free()
    await frames(3)

func run() -> void:
    curve()
    if DisplayServer.get_name()!="headless":await field_clock()
    print("VERBOVE WEATHER CLOCK ",checks," checks, ",failures," failed")
    quit(1 if failures else 0)
