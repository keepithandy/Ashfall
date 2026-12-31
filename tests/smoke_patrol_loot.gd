extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_patrol_loot.gd -- --verbove
## Set ASHFALL_LOOT_SHOTS to an existing directory for a rendered review.
var field
var player
var failures := 0
var shots := OS.get_environment("ASHFALL_LOOT_SHOTS")

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","")
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)
    else:
        print("PASS ",label)

func frames(count := 8) -> void:
    for i in count:
        await physics_frame

func press(code: Key) -> void:
    for down in [true,false]:
        var key := InputEventKey.new()
        key.keycode = code
        key.physical_keycode = code
        key.pressed = down
        root.push_input(key,true)
        await process_frame
    await frames()

func shot(label: String) -> void:
    if shots.is_empty() or DisplayServer.get_name()=="headless":
        return
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    check(frame.save_png(shots.path_join(label+".png"))==OK,"Capture "+label)

func run() -> void:
    create_timer(180.0).timeout.connect(func(): push_error("Patrol loot timeout"); quit(2))
    var world = load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene = world
    while not world.has_meta("play_ready"):
        await process_frame
    field = world.get_node("FieldExpedition")
    player = field.player
    field.options.pause_unfocused = false
    field.options.hud_prompts = true
    field.options.bindings = field.OPTIONS.BINDINGS.DEFAULTS.duplicate()
    field._set_control_hints(false)
    player.set_arrival(world.land.here(Vector2(73,34),0.09),0.0)
    await frames(16)
    field._open("briefing")
    field._accept()
    var patrol = field.threat
    var preview = field.patrol_panel
    var home_count: int = field.ledger.remaining.size()
    var before: Dictionary = field.ledger.pack.duplicate()
    check(field.profile.ephemeral and patrol.active and player.field_input_active(),"Disposable Verbove expedition")
    patrol.global_position = world.land.here(Vector2(73,32.6),0.03)
    patrol.rotation.y = PI*0.5
    check(field._ray_target()!=field.PATROL_LOOT,"Living patrol is not lootable")
    patrol.receive_hit(patrol.MAX_HEALTH)
    await frames()
    check(not preview.is_visible_in_tree(),"No preview during collapse")
    await frames(62)
    check(preview.is_visible_in_tree() and field.focus_body==patrol and player.field_input_active(),"Walk-up preview without aiming down")
    check(preview.summary.text=="Empty" and not preview.contents.visible and preview.keycap.text=="E","Empty before interaction")
    player.rotation.y = PI
    await frames()
    check(not preview.is_visible_in_tree(),"Turn away dismisses preview")
    player.rotation.y = 0
    var wall := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(3,3,0.12)
    collision.shape = shape
    wall.add_child(collision)
    world.add_child(wall)
    # A nearby body should not steal direct interactions.
    wall.global_position = player.global_position+Vector3(0,1,-2.1)
    field.METADATA.set_target(wall,"fixture")
    await frames()
    check(field.focus=="fixture" and not preview.is_visible_in_tree(),"Aimed fixture wins over proximity")
    wall.remove_meta(field.METADATA.TARGET)
    wall.global_position = player.global_position+Vector3(0,1,-0.7)
    await frames()
    check(not preview.is_visible_in_tree(),"Wall blocks walk-up")
    player.pitch = -0.78
    player.head.rotation.x = player.pitch
    await frames()
    check(not preview.is_visible_in_tree(),"Wall blocks direct aim")
    wall.queue_free()
    await frames()
    check(preview.is_visible_in_tree() and field.ledger.searched.is_empty(),"Visible aim previews without searching")
    await shot("preview")
    await press(KEY_E)
    check(field.open_view=="source" and field.opened_patrol==patrol and field.panel.visible and not preview.is_visible_in_tree(),"E opens the patrol and hides preview")
    check(field._inventory_view_items().is_empty() and field._source_title()=="Fallen patrol","Empty patrol inventory")
    check(field.field_time_active() and player.controls_locked and not paused,"World stays live while player input is locked")
    check(not field.inventory_header.visible and field.grid_section.visible and field.items_section.visible,"Empty loot screen shows both inventories without filters")
    check(root.get_visible_rect().encloses(field.panel.get_global_rect()),"Loot screen fits viewport")
    await shot("open")
    field._switch_pack()
    await frames()
    check(field.open_view=="pack" and field.inventory_header.visible,"Pack restores inventory controls")
    field._switch_pack()
    await frames()
    check(field.opened_patrol==patrol and field.open_view=="source","Pack returns to this body")
    await press(KEY_ESCAPE)
    check(field.open_view.is_empty() and preview.is_visible_in_tree() and player.field_input_active(),"Escape returns to preview")
    check(field.ledger.pack==before and field.ledger.remaining.size()==home_count and field.ledger.searched.is_empty(),"No free items or household search credit")
    field.options.hud_prompts = false
    await frames()
    check(not preview.is_visible_in_tree(),"HUD prompt setting respected")
    field.options.hud_prompts = true
    field.options.bindings.interact = KEY_K
    field._set_control_hints(false)
    await frames()
    check(preview.keycap.text=="K","Remapped interaction hint")
    await press(KEY_K)
    check(field.opened_patrol==patrol,"Remapped key reopens loot")
    await press(KEY_K)
    check(field.open_view.is_empty(),"Interact closes the screen")
    # Simulate a second field actor. Changing the target between the input
    # event and the physics check must not open the other body.
    var other = patrol.get_script().new()
    field.add_child(other)
    other.land = patrol.land
    other.start_patrol(2)
    other.global_position = patrol.global_position+Vector3.RIGHT*1.25
    other.rotation.y = 0
    other.receive_hit(other.MAX_HEALTH)
    other.advance_fall(other.FALL_SECONDS)
    await frames()
    check(field.focus_body==patrol,"Direct aim selects the first of two bodies")
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = KEY_K
    event.physical_keycode = KEY_K
    root.push_input(event,true)
    player.rotation.y = -0.72
    player.pitch = -0.64
    player.head.rotation.x = player.pitch
    event.pressed = false
    root.push_input(event,true)
    await frames()
    check(field.focus_body==other and field.open_view.is_empty(),"Stale keypress cannot open a different patrol")
    await press(KEY_K)
    check(field.opened_patrol==other,"Fresh keypress opens the second patrol")
    other.queue_free()
    await frames()
    check(field.open_view.is_empty(),"Freeing a practice patrol returns control")
    player.rotation.y = 0
    player.pitch = -0.78
    player.head.rotation.x = player.pitch
    var spot: Vector3 = player.global_position
    player.global_position += Vector3.BACK*4
    await frames()
    check(not preview.is_visible_in_tree(),"Out of reach dismisses the preview")
    player.global_position = spot
    await frames()
    await press(KEY_K)
    check(field.opened_patrol==patrol,"Moving back in reach restores interaction")
    patrol.stop_patrol()
    await frames()
    check(field.open_view.is_empty() and field.ledger.remaining.size()==home_count,"Patrol removal closes and releases its inventory")
    check(not patrol.is_in_group(patrol.LOOT_GROUP),"No loot target after reset")
    print("PATROL LOOT failures=",failures)
    world.queue_free()
    for i in 8:
        await process_frame
    quit(1 if failures else 0)
