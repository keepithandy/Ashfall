extends "res://tests/smoke_household_storage.gd"
## Test-only fittings above the terrain, never saved into Crossroads.
## The 72 cm aisle beside the second E01 nightstand is the tightest
## bedside approach. Use real wall collisions, movement, E and inventory.
const SETS := "res://scenes/props/layouts/"

func _block(parent: Node3D,at: Vector3,span: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = at
    parent.add_child(body)
    var wall := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = span
    wall.shape = box
    body.add_child(wall)

func _test_room(id: String,offset: float) -> Node3D:
    var room := (load(SETS+id+".tscn") as PackedScene).instantiate() as Node3D
    room.name = "Test"+id
    room.position = Vector3(offset,18,120)
    room.add_to_group(&"field_loot_building")
    _block(room,Vector3(3,-.1,3),Vector3(15,.2,15))
    level.add_child(room)
    return room

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    level = World.instantiate() as Node3D
    var east := _test_room("E01",0)
    var depot := _test_room("AgriculturalDepot",23.)
    _block(east,Vector3(2,1.25,3.00),Vector3(4.1,2.5,.12))
    _block(east,Vector3(-.06,1.25,1.47),Vector3(.12,2.5,2.94))
    root.add_child(level)
    current_scene = level
    actor = level.get_node("Player") as Player
    field = level.get_node("FieldExpedition") as Field
    field.show_field_hud = true
    var end := Time.get_ticks_msec()+120000
    while not bool(level.get_meta("play_ready",false)) and not field.installation_failed and Time.get_ticks_msec()<end:
        await process_frame
    if not _check(field.ready_for_play and field.profile.ephemeral,"Isolated field startup"):
        quit(1)
        return
    var expected := 186+east.get_node("Storage").get_child_count()+depot.get_node("Storage").get_child_count()
    _check(field.furniture.size()==expected,"New furniture did not register")
    await _ticks(15)
    await _board()
    _button("Accept")
    await _ticks(15)
    _check(field.ledger.phase==State.Phase.ACTIVE,"Test briefing")
    actor.arrival_reset.connect(_reset)
    await _outside(east.to_global(Vector3(2.57,0,2.58)))
    # Moving the disposable actor onto the elevated test floor is a
    # larger height change than a stair. Let the normal camera catch up.
    for i in range(520):
        if absf(actor.camera.global_position.y-actor.global_position.y-Player.STAND_EYE)<.01:
            break
        await physics_frame
    _check(absf(actor.camera.global_position.y-actor.global_position.y-Player.STAND_EYE)<.02,"Camera height")
    actor.rotation.y = PI*.5
    Input.action_press("ashfall_forward",.72)
    for i in 150:
        await physics_frame
        if east.to_local(actor.global_position).x<=1.34:
            break
    Input.action_release("ashfall_forward")
    await _ticks(18)
    var here := east.to_local(actor.global_position)
    print("FITTED_ROOMS aisle approach ",here)
    _check(here.x<1.38 and here.x>.73 and actor.is_on_floor(),"Blocked by E01 bed")
    var bedside := east.get_node("Storage/Bedside_E01_bed1_6_248/Search") as Store
    var other := east.get_node("Storage/Bedside/Search") as Store
    var untouched: Dictionary = field.ledger.remaining[other.key].duplicate()
    await _try_search(bedside)
    _check(not other.opened and field.ledger.remaining[other.key]==untouched and not field.ledger.searched.has(other.key),"Linked bedside drawers")
    var work := depot.get_node("Storage/Work/Search") as Store
    await _outside(depot.to_global(Vector3(-1.52,0,1.34)))
    await _try_search(work)
    _check(resets==0 and checked==2,"Incomplete household and civic test")
    print("FITTED_ROOMS registered=",field.furniture.size()," searches=",checked," resets=",resets)
    actor.arrival_reset.disconnect(_reset)
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain()
    print("FITTED_ROOMS: ","PASS" if errors.is_empty() else "FAIL "+str(errors))
    quit(0 if errors.is_empty() else 1)

func _try_search(unit: Store) -> void:
    await _aim(unit.global_position)
    if not _check(field._ray_target()==unit.key and field.focus_body==unit,"Missed "+unit.key):
        return
    await _press()
    await _ticks(36)
    if not _check(unit.opened and field.open_view=="source" and field.opened_source==unit.key,"Did not open "+unit.key):
        return
    var stock: Dictionary = field.ledger.remaining[unit.key].duplicate()
    await _take_and_reopen(unit.key,stock)
    _check(not unit.opened and unit.sample==null,"Failed close "+unit.key)
