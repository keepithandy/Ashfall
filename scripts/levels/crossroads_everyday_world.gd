@tool
extends Node3D
## Recently abandoned everyday rural life. Low foliage is decorative.
## Sheds use real solid walls and an open entrance; preserve existing routes.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const ROOF = preload("res://assets/materials/rusty_corrugated_iron/albedo.jpg")
const SHEDS := [
    {"name":"GardenToolShelter","at":Vector2(-21.5,135.0),"yaw":PI*0.5},
    {"name":"WoodcuttersStore","at":Vector2(-23.0,99.5),"yaw":PI*0.5},
    {"name":"NorthernGardenStore","at":Vector2(22.0,-168.5),"yaw":-PI*0.5}
]
var land = PROFILE.new()
var sheds := 0
var hedges := 0
var leaf_patches := 0
var bicycles := 0
var bins := 0
var mesh_cache: Dictionary = {}
var timber: StandardMaterial3D
var roof: StandardMaterial3D
var iron: StandardMaterial3D
var rubber: StandardMaterial3D
var paint: StandardMaterial3D
var cement: StandardMaterial3D

static func blocks_planting(at: Vector2,margin: float=0.0) -> bool:
    for site in SHEDS:
        var center: Vector2 = site["at"]
        if absf(at.x-center.x)<2.35+margin and absf(at.y-center.y)<1.7+margin:
            return true
    return false

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _mat(tint: Color,roughness: float=0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.roughness = roughness
    m.metallic_specular = 0.12
    return m

func _ground(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false,angle: Vector3=Vector3.ZERO) -> void:
    var parent := root
    if solid:
        var body := StaticBody3D.new()
        body.name = label+"Collision"
        body.position = at
        body.rotation = angle
        body.collision_layer = 1
        body.collision_mask = 0
        root.add_child(body)
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        body.add_child(hit)
        parent = body
    var key := str(size)
    if not mesh_cache.has(key):
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh_cache[key] = mesh
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh_cache[key] as Mesh
    part.material_override = material
    if not solid:
        part.position = at
        part.rotation = angle
    parent.add_child(part)

func _tube(root: Node3D,label: String,a: Vector3,b: Vector3,radius: float,mat: Material) -> void:
    var mesh := CylinderMesh.new()
    mesh.height = a.distance_to(b)
    mesh.bottom_radius = radius
    mesh.top_radius = radius
    mesh.radial_segments = 10
    mesh.rings = 1
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.material_override = mat
    part.position = (a+b)*0.5
    part.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
    root.add_child(part)

func _shed(site: Dictionary) -> void:
    var at: Vector2 = site["at"]
    var root := Node3D.new()
    root.name = str(site["name"])
    var high := -INF
    var low := INF
    for x in [-1.7,0.0,1.7]:
        for z in [-1.35,0.0,1.35]:
            var h: float = land.surface_height_at(at.x+x,at.y+z)
            high = maxf(high,h)
            low = minf(low,h)
    root.position = Vector3(at.x,high+0.04,at.y)
    root.rotation.y = float(site["yaw"])
    add_child(root)
    var depth := maxf(0.12,high-low+0.12)
    _box(root,"GroundedSlab",Vector3(0,-depth*0.5,0),Vector3(2.7,depth,3.4),cement,true)
    _box(root,"RearWall",Vector3(0,1.10,-1.62),Vector3(2.7,2.20,0.16),timber,true)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(root,"SideWall",Vector3(s*1.27,1.10,0),Vector3(0.16,2.20,3.4),timber,true)
        _box(root,"DoorJamb",Vector3(s*1.04,1.10,1.62),Vector3(0.62,2.20,0.16),timber,true)
        for i in range(9):
            _box(root,"WallBatten",Vector3(s*1.366,1.07,-1.48+float(i)*0.36),Vector3(0.045,2.12,0.048),timber)
    _box(root,"DoorHeader",Vector3(0,2.10,1.62),Vector3(1.48,0.20,0.16),timber,true)
    root.set_meta("interior_size",Vector2(2.7,3.4))
    for side in [-1.0,1.0]:
        _box(root,"EaveClosure",Vector3(float(side)*1.27,2.23,0),Vector3(0.16,0.12,3.4),timber)
    _box(root,"FrontFascia",Vector3(0,2.24,1.68),Vector3(2.7,0.15,0.12),timber)
    _box(root,"LeanToRoof",Vector3(0,2.26,0),Vector3(3.02,0.12,3.80),roof,false,Vector3(-0.045,0,0))
    _box(root,"RearShelf",Vector3(0,0.78,-1.27),Vector3(2.28,0.09,0.43),timber,true)
    for x in [-1.0,1.0]:
        _box(root,"ShelfLeg",Vector3(x,0.37,-1.27),Vector3(0.075,0.74,0.075),timber)
    # Tools leaning against rear wall, not scattered in the entrance.
    for i in range(3):
        var x := -0.85+float(i)*0.32
        _tube(root,"ToolHandle",Vector3(x,0.09,-1.47),Vector3(x+0.10,1.64,-1.55),0.024,timber)
        _box(root,"ToolBlade",Vector3(x,0.14,-1.44),Vector3(0.16,0.22,0.035),iron)
    for i in range(2):
        _box(root,"ShelfBox",Vector3(0.42+float(i)*0.38,0.92,-1.29),Vector3(0.32,0.22,0.31),timber)
    sheds += 1

func _bike(root: Node3D,at: Vector2,yaw: float) -> void:
    var cycle := Node3D.new()
    cycle.name = "ParkedBicycle"
    cycle.position = _ground(at)+Vector3.UP*0.006
    cycle.rotation.y = yaw
    root.add_child(cycle)
    for z in [-0.57,0.57]:
        var wheel_at := Vector3(0,0.34,float(z))
        var tyre := TorusMesh.new()
        tyre.inner_radius = 0.295
        tyre.outer_radius = 0.34
        tyre.rings = 24
        tyre.ring_segments = 8
        var part := MeshInstance3D.new()
        part.name = "BicycleTyre"
        part.mesh = tyre
        part.material_override = rubber
        part.rotation.z = PI*0.5
        part.position = wheel_at
        cycle.add_child(part)
        for i in range(12):
            var a := float(i)*TAU/12.0
            _tube(cycle,"Spoke",wheel_at,wheel_at+Vector3(0,cos(a)*0.295,sin(a)*0.295),0.004,iron)
    var crank := Vector3(0,0.39,0)
    var seat := Vector3(0,0.87,-0.20)
    var head := Vector3(0,0.83,0.43)
    for pair in [[crank,seat],[seat,head],[head,crank],[seat,Vector3(0,0.34,-0.57)],[crank,Vector3(0,0.34,-0.57)],[head,Vector3(0,0.34,0.57)]]:
        _tube(cycle,"FrameTube",pair[0],pair[1],0.022,paint)
    _tube(cycle,"SeatPost",seat,seat+Vector3.UP*0.11,0.018,iron)
    _box(cycle,"Saddle",seat+Vector3.UP*0.12,Vector3(0.17,0.055,0.25),rubber)
    _tube(cycle,"Handlebar",head+Vector3.UP*0.14+Vector3.LEFT*0.29,head+Vector3.UP*0.14+Vector3.RIGHT*0.29,0.018,iron)
    _tube(cycle,"Stand",Vector3(0,0.40,-0.24),Vector3(-0.22,0.01,-0.30),0.012,iron)
    bicycles += 1

func _bin(root: Node3D,at: Vector2) -> void:
    var bin := Node3D.new()
    bin.name = "HouseholdWasteBin"
    bin.position = _ground(at)
    root.add_child(bin)
    _box(bin,"BinBody",Vector3(0,0.43,0),Vector3(0.48,0.83,0.47),paint)
    _box(bin,"HingedLid",Vector3(0,0.865,0),Vector3(0.52,0.065,0.51),paint)
    _tube(bin,"Handle",Vector3(-0.20,0.78,-0.26),Vector3(0.20,0.78,-0.26),0.025,iron)
    for x in [-0.24,0.24]:
        _tube(bin,"BinWheel",Vector3(x-0.035,0.075,-0.17),Vector3(x+0.035,0.075,-0.17),0.075,rubber)
    bins += 1

func _batch(root: Node3D,label: String,mesh: Mesh,placements: Array[Transform3D],distance: float) -> void:
    if placements.is_empty():
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = placements.size()
    for i in range(placements.size()):
        multi.set_instance_transform(i,placements[i])
    var visual := MultiMeshInstance3D.new()
    visual.name = label
    visual.multimesh = multi
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visual.visibility_range_end = distance
    root.add_child(visual)

func _leaf_litter() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := _mat(Color.WHITE)
    material.vertex_color_use_as_albedo = true
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(material)
    var random := RandomNumberGenerator.new()
    random.seed = 58272
    for i in range(22):
        var center := Vector3(random.randf_range(-0.42,0.42),random.randf_range(0.014,0.026),random.randf_range(-0.42,0.42))
        var a := random.randf_range(0.0,TAU)
        var axis := Vector3(cos(a),0,sin(a))
        var side := Vector3(-axis.z,0,axis.x)
        var length := random.randf_range(0.035,0.08)
        var tint := Color(0.28,0.23,0.13).lerp(Color(0.48,0.43,0.24),random.randf())
        for p in [center-axis*length,center+side*length*0.45,center+axis*length,center-axis*length,center+axis*length,center-side*length*0.45]:
            st.set_color(tint)
            st.set_normal(Vector3.UP)
            st.add_vertex(p)
    return st.commit()

func _yards() -> void:
    var bush := TREES.crown("shrub")
    var litter := _leaf_litter()
    var random := RandomNumberGenerator.new()
    random.seed = 48291
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var root := Node3D.new()
        root.name = str(site["name"])+"EverydayYard"
        add_child(root)
        var side := float(site["side"])
        var z: float = site["z"]
        var x: float = site["x"]
        var front: float = land.main_road_x(z)+side*(14.0+float(i%3)*0.6)
        var gate: Vector2 = land.door_approach(site)
        var shrub_transforms: Array[Transform3D] = []
        var litter_transforms: Array[Transform3D] = []
        for j in range(14):
            var dz := -11.2+float(j)*1.66
            var at := Vector2(front+side*1.1,z+dz)
            if absf(at.y-gate.y)<3.8 or blocks_planting(at,0.65) or SERVICES.blocks_planting(land,at):
                continue
            if j%4!=0:
                var scale_factor := random.randf_range(0.70,1.15)
                shrub_transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(-PI,PI)).scaled(Vector3.ONE*scale_factor),_ground(at)))
                hedges += 1
        for j in range(18):
            var at := Vector2(x+side*random.randf_range(9.8,15.0),z+random.randf_range(-10.0,10.0))
            if blocks_planting(at) or SERVICES.blocks_planting(land,at):
                continue
            litter_transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(-PI,PI)),_ground(at)))
            leaf_patches += 1
        _batch(root,"LivingHedgerow",bush,shrub_transforms,95.0)
        _batch(root,"OrchardLeafLitter",litter,litter_transforms,42.0)
        var at := Vector2(front+side*2.0,z-7.0)
        if i%3==1 and not blocks_planting(at,0.8) and not SERVICES.blocks_planting(land,at):
            _bike(root,at,PI*0.5)
        var bin_at := Vector2(front+side*0.8,gate.y-3.5)
        if i%2==0 and not blocks_planting(bin_at,0.5) and not SERVICES.blocks_planting(land,bin_at):
            _bin(root,bin_at)

func _build() -> void:
    if get_child_count()>0:
        return
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.70,0.66,0.55)
    roof = _mat(Color(0.74,0.74,0.68))
    roof.albedo_texture = ROOF
    iron = _mat(Color(0.30,0.32,0.29))
    rubber = _mat(Color(0.10,0.11,0.10))
    paint = _mat(Color(0.34,0.44,0.33))
    cement = _mat(Color(0.55,0.53,0.46))
    for site in SHEDS:
        _shed(site)
    _yards()
    print("CROSSROADS_EVERYDAY_WORLD: sheds=",sheds," hedges=",hedges," leaf_patches=",leaf_patches," bicycles=",bicycles," bins=",bins)
