extends SceneTree
## Field playtest with real input events, collision and expedition code.
## --fixed-fps 60 --script res://tests/smoke_crossroads_weapons.gd -- --desk-playtest
const WORLD = preload("res://scenes/levels/crossroads.tscn")
const Profile = preload("res://scripts/levels/crossroads_progress.gd")
const State = preload("res://scripts/levels/crossroads_expedition_state.gd")
const Specs = preload("res://scripts/firearms/specs.gd")
const Stand = preload("res://scripts/firearms/station_weapons.gd")
var field
var gun
var player
var police
var enemy
var failures := 0
var checks := 0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","0")
    _run.call_deferred()

func check(value: bool, reason: String) -> bool:
    checks += 1
    if not value:
        failures += 1
        push_error("Field weapons: "+reason)
    return value

func frames(count: int) -> void:
    for i in count:
        await physics_frame
    await process_frame

func capture(label: String) -> void:
    var path := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if DisplayServer.get_name()=="headless" or path.is_empty():
        return
    DirAccess.make_dir_recursive_absolute(path)
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    check(image!=null and not image.is_empty() and image.save_png(path.path_join(label+".png"))==OK, "Missing capture "+label)

func press(code: Key, state: bool) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = state
    root.push_input(event,true)

func key(code: Key) -> void:
    press(code,true)
    press(code,false)

func mouse(which: MouseButton, state: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = which
    event.position = root.get_visible_rect().size*0.5
    event.pressed = state
    root.push_input(event,true)

func click() -> void:
    mouse(MOUSE_BUTTON_LEFT,true)
    mouse(MOUSE_BUTTON_LEFT,false)

func place(at: Vector3) -> void:
    player.global_position = at
    player._follow_y = at.y
    player._grounded_once = false
    player._teleported = true
    player.velocity = Vector3.ZERO
    player.reset_physics_interpolation()

func look(at: Vector3) -> void:
    var d: Vector3 = at - field.camera.global_position
    player.rotation.y = atan2(-d.x,-d.z)
    player.pitch = atan2(d.y,Vector2(d.x,d.z).length())
    player.head.rotation.x = player.pitch

func desk(i: int) -> Vector3:
    return gun.station.focus_point(i)

func _run() -> void:
    var level := WORLD.instantiate()
    root.add_child(level)
    current_scene = level
    field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while not level.get_meta("play_ready",false) and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    if not check(field.ready_for_play and field.profile.ephemeral and field.threat_enabled, "Cannot start isolated expedition"):
        quit(1)
        return
    field.options.pause_unfocused = false
    player = field.player
    police = field.props.safehouse.station
    gun = field.weapons
    enemy = field.threat
    if not Profile.desk_playtest():
        place(police.to_global(Stand.APPROACH))
        await frames(18)
        look(desk(0))
    else:
        check(Profile.is_playtest() and "playtest" in Profile.selection_path(),"Dedicated build uses regular save")
        check(absf(float(level.get("sky_hour"))-8.5)<0.08,"Wrong playtest time")
    await frames(24)
    print("ARRIVAL: ",police.to_local(player.global_position)," pitch=",player.pitch," gun=",police.to_local(desk(0))," focus=",field.focus," prompt=",field.prompt.text," playtest=",Profile.desk_playtest())
    await capture("01-reception")
    check(gun.slot==-1 and not gun.station.owned.has(true),"Started armed")
    key(KEY_1)
    check(gun.slot==-1,"Remote select gave a free 1911")
    if check(field.focus==Stand.IDS[0] and "1911" in field.prompt.text, "Missing pickup at reception"):
        key(KEY_E)
        await frames(31)
        print("PISTOL: slot=",gun.slot," raised=",gun.raised," active=",player.field_input_active()," arm=",field.arms.visible," focus=",field.focus," menu=",field.open_view)
        await capture("02-picked-up")
        if check(gun.slot==0 and gun._ready_to_fire() and gun.pivot.visible and not gun.station.stands[0].visible,"1911 did not draw"):
            await _exercise()
            await _test_batteries()
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").shutdown_audio()
    field.cues.shutdown()
    enemy.silence_audio()
    current_scene = null
    level.queue_free()
    await frames(10)
    OS.delay_msec(150)
    print("CROSSROADS_WEAPONS: ", "PASS" if failures==0 else "FAIL", " checks=",checks," failures=",failures)
    quit(0 if failures==0 else 1)

func _exercise() -> void:
    key(KEY_E)
    await frames(5)
    check(gun.slot==-1 and gun.station.stands[0].visible, "Could not put 1911 back")
    key(KEY_E)
    await frames(28)
    check(gun.slot==0, "Could not retrieve 1911")
    look(police.to_global(Vector3(3.60,0.955,3.10)))
    await frames(6)
    check(field.focus=="safehouse_desk", "1911 concealed reception service")
    key(KEY_E)
    await frames(5)
    check(field.open_view=="safehouse","Reception did not open")
    key(KEY_ESCAPE)
    await frames(10)
    place(police.to_global(Vector3(4.55,0.065,0.21)))
    await frames(20)
    look(police.to_global(Vector3(4.60,0.96,-0.90)))
    await frames(3)
    print("DISPATCH: ",police.to_local(player.global_position)," service=",field.focus)
    check(field.focus=="facility_prepare","Long guns blocked equipment preparation")
    await capture("03-dispatch")
    for i in [1,2]:
        look(desk(i))
        await frames(4)
        print("GUN: ",i," local=",police.to_local(desk(i))," focus=",field.focus)
        check(field.focus==Stand.IDS[i],"Cannot focus dispatch gun "+str(i))
        key(KEY_E)
        await frames(26)
        check(gun.slot==i,"Cannot equip dispatch gun "+str(i))
        await capture("04-weapon-"+str(i))
    await _action()
    await _travel()
    await _patrol()

func _action() -> void:
    # Clear range within reception before accepting a run. The wall takes
    # impacts. Desk shapes and the player capsule must never steal one.
    place(police.to_global(Stand.APPROACH))
    await frames(22)
    look(police.to_global(Vector3(3.11,1.42,1.76)))
    await frames(5)
    var book: Dictionary = field.ledger.pack.duplicate(true)
    click()
    await frames(3)
    check(gun.spent and gun.ammo[2]==4 and gun.results.shots==1 and gun.results.contacts==1,"Rifle strike")
    check(gun.results.distance>1.1 and gun.results.marks.size()==1,"Real wall / self collision")
    await frames(35)
    click()
    await frames(5)
    check(gun.results.shots==1 and gun.ammo[2]==4,"Spent rifle fired")
    key(KEY_B)
    await frames(23)
    check(gun.bolt_t>0.35 and gun.hands.parts.Bolt.position.z>0.05,"Bolt motion")
    await capture("05-cycling")
    click()
    await frames(42)
    check(not gun.spent and gun.bolt_t==0.0 and gun.ammo[2]==4,"Bolt cycle buffered a shot")
    click()
    await frames(4)
    check(gun.spent and gun.ammo[2]==3,"Bolt did not rechamber")
    key(KEY_R)
    await frames(24)
    check(gun.reload_t>0.0,"Rifle reload")
    key(KEY_2)
    await frames(32)
    check(gun.slot==1 and gun.spent and gun.ammo[2]==3 and gun.reload_t==0.0,"Swap refilled the rifle")
    key(KEY_F2)
    click()
    await frames(5)
    check(gun.ammo[1]==1 and gun.results.pellets==9 and gun.results.fired_rays==9 and gun.results.contacts==9,
        "One double-barrel shell must produce nine independent contacts")
    check(gun.hud.show_group and gun.results.points.size()>=2 and gun.results.diameter>0.0, "Shot group missing")
    await capture("06-group")
    await frames(15)
    click()
    await frames(19)
    click()
    await frames(2)
    check(gun.ammo[1]==0 and gun.results.shots==2 and gun.results.fired_rays==18,"Third shell or dry fire counted")
    key(KEY_R)
    await frames(54)
    check(gun.reload_t>0.0 and gun.hands.parts.Breech.rotation.x<-0.35,"Breech stayed closed")
    await capture("07-reload-double")
    click()
    await frames(90)
    check(gun.ammo[1]==2 and gun.results.shots==2,"Shotgun reload / queued trigger")
    key(KEY_F3)
    key(KEY_F2)
    await frames(2)
    check(not gun.hud.show_group and gun.results.shots==0 and gun.results.marks.is_empty(),"Clear group")
    key(KEY_3)
    await frames(25)
    check(gun.ammo[2]==3 and gun.spent,"Re-equip lost rifle state")
    key(KEY_R)
    await frames(166)
    check(gun.ammo[2]==5 and not gun.spent, "Rifle reload / bolt state")
    key(KEY_1)
    await frames(32)
    var hip: float = gun.spread()
    var fov: float = field.camera.fov
    mouse(MOUSE_BUTTON_RIGHT,true)
    await frames(25)
    check(gun.aim>0.99 and field.camera.fov < fov-5.0 and gun.spread()<hip*0.25,"Iron sights")
    mouse(MOUSE_BUTTON_MIDDLE,true)
    await frames(15)
    check(player.zoom_amount==0.0,"Extra field zoom stacked on iron sights")
    mouse(MOUSE_BUTTON_MIDDLE,false)
    mouse(MOUSE_BUTTON_LEFT,true)
    await frames(2)
    check(gun.ammo[0]==6 and gun.results.shots==1 and player.sight_kick.x>0.0 and gun.hands.parts.Slide.position.z>0.0,
        "1911 did not fire and cycle")
    await capture("08-discharge")
    await frames(30)
    mouse(MOUSE_BUTTON_LEFT,false)
    check(gun.results.shots==1,"Semi-auto fired repeatedly")
    key(KEY_R)
    await frames(36)
    check(gun.reload_t>0.25 and gun.ammo[0]==6 and field.open_view.is_empty(),"R did not start the tactical reload")
    await capture("09-magazine")
    click()
    await frames(70)
    check(gun.ammo[0]==7 and gun.aim>0.98 and gun.results.shots==1, "Tactical reload / return to aim")
    mouse(MOUSE_BUTTON_RIGHT,false)
    await frames(25)
    for i in 7:
        click()
        await frames(14)
    check(gun.ammo[0]==0 and gun.hands.parts.Slide.position.z>0.03,"Empty magazine did not lock the slide")
    await capture("10-slide-lock")
    click()
    await frames(18)
    check(gun.results.shots==8 and gun.ammo[0]==0,"Dry trigger consumed a round")
    key(KEY_R)
    await frames(98)
    check(gun.ammo[0]==7 and gun.hands.parts.Slide.position.z<0.001,"Empty reload did not release slide")
    key(KEY_H)
    await frames(19)
    check(gun.inspect>0.98,"Inspect toggle")
    click()
    key(KEY_H)
    await frames(20)
    press(KEY_V,true)
    await frames(19)
    check(gun.inspect>0.98,"Hold inspect")
    press(KEY_V,false)
    await frames(19)
    check(gun.inspect==0 and gun.ammo[0]==7,"Inspect shot")
    press(KEY_T,true)
    await frames(27)
    check(gun.watch.glance>0.7 and not gun._ready_to_fire(),"Watch did not lower pistol")
    click()
    press(KEY_T,false)
    await frames(45)
    check(gun._ready_to_fire() and gun.ammo[0]==7,"Watch blocked re-draw or fired")
    mouse(MOUSE_BUTTON_RIGHT,true)
    await frames(15)
    key(KEY_TAB)
    await frames(5)
    check(field.open_view=="pack" and not gun.pivot.visible and not gun.hud.visible,"Pack did not suspend kit")
    mouse(MOUSE_BUTTON_RIGHT,false)
    click()
    key(KEY_R)
    key(KEY_ESCAPE)
    await frames(30)
    check(field.open_view.is_empty() and gun.ammo[0]==7 and gun.aim<0.01 and gun.pivot.visible,"Input leaked through pack")
    key(KEY_X)
    await frames(34)
    check(gun.slot==-1 and gun.station.owned[0] and gun.station.stands[0].collision_layer==0,"Holster left pickup shape")
    key(KEY_X)
    await frames(30)
    key(KEY_F)
    await frames(35)
    check(field.beam.visible and gun.slot==-1,"Flashlight swap")
    key(KEY_F)
    await frames(32)
    check(gun.slot==0 and not field.beam.visible and not field.arms.visible,"Return from flashlight")
    check(field.ledger.pack==book and not enemy.active, "Equipment affected ledger or triggered patrol")
    # Use the same preferences and actions as the settings screen.
    var originals: Dictionary = field.options.bindings.duplicate()
    field.options.bindings.aim = KEY_P
    field.options.bindings.reload = KEY_Y
    field._apply_options()
    await frames(4)
    mouse(MOUSE_BUTTON_RIGHT,true)
    await frames(9)
    check(gun.aim==0.0,"Old aim binding still active")
    mouse(MOUSE_BUTTON_RIGHT,false)
    press(KEY_P,true)
    await frames(25)
    check(gun.aim>0.99,"Remapped aim did not raise")
    press(KEY_P,false)
    await frames(25)
    click()
    await frames(18)
    key(KEY_R)
    check(gun.ammo[0]==6 and gun.aim==0.0 and gun.reload_t==0.0 and field.open_view.is_empty(),"Remapped reload conflict")
    key(KEY_Y)
    await frames(100)
    check(gun.ammo[0]==7 and gun.reload_t==0.0,"Remapped reload failed")
    field.options.bindings = originals
    field._apply_options()
    await frames(5)
    print("MECHANISMS: ammo=",gun.ammo," shots=",gun.results.shots," ready=",gun._ready_to_fire())

func road(z: float) -> Vector3:
    var land = current_scene.land
    var x: float = land.main_road_x(z)
    return Vector3(x,land.surface_height_at(x,z)+0.06,z)

func _travel() -> void:
    place(road(-20.0))
    await frames(24)
    look(road(-30.0)+Vector3.UP*1.42)
    await frames(8)
    var stationary: float = gun.spread()
    await capture("11-road")
    key(KEY_H)
    await frames(20)
    await capture("12-inspection")
    key(KEY_H)
    await frames(22)
    Input.action_press("ashfall_forward")
    await frames(45)
    var walk: float = gun._speed
    check(absf(walk-2.35)<0.11 and gun._ready_to_fire() and gun.spread()>stationary,"Natural walking and spread")
    key(KEY_J)
    await frames(39)
    var jog: float = gun._speed
    check(absf(jog-3.4)<0.12 and gun._carry>0.5 and not gun._ready_to_fire(),"Natural jog and high carry")
    click()
    Input.action_press("ashfall_sprint")
    await frames(40)
    var sprint: float = gun._speed
    check(player.sprinting and absf(sprint-5.6)<0.16 and gun._carry>0.9 and not gun._ready_to_fire(),"Sprint pose")
    await capture("13-sprint")
    click()
    Input.action_release("ashfall_forward")
    Input.action_release("ashfall_sprint")
    key(KEY_J)
    await frames(8)
    check(gun.recovery>0 and not gun._ready_to_fire(),"Recovery window missing")
    click()
    await frames(40)
    check(gun._ready_to_fire() and gun.ammo[0]==7,"Sprint recovery fired a blocked click")
    Input.action_press("ashfall_jump")
    await frames(5)
    Input.action_release("ashfall_jump")
    check(not player.is_on_floor() and not gun._ready_to_fire(),"Airborne trigger lock")
    click()
    await frames(95)
    check(gun.ammo[0]==7 and gun._ready_to_fire(),"Landing fired a blocked click")
    key(KEY_C)
    await frames(28)
    check(player.crouched and gun.spread()<stationary,"Crouch did not tighten spread")
    key(KEY_C)
    await frames(26)
    print("TRAVEL: walk=",walk," jog=",jog," sprint=",sprint," ammo=",gun.ammo)

func _begin() -> bool:
    place(police.to_global(Stand.APPROACH))
    await frames(26)
    look(police.to_global(Vector3(3.60,0.955,3.10)))
    await frames(5)
    key(KEY_E)
    await frames(3)
    if not check(field.open_view=="safehouse","Could not start a run at reception"):
        return false
    field._show_briefing()
    field._accept()
    await frames(20)
    return check(field.ledger.phase==State.Phase.ACTIVE and enemy.active and enemy.health==100 and not enemy.downed
        and enemy.stagger_remaining==0.0 and enemy.model.pose_state!="down" and enemy.collision_layer==1 and enemy.collision_mask==3,
        "Fresh assignment did not restore patrol")

func _end() -> void:
    key(KEY_BACKSPACE)
    await frames(3)
    check(field.open_view=="abandon_confirm" and field.ledger.phase==State.Phase.ACTIVE, "Abandon lacked confirmation")
    field._confirm_abandon()
    await frames(7)
    check(not enemy.active and not enemy.visible and field.ledger.phase==State.Phase.ABANDONED,"Patrol cleanup after expedition")

func _patrol_at(at: Vector3) -> void:
    enemy.global_position = at
    enemy.velocity = Vector3.ZERO
    enemy.rotation.y = 0.0
    enemy.brain.reset(at)
    enemy.reset_physics_interpolation()

func _patrol() -> void:
    if not await _begin():
        return
    # Distractions use the same left glove as the clock. Suspend it during
    # the throw and never transfer the old aim or trigger to the next draw.
    place(road(-29.0))
    await frames(26)
    look(road(-36.0))
    press(KEY_T,true)
    await frames(23)
    key(KEY_G)
    await frames(6)
    check(field.distractions==2 and gun.slot==-1 and not gun.watch.visible and not gun.pivot.visible,"Hands overlapped in the throw")
    press(KEY_T,false)
    key(KEY_1)
    click()
    await frames(6)
    check(gun.slot==-1 and gun.ammo[0]==7,"Immediate swap fired during throw")
    await frames(62)
    key(KEY_1)
    await frames(28)
    check(gun.slot==0 and gun._ready_to_fire() and gun.ammo[0]==7,"Redraw after throwing")
    # A real closed leaf must block a shot, and carry the mark when opened.
    var home := current_scene.get_node("Houses/N04") as Node3D
    var door = home.get_node("Doors/D04")
    var leaf: Node3D = door.leaves.front()
    place(home.to_global(Vector3(1.09,0.075,7.43)))
    await frames(20)
    mouse(MOUSE_BUTTON_RIGHT,true)
    look(leaf.global_position)
    await frames(24)
    check(not door.opened and field.focus_body==leaf,"No closed door under sight")
    _patrol_at(home.to_global(Vector3(1.09,0.05,5.13)))
    await frames(3)
    look(enemy.global_position+Vector3.UP*1.14)
    var path := PhysicsRayQueryParameters3D.create(field.camera.global_position,
        enemy.global_position+Vector3.UP*1.14,1,[player.get_rid(),leaf.get_rid()])
    check(player.get_world_3d().direct_space_state.intersect_ray(path).get("collider")==enemy,"Door was not the only cover")
    var before: int = enemy.heard_events
    var mute := AudioServer.is_bus_mute(0)
    AudioServer.set_bus_mute(0,true)
    click()
    await frames(4)
    AudioServer.set_bus_mute(0,mute)
    mouse(MOUSE_BUTTON_RIGHT,false)
    check(enemy.health==100 and gun.results.struck==0 and gun.results.contacts==1 and not gun.results.marks.is_empty()
        and gun.results.marks.back().get_parent()==leaf,"Shot passed through the N04 washroom door")
    check(enemy.heard_events==before+1 and enemy.brain.heard_valid,"Muting the mixer suppressed or duplicated the shot stimulus")
    print("COVER: contacts=",gun.results.contacts," heard=",enemy.heard_events-before," through-door hits=",gun.results.struck)
    await capture("14-cover")
    _patrol_at(road(-58.0))
    look(leaf.global_position)
    await frames(15)
    var mark: Node3D = gun.results.marks.back() if not gun.results.marks.is_empty() else null
    var mark_at := mark.global_position if is_instance_valid(mark) else Vector3.ZERO
    key(KEY_E)
    await frames(62)
    check(door.opened and is_instance_valid(mark) and mark.global_position.distance_to(mark_at)>0.15, "Door lost its mark or stopped moving")
    # The source of the shot should matter even while the player is outside
    # the patrol's visual range and the weapon audio bus is muted.
    place(road(-23.0))
    await frames(26)
    _patrol_at(road(-56.0))
    var simulated: float = enemy.simulation_seconds
    key(KEY_TAB)
    await frames(8)
    check(field.open_view=="pack" and enemy.simulation_seconds>simulated,"Pack suspended the patrol")
    key(KEY_ESCAPE)
    await frames(30)
    look(road(-27.0))
    await frames(2)
    before = enemy.heard_events
    click()
    await frames(5)
    check(enemy.heard_events==before+1 and enemy.brain.target_modality=="auditory" and
        enemy.brain.last_heard.distance_to(player.global_position)<0.10 and enemy.health==100, "Miss did not trigger investigation")
    key(KEY_R)
    await frames(94)
    check(field.open_view.is_empty() and gun.ammo[0]==7 and field.ledger.phase==State.Phase.ACTIVE,"Reload ended expedition")
    # Start within sight, shoot once, let the patrol close, interrupt the
    # actual windup and verify the fall survives subsequent field frames.
    mouse(MOUSE_BUTTON_RIGHT,true)
    await frames(24)
    _patrol_at(road(-30.5))
    enemy.rotation.y = PI
    look(enemy.global_position+Vector3.UP*1.18)
    await frames(3)
    await capture("15-iron-sights")
    before = enemy.heard_events
    click()
    await frames(5)
    check(enemy.health==66 and enemy.active and enemy.stagger_remaining>0.0 and enemy.model.pose_state=="stagger"
        and enemy.heard_events==before+1 and gun.results.struck==1 and gun.hud.pulse>0.0,"First hit did not flinch")
    var stop: Vector3 = enemy.global_position
    await capture("16-stagger")
    await frames(10)
    check(enemy.global_position.distance_to(stop)<0.035 and not enemy.brain.attack_pending,"Stagger glided into attack")
    for i in 215:
        if enemy.brain.attack_pending:
            break
        await physics_frame
    check(enemy.brain.attack_pending,"Patrol never resumed pursuit")
    var hp: float = field.condition.health
    look(enemy.global_position+Vector3.UP*1.1)
    click()
    await frames(16)
    check(enemy.health==32 and not enemy.brain.attack_pending and field.condition.health==hp and enemy.stagger_remaining>0.0,"Hit did not interrupt windup")
    look(enemy.global_position+Vector3.UP*1.1)
    click()
    await frames(4)
    check(enemy.downed and enemy.visible and not enemy.active and enemy.health==0 and enemy.collision_layer==0
        and enemy.collision_mask==0 and gun.hud._was_down,"Third hit did not down patrol")
    mouse(MOUSE_BUTTON_RIGHT,false)
    await frames(12)
    var fallen: float = enemy.fall_elapsed
    key(KEY_TAB)
    await frames(12)
    check(enemy.fall_elapsed>fallen,"Inventory froze the falling patrol")
    key(KEY_ESCAPE)
    await frames(50)
    check(enemy.model.pose_state=="down" and enemy.model.torso.position.y<0.25 and field.condition.health==hp,
        "Downed patrol stood or dealt damage")
    look(enemy.global_position+Vector3.UP*0.2)
    await frames(8)
    await capture("17-down")
    var previous: Vector3 = enemy.global_position
    var last_heard: int = enemy.heard_events
    click()
    await frames(30)
    check(gun.results.struck==0 and enemy.heard_events==last_heard,"Downed patrol retained standing collision or hearing")
    Input.action_press("ashfall_forward")
    await frames(91)
    Input.action_release("ashfall_forward")
    await frames(38)
    check(enemy.downed and enemy.global_position==previous and not enemy.active and player.global_position.z<previous.z-0.5
        and field.ledger.phase==State.Phase.ACTIVE and field.condition.health==hp,"Body blocked travel or reactivated")
    print("PATROL: down=",enemy.downed," health=",enemy.health," pose=",enemy.model.pose_state," damage=",hp-field.condition.health)
    await _end()
    for i in [1,2]:
        if not await _begin():
            return
        key(KEY_2 if i==1 else KEY_3)
        place(road(-23.0))
        await frames(34)
        mouse(MOUSE_BUTTON_RIGHT,true)
        await frames(25)
        _patrol_at(road(-25.50))
        await frames(3)
        look(enemy.global_position+Vector3.UP*1.1)
        await frames(1)
        before = enemy.heard_events
        click()
        await frames(4)
        mouse(MOUSE_BUTTON_RIGHT,false)
        check(enemy.heard_events==before+1 and gun.results.struck==Specs.LOADOUT[i].pellets
            and enemy.downed,"Contact or sound count for "+Specs.NAMES[i])
        print("PATROL: ",Specs.NAMES[i]," slot=",gun.slot," dist=",gun.results.distance," projectiles=",gun.results.struck," heard=",enemy.heard_events-before," down=",enemy.downed)
        await _end()

func _test_batteries() -> void:
    # Exercise keyboard interaction at actual desk coordinates, with a
    # depleted save and then the last sliver of already paid-for charge.
    if not check(field.profile.ephemeral, "Requires a disposable battery profile"):
        return
    var stand = gun.station
    var cells: Vector3 = stand.batteries.global_position
    var edges: Array[bool] = []
    var observe := func(): edges.append(field.beam.visible)
    field.beam.visibility_changed.connect(observe)
    field.profile.data.equipment.flashlight_ms = 0
    field.flashlight_budget_ms = 0.0
    field.beam.hide()
    place(road(-23.0))
    await frames(22)
    edges.clear()
    key(KEY_F)
    await frames(18)
    check(edges.is_empty() and not field.beam.visible and "empty" in field.ledger.last_message, "Dead battery flashed on the road")
    place(police.to_global(Stand.APPROACH))
    await frames(22)
    look(desk(0))
    await frames(12)
    if not stand.owned[0]:
        key(KEY_E)
    else:
        key(KEY_1)
    await frames(33)
    key(KEY_F)
    await frames(38)
    check(gun.slot==0 and edges.is_empty() and not field.beam.visible, "Empty flashlight hid the 1911 or flashed inside")
    look(cells)
    await frames(12)
    if not check(field.focus==Stand.BATTERY_ID and "Fit flashlight" in field.prompt.text and field.profile.reception_packs_left()==3, "Missing batteries at reception"):
        return
    await capture("18-reception-packs")
    key(KEY_E)
    await frames(12)
    check(field.profile.reception_packs_left()==2 and field._flashlight_remaining_ms()==Profile.FLASHLIGHT_MS
        and field.ledger.pack.is_empty() and field.selected_loadout.is_empty() and not stand.packs[2].visible,
        "First pack was not fitted exactly once")
    key(KEY_F)
    await frames(42)
    check(field.beam.visible and edges==[true] and gun.slot==-1,"Fitted flashlight did not stay lit")
    await capture("19-led-on")
    key(KEY_F)
    await frames(32)
    check(not field.beam.visible and gun.slot==0 and edges==[true,false],"Return after battery installation")
    field.profile.data.equipment.flashlight_ms = 0
    field.flashlight_budget_ms = 250.0
    look(cells)
    await frames(12)
    check("spare" in field.prompt.text,"Final prepaid charge ignored")
    key(KEY_E)
    await frames(10)
    check(field.profile.reception_packs_left()==1 and field._flashlight_remaining_ms()==250.0
        and field.selected_loadout=={"batteries":1} and field.profile.data.stash=={"batteries":1},
        "Prepaid time was topped off or the second pack was lost")
    key(KEY_TAB)
    await frames(20)
    check(field.open_view=="pack" and field._inventory_view_items()=={"batteries":1}
        and field.pack_grid.index_of("batteries",0)>=0, "No spare shown before accepting")
    await capture("20-staged-spare")
    key(KEY_ESCAPE)
    await frames(12)
    if not await _begin():
        return
    check(field.ledger.pack=={"batteries":1} and field.ledger.weight_g()==120
        and field.profile.data.stash.is_empty(), "Staged spare not carried exactly once")
    edges.clear()
    key(KEY_F)
    await frames(65)
    check(field.beam.visible and edges==[true] and field.ledger.pack.is_empty()
        and field.ledger.accounting_used.get("batteries",0)==1 and field._flashlight_percent()==100,
        "Spare did not take over seamlessly")
    key(KEY_F)
    await frames(33)
    look(cells)
    await frames(14)
    var charge: float = field._flashlight_remaining_ms()
    key(KEY_E)
    await frames(12)
    check(not stand.batteries.visible and stand.batteries.collision_layer==0 and field.focus!=Stand.BATTERY_ID
        and field.ledger.pack=={"batteries":1} and field.ledger.accounting_found.get("batteries",0)==1
        and field.ledger.accounting_snapshot().balanced and charge==field._flashlight_remaining_ms(),"Last spare missing, double-counted or still targetable")
    look(desk(0))
    await frames(10)
    check(field.focus==Stand.IDS[0],"Batteries covered the pistol")
    look(police.to_global(Vector3(3.60,0.955,3.10)))
    await frames(10)
    check(field.focus=="safehouse_desk","Batteries blocked extraction")
    print("RECEPTION_BATTERIES left=",field.profile.reception_packs_left()," charge=",field._flashlight_percent()," stock=",field.ledger.pack," edges=",edges)
    field.beam.visibility_changed.disconnect(observe)
    await _end()
    check(field.profile.reception_packs_left()==0,"Abandonment duplicated packs")
