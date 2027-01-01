extends SceneTree
## One encounter on the market road. Run with:
## --fixed-fps 60 --script res://tests/smoke_verbove_mud.gd -- --verbove
const Front = preload("res://scripts/verbove/weather/front.gd")
const Brain = preload("res://scripts/levels/crossroads_threat_brain.gd")
const Mud = preload("res://scripts/verbove/weather/mud_trail.gd")
const START := Vector2(91.46789,36.54878)
const EAST := Vector2(.99503719,.09950372)
var failures:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","")
    run.call_deferred()

func check(ok:bool,note:String) -> void:
    if ok:print("PASS ",note)
    else:
        failures+=1
        push_error(note)

func ticks(n:int) -> void:
    for i in n:await physics_frame

func run() -> void:
    create_timer(90.).timeout.connect(func():push_error("Puddle encounter timed out");quit(2))
    var world=load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"):await process_frame
    var field=world.get_node("FieldExpedition")
    var actor=field.player
    var patrol=field.threat
    var trail:Mud=world.mud_trail
    var front:Front=world.weather_front
    var yaw:=atan2(-EAST.x,-EAST.y)
    actor.set_arrival(world.land.here(START,.08),yaw)
    await ticks(15)
    field._open("briefing")
    field._accept()
    await ticks(3)
    front.change(Front.Mode.HEAVY,1.)
    front.advance(.56,actor.global_position,false)
    front.advance(9.,actor.global_position,false)

    # Give the guard one prior lead on the market road. Both controllers
    # stay live from here until the guard finds the crouching player.
    var brain:Brain=patrol.brain
    patrol.global_position=world.land.here(START-EAST*18.7,.04)
    patrol.rotation.y=yaw
    patrol.velocity=Vector3.ZERO
    var origin:Vector3=actor.global_position
    brain.reset(patrol.global_position)
    var searching:bool=patrol.hear(origin,20.,actor)
    check(searching and field.profile.ephemeral and not patrol.can_see(actor,false),"Guard starts looking for the player beyond sight range")

    # The third real gait contact lands in the growing pool. No injected
    # footstep events, snapshots of the actor's path or fabricated tracks.
    var step:=0
    var crossed:=false
    var aligned:=true
    Input.action_press("ashfall_forward")
    for i in 390:
        await physics_frame
        if floori(actor.gait_phase)==step:continue
        step=floori(actor.gait_phase)
        if step==2:
            check(front.rain>0. and trail.remaining==0 and trail.marks.is_empty(),"Wet approach leaves no prints")
        elif step==3:
            var boot:Vector3=actor.global_position+actor.global_basis.x*.115
            crossed=Mud.Puddles.standing_water(Vector2(boot.x,boot.z),front.film)>=Mud.MIN_POOL
            check(crossed and trail.remaining==Mud.STEPS and trail.marks.is_empty(),"One puddle step loads the boots")
        elif step>=4 and step<4+Mud.STEPS:
            if trail.marks.size()!=step-3:
                aligned=false
                continue
            var mark:=trail.marks[-1]
            var side:=-1. if step%2==0 else 1.
            var foot:Vector3=actor.global_position+actor.global_basis.x*(side*.115)
            aligned=aligned and mark.side==side and mark.pose.origin.distance_to(foot)<.04
            if step>4:aligned=aligned and mark.ink<trail.marks[-2].ink
        elif step==4+Mud.STEPS:break
    Input.action_release("ashfall_forward")
    await ticks(16)
    actor.set_crouched(true)
    check(step==4+Mud.STEPS and crossed and aligned and trail.remaining==0 and trail.marks.size()==Mud.STEPS,
        "Eight alternating prints thin out and stop on the next step")
    if trail.multimesh:
        check(trail.multimesh.visible_instance_count==Mud.STEPS,"Ground renderer shows the same eight clues")

    check(brain.heard_count==1 and not brain.seen_valid and brain.target==origin and not patrol.can_see(actor,true),
        "Guard still has only the initial lead as the player crouches")
    var previous:=0
    var observed:=0
    var only_visible_marks:=true
    for i in 385:
        await physics_frame
        if brain.mode==Brain.Mode.PURSUE:break
        if brain.target_modality!="footprint":continue
        if brain.sight_count!=0 or brain.seen_valid or brain.target==actor.global_position:
            only_visible_marks=false
        var matched:=false
        for mark in trail.marks:
            if brain.target!=mark.pose.origin:continue
            matched=true
            if mark.serial==previous:break
            var eye:Vector3=patrol.global_position+Vector3.UP*1.68
            if mark.serial<=previous or not patrol._clear_ray(eye,brain.target+Vector3.UP*.025,actor):
                only_visible_marks=false
            previous=mark.serial
            observed+=1
            break
        if not matched:only_visible_marks=false
    check(only_visible_marks and observed>=2 and brain.heard_count==1 and brain.last_heard==origin,
        "Patrol followed %d visible prints in order without a new sound or sighting"%observed)
    check(brain.mode==Brain.Mode.PURSUE and brain.sight_count==1 and brain.target_modality=="visual" and
        patrol.can_see(actor,true) and origin.distance_to(patrol.global_position)>3.,
        "Closing the distance brought the crouched player into sight")
    print("VISUAL CONTACT range=%.2fm  prints=%d  read=%d"%[
        patrol.global_position.distance_to(actor.global_position),trail.marks.size(),observed])
    patrol.stop_patrol()
    for i in 1700:
        if trail.marks.is_empty():break
        await physics_frame
    check(trail.marks.is_empty() and (not trail.multimesh or trail.multimesh.visible_instance_count==0),
        "Rain washed away the trail and its visual evidence")
    world.queue_free()
    for i in 5:await process_frame
    print("VERBOVE MUD ENCOUNTER failures=",failures)
    quit(1 if failures else 0)
