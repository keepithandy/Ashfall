extends SceneTree
## Use --headless for the deterministic checks. Run again with a renderer
## --fixed-fps 60 --script res://tests/smoke_verbove_weather.gd -- --verbove --verbove-storm
## The integration checks exercise the real map and never write a game save.
const Front = preload("res://scripts/verbove/weather/front.gd")
const Rain = preload("res://scripts/verbove/weather/rainfall.gd")
const Audio = preload("res://scripts/verbove/weather/storm_audio.gd")
var failures:=0
var passed:=0
var peals:=0
var last_distance:=0.
var world

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    run.call_deferred()

func check(ok:bool,message:String) -> void:
    if ok:
        passed+=1
        print("PASS ",message)
    else:
        failures+=1
        push_error("FAIL "+message)

func on_sound(_source:Vector3,distance:float) -> void:
    peals+=1
    last_distance=distance

func dry_spells() -> void:
    var front:=Front.new()
    front.advance(239.,Vector3.ZERO,false)
    check(front.automatic and front.mode==Front.Mode.DRY and front.state==Vector3.ZERO,"First four minutes stay clear")
    front.rng.seed=8721
    var shortest:=INF
    var longest:=0.
    for i in 128:
        front.change(Front.Mode.DRY,0.,true)
        shortest=minf(shortest,front._hold)
        longest=maxf(longest,front._hold)
    check(shortest>=240. and shortest<420. and longest>1440. and is_finite(longest),
        "Fresh dry spells can last a few minutes or more than a full village day")

func simulate() -> void:
    dry_spells()
    var front:=Front.new()
    front.rng.seed=1478
    front.discharge.connect(on_sound)
    var eye:=Vector3(73.,10.25,34.)
    front.advance(1.,eye,true)
    check(front.rain==0. and front.film==0.,"Dry start")
    front.change(Front.Mode.RAIN,8.)
    front.advance(4.,eye,true)
    check(front.state.x>.65 and front.state.y==0. and front.wind==Vector2.ZERO and front.phase.length()>0.,"Moving clouds before rain and wind")
    front.advance(.5,eye,true)
    front.advance(1.7,eye,true)
    check(is_equal_approx(front.state.y,.275) and front.wind.length()>.1,"Rain and wind after the deck arrives")
    var prior:=front.state
    front.change(Front.Mode.STORM,5.)
    front.advance(0.,eye,true)
    check(prior.is_equal_approx(front.state),"No pop on mid-transition reversal")
    front.advance(2.8,eye,true)
    check(front.state.x==1. and front.state.y==prior.y,"Darker deck before the storm intensifies")
    front.advance(2.2,eye,true)
    check(front.state.is_equal_approx(Vector3.ONE) and front.rain>.71 and front.film<front.rain,"Cloudburst precedes pooling")
    front.strike(eye,Vector3.RIGHT,686.,true)
    check(front.flash>.0 and peals==0,"Light arrives first")
    front.advance(1.99,eye,true)
    check(front.flash==0. and peals==0,"No early thunder")
    front.advance(.02,eye,true)
    check(peals==1 and is_equal_approx(last_distance,686.),"686 metres takes two seconds at 343 m/s")
    front.strike(eye,Vector3.RIGHT,343.,false)
    front.advance(1.01,eye,false)
    check(front.flash==0. and front.channel==0. and peals==2,"Reduced flashes retain thunder")
    front.change(Front.Mode.DRY,1.)
    front.advance(.6,eye,true)
    front.advance(.4,eye,true)
    check(front.rain==0. and front.film>.1,"Damp ground after the rain")
    front.advance(118.,eye,true)
    check(front.film==0. and front.wind==Vector2.ZERO,"Drying and return to calm")
    front.change(Front.Mode.STORM,0.,true)
    var visited:={}
    for i in 90000:
        front.advance(.1,eye,false)
        visited[front.mode]=true
        if front.rain<0. or front.rain>1. or front.film<0. or front.film>1. or front.flash>0.:
            check(false,"Bounded simulation with flashes disabled")
            break
    print("CYCLE ",visited," strikes ",front.strikes)
    check(visited.size()==5 and front.strikes>4,"All five automatic phases over 150 simulated minutes")
    check(Rain.shelter(eye)==0.,"Open intersection")
    check(Rain.shelter(Vector3(85.51,10.91,27.63))>.95,"Bus stop roof")
    check(Rain.shelter(Vector3(109.67,11.77,21.19))>.95,"Market roof")
    check(Rain.shelter(Vector3(12.,4.85,181.))>.95,"Station roof")
    check(Rain.ceiling(Vector2(-253.366,-8.342))<6.782,"Torn roof at the M08 camera leaves the room exposed")
    check(Rain.shelter(Vector3(97.54,11.628,-107.2225))>.95,"Two-storey V01 roof, negative atlas coordinates")
    check(Rain.shelter(Vector3(-89.,3.12,146.))==0.,"Bridge deck is below the listener")
    check(Rain.ceiling(Vector2(-89.,146.))>1.2,"Deck catches rain above the river")
    for key in Audio.Clips:
        check(Audio.Clips[key].get_length()>9.,"Playable audio "+key)

func frames(n:int) -> void:
    for i in n:await process_frame

func press(key:Key) -> void:
    for down in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=key
        event.physical_keycode=key
        event.pressed=down
        root.push_input(event,true)
        await process_frame

func integration() -> void:
    create_timer(160.).timeout.connect(func():push_error("Verbove weather timeout");quit(2))
    world=load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"):await process_frame
    var w=world.weather
    var field=world.get_node("FieldExpedition")
    var audio=world.get_node("EnvironmentalAudio")
    var actor=field.player
    var env=world.get_node("Atmosphere").environment
    check(field.profile.ephemeral and field.options.memory_only,"Isolated play profile and preferences")
    if not w.preview:
        check(w.front.automatic and w.front.mode==Front.Mode.DRY,"Regular Verbove uses automatic weather")
        w.front.change(Front.Mode.STORM)
    world.sky_cycle_minutes=0.
    w.front.rng.seed=123
    # Control discharge timing so the reduced-flash check owns the first strike.
    w.front._next_strike=INF
    await frames(150)
    check(world._visible_sky.get_shader_parameter("storm_cover")>.75 and w.front.rain==0. and w.front.film==0. and not w.mix.beds.lane.playing,"Clouds precede the first audible and visible rain")
    await frames(246)
    check(w.front.rain>.6 and world._visible_sky.get_shader_parameter("storm_cover")==1.,"Fully covered sky at downpour")
    var storm_rig=world.get_node("PostLab").rig if world.has_node("PostLab") else world._release_look
    check(storm_rig.depth.get_shader_parameter("shafts")==0. and storm_rig.sun.light_energy==0.,"Storm blocks god rays and direct sun")
    check(storm_rig.finish.get_shader_parameter("flare")==0. and storm_rig.finish.get_shader_parameter("streak")==0.,"Storm suppresses lens flare and streaks")
    # Let the surface film accumulate without rendering another 20 seconds.
    for i in 200:w.front.advance(.1,actor.global_position,true)
    await frames(52)
    check(w.rain._contact_count>40 and w.rain.impacts.visible,"Parent drops emit spray at surface contact")
    check(w.rain.primary.visible and w.rain.sheets[0].visible,"Near and ambient rain running")
    check(w.mix.beds.lane.playing and w.mix.beds.torrent.playing,"Rain and downpour beds overlap")
    check(not w._groves.is_empty() and w._meadow.get_shader_parameter("storm_wind").length()>.1,"Wet foliage and meadow respond to gusts")
    check(not w._windows.is_empty() and w._world._farm_finishes.size()>0,"Glass and barn materials registered")
    check(w._ground.get_shader_parameter("film")>.8 and w._river.get_shader_parameter("shower")>.6,"Puddles and river disturbances")
    var old_density:float=env.fog_density
    field.options.reduced_motion=true
    field.options.reduced_flash=true
    field.presentation_changed.emit()
    await frames(3)
    check(w._ground.get_shader_parameter("shower")==0. and w._meadow.get_shader_parameter("storm_wind")==Vector2.ZERO,"Reduced motion disables ripple and storm bend")
    w.front.strike(actor.global_position,Vector3.FORWARD,343.,false)
    await frames(65)
    check(w.mix.heard>0 and w.front.flash==0. and w.mix.last_roll=="near","Delayed audio played with flashing suppressed")
    field.options.reduced_motion=false
    field.presentation_changed.emit()
    var bus=world.get_node("EverydayWorld/LastBus")
    actor.set_arrival(bus.to_global(Vector3(.1,.42,0)),0.)
    await frames(54)
    check(w.shelter>.95 and env.fog_density<old_density,"Player enters dry shelter")
    check(w.rain._drip_count>0 and w.mix.beds.roof.playing and w.mix.gutter.playing,"Runoff and local roof sound")
    check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.OUTSIDE))<-10.,"Listener obstruction applied only to outside weather")
    world.verbove_arrival(actor)
    await frames(51)
    check(w.shelter==0. and not w.mix.beds.roof.playing,"Back outside without a lingering indoor layer")
    var count:int=audio.played_steps
    Input.action_press("ashfall_forward")
    await frames(39)
    Input.action_release("ashfall_forward")
    check(audio.played_steps>count and w.rain._last_step>0.,"Real controller steps create wet contacts")
    var impulse:Vector4=w.rain.left_wake if w.rain.left_wake.z>w.rain.right_wake.z else w.rain.right_wake
    var param:="left_wake" if impulse==w.rain.left_wake else "right_wake"
    check(impulse.w>.0 and impulse.w<=1. and w._ground.get_shader_parameter(param)==impulse and w._river.get_shader_parameter(param)==impulse,"Wet boot drives the ground and water normals")
    check(w.rain.step_gain>.0 and w.rain.step_gain<=1.,"Wet boot audio follows the contact")
    field.options.reduced_motion=true
    await frames(3)
    check(w._ground.get_shader_parameter(param)==Vector4.ZERO,"Reduced motion suppresses boot wakes")
    field.options.reduced_motion=false
    if w.preview:
        await press(KEY_F6)
        check(w.front.mode==Front.Mode.RAIN and not w.front.automatic,"Rain override")
        await press(KEY_F6)
        check(w.front.mode==Front.Mode.HEAVY,"Heavy rain override")
        await press(KEY_F6)
        check(w.front.mode==Front.Mode.LIGHT,"Light rain override")
        await press(KEY_F5)
        check(w.front.mode==Front.Mode.DRY,"Clear override")
        await press(KEY_F7)
        check(w.front.mode==Front.Mode.STORM,"Storm override")
        await press(KEY_F8)
        check(w.front.automatic,"Automatic cycle restored")
    w.front.change(Front.Mode.DRY,.4)
    await frames(47)
    check(not w.rain.sheets[0].visible and not w.mix.beds.torrent.playing and w.front.film>.0,"Precipitation stops before drying")
    w.front.change(Front.Mode.DRY,0.)
    await frames(95)
    check(not w.rain.settling() and not w.mix.gutter.playing,"Last splash and drips settle on a hard reset")
    # Exercise the settings path while the rising sun still lights morning fog.
    world.sky_hour=7.25
    field.options.reduced_flash=true
    field.options.god_rays=true
    field.presentation_changed.emit()
    await frames(4)
    var daylight_rays:float=storm_rig.depth.get_shader_parameter("shafts")
    check(daylight_rays>0. and storm_rig.state.flare==0.,"Daylight rays survive reduced flashes")
    field.damage_flash=1.
    field._refresh_hud()
    check(field.damage_overlay.color.a==0.,"Injury flash stays hidden with god rays on")
    field.options.god_rays=false
    field.presentation_changed.emit()
    await frames(2)
    check(storm_rig.depth.get_shader_parameter("shafts")==0.,"Graphics switch disables shafts independently")
    field.options.god_rays=true
    field.presentation_changed.emit()
    await frames(2)
    check(field.options.reduced_flash and is_equal_approx(storm_rig.depth.get_shader_parameter("shafts"),daylight_rays),"Re-enabling shafts preserves flash suppression")
    world.queue_free()
    await frames(5)

func run() -> void:
    simulate()
    if DisplayServer.get_name()!="headless":await integration()
    print("VERBOVE WEATHER ",passed," passed, ",failures," failed")
    quit(1 if failures else 0)
