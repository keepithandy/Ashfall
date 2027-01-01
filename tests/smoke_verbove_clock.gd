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
    var early:=f.morning_fog(5.5,-.06)
    var peak:=f.morning_fog(6.15,.017)
    var late:=f.morning_fog(8.,.228)
    check(early.x>0. and early.x<peak.x and peak.y>early.y,"Fog gathers and deepens before sunrise")
    check(peak.x>.99 and late.x<peak.x and late.y<peak.y,"Sunrise reduces density and depth")
    check(f.morning_fog(8.,.31).x<late.x,"Higher sun clears more fog at the same hour")
    check(f.morning_fog(9.5,.38)==Vector2.ZERO,"Clear morning burns off completely")
    for hour in [0.,4.5,12.,17.9,18.,20.,23.99]:
        check(f.morning_fog(hour,0.)==Vector2.ZERO,"No second bank at hour %.2f"%hour)
    f.state.x=.7
    check(f.morning_fog(8.,.228).x>late.x,"Overcast slows burn-off")
    f.state=Vector3.ZERO
    f.film=.9
    var damp:=f.morning_fog(8.,.228)
    check(damp.x>late.x and damp.y>late.y,"Wet ground feeds deeper, longer-lived fog")
    f.state.z=.55
    check(f.morning_fog(8.,.228).x<late.x,"Sustained wind disperses damp fog")
    f.state=Front.TARGETS[Front.Mode.STORM]
    check(f.morning_fog(6.,0.)==Vector2.ZERO,"The storm displaces calm morning fog")
    check(f.rng.state==before and f.seconds==0.,"Sampling the sky leaves the forecast untouched")

func frames(n:int) -> void:
    for i in n:await process_frame
    await RenderingServer.frame_post_draw

func field_clock() -> void:
    create_timer(120.).timeout.connect(func():push_error("Dawn test timed out");quit(2))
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
    check(rig.state.mist==0. and rig.state.vb_local_fog==0. and w.morning_fog==Vector2.ZERO,"No persistent manual mist")
    world.sky_cycle_minutes=.24
    while world.sky_hour<5.6:await process_frame
    var forming:Vector2=rig.depth.get_shader_parameter("morning_fog")
    check(forming.x>.1 and forming.x<.9 and rig.depth.get_shader_parameter("shafts")==0.,"Predawn fog without direct rays")
    paused=true
    await frames(2)
    var hour:float=world.sky_hour
    var still:Vector2=rig.depth.get_shader_parameter("morning_flow")
    await frames(4)
    check(world.sky_hour==hour and still==rig.depth.get_shader_parameter("morning_flow"),"Pausing holds the sky and the drifting layer")
    paused=false
    while world.sky_hour<6.12:await process_frame
    check(w.morning_fog.x>.97 and still!=rig.depth.get_shader_parameter("morning_flow"),"The mist moves and peaks around sunrise")
    while world.sky_hour<7.25:await process_frame
    check(w.morning_fog.x>.5 and rig.depth.get_shader_parameter("shafts")>0. and w._volume!=null,"Sunlight reaches automatic fog with injury flashes disabled")
    field.options.god_rays=false
    field.options.reduced_motion=true
    field.presentation_changed.emit()
    await frames(2)
    check(w.morning_fog.x>0. and rig.depth.get_shader_parameter("shafts")==0. and w._volume==null,"Graphics Off keeps fog and removes sun scattering")
    check(rig.depth.get_shader_parameter("morning_flow")==Vector2.ZERO,"Reduced motion stops fog drift")
    field.options.god_rays=true
    field.presentation_changed.emit()
    while world.sky_hour<9.5:await process_frame
    world.sky_cycle_minutes=0.
    await frames(2)
    check(rig.depth.get_shader_parameter("morning_fog")==Vector2.ZERO and rig.depth.get_shader_parameter("shafts")==0.,"The normal sky clock clears fog and rays together")
    check(w._volume==null and rig.depth.get_shader_parameter("solar_span")==0.,"Burn-off releases the sunlight maps")
    world.sky_hour=18.
    await frames(2)
    check(w.morning_fog==Vector2.ZERO,"Sunset stays clear")
    world.sky_hour=6.1
    await frames(2)
    check(w.morning_fog.x>.98,"The next morning forms a fresh layer")
    world.queue_free()
    await frames(3)

func run() -> void:
    curve()
    if DisplayServer.get_name()!="headless":await field_clock()
    print("VERBOVE DAWN ",checks," checks, ",failures," failed")
    quit(1 if failures else 0)
