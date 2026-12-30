extends "res://tests/smoke_reclamation.gd"
## Test actual Crossroads geometry, controls, inventory and door motors with
## an isolated expedition. Optional plot ids after -- restrict the walk.
const Village = preload("res://tools/art/reclamation/village/plans.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
const Sites = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const State = preload("res://scripts/levels/crossroads_expedition_state.gd")
const PITCH := .08
var query := PhysicsShapeQueryParameters3D.new()
var grid: AStarGrid2D
var space: PhysicsDirectSpaceState3D
var visit: Dictionary
var floor_y := 0.0
var seen := {}
var empty := 0
var climbs := 0
var doors := 0
var routes := 0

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
    var timeout := Time.get_ticks_msec()+180000
    while not bool(level.get_meta("play_ready",false)) and not field.installation_failed and Time.get_ticks_msec()<timeout:
        await process_frame
    if not _check(field.ready_for_play and field.profile.ephemeral and not field.threat_enabled,"Isolated game not ready"):
        quit(1)
        return
    level.set("sky_cycle_minutes",0.0)
    level.set("sky_hour",11.348)
    for action in [&"ashfall_left",&"ashfall_right",&"ashfall_forward",&"ashfall_back"]:
        deadzone += InputMap.action_get_deadzone(action)*.25
    var capsule := CapsuleShape3D.new()
    capsule.radius = .32
    capsule.height = 1.78
    query.shape = capsule
    query.exclude = [actor.get_rid()]
    query.collision_mask = 1
    space = actor.get_world_3d().direct_space_state
    _check(Land.plot_layout_matches(level.get_node("Houses"),level.get_node("ResidentialPlotStakes")),"Survey mismatch")
    _check(get_nodes_in_group("af06_ruin").size()==29 and get_nodes_in_group("af05_c07").size()==1,"Missing residence")
    _check(field.household_stores.size()==184 and field.furniture.size()==186,"Household registration")
    field._open("briefing")
    field._accept()
    await _ticks(18)
    _check(field.ledger.remaining.size()==186 and field.ledger.remaining.has_all(field.furniture.keys()),"Missing loot site")
    var args := OS.get_cmdline_user_args()
    var selected := Array(args).filter(func(s):return not s.begins_with("--"))
    var sites := Village.load_sites()
    for id: String in sites:
        if not selected.is_empty() and not selected.has(id):
            continue
        # This survey spans longer than a full water meter. Start each
        # independent visit hydrated, without resetting the loot ledger.
        field.condition.reset()
        var data: Dictionary = sites[id]
        home = level.get_node("Houses/"+id) as House
        _check(home.plot==id and home.global_position.distance_to(data.origin)<.002 and absf(angle_difference(home.rotation.y,data.yaw))<.001,id+" survey")
        _check(home.get_meta("household_assets").size()>12,id+" missing furnishings")
        var approach: Vector2 = Land.plot_by_id(id).start
        var street := home.to_local(Vector3(approach.x,0,approach.y))
        data.street_run = street.z-data.path[0].y-.63
        if not args.has("--rooms-only"):
            await _traverse(data)
        routes+=1
        for layer: Dictionary in data.layers:
            if not args.has("--rooms-only"):
                await _test_doors(layer)
            if not args.has("--doors-only"):
                await _rooms(layer)
        if data.layers.size()>1 and not args.has("--doors-only"):
            await _stair_route(4.88 if id=="C04" else 3.26,0.0)
            if id=="W04":
                await _stair_route(3.26,-2.8)
        print("VILLAGE ",id," trips ",turns," climbs ",climbs," toggles ",toggles," searched ",seen.size()," errors ",errors.size())
    _check(routes>0 and resets==0,"No routes or reset")
    if selected.is_empty():
        if not args.has("--doors-only"):
            _check(seen.size()==169 and field.ledger.searched.size()==169 and climbs==6,"Incomplete interiors")
        if not args.has("--rooms-only"):
            _check(turns==52 and toggles==doors*2,"Incomplete round trips or door tests")
    _check(field.profile.data.active and field.ledger.weight_g()==0,"Unexpected expedition change")
    print("VILLAGE_REPORT ",JSON.stringify({"plots":routes,"legs":turns,"stairs":climbs,"toggles":toggles,
        "searches":seen.size(),"empty":empty,"metres":distance,"max_air_ticks":longest_air,"errors":errors}))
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
    print("CROSSROADS_VILLAGE: ","PASS" if errors.is_empty() else "FAIL")
    quit(0 if errors.is_empty() else 1)

func _ticks(n: int) -> void:
    for i in n:
        await physics_frame

func _test_doors(layer: Dictionary) -> void:
    for spec: Array in layer.doors:
        if spec[1]=="open":
            continue
        doors+=1
        var code: String = spec[0]
        var door := home.get_node("Doors/"+code) as Doors.DoorController
        var stance := Vector2.INF
        for entry: Array in layer.poses:
            if entry[0]==code and (spec[1]!="pair" or entry[1]=="out"):
                stance = Vector2(entry[2],entry[3])*.01
                break
        if not _check(stance.is_finite(),home.plot+" "+code+" missing surveyed stance"):
            continue
        await _place(stance,layer.y)
        var key := ("door_ruin_"+home.plot+"_"+code).to_lower()
        for cycle in 2:
            var initial := door.opened
            for leaf: Doors.Leaf in door.leaves:
                await _aim(leaf.global_position)
                if field._ray_target()!=key:
                    await _aim(leaf.to_global(leaf.handle_offset))
                if field._ray_target()==key:
                    break
            if not _check(field._ray_target()==key,key+" missed at "+str(stance)+" hit "+field._ray_target()):
                break
            await _press()
            for i in 85:
                if not door.moving:
                    break
                await physics_frame
            if not _check(not door.moving and door.opened!=initial,key+" failed to swing"):
                break
            toggles+=1
        door.restore()

func _stair_route(x: float,base: float) -> void:
    var path := [Vector2(x+.5,3.72),Vector2(x+.5,.61),Vector2(x+1.62,.61),Vector2(x+1.62,3.72)]
    await _place(path[0],base)
    air = 0
    for lap in 2:
        for i in range(1,path.size()):
            if not await _walk(path[i-1],path[i]):
                return
        await _ticks(10)
        previous = home.to_local(actor.global_position)
        var y := base+(2.8 if lap==0 else 0.)
        if not _check(actor.is_on_floor() and absf(previous.y-y)<.07,home.plot+" wrong stair level "+str(previous)):
            return
        climbs+=1
        path.reverse()

# Build a test-only route graph using the standing capsule in live physics.
# Exclude the stairwell on this floor. Each flight is tested separately.
func _survey(layer: Dictionary) -> void:
    floor_y = layer.y
    grid = AStarGrid2D.new()
    grid.cell_size = Vector2.ONE*PITCH
    grid.offset = Vector2.ONE*(PITCH*.5)
    grid.region = Rect2i(Vector2i.ZERO,Vector2i((home.bounds.size/PITCH).ceil()))
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    var limits: Rect2 = layer.outer.grow(-.326)
    var well := Rect2()
    for room: Array in layer.rooms:
        if room[0]=="stair":
            well = Rect2(room[1]*.01,room[2]*.01,room[3]*.01,room[4]*.01)
    query.margin = .009
    for j in grid.region.size.y:
        for i in grid.region.size.x:
            var cell := Vector2i(i,j)
            var p := grid.get_point_position(cell)
            if not limits.has_point(p) or well.has_point(p):
                grid.set_point_solid(cell)
                continue
            query.transform = Transform3D(Basis.IDENTITY,home.to_global(Vector3(p.x,floor_y+.923,p.y)))
            if not space.intersect_shape(query,1).is_empty():
                grid.set_point_solid(cell)

func _cell(p: Vector2) -> Vector2i:
    return Vector2i(((p-grid.offset)/PITCH).round())

func _rooms(layer: Dictionary) -> void:
    _survey(layer)
    var front: Array = layer.doors[0]
    var arrival := Vector2(.01*front[3]+.005*front[5],home.bounds.size.y-.86)
    if layer.y!=0.:
        arrival = Vector2((4.88 if home.plot=="C04" else 3.26)+(1.62 if layer.y>0 else .5),3.72)
    var start := _cell(arrival)
    if not _check(not grid.is_point_solid(start),layer.id+" entry obstructed "+str(arrival)):
        return
    await _place(grid.get_point_position(start),floor_y)
    air = 0
    for unit: Store in home.get_node("Storage").get_children():
        var y: float = unit.position.y-floor_y
        if y<0 or y>2.4:
            continue
        _check(unit.valid_for(home.plot.to_lower()),unit.key+" invalid shared asset")
        var behind_door := unit.key=="store_ruin_n07_bedside"
        if behind_door:
            # The bedside cabinet sits behind the inward swinging door.
            # Enter from the lobby, close it, then open it again on leaving.
            start = await _bedroom_door(start,layer)
        var target := _approach(unit,start)
        if not _check(target.is_finite(),unit.key+" not reachable from "+str(previous)):
            continue
        var path := grid.get_point_path(start,_cell(target))
        if not await _follow(path):
            return
        await _ticks(9)
        previous = home.to_local(actor.global_position)
        start = _cell(target)
        await _aim(unit.global_position)
        if not _check(field._ray_target()==unit.key and field.focus_body==unit,unit.key+" focus hit "+field._ray_target()+" at "+str(previous)):
            continue
        await _search(unit)
        previous = home.to_local(actor.global_position)
        if behind_door:
            start = await _bedroom_door(start,layer)

func _bedroom_door(start: Vector2i,layer: Dictionary) -> Vector2i:
    var cell := _cell(Vector2(4.91,7.74))
    if not await _follow(grid.get_point_path(start,cell)):
        return start
    await _ticks(10)
    var door := home.get_node("Doors/D08") as Doors.DoorController
    var leaf := door.leaves.front() as Doors.Leaf
    var initial := door.opened
    await _aim(leaf.to_global(leaf.handle_offset))
    if not _check(field._ray_target()=="door_ruin_n07_d08","Bedroom door unreachable"):
        return start
    await _press()
    await _ticks(48)
    _check(door.opened!=initial,"Bedroom door blocked")
    _survey(layer)
    previous = home.to_local(actor.global_position)
    return cell

func _approach(unit: Store,start: Vector2i) -> Vector2:
    var face := unit.global_position
    for depth: float in [.84,1.08,.59,1.41,.45,1.78,.372]:
        for i in 33:
            var off := ceilf(i*.5)*PITCH*(1. if i%2 else -1.)
            var p := _flat(home.to_local(unit.to_global(Vector3(off,0,depth))))
            var cell := _cell(p)
            if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
                continue
            p = grid.get_point_position(cell)
            var eye := home.to_global(Vector3(p.x,floor_y+1.62,p.y))
            if eye.distance_to(face)>Sites.INTERACT_DISTANCE-.05:
                continue
            var ray := PhysicsRayQueryParameters3D.create(eye,face,1,[actor.get_rid()])
            if space.intersect_ray(ray).get("collider")!=unit:
                continue
            if not grid.get_id_path(start,cell).is_empty():
                return p
    return Vector2.INF

func _follow(path: PackedVector2Array) -> bool:
    var cursor := 0
    var step := 0
    while cursor<path.size()-1:
        step = cursor+1
        for i in range(cursor+2,path.size()):
            var clear := true
            var a := path[cursor]
            var b := path[i]
            var count := ceili(a.distance_to(b)/.023)
            for j in range(1,count):
                if grid.is_point_solid(_cell(a.lerp(b,float(j)/count))):
                    clear = false
                    break
            if not clear:
                break
            step = i
        if not await _walk(path[cursor],path[step]):
            return false
        cursor = step
    return true

func _search(unit: Store) -> void:
    var key := unit.key
    var stock: Dictionary = field.ledger.remaining[key].duplicate()
    _check("Search " in field.prompt.text and unit.label in field.prompt.text,key+" wrong prompt "+field.prompt.text)
    await _press()
    await _ticks(34)
    _check(unit.opened and unit.get_node("Slide").position.is_equal_approx(unit.travel),key+" drawer motion")
    _check(field.open_view=="source" and field.opened_source==key and field._source_title()==unit.label,key+" title")
    if stock.is_empty():
        empty+=1
        _check(not is_instance_valid(unit.sample),key+" phantom contents")
    else:
        _check(is_instance_valid(unit.sample) and stock.has(unit.sample.get_meta(Metadata.ITEM_ID)),key+" sample")
    if not field.open_view.is_empty():
        field._close()
    await _ticks(22)
    _check(not unit.opened and unit.get_node("Slide").position.is_zero_approx(),key+" failed to close")
    _check(field.ledger.remaining[key]==stock and field.ledger.searched.has(key),key+" stock changed on inspection")
    _check(not seen.has(key),key+" duplicate identity")
    seen[key] = true
