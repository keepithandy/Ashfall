extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
var failures := PackedStringArray()

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)

func capture(name: String) -> void:
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not output.is_empty() and DisplayServer.get_name()!="headless":
        await create_timer(0.2).timeout
        await RenderingServer.frame_post_draw
        check(root.get_texture().get_image().save_png(output.path_join(name+".png"))==OK,"Capture failed")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    var level := LEVEL.instantiate()
    root.add_child(level)
    current_scene = level
    var field = level.get_node("FieldExpedition")
    field.show_field_hud = true
    var deadline := Time.get_ticks_msec()+120000
    while not level.get_meta("play_ready",false) and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    if not level.get_meta("play_ready",false) or not field.ready_for_play or not field.profile.ephemeral:
        push_error("Isolated expedition unavailable")
        quit(1)
        return
    field._open("briefing")
    await capture("briefing")
    field._accept()
    field._refresh_hud()
    await capture("field-hud")
    field.condition.health = 18.0
    field.condition.hydration = 20.0
    field._refresh_hud()
    check(field.survival_alert.is_visible_in_tree() and field.survival_meters.water.get_parent().is_visible_in_tree(),"Critical readings hidden")
    await capture("critical-hud")
    field.profile.abandon_active()
    field.ledger.abandon()
    # Fund the order with a recovery and sale so the credit journal reconciles.
    check(field.profile.begin_run({}) and field.profile.settle({"service_records":1,"water":4}),"Recovery fixture failed")
    check(field.profile.market("sell","water",4) and field.profile.data.credits==100,"Recovery sale failed")
    field._open("safehouse")
    field._show_market()
    field._inspect_inventory_item("water")
    var order: SpinBox = field.rows.find_children("*","SpinBox",true,false)[0]
    order.value = 3
    check(field.profile.data.credits==100,"Preview spent credits")
    for button in field.rows.find_children("*","Button",true,false):
        if button.text=="Confirm buy / 66 CR":
            button.pressed.emit()
            break
    check(field.profile.data.credits==34 and field.profile.data.stash.get("water",0)==3,"Exact purchase failed")
    field._switch_exchange()
    field._inspect_inventory_item("water")
    await capture("exchange")
    field.selected_loadout = {"water":2}
    field._market("sell","water",2)
    check(field.profile.data.credits==34,"Reserved stock sold")
    field.protected_items["water"] = true
    field._market("sell","water",1)
    check(field.profile.data.credits==34,"Locked stock sold")
    field.protected_items.erase("water")
    field._market("sell","water",1)
    check(field.profile.data.credits==44 and field.profile.data.stash.water==2,"Sale settlement incorrect")
    field._open("stash")
    await capture("staging")
    var stage: Button
    for button in field.rows.find_children("*","Button",true,false):
        if button.has_meta("staging_item"):
            stage = button
            break
    if stage==null:
        failures.append("Missing drag source")
    else:
        var data := {"source":stage,"item":"water","quantity":1}
        stage.force_drag(data,null)
        root.gui_cancel_drag()
        check(field.selected_loadout.water==2 and field.profile.data.stash.water==2,"Cancelled drag changed stock")
        field._stage_drop(Vector2.ZERO,{"source":stage,"item":"water","quantity":3})
        check(field.selected_loadout.water==2,"Oversized drop accepted")
        field._stage_drop(Vector2.ZERO,data)
        check(field.selected_loadout.water==1 and field.profile.data.stash.water==2,"Split reservation changed owned stock")
        field._stage_drop(Vector2.ZERO,data)
        check(field.selected_loadout.water==1,"Stale drop changed reservation")
    var shortcut := InputEventKey.new()
    shortcut.pressed = true
    shortcut.ctrl_pressed = true
    shortcut.keycode = KEY_F
    check(field._inventory_shortcut(shortcut) and field.inventory_search.has_focus(),"Inventory search shortcut failed")
    field._open("options")
    field._cycle_option("motion")
    check(field.options.reduced_motion,"Reduced motion toggle failed")
    field._close()
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").shutdown_audio()
    if field.cues!=null:
        field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    # Drain mixer voices in real time, including fixed-FPS headless runs.
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    check(not is_instance_valid(level),"Exchange scene did not release")
    for failure in failures:
        push_error(failure)
    print("ASHFALL_EXCHANGE_UI: ", "PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _drain_audio() -> void:
    var drain_until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<drain_until:
        await process_frame
