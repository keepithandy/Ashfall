extends "res://tools/verbove/storm_practice.gd"
## Rendered input test. Use --fixed-fps 60 --script res://tests/smoke_verbove_practice.gd -- --verbove --verbove-storm
var errors:=0
var passed:=0

func _initialize() -> void:
    if DisplayServer.get_name()=="headless":
        print("SKIP Verbove practice needs a renderer. Run smoke_verbove_stealth.gd for headless perception checks.")
        quit()
        return
    OS.set_environment("ASHFALL_DISABLE_THREAT","")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    super._initialize()
    check_practice.call_deferred()

func frames(n:int) -> void:
    for i in n:await physics_frame

func key(code:Key) -> void:
    for down in [true,false]:
        var e=InputEventKey.new()
        e.pressed=down
        e.keycode=code
        e.physical_keycode=code
        root.push_input(e,true)
        await physics_frame
    await frames(2)

func check(ok:bool,why:String) -> void:
    if not ok:
        errors+=1
        push_error("FAIL "+why)
    else:
        passed+=1
        print("PASS ",why)

func crossing(d) -> void:
    # The first run also exercises the reduced-flash option. No flash imagery
    # is needed for a guard to see an exposed player.
    await key(KEY_F1)
    await frames(12)
    check(d.test==KEY_F1 and d.strike_due>d.front.seconds and "UNDER ROOF" in d.hint.text,"F1 starts beneath the bus shelter")
    Input.action_press("ashfall_forward")
    await frames(78)
    check("OPEN GROUND" in d.hint.text and d.spotted_at<0. and d.heard_at<0.,"No warning or detection before the bolt")
    await frames(13)
    Input.action_release("ashfall_forward")
    await frames(12)
    check(d.front.lightning>0. and d.front.flash==0. and d.front.footstep_mask==0.,"Accessibility mode preserves the risk of a flash")
    check(d.lit_when_spotted and d.spotted_at>13. and d.unit.brain.target_modality=="visual" and d.heard_at<0.,"Stepping out early is a visual detection")

    # Exiting during the delay is an auditory detection instead.
    await key(KEY_F1)
    await frames(141)
    check(d.front.lightning==0. and d.front.thunder_due>0. and d.spotted_at<0.,"The roof breaks the flash while the guard looks toward it")
    Input.action_press("ashfall_forward")
    await frames(55)
    Input.action_release("ashfall_forward")
    check(d.heard_at>0. and d.spotted_at<0. and d.front.footstep_mask==0.,"The guard hears movement in the silent gap")

    await key(KEY_F1)
    await frames(107)
    var eye:Vector3=d.unit.global_position+Vector3.UP*1.68
    var target:Vector3=d.actor.global_position+Vector3.UP*1.38
    check(d.front.lightning>.75 and d.unit._clear_ray(eye,target,d.actor,true) and d.unit._silhouette_light(target)==0.,"A roof blocks illumination even with a clear horizontal sightline")
    await frames(111)
    check(d.front.footstep_mask>.7 and d.spotted_at<0. and d.heard_at<0.,"The guard is unaware as the clap arrives")
    Input.action_press("ashfall_forward")
    await frames(84)
    Input.action_release("ashfall_forward")
    check(d.left_shelter and d.unit.last_noise_event>=3 and d.spotted_at<0. and d.heard_at<0.,"Walking on the clap gets the player out unnoticed")
    check(d.unit.brain.mode==Practice.Brain.Mode.PATROL and d.lab.game.patrols.size()==1,"Each attempt uses a single real patrol")

func check_practice() -> void:
    create_timer(110.).timeout.connect(func():push_error("Timed out");quit(2))
    while not current_scene or not current_scene.has_node("StormPractice"):await process_frame
    var d=current_scene.get_node("StormPractice")
    await frames(20)
    check(d.field.profile.ephemeral and d.field.options.memory_only,"Temporary profile and settings")
    var original_home:Vector3=d.actor.spawn_position

    await key(KEY_F11)
    await frames(47)
    check(is_instance_valid(d.unit) and d.unit.active and d.unit.brain.mode==Practice.Brain.Mode.PATROL and d.front.sight_loss>.35 and d.lab.game.patrols.size()==1,"F11 starts on heavy road")

    await frames(140)
    var wet=d.spotted_at
    check(wet>10. and wet<14.,"Rain patrol only spots you on approach")
    await key(KEY_F11)
    await frames(47)
    check(d.spotted_at>wet+3. and d.spotted_at<18.1,"Clear patrol acquires target at a longer range")
    check(d.unit.brain.mode==Practice.Brain.Mode.PURSUE and d.front.sight_loss==0.,"F11 replays with clear sight")

    await key(KEY_F12)
    await frames(30)
    check(d.info.text.contains("Wait for thunder"),"Cue waits through the flash")
    await frames(45)
    check(d.unit.last_noise_event==0 and d.unit.brain.mode==Practice.Brain.Mode.PATROL,"Waiting for the clap emits no steps")
    check(d.front.footstep_mask>.7,"F12 nearby clap")
    Input.action_press("ashfall_forward")
    await frames(48)
    Input.action_release("ashfall_forward")
    check(d.unit.last_noise_event>0 and d.unit.heard_events==0,"Forward footsteps covered")
    check(d.info.text.contains("muffled") and d.heard_at<0.,"Cue confirms the cover window")

    await key(KEY_F12)
    await frames(75)
    check(d.unit.last_noise_event==0 and d.unit.brain.mode==Practice.Brain.Mode.PATROL,"Reset emits no hidden stride")
    Input.action_press("ashfall_forward")
    await frames(48)
    Input.action_release("ashfall_forward")
    check(d.unit.heard_events>0 and d.lab.game.patrols.size()==1,"Replay without thunder brings response")
    check(d.heard_at>8. and d.heard_at<14.,"Replay records first actual stride in range")

    check(not d.field.threat.active and d.field.condition.health==100.,"Free roam and uninjured")
    check(d.actor.spawn_position==original_home,"Practice keeps the market respawn")
    d.field._pause_field()
    await key(KEY_F11)
    check(d.test==KEY_F12 and not d.visible and d.field.open_view=="pause","Controls inactive in menus")
    d.field._close()
    await frames(6)
    d.field.options.reduced_flash=true
    await key(KEY_F12)
    check(d.front.flash==0. and d.front.channel==0. and d.front.thunder_due>0.,"Drill respects reduced flashes")
    await frames(91)
    check(d.unit.heard_events==0 and d.front.footstep_mask>.7,"Third replay still starts clean")
    await frames(190)
    check(d.front.footstep_mask==0. and "faded" in d.info.text,"Cover ends in the drill")
    await crossing(d)
    d.field._open("briefing")
    d.field._accept()
    var before=d.test
    await key(KEY_F11)
    check(d.field.threat.active and d.test==before and not d.visible,"F11 cannot cancel an assignment")
    check(d.lab.game.patrols.is_empty(),"Practice unit leaves before the assignment")
    current_scene.queue_free()
    await frames(6)
    print("VERBOVE PRACTICE ",passed," passed, ",errors," failed")
    quit(1 if errors else 0)
