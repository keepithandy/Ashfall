extends SceneTree
## Use the assembled station, field controller and kitchen UI with a memory-only recovery.
const PROFILE = preload("res://scripts/levels/crossroads_progress.gd")
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const RECIPE := "cook_meat_noodles"
const MEAL := "prepared_meat_noodles"
const INGREDIENTS := {"canned_meat":1,"instant_noodles":1,"water":1}
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool,detail: String) -> bool:
    if not ok:
        failures.append(detail)
        push_error(detail)
    return ok

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field := level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while not level.get_meta("play_ready",false) and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    await physics_frame
    if _check(level.get_meta("play_ready",false) and field.ready_for_play and field.profile.ephemeral,"Isolated Crossroads failed to start"):
        # Run the field's physics callback synchronously so the job clock is exact.
        field.set_physics_process(false)
        field.player.set_physics_process(false)
        var original = field.profile
        field.profile = PROFILE.new()
        _check(_services(field),"Station service interactions failed")
        field._close()
        field.profile = original
        field.props.safehouse.refresh(original.data)
        _check(_exercise(field),"Field kitchen did not complete the recovery-to-loadout flow")
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues!=null:
        field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    print("ASHFALL_FIELD_KITCHEN: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _drain_audio() -> void:
    # Headless fixed frames can advance much faster than the audio thread.
    var deadline := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<deadline:
        await process_frame

func _open_kitchen(field: Node,station: Node3D,plate: StaticBody3D) -> bool:
    var camera := field.camera as Camera3D
    field.player.global_position = station.to_global(Vector3(-4.5,0.08,-3.5))
    camera.global_position = station.to_global(Vector3(-4.5,1.62,-3.5))
    camera.look_at(plate.global_position)
    var target := str(field.call("_ray_target"))
    if not _check(target=="facility_cooking" and field.focus_body==plate,"Field ray missed the hotplate"):
        return false
    field.call("_interact",target)
    return _check(field.open_view==target and field.panel.is_visible_in_tree(),"Hotplate interaction did not open the kitchen")

# Multiple recipes share a Cook button caption. Match the action to its own label.
func _action(rows: Node,title: String,caption: String) -> Button:
    for row in rows.get_children():
        for label in row.find_children("*","Label",true,false):
            if not (label as Label).text.begins_with(title):
                continue
            for button in row.find_children("*","Button",true,false):
                if (button as Button).text==caption and (button as Button).is_visible_in_tree():
                    return button as Button
    return null

func _aim(field: Node,at: Vector3,point: Vector3) -> String:
    var station: Node3D = field.props.safehouse.station
    field.player.global_position = station.to_global(Vector3(at.x,0.06,at.z))
    field.camera.global_position = station.to_global(at)
    field.camera.look_at(station.to_global(point))
    return field._ray_target()

func _services(field: Node) -> bool:
    var profile = field.profile
    var stock := {"service_records":1,"empty_bottle":1,"fuse":1,"wire_coil":1,"duct_tape":1,"spare_parts":1,"medical_tape":1,"medical_scissors":1,"gauze":2}
    if not _check(profile.open_profile("user://unused_fixture_services",true) and profile.begin_run({}) and profile.settle(stock),"Seed station service stock"):
        return false
    field.props.safehouse.refresh(profile.data)
    for desk in [[Vector3(3.75,1.62,4.0),Vector3(3.75,0.75,3),"safehouse_desk","safehouse"],
            [Vector3(-4.6,1.62,0.0),Vector3(-4.6,0.71,0.97),"safehouse_storage","stash"]]:
        var target := _aim(field,desk[0],desk[1])
        if not _check(target==desk[2],"Missing campaign desk "+desk[2]):
            return false
        field._interact(target)
        _check(field.open_view==desk[3],"Wrong desk interaction")
        field._close()
    var prep := _aim(field,Vector3(3.9,1.62,0.06),Vector3(4.6,0.66,-0.91))
    if not _check(prep=="facility_prepare","Cannot aim at preparation desk"):
        return false
    field._interact(prep)
    var aid := _action(field.rows,"Treatment and field dressings","First aid")
    if not _check(aid!=null and not aid.disabled,"First aid link missing from preparation desk"):
        return false
    aid.pressed.emit()
    var dressing := _action(field.rows,"Assemble one field dressing","Prepare")
    if not _check(dressing!=null and not dressing.disabled,"Dressing unavailable at dispatch"):
        return false
    dressing.pressed.emit()
    field._tick_cooking(8.0)
    _check(profile.data.stash.get("bandage",0)==1 and profile.data.stash.has("medical_scissors"),"Dressing preparation did not commit at desk")
    field._close()
    var counter := _aim(field,Vector3(-4.5,1.62,-3.5),Vector3(-5.6,0.44,-4.18))
    if not _check(counter=="facility_maintenance","Cannot aim at kitchen counter"):
        return false
    field._interact(counter)
    _check(not field._water_collection_available(),"Water available before repair")
    field._repair_station("station_distribution")
    field._repair_station("station_water")
    var fill := _action(field.rows,"Collect one bottle","Fill")
    if not _check(fill!=null and not fill.disabled,"Kitchen water repair did not enable refill"):
        return false
    fill.pressed.emit()
    field._tick_cooking(2.0)
    field._close()
    _check(profile.craft_job.is_empty() and profile.data.stash.has("empty_bottle"),"Cancelled refill consumed stock")
    field._interact(_aim(field,Vector3(-4.5,1.62,-3.5),Vector3(-5.6,0.44,-4.18)))
    field._start_cooking("fill_water_bottle")
    field._tick_cooking(4.0)
    _check(profile.data.stash.get("untreated_water",0)==1 and not profile.data.stash.has("empty_bottle"),"Kitchen counter did not fill one bottle")
    field._close()
    for point in [Vector3(5.73,0.78,-4.45),Vector3(5.73,1.06,-4.49),Vector3(3.45,1.82,-4.35)]:
        var target := _aim(field,Vector3(point.x,1.62,-3.42),point)
        _check(target.is_empty() and field.focus_body==null,"Unexpected sink or former pump prompt after repairs")
    return failures.is_empty()

func _exercise(field: Node) -> bool:
    var profile = field.profile
    var recovered := INGREDIENTS.duplicate()
    recovered["cookware"] = 1
    recovered[STATE.OBJECTIVE] = 1
    if not _check(profile.begin_run({}) and profile.settle(recovered),"Cannot settle recovered cooking supplies"):
        return false
    field.props.safehouse.refresh(profile.data)
    var opening: Dictionary = profile.data.duplicate(true)
    var station := field.props.safehouse.station as Node3D
    var plate := station.get_node_or_null("FacilityServices/CookingHotplate") as StaticBody3D
    field.condition.energy = 65.0
    field.condition.hydration = 70.0
    if not _check(plate!=null,"Missing station hotplate") or not _open_kitchen(field,station,plate):
        return false
    var rest := _action(field.rows,"Rest and restore","Rest")
    if not _check(rest!=null and not rest.disabled,"Rest unavailable at the hotplate"):
        return false
    rest.pressed.emit()
    _check(field.condition.energy==100.0 and field.condition.hydration==100.0 and profile.data==opening,"Rest failed or altered storage")
    var props := plate.get_node_or_null("CookingPresentation") as Node3D
    if not _check(props!=null and not props.visible,"Cooking props must start hidden"):
        return false
    var recipe := CRAFT.recipe(RECIPE)
    var cook := _action(field.rows,str(recipe["name"]),"Cook")
    if not _check(cook!=null and not cook.disabled,"Recovered ingredients should enable the meat noodles Cook button"):
        return false
    cook.pressed.emit()
    if not _check(profile.craft_job.get("id")==RECIPE and props.is_visible_in_tree(),"Cook did not start the selected kitchen job"):
        return false
    _check(props.has_node("Ingredients/instant_noodles/InstantNoodles/SealedCup"),"Shared noodle cup missing from kitchen")
    _check(props.find_children("*","CollisionObject3D",true,false).is_empty(),"Staged supplies must not create pickup targets")
    var shown := {}
    for item in props.get_node("Ingredients").get_children():
        if (item as Node3D).is_visible_in_tree():
            shown[str(item.name)] = 1
            var at := station.to_local((item as Node3D).global_position)
            _check(is_equal_approx(at.y,0.9575) and at.x<plate.position.x and at.z>plate.position.z,"Ingredient misplaced on the staff counter: "+str(item.name))
    _check(shown==INGREDIENTS,"Only the three accepted ingredients should be displayed")
    if not field.open_view.is_empty():
        field.return_to_field.pressed.emit()
    _check(field.open_view.is_empty() and not field.player.controls_locked,"Player cannot leave the cooking panel")
    # Move to reception. An arrival reset would cancel active preparations.
    field.player.global_position = field.props.safehouse.arrival_position()
    var camera := field.camera as Camera3D
    camera.look_at(field.props.safehouse.desk.global_position)
    _check(camera.global_position.distance_to(plate.global_position)>SITES.INTERACT_DISTANCE and field.call("_ray_target")!="facility_cooking","Still in reach of the kitchen")
    var seconds := float(recipe["duration_ms"])/1000.0
    field.call("_physics_process",seconds-1.0)
    _check(is_equal_approx(float(profile.craft_job.get("remaining_ms",-1)),1000.0) and props.visible,"Unattended cooking did not progress on the field clock")
    _check(profile.data==opening,"Cooking changed recovery stock before completion")
    field.call("_physics_process",1.0)
    _check(profile.craft_job.is_empty() and not props.visible,"Completed cooking left an active job or props")
    _check(profile.data["stash"]=={"cookware":1,"prepared_meat_noodles":1},"Expected one serving and the retained pan")
    var balance: Dictionary = profile.data["balance"]
    _check(balance.get("craft_count")==1 and balance.get("craft_consumed")==INGREDIENTS and balance.get("craft_produced")=={"prepared_meat_noodles":1},"Preparation history did not reconcile with the meal")
    _check(profile.data["revision"]==opening["revision"]+1 and profile.data["credits"]==opening["credits"] and profile.data["last_report"]==recovered,"Cooking altered recovery credit or provenance")
    var served: Dictionary = profile.data.duplicate(true)
    field.call("_physics_process",seconds)
    _check(profile.data==served,"Repeated field updates duplicated the meal")
    if not _open_kitchen(field,station,plate):
        return false
    var title := str(STATE.ITEMS[MEAL]["name"])
    var stage := _action(field.rows,title,"Stage")
    if not _check(stage!=null and not stage.disabled,"Stored meal cannot be staged from the hotplate"):
        return false
    stage.pressed.emit()
    _check(field.selected_loadout=={"prepared_meat_noodles":1} and profile.data==served,"Staging must reserve the serving without withdrawing it")
    var again := _action(field.rows,title,"Stage")
    _check(again!=null and again.disabled,"Kitchen still offers the already staged serving")
    field._close()
    field._open("briefing")
    field._accept()
    field._open("pack")
    _check(field.pack_grid.index_of(MEAL)>=0 and not profile.data["stash"].has(MEAL),"Meal did not move from storage into the deployed pack")
    field.condition.energy = 10
    field._use(MEAL,true)
    _check(field.pack_grid.index_of(MEAL)<0 and field.pack_grid.index_of("half_meat_noodles")>=0 and is_equal_approx(field.condition.energy,47.5),"Half portion or energy missing from the field pack")
    field._use("half_meat_noodles")
    _check(field.pack_grid.entries.is_empty() and is_equal_approx(field.condition.energy,85.0) and field.ledger.accounting_snapshot().balanced,"Eating the remaining half lost field accounting")
    field._close()
    return failures.is_empty()
