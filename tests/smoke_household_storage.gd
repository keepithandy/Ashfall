extends "res://tests/smoke_reclamation.gd"
## Walk from each front door to every working piece of furniture in one
## continuous trip per house. Use a disposable profile, the real camera,
## physical E events, the inventory buttons and an actual recovery.
const Store = preload("res://scripts/levels/reclamation/container.gd")
const State = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ROUTES := {
    "S04":[Vector2(3.12,8.04),Vector2(3.01,7.611),Vector2(1.596,7.74),"entry",
        Vector2(3.03,7.669),Vector2(3.12,6.572),Vector2(5.146,6.52),
        Vector2(5.394,7.23),Vector2(6.174,7.481),"bedside",
        Vector2(5.346,7.258),Vector2(5.127,6.532),Vector2(3.421,6.492),
        Vector2(3.437,4.637),Vector2(4.986,4.60),Vector2(6.387,4.659),"wash",
        Vector2(5.003,4.666),Vector2(5.006,2.635),Vector2(6.059,2.317),"wardrobe",
        Vector2(4.997,2.72),Vector2(4.991,4.457),Vector2(3.106,4.397),
        Vector2(2.125,2.43),Vector2(1.758,1.377),Vector2(1.017,1.092),"pantry"],
    "C05":[Vector2(1.09,7.31),Vector2(1.112,6.107),Vector2(2.903,6.092),"wash",
        Vector2(1.066,6.115),Vector2(1.176,4.205),"bench",
        Vector2(3.556,4.212),Vector2(3.552,2.026),"work",
        Vector2(3.561,4.367),Vector2(4.466,4.657),Vector2(4.494,6.298),
        Vector2(5.146,6.613),"linen",Vector2(4.488,6.213),
        Vector2(4.484,4.488),Vector2(1.659,4.251),Vector2(1.645,1.436),"pantry"],
    "N04":[Vector2(1.084,7.271),Vector2(1.645,6.952),Vector2(2.542,6.835),"bench",
        Vector2(2.20,6.8),"open wash",Vector2(.913,6.91),Vector2(.92,5.433),"wash",Vector2(.909,6.884),
        Vector2(2.566,6.773),Vector2(2.65,4.147),Vector2(4.272,4.141),
        Vector2(4.602,5.312),Vector2(4.242,6.511),"sideboard",
        Vector2(4.55,5.399),Vector2(4.117,4.069),Vector2(4.107,2.844),
        Vector2(4.715,2.317),Vector2(4.754,1.294),"wardrobe",
        Vector2(4.677,2.34),Vector2(4.1,2.789),Vector2(4.094,4.14),
        Vector2(2.579,4.113),Vector2(2.568,2.843),Vector2(1.791,1.43),"pantry"]
}
var finds := {}
var checked := 0
var initial := {}
var packed_g := 0
var doors_opened := 0
var tested_full := false
var empty_searches := 0
var first_plan := {}
var delivered := {}
var battery_stock := 0

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    level = World.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    actor = level.get_node("Player") as Player
    field = level.get_node("FieldExpedition") as Field
    field.show_field_hud = true
    var timeout := Time.get_ticks_msec()+120000
    while not bool(level.get_meta("play_ready",false)) and not field.installation_failed and Time.get_ticks_msec()<timeout:
        await process_frame
    if not _check(field.ready_for_play and field.profile.ephemeral and not field.threat_enabled,"Isolated game not ready"):
        quit(1)
        return
    level.set("sky_cycle_minutes",0.0)
    level.set("sky_hour",11.348)
    for action in [&"ashfall_left",&"ashfall_right",&"ashfall_forward",&"ashfall_back"]:
        deadzone += InputMap.action_get_deadzone(action)*.25
    await _ticks(20)
    _check(field.household_stores.size()==184 and field.furniture.size()==186,"Storage registry")
    # The original four-home trip intentionally picks up every item, files
    # the records and checks exact storage totals. Start a bounded trip,
    # then restore the full town for departure two. smoke_village walks
    # the other 169 drawers against the unmodified live registry.
    var all_sites := field.furniture
    field.furniture = original_sites(all_sites)
    _check(field.furniture.size()==17,"Original household sites")
    _check(not level.has_node("Houses/C07/Storage"),"Unexpected pilot changes")
    home = level.get_node("Houses/S04") as House
    await _place(Vector2(1.067,1.08),0)
    var closed := home.get_node("Storage/pantry") as Store
    await _aim(closed.global_position)
    await _press()
    _check(not closed.opened and field.open_view.is_empty() and not field.ledger.searched.has(closed.key),"Search before accepting")
    initial = field.profile.data.stash.duplicate(true)
    battery_stock = field.profile.reception_packs_left()
    await _board()
    if _button("Accept"):
        await _ticks(16)
        _check(field.ledger.phase==State.Phase.ACTIVE and field.ledger.pack.is_empty(),"Briefing failed")
        first_plan = field.profile.data.field_history[level.scene_file_path].duplicate(true)
        _check(field.ledger.remaining.size()==17 and field.ledger.remaining.has_all(field.furniture.keys()),"Non-house loot")
        for marker in level.get_node("VillageDestinations").get_children():
            _check(marker.find_children("*","StaticBody3D",true,false).is_empty(),"Vacant plot has a collider")
        actor.arrival_reset.connect(_reset)
        for plan: Dictionary in Plans.HOUSES:
            home = level.get_node("Houses/"+plan.id) as House
            _check(home.get_node("Storage").get_child_count()==5 and home.get_meta("household_assets").size()==plan.fixtures.size(),plan.id+" furniture")
            await _visit(ROUTES[home.plot])
            print("AF06_STORES ",home.plot," count=",checked," cargo_g=",field.ledger.weight_g()," errors=",errors.size())
        await _pilot_search("c07_pantry",Vector3(5.34,0,1.4),"Pantry")
        await _pilot_search("c07_wardrobe",Vector3(2.56,0,0.90),"Wardrobe")
        actor.arrival_reset.disconnect(_reset)
        packed_g = field.ledger.weight_g()
        _check(checked==17 and empty_searches==first_plan.empty.size() and tested_full and doors_opened==1 and resets==0 and field.ledger.pack==finds,"Furniture trips incomplete")
        await _recover_goods()
        field.furniture = all_sites
        if field.recovery_commits==1:
            await _restock()
    print("AF06_STORAGE_REPORT ",JSON.stringify({"checked":checked,"walk_m":distance,"lost_floor":longest_air,"resets":resets,"goods":finds,"grams":packed_g,"commits":field.recovery_commits,"errors":errors}))
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if is_instance_valid(field.cues):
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
    print("AF06_STORAGE: ","PASS" if errors.is_empty() else "FAIL")
    quit(0 if errors.is_empty() else 1)

func _ticks(n: int) -> void:
    for i in n:
        await physics_frame

func _outside(point: Vector3) -> void:
    actor.global_position = point+Vector3.UP*.07
    actor.velocity = Vector3.ZERO
    actor.reset_physics_interpolation()
    await _ticks(26)

func _board() -> void:
    var board := field.props.board as StaticBody3D
    await _outside(board.to_global(Vector3(0,0,1.65)))
    await _aim(board.to_global(Vector3(0,1.46,0)))
    _check(field._ray_target()=="field_board","Board focus")
    await _press()
    await _ticks(5)

func _button(action: String,item: String="") -> bool:
    for button: Button in field.rows.find_children("*","Button",true,false):
        if button.text not in [action,"[ "+action+" ]"] or not button.is_visible_in_tree() or button.disabled:
            continue
        var card: Node = button
        while card!=field.rows and card.get_parent()!=field.rows:
            card = card.get_parent()
        if item.is_empty() or card.get_meta("item_id","")==item:
            button.pressed.emit()
            return true
    return _check(false,"Missing action: "+action+" "+item)

func _visit(route: Array) -> void:
    var point: Vector2 = route.front()
    await _place(point,0)
    air = 0
    for step in route.slice(1):
        if step is Vector2:
            if not await _walk(point,step):
                return
            point = step
            continue
        await _ticks(10)
        if step=="open wash":
            var leaf := home.get_node("Doors/D04").leaves.front() as Doors.Leaf
            await _aim(leaf.global_position)
            if field._ray_target()!="door_ruin_n04_d04":
                await _aim(leaf.to_global(leaf.handle_offset))
            _check(field._ray_target()=="door_ruin_n04_d04","Wash door focus "+field._ray_target())
            await _press()
            await _ticks(76)
            if not _check(home.get_node("Doors/D04").opened,"Washroom remained closed"):
                return
            doors_opened += 1
        else:
            await _search(home.get_node("Storage/"+step) as Store)
            if not field.open_view.is_empty():
                field._close()
                await _ticks(20)
        previous = home.to_local(actor.global_position)

func _search(unit: Store) -> void:
    var key := unit.key
    var ledger = field.ledger
    var initial_stock: Dictionary = ledger.remaining[key].duplicate()
    var item: String = "" if initial_stock.is_empty() else str(initial_stock.keys()[0])
    _check(initial_stock.is_empty()==(key in first_plan.empty),key+" occupancy")
    await _aim(unit.global_position)
    if not _check(field._ray_target()==key and field.focus_body==unit,key+" ray hit "+field._ray_target()+" from "+str(home.to_local(actor.global_position))):
        return
    _check("Search " in field.prompt.text and unit.label in field.prompt.text,key+" search prompt "+field.prompt.text)
    await _press()
    await _ticks(17)
    if not field.options.reduced_motion and not field.options.reduced_flash:
        _check(field.panel.modulate.a<.1 and field.inventory_background.modulate.a<.1,key+" drawer hidden")
        if checked==0:
            var skip := InputEventMouseButton.new()
            skip.button_index = MOUSE_BUTTON_LEFT
            skip.pressed = true
            skip.position = Vector2(334,135)
            root.push_input(skip,true)
            skip.pressed = false
            root.push_input(skip,true)
            _check(field.panel.modulate.a>.99 and ledger.pack.is_empty() and ledger.remaining[key]==initial_stock,key+" skip took an item")
    await _ticks(15)
    _check(field.panel.modulate.a>.99 and field.inventory_background.modulate.a>.99,key+" inventory did not appear")
    if not _check(field.open_view=="source" and field.opened_source==key and field._source_title()==unit.label,key+" title"):
        return
    _check(unit.opened and unit.get_node("Slide").position.is_equal_approx(unit.travel),key+" motion")
    if initial_stock.is_empty():
        _check(not is_instance_valid(unit.sample),key+" phantom item")
    else:
        var display: String = State.OBJECTIVE if initial_stock.has(State.OBJECTIVE) else item
        _check(is_instance_valid(unit.sample) and unit.sample.get_meta(Metadata.ITEM_ID)==display,key+" sample")
    if not tested_full and not initial_stock.is_empty():
        var original: Dictionary = ledger.pack
        ledger.pack = {"tool_kit":2,"spare_parts":2,"wire_coil":1,"food_tin":3}
        field._take(item)
        _check(ledger.weight_g()==State.CAPACITY_G and is_instance_valid(unit.sample) and ledger.remaining[key]==initial_stock,key+" full pack consumed stock")
        ledger.pack = original
        tested_full = true
        field._close()
        await _ticks(24)
        _check(not unit.opened and not is_instance_valid(unit.sample) and ledger.remaining[key]==initial_stock,key+" closing changed stock")
        await _press()
        await _ticks(32)
        _check(unit.opened and is_instance_valid(unit.sample) and ledger.remaining[key]==initial_stock,key+" repeat search")
    await _take_and_reopen(key,initial_stock)
    _check(not unit.opened and unit.get_node("Slide").position.is_zero_approx() and not is_instance_valid(unit.sample),key+" motion")
    await _aim(actor.camera.global_position+Vector3.UP)
    field._interact(key)
    _check(field.open_view.is_empty() and not unit.opened and ledger.pack==finds,key+" stale focus")

func _take_and_reopen(key: String,stock: Dictionary) -> void:
    if stock.is_empty():
        empty_searches += 1
    else:
        var item: String = State.OBJECTIVE if stock.has(State.OBJECTIVE) else stock.keys()[0]
        if not _button("Take 1",item):
            return
        await _ticks(5)
        finds[item] = int(finds.get(item,0))+1
        stock[item] -= 1
        if stock[item]==0:
            stock.erase(item)
    _check(field.ledger.pack==finds and field.ledger.remaining[key]==stock,key+" transfer")
    field._close()
    await _ticks(24)
    _check(("Empty" in field.prompt.text)==stock.is_empty(),key+" empty prompt")
    await _press()
    await _ticks(5)
    _check(field.open_view=="source" and field.ledger.remaining[key]==stock,key+" repeated search")
    field._close()
    await _ticks(25)
    checked += 1

func _pilot_search(key: String,at: Vector3,fixture: String) -> void:
    var pilot := field.pilot
    var stock: Dictionary = field.ledger.remaining[key].duplicate()
    await _outside(pilot.to_global(at))
    var body := pilot.get_node("Fixtures/"+fixture) as StaticBody3D
    await _aim(body.global_position)
    if not _check(field._ray_target()==key and field.focus_body==body,key+" ray "+field._ray_target()):
        return
    await _press()
    await _ticks(32)
    if not _check(field.open_view=="source" and field.opened_source==key,key+" search"):
        return
    await _take_and_reopen(key,stock)

func _recover_goods() -> void:
    _check(field.ledger.objective_carried(),"Records rejected")
    var remaining := field.ledger.remaining.duplicate(true)
    await _board()
    _check(field.open_view=="briefing" and not field.extracting and field.recovery_commits==0,"Remote filing")
    field._deposit()
    field._file_records()
    _check(field.ledger.pack==finds and not field.extracting,"Remote storage")
    field._close()
    var hub := field.props.safehouse
    await _outside(hub.station.to_global(Vector3(-3.0,0,.05)))
    await _aim(hub.storage_desk.to_global(Vector3(0,.45,-.24)))
    _check(field._ray_target()=="safehouse_storage","Storage focus "+field._ray_target())
    await _press()
    await _ticks(8)
    if not _check(field.open_view=="delivery","Missing storage menu"):
        return
    var optional := finds.duplicate()
    optional.erase(State.OBJECTIVE)
    if not optional.is_empty():
        var item: String = optional.keys()[0]
        if not _button("Store 1",item):
            return
        delivered[item] = 1
        _check(field.profile.data.stash==delivered and field.ledger.accounting_snapshot().balanced,"Stored once")
        if not _button("Store all"):
            return
    _check(field.ledger.pack=={State.OBJECTIVE:1} and field.profile.data.stash==optional and field.profile.data.credits==0,"Premature settlement")
    _check(field.ledger.remaining==remaining and field.ledger.searched.size()==17,"Storage rerolled field")
    field._close()
    await _ticks(8)
    await _press()
    if not _button("File & store"):
        return
    await _ticks(218)
    var data: Dictionary = field.profile.data
    _check(field.recovery_commits==1 and data.completed==1 and not data.active and field.ledger.phase==State.Phase.EXTRACTED,"Filing")
    _check(data.last_report=={State.OBJECTIVE:1} and data.stash==optional and data.last_accounting.stored==optional,"Records delivery")
    _check(hub.archived_files[0].visible and not hub.archived_files[1].visible,"Filing display")
    _check(field.profile.reception_packs_left()==battery_stock,"Desk restocked")

func _restock() -> void:
    var stash: Dictionary = field.profile.data.stash.duplicate()
    field._close()
    await _ticks(5)
    await _board()
    if not _button("Accept"):
        return
    await _ticks(10)
    _check(field.profile.data.started==2 and field.ledger.phase==State.Phase.ACTIVE,"Second assignment")
    var plan: Dictionary = field.profile.data.field_history[level.scene_file_path]
    _check(plan.home!=first_plan.home and plan.empty!=first_plan.empty and field.ledger.remaining.size()==186,"Same placement")
    _check(level.get_node("Houses/N04/Doors/D04").opened,"Unrelated door reset")
    _check(field.profile.data.stash==stash and field.profile.reception_packs_left()==battery_stock,"Station changed")
    for unit: Store in field.household_stores.values():
        var stock: Dictionary = field.ledger.remaining[unit.key]
        _check(stock.is_empty()==(unit.key in plan.empty) and not field.ledger.searched.has(unit.key),unit.key+" fresh assignment")
        _check(not unit.opened and unit.sample==null,unit.key+" leaked state across runs")
    home = level.get_node("Houses/S04") as House
    await _place(Vector2(1.067,1.08),0)
    var cupboard := home.get_node("Storage/pantry") as Store
    field.options.reduced_motion = true
    await _aim(cupboard.global_position)
    await _press()
    var drawer := cupboard.get_node("Slide") as Node3D
    _check(cupboard.opened and drawer.position.is_equal_approx(cupboard.travel) and field.panel.modulate.a>.99,"Reduced motion open")
    field._close()
    _check(drawer.position.is_zero_approx() and not cupboard.opened and not is_instance_valid(cupboard.sample),"Reduced motion close")
    print("AF06_RESTOCK 186 compartments, reduced motion checked")

# Optional end-to-end tests approach the actual rolled house from its road.
# Reuse the same front paths, standing points and furniture rays as the room
# and gate tests. No teleport, test stock or movement assist is needed.
const DAWN = preload("res://tests/smoke_c07_pilot.gd")
static func original_sites(registry: Dictionary) -> Dictionary:
    var sites := {}
    for key: String in registry:
        if registry[key].home in ["s04","c05","n04","c07"]:
            sites[key] = registry[key]
    return sites

static func street_path(land,plot: String) -> Array:
    var site: Dictionary = land.plot_by_id(plot)
    var path: Array = []
    if plot=="C05":
        path.append_array(land.district_lane_path(2).slice(0,2))
    elif plot=="N04":
        path.append_array([Vector2(land.main_road_x(-181.0),-181.0),Vector2(-23,-181),Vector2(-42,-184),Vector2(-53,-182)])
    path.append(site.road)
    path.append(site.start)
    return path

static func room_path(plot: String,slot: String) -> Array:
    if plot=="C07":
        var dawn: Array = DAWN.PATH.slice(0,11)
        dawn.insert(5,"D01")
        if slot=="wardrobe":
            dawn.append_array([Vector2(4.74,4.28),Vector2(3.29,4.23),"D05",Vector2(3.32,3.03),Vector2(2.58,2.32),Vector2(2.56,.9)])
        else:
            dawn.append_array([Vector2(4.74,2.85),Vector2(5.34,1.4)])
        return dawn
    var front: Array = {"S04":Plans.S04.path.slice(0,6),"C05":Plans.C05.path.slice(0,6),"N04":Plans.N04.path.slice(0,8)}[plot]
    for p in ROUTES[plot]:
        if p is Vector2:
            front.append(p)
        elif p=="open wash":
            front.append("D04")
        elif p==slot:
            break
    return front

static func walk_path(tree: SceneTree,player: CharacterBody3D,home_node: Node3D,path: Array,reverse:=false) -> bool:
    var list := path.duplicate()
    if reverse:
        list.reverse()
    for p in list:
        if p is String:
            var door := home_node.get_node("Doors/"+p) as Doors.DoorController
            if door.opened:
                continue
            var leaf := door.leaves.front() as Doors.Leaf
            var view := player.get_node("Head/Camera3D") as Camera3D
            var dir := view.global_position.direction_to(leaf.global_position)
            player.rotation.y = atan2(-dir.x,-dir.z)
            player.pitch = clampf(asin(dir.y),-1.42,1.42)
            player.head.rotation.x = player.pitch
            for i in 8:
                await tree.physics_frame
            for down in [true,false]:
                var event := InputEventKey.new()
                event.keycode = KEY_E
                event.physical_keycode = KEY_E
                event.pressed = down
                tree.root.push_input(event,true)
            for i in 83:
                await tree.physics_frame
            if not door.opened:
                push_error("Door could not open at "+str(door.get_path()))
                return false
            continue
        var aim := Vector3(p.x,0,p.y)
        if home_node!=null:
            aim = home_node.to_global(aim)
        var ok := false
        for tick in 1100:
            var offset := Vector2(aim.x-player.global_position.x,aim.z-player.global_position.z)
            var remaining := offset.length()
            if remaining<.063:
                ok = true
                break
            player.rotation.y = atan2(-offset.x,-offset.y)
            var dead := InputMap.action_get_deadzone("ashfall_forward")
            Input.action_press("ashfall_forward",lerpf(dead,1.0,clampf(remaining*1.46,.212,1.0)))
            await tree.physics_frame
        Input.action_release("ashfall_forward")
        if not ok:
            var hit := player.get_last_slide_collision()
            var contact := str(hit.get_collider().get_path()) if hit!=null else "none"
            var local := home_node.to_local(player.global_position) if home_node!=null else player.global_position
            push_error("Stalled at "+str(local)+" on the way to "+str(p)+" against "+contact)
            return false
    for i in 12:
        await tree.physics_frame
    return true

static func records_body(field_node: Node,key: String) -> Node3D:
    if key.begins_with("c07_"):
        return field_node.pilot.get_node("Fixtures/"+key.get_slice("_",1).capitalize())
    return field_node.household_stores[key]
