extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_verbove_stealth.gd -- --verbove
## Also runs with the compatibility renderer to check the actual thunder voice.
const Front=preload("res://scripts/verbove/weather/front.gd")
const Brain=preload("res://scripts/levels/crossroads_threat_brain.gd")
const Rain=preload("res://scripts/verbove/weather/rainfall.gd")
const START:=Vector2(82.,35.2)
const LANE:=Vector2(.995037,.099504)
var world
var field
var actor:CharacterBody3D
var patrol
var front:Front
var passed:=0
var failed:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","")
    run.call_deferred()

func check(ok:bool,note:String) -> void:
    if ok:
        passed+=1
        print("PASS ",note)
    else:
        failed+=1
        push_error("FAIL "+note)

func ticks(n:int) -> void:
    for i in n:await physics_frame

func weather(kind:Front.Mode) -> void:
    front.change(kind,1.)
    front._next_strike=INF
    front.advance(.56,actor.global_position,false)
    front.advance(.45,actor.global_position,false)

func simulate() -> void:
    var f:=Front.new()
    f.rng.seed=23
    var eye:=Vector3(73.,10.,34.)
    for phase:Front.Mode in [Front.Mode.LIGHT,Front.Mode.RAIN,Front.Mode.HEAVY,Front.Mode.STORM]:
        f.change(phase,6.)
        for i in 185:f.advance(1./60.,eye,true)
        if phase==Front.Mode.HEAVY:
            check(f.sight_loss==0.,"Cloud lead gives no premature concealment")
        for i in 180:f.advance(1./60.,eye,true)
        var strong:=phase in [Front.Mode.HEAVY,Front.Mode.STORM]
        check((f.sight_loss>.35 if strong else f.sight_loss==0.) and f.footstep_mask==0.,"Sight and hearing in "+Front.Mode.keys()[phase])
    f.strike(eye,Vector3.LEFT,686.,false)
    f.advance(1.99,eye,false)
    check(f.footstep_mask==0. and f.rolls.is_empty(),"Flash and silent delay never mask steps")
    f.advance(.02,eye,false)
    f.advance(.21,eye,false)
    var near:=f.footstep_mask
    check(near>.75 and near<.81 and f.flash==0. and f.rolls[0].clip=="near","Nearby thunder masks even with flashes disabled")
    f.advance(.0,eye,false)
    check(f.footstep_mask==near,"Field pause holds the masking window")
    var scale:=f.rolls[0].pitch
    f.advance(2.56/scale-.21,eye,false)
    check(f.footstep_mask>0. and f.footstep_mask<near,"The end of a roll gives hearing back gradually")
    f.advance(1.,eye,false)
    check(f.footstep_mask==0. and f.rolls.is_empty(),"No cover in the quiet tail")
    f.strike(eye,Vector3.LEFT,1029.,true)
    f.advance(3.01,eye,true)
    f.advance(.3,eye,true)
    var ridge:=f.footstep_mask
    check(ridge>.5 and ridge<near and f.rolls[0].clip=="ridge","Mid-distance roll has less masking")
    f.strike(eye,Vector3.LEFT,2401.,true)
    f.advance(7.01,eye,true)
    f.advance(2.,eye,true)
    check(f.footstep_mask==0. and f.rolls[0].clip=="far","The distant recording starts quietly")
    f.advance(2.5,eye,true)
    check(f.footstep_mask>.3 and f.footstep_mask<ridge,"Distant thunder only helps on its loud section")
    f.strike(eye,Vector3.RIGHT,343.,false)
    f.advance(.1,eye,false)
    check(f.lightning>.95 and f.footstep_mask>.3 and f.rolls.size()==1 and f.thunder_due>f.seconds,"A new flash can light the player while an earlier rumble masks footsteps")
    f.advance(.91,eye,false)
    f.advance(.25,eye,false)
    check(f.rolls.size()==2 and is_equal_approx(f.footstep_mask,.8),"Overlapping rolls use only the stronger cover")
    f.change(Front.Mode.DRY,2.)
    for i in 50:f.advance(.1,eye,false)
    check(f.footstep_mask==0. and f.sight_loss==0. and f.film>0.,"Damp roads do not sustain stealth benefits")
    check(not Brain.sight_candidate(7.,1.,true,1.,NAN) and not Brain.sight_candidate(25.,1.,false,1.,2.),"Visibility cannot expand past the original reach")

func flash_timing() -> void:
    var eye:=Vector3(82.,10.,35.)
    for rate in [30,60,120]:
        var f:=Front.new()
        f.change(Front.Mode.STORM,1.)
        f.advance(.56,eye,true)
        f.advance(.46,eye,true)
        f.strike(eye,Vector3.LEFT,343.,false)
        var dt:=1./float(rate)
        var standing:=Brain.new()
        var crouched:=Brain.new()
        var time_standing:=0.
        var time_crouched:=0.
        var peak:=f.lightning
        var fading:=true
        for i in int(rate*.5):
            f.advance(dt,eye,false)
            fading=fading and f.lightning<=peak and f.flash==0. and f.footstep_mask==0.
            peak=f.lightning
            for brain in [standing,crouched]:
                brain.tick(dt,f.lightning>.5,eye,brain==crouched,false,f.lightning)
            if standing.seen_valid and time_standing==0.:time_standing=(i+1)*dt
            if crouched.seen_valid and time_crouched==0.:time_crouched=(i+1)*dt
        check(fading and peak==0. and f.thunder_due>f.seconds,"Light dies before the clap at %d Hz"%rate)
        check(time_standing>=.09 and time_standing<.15 and time_crouched>time_standing and time_crouched<.23,"Recognition still takes time and favors crouching at %d Hz"%rate)
    var f:=Front.new()
    f.change(Front.Mode.STORM,1.)
    f.advance(.56,eye,false)
    f.advance(.46,eye,false)
    f.strike(eye,Vector3.RIGHT,514.5,true)
    var near:=f.lightning
    check(near==1. and f.flash>0. and f.lightning_cue(),"Nearby illumination starts on the strike")
    f.advance(.0,eye,false)
    check(f.lightning==near and f.flash==0.,"Suppressing visuals mid-strike keeps the same illumination")
    f.advance(.25,eye,false)
    check(f.lightning>0. and f.lightning<near,"The light fades rather than snapping off")
    f.advance(1.26,eye,false)
    f.advance(.24,eye,false)
    check(f.lightning==0. and not f.lightning_cue() and f.footstep_mask>.7,"Thunder gives sound cover after the reveal")
    f.advance(4.,eye,false)
    f.strike(eye,Vector3.RIGHT,2401.,true)
    check(f.lightning>0. and f.lightning<near and f.channel==0.,"Distant sheet lightning gives a weaker silhouette")
    f.advance(1.,eye,true)
    check(f.lightning==0. and f.footstep_mask==0. and not f.lightning_cue(),"A long delay never prolongs a reveal")

func place(distance:float,face_player:=true) -> void:
    patrol.global_position=world.land.here(START+LANE*distance,.04)
    patrol.rotation.y=atan2(LANE.x,LANE.y)+(0. if face_player else PI)
    patrol.velocity=Vector3.ZERO
    patrol.brain.reset(patrol.global_position)

func sight() -> void:
    weather(Front.Mode.DRY)
    place(18.)
    var base:float=world.dread_exposure_at(actor.global_position)
    check(patrol.can_see(actor,false) and is_equal_approx(patrol.last_visibility_exposure,base),"18 m market road is visible in clear conditions")
    weather(Front.Mode.RAIN)
    check(patrol.can_see(actor,false),"Steady rain preserves normal sight")
    patrol.tick(.4,actor)
    check(patrol.brain.mode==Brain.Mode.PURSUE,"The real patrol starts a pursuit")
    var remembered:Vector3=patrol.brain.last_seen
    weather(Front.Mode.HEAVY)
    check(not patrol.can_see(actor,false),"Same 18 m line hidden by heavy rain without lightning")
    patrol.tick(.1,actor)
    check(patrol.brain.seen_valid and patrol.brain.last_seen==remembered and patrol.brain.lost_time>0.,"Rain interrupts contact without deleting visual memory")
    weather(Front.Mode.STORM)
    check(not patrol.can_see(actor,false) and is_equal_approx(patrol.last_visibility_exposure,base*.6),"Downpour reduces exposed sight by 40 percent")
    print("MARKET standing sight m clear=",24.*base," storm=",24.*patrol.last_visibility_exposure)
    place(10.)
    check(patrol.can_see(actor,false) and not patrol.can_see(actor,true),"Crouch remains useful under heavy rain")
    place(3.,false)
    check(patrol.can_see(actor,true),"Point-blank detection is retained even from behind")
    place(6.,false)
    check(not patrol.can_see(actor,false),"Rain does not widen the view cone")
    var a:=Vector3(109.67,11.77,21.19)
    var b:=Vector3(111.3,11.77,20.5)
    check(patrol._sight_transmission(a,b)==1.,"A roof over the entire line keeps indoor sight clear")
    var partial:float=patrol._sight_transmission(a,Vector3(109.67,11.77,31.))
    check(partial>.60 and partial<1.,"A doorway only protects the sheltered portion of the line")
    var bus:=Vector3(85.51,10.91,27.63)
    check(Rain.shelter(bus)>.9,"Roof sample at the bus stop")
    place(18.)
    var old_range:float=actor.flashlight.spot_range
    actor.flashlight.spot_range=23.
    actor.flashlight.visible=true
    check(not patrol.can_see(actor,false) and is_equal_approx(patrol.last_visibility_exposure,.6),"The torch reveals the player but does not cancel the rain")
    actor.flashlight.visible=false
    actor.flashlight.spot_range=old_range

func noise(kind:String,radius:float) -> bool:
    var count:int=patrol.heard_events
    field._emit_threat_noise(actor.global_position,radius,kind,"player")
    return patrol.heard_events>count

func hearing() -> void:
    place(9.,false)
    check(noise("footstep",Brain.WALK_HEARING),"Rain alone leaves a walking step audible")
    patrol.brain.reset(patrol.global_position)
    field.options.reduced_flash=true
    field.options.hud_captions=true
    field.presentation_changed.emit()
    front.strike(actor.global_position,Vector3.FORWARD,343.,false)
    await ticks(5)
    field.options.hud_captions=false
    field._refresh_hud()
    check(front.flash==0. and front.lightning>.95 and "LIGHTNING" in field.warning_label.text and field.warning_label.is_visible_in_tree(),"Reduced flashes give a steady text cue without disabling gameplay")
    field.options.hud_captions=true
    await ticks(40)
    field._refresh_hud()
    check(front.footstep_mask==0. and noise("footstep",Brain.WALK_HEARING),"Walking still draws attention before the clap")
    check(not field.warning_label.visible,"No thunder caption during the flash delay")
    patrol.brain.reset(patrol.global_position)
    await ticks(35)
    check(front.footstep_mask>.75 and patrol.brain.heard_count==0,"The thunder itself creates no target")
    field._refresh_hud()
    check(field.warning_label.is_visible_in_tree() and "THUNDER" in field.warning_label.text,"Optional caption tracks audible cover")
    patrol.brain.attack_pending=true
    field._refresh_hud()
    check("HOSTILE CONTACT" in field.warning_label.text,"Contact warning overrides thunder")
    field.injury_text_seconds=.5
    field._refresh_hud()
    check("INJURED" in field.warning_label.text,"Injury caption has highest priority")
    field.injury_text_seconds=0.
    patrol.brain.attack_pending=false
    field.options.hud_captions=false
    field._refresh_hud()
    check(not field.warning_label.visible,"Thunder caption is optional")
    var sequence:int=field.threat_noise_sequence
    check(not noise("footstep",Brain.WALK_HEARING) and patrol.last_noise_event==sequence+1 and patrol.brain.mode==Brain.Mode.PATROL,"A masked stride is consumed once without investigation")
    if world.weather:
        var mix=world.weather.mix
        check(mix.heard==1 and is_equal_approx(mix.rolls[0].pitch_scale,front.rolls[0].pitch) and mix.last_roll=="near","Gameplay matches the actual near thunder recording and speed")
    var mask:=front.footstep_mask
    field._pause_field()
    await ticks(30)
    check(field.open_view=="pause" and front.footstep_mask==mask,"A pause menu freezes the roll")
    if world.weather:check(world.weather.mix.rolls[0].stream_paused,"The audible roll pauses with gameplay")
    field._close()
    await ticks(3)
    if world.weather:check(not world.weather.mix.rolls[0].stream_paused,"Resuming the field restarts playback")
    var outside:float=patrol._footstep_transmission()
    patrol.global_position=Vector3(85.51,9.26,27.63)
    check(patrol._footstep_transmission()>outside,"A sheltered listener gets less masking")
    place(5.,false)
    check(not noise("footstep",Brain.WALK_HEARING) and noise("footstep",Brain.SPRINT_HEARING),"Sprinting remains riskier than walking")
    place(2.,false)
    check(noise("footstep",Brain.WALK_HEARING),"Nearby boots can still give you away")
    place(9.,false)
    for kind in ["landing","door","case","drawer","fixture","gunshot","distraction"]:
        check(noise(kind,14.),"Unchanged noise source "+kind)
    var evidence:Vector3=patrol.brain.last_heard
    check(not noise("footstep",14.) and patrol.brain.last_heard==evidence,"A hidden step does not erase a prior sound")
    await ticks(210)
    check(front.footstep_mask==0. and noise("footstep",Brain.WALK_HEARING),"Patrol hears the same step again after thunder")
    field.options.reduced_flash=false
    field.presentation_changed.emit()

func movement() -> void:
    # Real stride events go through EnvironmentalAudio, the expedition and
    # the practice group. The actors face away to isolate the auditory path.
    var lab=world.get_node_or_null("PostLab")
    if lab:
        place(24.)
        lab.toggle_console()
        lab.console.submit("spawn patrol 1 10")
        lab.close_lab()
        check(lab.game.patrols.size()==1 and lab.game.patrols[0].weather_front==front,"Practice patrol shares the field clock")
        if lab.game.patrols.size()==1:
            var practice=lab.game.patrols[0]
            practice.rotation.y+=PI
    place(12.,false)
    front.strike(actor.global_position,Vector3.FORWARD,343.,false)
    await ticks(76)
    var seq:int=field.threat_noise_sequence
    var steps:int=world.get_node("EnvironmentalAudio").played_steps
    Input.action_press("ashfall_forward")
    await ticks(46)
    Input.action_release("ashfall_forward")
    await ticks(16)
    check(world.get_node("EnvironmentalAudio").played_steps>steps and field.threat_noise_sequence>seq and patrol.brain.heard_count==0,"Controller footsteps play for the player but are masked for the patrol")
    if lab and lab.game.patrols.size()==1:
        var practice=lab.game.patrols[0]
        check(practice.brain.heard_count==0 and practice.last_noise_event>0,"Practice patrol also ignores a masked stride")
        lab.game.clear_patrols()
    await ticks(140)
    check(front.footstep_mask==0.,"Controller ready for an unmasked walk")
    Input.action_press("ashfall_forward")
    await ticks(35)
    Input.action_release("ashfall_forward")
    check(patrol.brain.heard_count>0 and patrol.brain.mode==Brain.Mode.INVESTIGATE,"Walking after the rumble draws the patrol")

func flash_sight() -> void:
    # Compare the actual assignment unit across one strike, with unaltered
    # vision, world collision and field time. No environmental noise source.
    actor.global_position=world.land.here(START,.09)
    actor.velocity=Vector3.ZERO
    await ticks(12)
    weather(Front.Mode.STORM)
    place(18.)
    var wall:=StaticBody3D.new()
    var shape:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=Vector3(.3,3.6,4.)
    shape.shape=box
    wall.add_child(shape)
    world.add_child(wall)
    wall.global_position=world.land.here(START+LANE*9.,1.5)
    await ticks(3)
    check(not patrol.can_see(actor,false),"Storm hides a player 18 m away before the flash")
    field.options.hud_captions=true
    field.options.reduced_flash=false
    front.strike(actor.global_position,Vector3.RIGHT,343.,true)
    check(not patrol.can_see(actor,false) and patrol.last_silhouette_light==0.,"Solid cover still blocks a fully lit player")
    patrol.tick(1./60.,actor)
    check(patrol.brain.visual_exposure==0. and not patrol.brain.seen_valid,"No recognition or visual target through a wall")
    field._refresh_hud()
    check(field.warning_label.is_visible_in_tree() and "LIGHTNING" in field.warning_label.text,"Optional caption marks lightning without leaking a guard's location")
    wall.queue_free()
    await ticks(2)
    place(18.,false)
    check(not patrol.can_see(actor,false),"A flash cannot make a guard see behind them")
    place(24.3)
    check(not patrol.can_see(actor,false),"Even a bright flash cannot extend the standing cap")
    place(10.)
    check(patrol.can_see(actor,true),"Lightning can reveal a nearby crouched silhouette")
    place(18.)
    check(not patrol.can_see(actor,true) and patrol.can_see(actor,false),"Standing exposed at 18 m is dangerous while crouching helps")
    check(is_equal_approx(patrol.last_visibility_exposure,1.) and patrol.last_silhouette_light>.95,"The flash briefly restores full contrast on the market road")
    var door:=Vector3(109.67,11.77,21.19)
    var bus:=Vector3(85.51,10.91,27.63)
    check(patrol._silhouette_light(bus)==0. and patrol._silhouette_light(door)==0.,"Overheads at the bus shelter and market keep the player dark")
    check(patrol._silhouette_light(actor.global_position+Vector3.UP*1.38)>.95,"The player stands outside the shelter")
    var seconds:=front.seconds
    field._pause_field()
    await ticks(12)
    check(front.seconds==seconds and front.lightning>.95,"Pausing freezes visual risk as well as the rumble")
    field._close()
    patrol.tick(1./60.,actor)
    check(not patrol.brain.seen_valid,"One exposed frame cannot start a chase")
    for i in 8:
        await physics_frame
        patrol.tick(1./60.,actor)
    check(patrol.brain.mode==Brain.Mode.PURSUE and patrol.brain.target_modality=="visual" and patrol.brain.heard_count==0,"Flash alone starts real pursuit of the visible silhouette")
    var last:Vector3=patrol.brain.last_seen
    await ticks(18)
    check(front.lightning==0. and front.footstep_mask==0. and not patrol.can_see(actor,false),"Brief gap between the visual and auditory effects")
    actor.global_position+=Vector3.FORWARD*.5
    patrol.tick(1./60.,actor)
    check(patrol.brain.last_seen==last and patrol.brain.lost_time>0. and patrol.brain.target==last,"A guard remembers the lit position without tracking later hidden movement")
    await ticks(40)
    check(front.lightning==0. and front.footstep_mask>.7 and not patrol.can_see(actor,false),"The thunder does not light the road again")
    check(not noise("footstep",Brain.WALK_HEARING) and patrol.brain.last_seen==last,"Muffled footsteps leave the visual memory intact")
    field.options.hud_captions=false

func run() -> void:
    create_timer(160.).timeout.connect(func():push_error("Stealth test timeout");quit(2))
    simulate()
    flash_timing()
    world=load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"):await process_frame
    front=world.weather_front
    field=world.get_node("FieldExpedition")
    actor=field.player
    patrol=field.threat
    actor.set_arrival(world.land.here(START,.09),atan2(-LANE.x,-LANE.y))
    await ticks(15)
    field._open("briefing")
    field._accept()
    check(field.profile.ephemeral and patrol.active and patrol.weather_front==front,"Real assignment uses the shared simulation in a disposable profile")
    # Hold movement of the test listener so all comparisons use the same
    # positions. Leave the player's controller, weather, and event sources live.
    field.set_physics_process(false)
    sight()
    await hearing()
    await movement()
    await flash_sight()
    world.queue_free()
    for i in 5:await process_frame
    print("VERBOVE STEALTH ",passed," passed, ",failed," failed")
    quit(1 if failed else 0)
