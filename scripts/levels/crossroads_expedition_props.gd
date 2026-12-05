extends Node3D
## Crossroads-only mission props. Ray targets are their real solid bodies.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
var land = PROFILE.new()
var caches: Dictionary = {}
var lids: Dictionary = {}
var labels: Dictionary = {}
var board: StaticBody3D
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
    wood = WOOD.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.68,0.57,0.42)
    metal = _mat(Color(0.30,0.39,0.34),0.69,0.35)
    records = _mat(Color(0.32,0.35,0.31),0.62,0.42)
    edge = IRON.duplicate() as StandardMaterial3D
    paper = _mat(Color(0.76,0.71,0.56),0.93)
    lining = _mat(Color(0.21,0.23,0.19),0.94)
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    for spec in SITES.SOURCES:
        var building := level.get_node_or_null("VillageDestinations/"+str(spec["building"])) as Node3D
        if building==null:
            push_error("Expedition source building missing: "+str(spec["building"]))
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
    body.position = spec["position"]
    body.set_meta("expedition_target",id)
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
    caches[id] = body
    lids[id] = lid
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
    board.set_meta("expedition_target","field_board")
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

func sync(ledger: STATE) -> void:
    for id in caches:
        var opened := ledger.phase==STATE.Phase.ACTIVE and ledger.searched.has(id)
        var lid := lids[id] as Node3D
        lid.rotation.x = -1.70 if opened else 0.0
        var label := labels[id] as Label3D
        if opened:
            var stock: Dictionary = ledger.remaining.get(id,{})
            label.text = "EMPTY" if stock.is_empty() else "SEARCHED"
        else:
            label.text = "RECORDS" if id=="utility_records" else ("TOOLS" if id=="workshop_tools" else "SUPPLIES")
