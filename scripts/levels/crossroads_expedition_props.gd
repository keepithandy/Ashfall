extends Node3D
## Crossroads-only mission props. Ray targets are their real solid bodies.
const SAFEHOUSE = preload("res://scripts/levels/crossroads_safehouse.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ITEM_VISUALS = preload("res://scripts/items/field_item_visuals.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
var land = PROFILE.new()
var board: StaticBody3D
var shelf_models: Dictionary = {}
var safehouse: SAFEHOUSE
var wood: StandardMaterial3D
var metal: StandardMaterial3D
var edge: StandardMaterial3D
var paper: StandardMaterial3D
var lining: StandardMaterial3D
var concrete: StandardMaterial3D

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

func build() -> bool:
    set_physics_process(false)
    wood = WOOD.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.68,0.57,0.42)
    metal = _mat(Color(0.30,0.39,0.34),0.69,0.35)
    edge = IRON.duplicate() as StandardMaterial3D
    paper = _mat(Color(0.76,0.71,0.56),0.93)
    lining = _mat(Color(0.21,0.23,0.19),0.94)
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    safehouse = SAFEHOUSE.new()
    safehouse.land = land
    safehouse.name = "SouthRoadSafehouse"
    add_child(safehouse)
    if not safehouse.build():
        return false
    # Bring the same bound file back to the evidence desk. The exact total
    # is saved in the profile. The small physical stack is capped for space.
    for i in range(4):
        var file := stock_model(STATE.OBJECTIVE)
        file.name = "FiledRecords"+str(i+1)
        file.position = Vector3(-0.60,0.513+0.078*i,0.035)
        file.rotation.y = PI+(0.06 if i%2==0 else -0.04)
        file.hide()
        safehouse.storage_desk.add_child(file)
        safehouse.archived_files.append(file)
    _board()
    return board!=null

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
    _label(board,"FIELD BRIEFING",Vector3(0,1.24,0.061),0.0011)
    _box(board,"WeatherHood",Vector3(0,1.89,0.07),Vector3(1.12,0.06,0.30),metal)
    for s in [-1.0,1.0]:
        _box(board,"CornerFastener",Vector3(float(s)*0.385,1.75,0.064),Vector3(0.018,0.018,0.009),edge)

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

# Reuse the former supply props as shelf samples. No search body, lid,
# collider or item is ever created on an unoccupied plot.
func stock_model(item_id: String) -> Node3D:
    if shelf_models.has(item_id):
        return (shelf_models[item_id] as PackedScene).instantiate() as Node3D
    if not ITEM_VISUALS.scene_path(item_id).is_empty():
        return _item_model(item_id)
    if item_id not in STATE.LEGACY_IDS:
        return null
    var unit := Node3D.new()
    var hue := _mat(Color(0.46,0.48,0.31),0.75)
    match str(item_id):
        "food_tin":
            _cylinder(unit,"Tin",Vector3(0,0.045,0),0.037,0.090,hue)
            _cylinder(unit,"TopSeam",Vector3(0,0.090,0),0.040,0.009,edge)
            _cylinder(unit,"BottomSeam",Vector3(0,0.005,0),0.040,0.009,edge)
            _box(unit,"Label",Vector3(0,0.045,0.038),Vector3(0.045,0.04,0.003),paper)
        "service_records":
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
    return unit
