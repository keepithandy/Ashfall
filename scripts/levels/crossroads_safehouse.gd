extends Node3D
## Physical South Road recovery shelter. Only the desk is interactable;
## storage, medical shelf and upgrade racks reflect durable ledger state.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const PLASTER = preload("res://assets/materials/crossroads/grey_plaster.tres")
const PUBLIC_FINISH = preload("res://scripts/architecture/production_public_finish.gd")
const CENTER := Vector2(12.0,181.0)
const SIZE := Vector2(6.0,4.8)
var land = PROFILE.new()
var desk: StaticBody3D
var stock_label: Label3D
var harness: Node3D
var rations: Node3D
var timber: StandardMaterial3D
var stone: StandardMaterial3D
var plaster: StandardMaterial3D
var steel: StandardMaterial3D
var cloth: StandardMaterial3D
var paper: StandardMaterial3D

static func blocks_planting(at: Vector2,margin: float=0.0) -> bool:
    return at.x>2.5-margin and at.x<15.1+margin and absf(at.y-CENTER.y)<3.6+margin

func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.94
    m.metallic_specular = 0.12
    return m

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false) -> MeshInstance3D:
    var target := parent
    var offset := at
    if solid:
        var body := StaticBody3D.new()
        body.name = label+"Collision"
        if label in PUBLIC_FINISH.WALL_PARTS:
            body.set_meta("public_wall",label)
        body.position = at
        body.collision_layer = 1
        body.collision_mask = 0
        parent.add_child(body)
        _hit(body,Vector3.ZERO,size)
        target = body
        offset = Vector3.ZERO
    var mesh := BoxMesh.new()
    mesh.size = size
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = mesh
    visual.material_override = material
    visual.position = offset
    target.add_child(visual)
    return visual

func _hit(body: StaticBody3D,at: Vector3,size: Vector3) -> void:
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position = at
    body.add_child(hit)

func _label(parent: Node3D,words: String,at: Vector3,pixel: float) -> Label3D:
    var l := Label3D.new()
    l.text = words
    l.position = at
    l.font_size = 48
    l.pixel_size = pixel
    l.modulate = Color(0.18,0.21,0.17)
    l.outline_size = 0
    parent.add_child(l)
    return l

func build() -> void:
    var high := -INF
    for x in [CENTER.x-2.4,CENTER.x,CENTER.x+2.4]:
        for z in [CENTER.y-3.0,CENTER.y,CENTER.y+3.0]:
            high = maxf(high,land.surface_height_at(x,z))
    position = Vector3(CENTER.x,high+0.06,CENTER.y)
    rotation.y = -PI*0.5
    set_meta("interior_size",SIZE)
    set_meta("entry_edge",2.4)
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.73,0.65,0.53)
    timber.normal_scale = 0.22
    timber.ao_light_affect = 0.12
    stone = CONCRETE.duplicate() as StandardMaterial3D
    stone.normal_scale = 0.24
    stone.ao_light_affect = 0.12
    stone.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    plaster = PLASTER.duplicate() as StandardMaterial3D
    steel = _mat(Color(0.37,0.40,0.35))
    cloth = _mat(Color(0.29,0.34,0.25))
    paper = _mat(Color(0.76,0.73,0.64))
    _box(self,"Foundation",Vector3(0,-0.24,0),Vector3(6.15,0.48,4.95),stone,true)
    _box(self,"RearWall",Vector3(0,1.25,-2.32),Vector3(6,2.5,0.16),plaster,true)
    for x in [-2.92,2.92]:
        _box(self,"SideWall",Vector3(x,1.25,0),Vector3(0.16,2.5,4.80),plaster,true)
        _box(self,"FrontPier",Vector3(signf(x)*2.10,1.25,2.32),Vector3(1.80,2.5,0.16),plaster,true)
    _box(self,"FrontLintel",Vector3(0,2.31,2.32),Vector3(2.40,0.38,0.16),timber,true)
    _box(self,"Roof",Vector3(0,2.58,0),Vector3(6.38,0.15,5.18),timber,true)
    PUBLIC_FINISH.new().install(self,SIZE,2.5,0.0,2.40,2.12)
    # Dim self-contained task light above the recovery station.
    var diffuser := _mat(Color(0.74,0.64,0.45))
    diffuser.emission_enabled = true
    diffuser.emission = Color(0.76,0.60,0.37)
    diffuser.emission_energy_multiplier = 0.16
    _box(self,"CeilingLuminaire",Vector3(0,2.44,-0.25),Vector3(1.05,0.10,0.14),diffuser)
    var task_light := OmniLight3D.new()
    task_light.name = "RecoveryTaskLight"
    task_light.position = Vector3(0,2.30,-0.25)
    task_light.light_color = Color(1.0,0.78,0.52)
    task_light.light_energy = 0.35
    task_light.omni_range = 2.8
    task_light.shadow_enabled = true
    add_child(task_light)
    _box(self,"CableConduit",Vector3(0,2.47,-1.16),Vector3(0.035,0.035,1.7),steel)
    _box(self,"EntranceSign",Vector3(0,2.32,2.43),Vector3(1.76,0.28,0.03),paper)
    _label(self,"SOUTH ROAD  /  SAFEHOUSE",Vector3(0,2.32,2.45),0.00165)
    _entrance_lamp()
    _ramp()
    desk = StaticBody3D.new()
    desk.name = "RecoveryDesk"
    desk.position = Vector3(0,0,-1.49)
    desk.collision_layer = 1
    desk.collision_mask = 0
    desk.set_meta("expedition_target","safehouse_desk")
    add_child(desk)
    _box(desk,"DeskTop",Vector3(0,0.91,0),Vector3(1.86,0.08,0.72),timber)
    _hit(desk,Vector3(0,0.46,0),Vector3(1.86,0.92,0.72))
    for x in [-0.80,0.80]:
        for z in [-0.28,0.28]:
            _box(desk,"DeskLeg",Vector3(x,0.44,z),Vector3(0.07,0.88,0.07),timber)
    _box(desk,"DispatchBoard",Vector3(0,1.24,-0.20),Vector3(1.43,0.53,0.10),timber)
    _hit(desk,Vector3(0,1.24,-0.20),Vector3(1.43,0.53,0.10))
    _box(desk,"DispatchSheet",Vector3(0,1.24,-0.139),Vector3(1.32,0.45,0.012),paper)
    stock_label = _label(desk,"RECOVERY / TRADE",Vector3(0,1.24,-0.126),0.0016)
    _box(desk,"LedgerBook",Vector3(-0.55,0.973,0.13),Vector3(0.29,0.035,0.20),cloth)
    _box(desk,"LedgerPages",Vector3(-0.55,0.992,0.13),Vector3(0.27,0.008,0.18),paper)
    # Real fixtures outside the central walkable aisle.
    _box(self,"StorageLocker",Vector3(-2.49,0.92,-0.92),Vector3(0.68,1.84,1.56),steel,true)
    for z in [-1.29,-0.55]:
        _box(self,"LockerDoor",Vector3(-2.132,0.92,z),Vector3(0.035,1.68,0.68),steel)
        _box(self,"LockerHandle",Vector3(-2.09,1.01,z+0.20),Vector3(0.05,0.13,0.04),timber)
    # Open shelves, not an opaque solid box covering the unlocked equipment.
    var shelf := StaticBody3D.new()
    shelf.name = "SupplyShelf"
    shelf.position = Vector3(2.53,0,-0.8)
    shelf.collision_layer = 1
    shelf.collision_mask = 0
    add_child(shelf)
    _hit(shelf,Vector3(0,0.93,0),Vector3(0.60,1.86,1.80))
    _box(shelf,"ShelfBack",Vector3(0.28,0.93,0),Vector3(0.045,1.86,1.80),timber)
    for z in [-0.87,0.87]:
        _box(shelf,"ShelfSide",Vector3(0,0.93,z),Vector3(0.60,1.86,0.055),timber)
    for y in [0.30,0.83,1.34,1.85]:
        _box(shelf,"ShelfBoard",Vector3(0,y,0),Vector3(0.60,0.06,1.80),timber)
    _box(self,"FieldMedicalBox",Vector3(2.47,1.47,-0.87),Vector3(0.42,0.20,0.40),paper)
    _box(self,"Bench",Vector3(-2.47,0.23,1.16),Vector3(0.69,0.46,1.52),timber,true)
    harness = Node3D.new()
    harness.name = "UnlockedHarness"
    harness.position = Vector3(2.45,1.06,-1.17)
    add_child(harness)
    _box(harness,"HarnessBag",Vector3.ZERO,Vector3(0.30,0.36,0.38),cloth)
    for z in [-0.12,0.12]:
        _box(harness,"HarnessStrap",Vector3(-0.165,0,z),Vector3(0.035,0.36,0.047),steel)
    rations = Node3D.new()
    rations.name = "UnlockedRationKit"
    rations.position = Vector3(2.46,0.48,-0.55)
    add_child(rations)
    _box(rations,"RationCase",Vector3.ZERO,Vector3(0.36,0.24,0.50),cloth)
    _box(rations,"RationCaseLatch",Vector3(-0.19,0,0),Vector3(0.04,0.055,0.08),steel)
    harness.hide()
    rations.hide()

func _entrance_lamp() -> void:
    # Self-contained battery lamp on the pier beside the entrance sign.
    var lamp := Node3D.new()
    lamp.name = "EntranceLamp"
    lamp.position = Vector3(1.29,2.25,2.40)
    add_child(lamp)
    _box(lamp,"BatteryHousing",Vector3(0,0,0.035),Vector3(0.19,0.24,0.07),steel)
    _box(lamp,"RainHood",Vector3(0,0.08,0.12),Vector3(0.28,0.06,0.24),steel)
    var glass := _mat(Color(0.88,0.76,0.57))
    glass.emission_enabled = true
    glass.emission = Color(1.0,0.78,0.51)
    glass.emission_energy_multiplier = 0.12
    _box(lamp,"Lens",Vector3(0,0.02,0.14),Vector3(0.17,0.06,0.11),glass)
    var light := SpotLight3D.new()
    light.name = "ThresholdLight"
    light.position = Vector3(0,-0.025,0.14)
    lamp.add_child(light)
    light.look_at_from_position(light.global_position,to_global(Vector3(0.75,0,2.90)),Vector3.UP)
    light.light_color = glass.emission
    light.light_energy = 0.32
    light.spot_range = 2.4
    light.spot_angle = 42.0

func _ramp() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := stone.duplicate() as StandardMaterial3D
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(material)
    var length := 2.2
    for i in range(12):
        var a := float(i)/12.0
        var b := float(i+1)/12.0
        var points: Array[Vector3] = []
        for q in [Vector2(-1.18,a),Vector2(1.18,a),Vector2(-1.18,b),Vector2(1.18,b)]:
            var local := Vector3(q.x,0,2.40+length*q.y)
            var world := to_global(local)
            world.y = land.surface_height_at(world.x,world.z)+0.03
            local.y = lerpf(0.012,to_local(world).y,q.y)
            points.append(local)
        for j in [0,2,1,1,2,3]:
            st.set_normal(Vector3.UP)
            st.set_uv(Vector2(points[j].x,points[j].z))
            st.add_vertex(points[j])
    var mesh := st.commit()
    var visual := MeshInstance3D.new()
    visual.name = "ThresholdRamp"
    visual.mesh = mesh
    add_child(visual)
    var body := StaticBody3D.new()
    body.name = "RampCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    add_child(body)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape()
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)

func refresh(data: Dictionary) -> void:
    if stock_label==null:
        return
    stock_label.text = "RECOVERY / TRADE\n%d CREDITS" % int(data.get("credits",0))
    var upgrades: Dictionary = data.get("upgrades",{})
    harness.visible = bool(upgrades.get("field_harness",false))
    rations.visible = bool(upgrades.get("ration_kit",false))
