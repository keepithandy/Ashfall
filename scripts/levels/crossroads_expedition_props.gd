extends Node3D
## Crossroads-only mission props. Ray targets are their real solid bodies.
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const LID_DURATION := 0.38
const LID_ANGLE := -1.70
const SAFEHOUSE = preload("res://scripts/levels/crossroads_safehouse.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ITEM_VISUALS = preload("res://scripts/items/field_item_visuals.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
# Model origins in metres above the lining. Slots only limit what's on display.
# All quantities and pickup actions come from the existing expedition ledger.
const LINING_TOP := 0.038
const CASE_SLOTS := {
    "store_counter": {
        "food_tin": [Vector3(0.050,0,-0.070), Vector3(0.145,0,-0.070), Vector3(0.050,0.095,-0.070)],
        "cookware": [Vector3(-0.108,0,0)],
        "water": [Vector3(-0.137,0.065,0.040), Vector3(-0.079,0.065,0.040)],
        "canned_beans": [Vector3(-0.108,0.056,-0.033)],
        "smoked_sprats": [Vector3(0.050,0,0.071)],
        "pickled_cucumbers": [Vector3(0.156,0,0.071)],
    },
    "store_stock": {
        "food_tin": [Vector3(-0.062,0,-0.105), Vector3(0.036,0,-0.105)],
        "bandage": [Vector3(0.208,0.0175,-0.100), Vector3(0.208,0.0175,0), Vector3(0.208,0.0175,0.100)],
        "buckwheat": [Vector3(-0.198,0.0016,0)],
        "canned_meat": [Vector3(-0.060,0.035,0.007)],
        "instant_noodles": [Vector3(0.064,0.0488,0.007)],
        "empty_bottle": [Vector3(0.107,0.065,-0.105)],
        "gauze": [Vector3(-0.083,0.0275,0.112), Vector3(-0.008,0.0275,0.112)],
        "medical_tape": [Vector3(0.073,0.010,0.112)],
        "juice": [Vector3(-0.200,0.047,-0.143)],
        "matches": [Vector3(-0.200,0.009,0.140)],
    },
    "depot_stock": {
        "rope": [Vector3(-0.210,0.015,0.104)],
        "matches": [Vector3(0,0.009,0.104)],
        "spare_flashlight": [Vector3(0.210,0.017,0.104)],
    },
    "workshop_tools": {
        "duct_tape": [Vector3(-0.142,0.024,0.081)],
        "matches": [Vector3(0,0.009,0.081)],
        "spare_flashlight": [Vector3(0.125,0.017,0.081)],
    },
    "equipment_stock": {
        "bandage": [Vector3(0.201,0.0175,-0.097)],
        "batteries": [Vector3(0.186,0.0085,0.086)],
        "rope": [Vector3(-0.180,0.015,0.086)],
        "duct_tape": [Vector3(0,0.024,0.086)],
    },
}
var land = PROFILE.new()
var caches: Dictionary = {}
var lids: Dictionary = {}
var lid_progress: Dictionary = {}
var lid_targets: Dictionary = {}
var labels: Dictionary = {}
var stock_visuals: Dictionary = {}
# Number of baseline units built from STATE.SOURCES at installation.
var item_visual_count := 0
var board: StaticBody3D
var safehouse: SAFEHOUSE
var wood: StandardMaterial3D
var metal: StandardMaterial3D
var edge: StandardMaterial3D
var paper: StandardMaterial3D
var lining: StandardMaterial3D
var records: StandardMaterial3D
var concrete: StandardMaterial3D
var spawned := 0

func _mat(color: Color,roughness: float=0.8,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = mesh
    visual.material_override = mat
    visual.position = at
    root.add_child(visual)
    return visual

func _hit(root: StaticBody3D,at: Vector3,size: Vector3) -> void:
    var shape := BoxShape3D.new()
    shape.size = size
    var hit := CollisionShape3D.new()
    hit.shape = shape
    hit.position = at
    root.add_child(hit)

func _label(root: Node3D,words: String,at: Vector3,pixel: float) -> Label3D:
    var label := Label3D.new()
    label.text = words
    label.font_size = 48
    label.pixel_size = pixel
    label.modulate = Color(0.17,0.22,0.18)
    label.outline_size = 0
    label.position = at
    root.add_child(label)
    return label

func build(level: Node3D) -> bool:
    set_physics_process(false)
    wood = WOOD.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.68,0.57,0.42)
    metal = _mat(Color(0.30,0.39,0.34),0.69,0.35)
    records = _mat(Color(0.32,0.35,0.31),0.62,0.42)
    edge = IRON.duplicate() as StandardMaterial3D
    paper = _mat(Color(0.76,0.71,0.56),0.93)
    lining = _mat(Color(0.21,0.23,0.19),0.94)
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    safehouse = SAFEHOUSE.new()
    safehouse.name = "SouthRoadSafehouse"
    add_child(safehouse)
    if not safehouse.build():
        return false
    for spec in SITES.SOURCES:
        var building := level.get_node_or_null("VillageDestinations/"+str(spec["building"])) as Node3D
        if building==null:
            push_error("Expedition outdoor cache site missing: "+str(spec["building"]))
            return false
        _cache(building,spec)
    _board()
    return spawned==SITES.SOURCES.size() and board!=null

func _cache(parent: Node3D,spec: Dictionary) -> void:
    var id := str(spec["id"])
    var size: Vector3 = spec["size"]
    var w := size.x
    var h := size.y
    var d := size.z
    var wall := 0.026
    var style := str(spec["style"])
    var skin: Material = wood if style=="wood" else (records if style=="records" else metal)
    var body := StaticBody3D.new()
    body.name = "RecoveryCase_"+id
    body.collision_layer = 1
    body.collision_mask = 0
    # Ground the outdoor case at its highest terrain corner, not the old floor.
    var local: Vector3 = spec["position"]
    local.y = 0.0
    var world := parent.to_global(local)
    var ground_y: float = land.surface_height_at(world.x,world.z)
    for sx in [-1.0,1.0]:
        for sz in [-1.0,1.0]:
            var corner := parent.to_global(local+Vector3(float(sx)*w*0.5,0,float(sz)*d*0.5))
            ground_y = maxf(ground_y,land.surface_height_at(corner.x,corner.z))
    world.y = ground_y+0.025
    body.position = parent.to_local(world)
    METADATA.set_target(body,id)
    parent.add_child(body)
    _hit(body,Vector3(0,h*0.5,0),size)
    _box(body,"CaseBottom",Vector3(0,wall*0.5,0),Vector3(w,wall,d),skin)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(body,"EndWall",Vector3(s*(w-wall)*0.5,h*0.5,0),Vector3(wall,h,d),skin)
        _box(body,"SideWall",Vector3(0,h*0.5,s*(d-wall)*0.5),Vector3(w-2*wall,h,wall),skin)
        for z in [-d*0.5+0.025,d*0.5-0.025]:
            _box(body,"CornerProtection",Vector3(s*(w*0.5-0.019),h*0.5,z),Vector3(0.035,h,0.035),edge)
    _box(body,"InnerLining",Vector3(0,wall+0.006,0),Vector3(w-2*wall,0.012,d-2*wall),lining)
    var lid := Node3D.new()
    lid.name = "HingedLid"
    lid.position = Vector3(0,h,-d*0.5)
    body.add_child(lid)
    _box(lid,"LidPanel",Vector3(0,0.013,d*0.5),Vector3(w+0.015,0.034,d+0.015),skin)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(lid,"ReinforcingRib",Vector3(s*w*0.30,0.034,d*0.5),Vector3(0.035,0.018,d),edge)
        _box(body,"HingePlate",Vector3(s*w*0.28,h-0.024,-d*0.5-0.008),Vector3(0.055,0.08,0.016),edge)
        _box(body,"LatchPlate",Vector3(s*w*0.28,h-0.054,d*0.5+0.008),Vector3(0.035,0.073,0.018),edge)
    _box(body,"HandleBackplate",Vector3(0,h*0.43,d*0.5+0.011),Vector3(0.14,0.045,0.014),edge)
    for side in [-1.0,1.0]:
        _box(body,"HandleReturn",Vector3(float(side)*0.061,h*0.43,d*0.5+0.033),Vector3(0.016,0.018,0.045),edge)
    _box(body,"HandleGrip",Vector3(0,h*0.43,d*0.5+0.055),Vector3(0.12,0.022,0.018),edge)
    _box(body,"StockLabelPlate",Vector3(0,h*0.73,d*0.5+0.015),Vector3(w*0.52,0.055,0.005),paper)
    var words := "RECORDS" if style=="records" else ("TOOLS" if id=="workshop_tools" else "SUPPLIES")
    labels[id] = _label(body,words,Vector3(0,h*0.73,d*0.5+0.02),0.0008)
    _stock_visuals(body,id,size)
    caches[id] = body
    lids[id] = lid
    lid_progress[id] = 0.0
    lid_targets[id] = false
    spawned += 1

func _board() -> void:
    var z: float = SITES.BOARD_Z
    var x: float = land.main_road_x(z)+SITES.BOARD_OFFSET
    board = StaticBody3D.new()
    board.name = "SouthRoadFieldBoard"
    board.position = Vector3(x,land.surface_height_at(x,z),z)
    board.rotation.y = -PI*0.5
    board.collision_layer = 1
    board.collision_mask = 0
    METADATA.set_target(board,"field_board")
    add_child(board)
    for side in [-1.0,1.0]:
        var px := float(side)*0.42
        var world := board.to_global(Vector3(px,0,0))
        var base_y := land.surface_height_at(world.x,world.z)-board.global_position.y
        var height := 1.92-base_y
        var at := Vector3(px,base_y+height*0.5,0)
        _box(board,"TimberPost",at,Vector3(0.11,height,0.11),wood)
        _hit(board,at,Vector3(0.11,height,0.11))
        _box(board,"GroundCollar",Vector3(px,base_y+0.04,0),Vector3(0.21,0.10,0.21),concrete)
    _box(board,"BoardBacking",Vector3(0,1.46,0),Vector3(1.03,0.78,0.08),wood)
    _hit(board,Vector3(0,1.46,0),Vector3(1.03,0.78,0.08))
    _box(board,"FieldBriefingSheet",Vector3(0,1.46,0.053),Vector3(0.85,0.65,0.008),paper)
    _label(board,"NORTHLINE",Vector3(0,1.68,0.061),0.0019)
    _label(board,"FIELD STATION 01",Vector3(0,1.54,0.061),0.0015)
    _label(board,"SOUTH ROAD",Vector3(0,1.39,0.061),0.0014)
    _label(board,"BRIEFING / RETURN",Vector3(0,1.24,0.061),0.0011)
    _box(board,"WeatherHood",Vector3(0,1.89,0.07),Vector3(1.12,0.06,0.30),metal)
    for s in [-1.0,1.0]:
        _box(board,"CornerFastener",Vector3(float(s)*0.385,1.75,0.064),Vector3(0.018,0.018,0.009),edge)

func refresh_from_ledger(ledger: STATE) -> void:
    var moving := false
    for id in caches:
        var opened := ledger.phase==STATE.Phase.ACTIVE and ledger.searched.has(id)
        lid_targets[id] = opened
        if float(lid_progress[id]) != (1.0 if opened else 0.0):
            moving = true
        var items: Dictionary = stock_visuals[id]
        var remaining: Dictionary = ledger.remaining.get(id,{})
        if opened:
            _place_stock(id,items,remaining)
        for item_id in items:
            var units: Array = items[item_id]
            for i in range(units.size()):
                var visual := units[i] as Node3D
                visual.visible = opened and i<int(remaining.get(item_id,0))
        var label := labels[id] as Label3D
        if opened:
            var stock: Dictionary = ledger.remaining.get(id,{})
            label.text = "EMPTY" if stock.is_empty() else "SEARCHED"
        else:
            label.text = "RECORDS" if id=="utility_records" else ("TOOLS" if id=="workshop_tools" else "SUPPLIES")

    set_physics_process(moving)

func _physics_process(delta: float) -> void:
    var moving := false
    # Refreshing stock or picking up an item must not restart the lid motion.
    for id in lids:
        var current := float(lid_progress[id])
        var target := bool(lid_targets[id])
        var next := MOTION.advance(current,target,LID_DURATION,delta)
        if next != (1.0 if target else 0.0):
            moving = true
        if next==current:
            continue
        lid_progress[id] = next
        var lid := lids[id] as Node3D
        lid.rotation.x = LID_ANGLE*MOTION.eased(next)
    if not moving:
        set_physics_process(false)

func _cylinder(root: Node3D,label: String,at: Vector3,rad: float,height: float,mat: Material) -> MeshInstance3D:
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = rad
    cylinder.bottom_radius = rad
    cylinder.height = height
    cylinder.radial_segments = 16
    cylinder.rings = 1
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = cylinder
    visual.material_override = mat
    visual.position = at
    root.add_child(visual)
    return visual

func _item_model(id: String) -> Node3D:
    var scene := load(ITEM_VISUALS.scene_path(id)) as PackedScene
    var model := scene.instantiate() as Node3D
    if model.has_method("set_item_id"):
        model.call("set_item_id",id)
    match id:
        "cookware": model.rotation.y = PI*0.5
        "spare_flashlight": model.rotation.z = PI*0.5
        "batteries": model.rotation.x = -PI*0.5
    return model

func _place_stock(source: String,items: Dictionary,remaining: Dictionary) -> void:
    var slots: Dictionary = CASE_SLOTS.get(source,{})
    for id in slots:
        var count := mini(int(remaining.get(id,0)),slots[id].size())
        if count == 0:
            continue
        var units: Array = items.get(id,[])
        for i in count:
            # Load contextual stock only on search, then reuse across runs.
            if i >= units.size():
                var model := _item_model(id)
                model.name = str(id)+"_"+str(i+1)
                caches[source].add_child(model)
                units.append(model)
            var at: Vector3 = slots[id][i]
            at.y += LINING_TOP
            # The bottles and beans rest inside the saucepan. Once the pan
            # is taken, the same units rest directly on the lining.
            if source == "store_counter" and id in ["water","canned_beans"] and int(remaining.get("cookware",0)) > 0:
                at.y += 0.009
            units[i].position = at
        items[id] = units

func _stock_visuals(body: StaticBody3D,source: String,size: Vector3) -> void:
    var items: Dictionary = {}
    var index := 0
    var stock: Dictionary = STATE.SOURCES[source]
    for item_id in stock:
        var units: Array[Node3D] = []
        for i in range(int(stock[item_id])):
            var unit := _item_model(item_id) if item_id in ["water","bandage"] else Node3D.new()
            unit.name = str(item_id)+"_"+str(i+1)
            unit.position = Vector3(-size.x*0.30+float(index%3)*size.x*0.30,LINING_TOP,-size.z*0.22+float(floori(float(index)/3.0))*size.z*0.44)
            body.add_child(unit)
            var hue := _mat(Color(0.46,0.48,0.31),0.75)
            match str(item_id):
                "food_tin":
                    _cylinder(unit,"Tin",Vector3(0,0.045,0),0.037,0.090,hue)
                    _cylinder(unit,"TopSeam",Vector3(0,0.090,0),0.040,0.009,edge)
                    _cylinder(unit,"BottomSeam",Vector3(0,0.005,0),0.040,0.009,edge)
                    _box(unit,"Label",Vector3(0,0.045,0.038),Vector3(0.045,0.04,0.003),paper)
                "service_records":
                    unit.position.x = 0.0
                    unit.position.z = 0.0
                    _box(unit,"PaperStack",Vector3(0,0.030,0),Vector3(0.28,0.060,0.19),paper)
                    _box(unit,"BoundFolder",Vector3(0,0.065,0),Vector3(0.30,0.012,0.21),wood)
                    _box(unit,"RedSeal",Vector3(0,0.074,0.045),Vector3(0.035,0.007,0.035),_mat(Color(0.46,0.18,0.13)))
                    var title := _label(unit,"SERVICE RECORDS",Vector3(0,0.074,-0.025),0.0007)
                    title.rotation.x = -PI*0.5
                "wire_coil":
                    var ring := TorusMesh.new()
                    ring.inner_radius = 0.018
                    ring.outer_radius = 0.056
                    ring.rings = 24
                    ring.ring_segments = 10
                    var cable := MeshInstance3D.new()
                    cable.mesh = ring
                    cable.material_override = lining
                    cable.position.y = 0.025
                    unit.add_child(cable)
                    _box(unit,"CableTie",Vector3(0,0.035,0.039),Vector3(0.017,0.041,0.040),paper)
                "seed_sack":
                    var sack := CapsuleMesh.new()
                    sack.radius = 0.048
                    sack.height = 0.138
                    sack.radial_segments = 16
                    sack.rings = 6
                    var bag := MeshInstance3D.new()
                    bag.mesh = sack
                    bag.material_override = paper
                    bag.position.y = 0.069
                    unit.add_child(bag)
                    _cylinder(unit,"Tie",Vector3(0,0.125,0),0.022,0.008,edge)
                "tool_kit":
                    _box(unit,"ToolBox",Vector3(0,0.035,0),Vector3(0.125,0.070,0.096),hue)
                    _box(unit,"LidSeam",Vector3(0,0.071,0),Vector3(0.127,0.008,0.098),edge)
                    _box(unit,"CarryHandle",Vector3(0,0.086,0),Vector3(0.052,0.012,0.025),edge)
                "spare_parts":
                    _box(unit,"WrappedParts",Vector3(0,0.032,0),Vector3(0.112,0.064,0.084),paper)
                    _box(unit,"BindingTape",Vector3(0,0.033,0),Vector3(0.025,0.067,0.087),edge)
            unit.visible = false
            units.append(unit)
            index += 1
            item_visual_count += 1
        items[item_id] = units
    stock_visuals[source] = items
