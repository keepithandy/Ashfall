@tool
extends Node3D
## Permanent-purpose rural destinations. Existing houses, road geometry
## and terrain are not moved. All construction uses the retained materials.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const PLASTER = preload("res://assets/materials/rough_plaster_brick_02/albedo.jpg")
const ROOF = preload("res://assets/materials/rusty_corrugated_iron/albedo.jpg")
const SITES := [
    {"name":"VillageGeneralStore","center":Vector2(18,95),"size":Vector2(10,8),"yaw":-PI*0.5,"road_x":4.5,"opening":1.8},
    {"name":"AgriculturalDepot","center":Vector2(-66,65),"size":Vector2(12,10),"yaw":-PI*0.5,"road_x":-90.0,"opening":3.2},
    {"name":"MotorRepairWorkshop","center":Vector2(20,-20),"size":Vector2(12,10),"yaw":-PI*0.5,"road_x":5.5,"opening":3.6},
    {"name":"VillageUtilityStation","center":Vector2(18,-83),"size":Vector2(6,6),"yaw":-PI*0.5,"road_x":4.2,"opening":1.55},
    {"name":"FarmEquipmentShed","center":Vector2(-66,92),"size":Vector2(8,6),"yaw":-PI*0.5,"road_x":-90.0,"opening":2.8}
]
var land = PROFILE.new()
var buildings := 0
var entrances := 0
var shelving_units := 0
var stock_crates := 0
var trucks := 0
var repair_bays := 0
var utility_cabinets := 0
var equipment_racks := 0
var destination_dressings := 0
var shop_stock := 0
var sack_stacks := 0
var workshop_equipment := 0
var notice_boards := 0
var service_labels := 0
var agricultural_trailers := 0
var detailed_roofs := 0
var concrete: StandardMaterial3D
var plaster: StandardMaterial3D
var timber: StandardMaterial3D
var dark: StandardMaterial3D
var steel: StandardMaterial3D
var roof: StandardMaterial3D
var glass: StandardMaterial3D
var paint: StandardMaterial3D
var paper: StandardMaterial3D
var gravel: StandardMaterial3D
var meshes: Dictionary = {}

static func blocks_planting(at: Vector2,margin: float=0.0) -> bool:
    for site in SITES:
        var center: Vector2 = site["center"]
        var size: Vector2 = site["size"]
        var min_x := minf(center.x-size.y*0.5,float(site["road_x"]))
        var max_x := center.x+size.y*0.5
        if at.x>=min_x-1.0-margin and at.x<=max_x+1.5+margin and absf(at.y-center.y)<size.x*0.5+1.3+margin:
            return true
        if str(site["name"])=="VillageUtilityStation" and absf(at.x-center.x)<6.3+margin and absf(at.y-center.y)<6.7+margin:
            return true
        if str(site["name"])=="AgriculturalDepot" and absf(at.x-center.x)<3.5+margin and absf(at.y-(center.y+9.0))<3.1+margin:
            return true
    return false

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _mat(color: Color,roughness: float=0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _build() -> void:
    if has_node("VillageGeneralStore"):
        return
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    concrete.albedo_color = Color(0.82,0.78,0.69)
    plaster = _mat(Color(0.79,0.76,0.63))
    plaster.albedo_texture = PLASTER
    plaster.uv1_triplanar = true
    plaster.uv1_scale = Vector3.ONE*0.45
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.74,0.65,0.51)
    dark = WOOD.duplicate() as StandardMaterial3D
    dark.albedo_color = Color(0.47,0.39,0.29)
    steel = _mat(Color(0.28,0.33,0.30),0.65)
    steel.metallic = 0.45
    roof = _mat(Color(0.70,0.71,0.65),0.78)
    roof.albedo_texture = ROOF
    roof.uv1_scale = Vector3(4,2,1)
    roof.cull_mode = BaseMaterial3D.CULL_DISABLED
    glass = _mat(Color(0.68,0.78,0.77,0.27),0.18)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    paint = _mat(Color(0.39,0.49,0.40))
    paper = _mat(Color(0.70,0.57,0.39))
    gravel = _mat(Color(0.68,0.61,0.50))
    gravel.albedo_texture = preload("res://assets/materials/forest_ground_05/albedo.jpg")
    gravel.cull_mode = BaseMaterial3D.CULL_DISABLED
    for site in SITES:
        _destination(site)
    print("CROSSROADS_DESTINATIONS: buildings=",buildings," entrances=",entrances," shelves=",shelving_units," crates=",stock_crates," trucks=",trucks," repair_bays=",repair_bays," utility_cabinets=",utility_cabinets," equipment_racks=",equipment_racks)

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false,turn: Vector3=Vector3.ZERO) -> Node3D:
    # Allocate exactly one parent; unattached nodes are not RefCounted.
    var group: Node3D
    if solid:
        var body := StaticBody3D.new()
        body.collision_layer = 1
        body.collision_mask = 0
        group = body
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        group.add_child(hit)
    else:
        group = Node3D.new()
    group.name = label
    group.position = at
    group.rotation = turn
    parent.add_child(group)
    var key := str(size)
    if not meshes.has(key):
        var mesh := BoxMesh.new()
        mesh.size = size
        meshes[key] = mesh
    var visual := MeshInstance3D.new()
    visual.mesh = meshes[key] as Mesh
    visual.material_override = material
    group.add_child(visual)
    return group

func _ground(at: Vector2) -> float:
    return land.surface_height_at(at.x,at.y)

func _destination(site: Dictionary) -> void:
    var center: Vector2 = site["center"]
    var size: Vector2 = site["size"]
    var half := size*0.5
    var opening: float = site["opening"]
    var purpose := str(site["name"])
    var store := purpose=="VillageGeneralStore"
    var workshop := purpose=="MotorRepairWorkshop"
    var utility := purpose=="VillageUtilityStation"
    # Sample the complete rotated footprint. A continuous foundation bridges
    # the existing grade without flattening or burying neighboring roads.
    var highest := -INF
    var lowest := INF
    for ix in range(7):
        for iz in range(7):
            var p := center+Vector2(lerpf(-half.y,half.y,float(ix)/6.0),lerpf(-half.x,half.x,float(iz)/6.0))
            var h := _ground(p)
            highest = maxf(highest,h)
            lowest = minf(lowest,h)
    var root := Node3D.new()
    root.name = str(site["name"])
    root.position = Vector3(center.x,highest+0.08,center.y)
    root.rotation.y = float(site["yaw"])
    root.set_meta("interior_size",size)
    root.set_meta("entry_edge",half.y)
    root.set_meta("entry_opening",opening)
    add_child(root)
    var foundation := maxf(0.35,highest-lowest+0.28)
    _box(root,"ContinuousFoundation",Vector3(0,-foundation*0.5,0),Vector3(size.x,foundation,size.y),concrete,true)
    var height := 3.25 if store else (2.95 if utility else (3.30 if purpose=="FarmEquipmentShed" else 3.8))
    var skin: Material = plaster if store or workshop or utility else timber
    for side in [-1.0,1.0]:
        _box(root,"SideWall",Vector3(float(side)*(half.x-0.12),height*0.5,0),Vector3(0.24,height,size.y),skin,true)
    _box(root,"RearWall",Vector3(0,height*0.5,-half.y+0.12),Vector3(size.x-0.48,height,0.24),skin,true)
    var entry_height := 2.24 if store or utility else 3.10
    var front := half.y-0.12
    var segment := half.x-opening*0.5-0.24
    for side in [-1.0,1.0]:
        var center_x := float(side)*(opening*0.5+segment*0.5)
        if store:
            # Actual framed display windows in the storefront masonry.
            _box(root,"WindowSillWall",Vector3(center_x,0.47,front),Vector3(segment,0.94,0.24),skin,true)
            _box(root,"WindowHeadWall",Vector3(center_x,2.78,front),Vector3(segment,height-2.31,0.24),skin,true)
            for edge in [-1.0,1.0]:
                _box(root,"MasonryJamb",Vector3(center_x+float(edge)*(segment*0.5-0.19),1.625,front),Vector3(0.38,1.37,0.24),skin,true)
            var glazing_width := segment-0.76
            _box(root,"ShopWindow",Vector3(center_x,1.625,front),Vector3(glazing_width,1.37,0.07),glass,true)
            for edge in [-1.0,1.0]:
                _box(root,"WindowFrame",Vector3(center_x+float(edge)*(glazing_width*0.5),1.625,front+0.13),Vector3(0.07,1.42,0.08),dark)
            for y in [0.95,1.63,2.31]:
                _box(root,"WindowRail",Vector3(center_x,float(y),front+0.13),Vector3(glazing_width,0.065,0.08),dark)
            _box(root,"WindowMullion",Vector3(center_x,1.625,front+0.13),Vector3(0.055,1.37,0.08),dark)
            _box(root,"ProjectingSill",Vector3(center_x,0.92,front+0.12),Vector3(segment-0.50,0.075,0.38),concrete)
        else:
            _box(root,"FrontWall",Vector3(center_x,height*0.5,front),Vector3(segment,height,0.24),skin,true)
            for i in range(6):
                _box(root,"VerticalBatten",Vector3(center_x-segment*0.42+float(i)*segment*0.168,height*0.5,front+0.14),Vector3(0.07,height,0.055),dark)
    _box(root,"EntryLintel",Vector3(0,(height+entry_height)*0.5,front),Vector3(opening,height-entry_height,0.24),skin,true)
    for side in [-1.0,1.0]:
        _box(root,"DoorJamb",Vector3(float(side)*(opening*0.5+0.045),entry_height*0.5,front+0.13),Vector3(0.09,entry_height,0.12),dark)
    _roof(root,size,height,purpose)
    _architectural_finish(root,half,height,purpose)
    _approach(root,site)
    match purpose:
        "VillageGeneralStore": _shop(root,half)
        "AgriculturalDepot": _depot(root,half)
        "MotorRepairWorkshop": _workshop(root,half)
        "VillageUtilityStation": _utility(root,half)
        "FarmEquipmentShed": _shed(root,half)
    _dress_destination(root,half,purpose)
    buildings += 1
    entrances += 1

func _roof(root: Node3D,size: Vector2,height: float,purpose: String) -> void:
    var half := size*0.5
    var rise := 1.24
    match purpose:
        "VillageGeneralStore": rise = 1.15
        "AgriculturalDepot": rise = 1.65
        "MotorRepairWorkshop": rise = 0.82
        "VillageUtilityStation": rise = 0.72
        "FarmEquipmentShed": rise = 1.35
    var run := half.x+0.30
    var angle := atan2(rise,run)
    var length := Vector2(run,rise).length()
    for side in [-1.0,1.0]:
        _box(root,"RoofDeck",Vector3(float(side)*run*0.5,height+rise*0.5-0.065,0),Vector3(length,0.10,size.y+0.65),dark,true,Vector3(0,0,-float(side)*angle))
        # Profiled metal skin: wave runs from ridge to eave; the repeated
        # cross-section is a continuous mesh with physical deck beneath.
        var sheet := SurfaceTool.new()
        sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
        sheet.set_material(roof)
        var steps := ceili((size.y+0.65)/0.105)*8
        for i in range(steps):
            for index in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
                var along := float(index.y)
                var cross_z := -(size.y+0.65)*0.5+float(index.x)*(size.y+0.65)/float(steps)
                var wave := 0.017*cos(cross_z*TAU/0.105)
                sheet.set_uv(Vector2(along*length*0.55,cross_z*0.55))
                sheet.add_vertex(Vector3(float(side)*run*along,height+rise*(1.0-along)+0.025+wave,cross_z))
        sheet.generate_normals()
        var visual := MeshInstance3D.new()
        visual.name = "ContinuousCorrugatedRoof"
        visual.mesh = sheet.commit()
        root.add_child(visual)
        detailed_roofs += 1
        _box(root,"EaveFascia",Vector3(float(side)*run,height,0),Vector3(0.13,0.17,size.y+0.65),dark)
    _box(root,"RidgeCap",Vector3(0,height+rise+0.07,0),Vector3(0.24,0.10,size.y+0.65),steel)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var gable_material := (timber if purpose in ["AgriculturalDepot","FarmEquipmentShed"] else plaster).duplicate() as StandardMaterial3D
    gable_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(gable_material)
    for side in [-1.0,1.0]:
        var face_z := float(side)*half.y
        var gable_eave := height+rise*(1.0-half.x/run)
        var a := Vector3(-half.x,gable_eave,face_z)
        var b := Vector3(half.x,gable_eave,face_z)
        var peak := Vector3(0,height+rise,face_z)
        var bottom_left := Vector3(-half.x,height,face_z)
        var bottom_right := Vector3(half.x,height,face_z)
        for p in ([a,peak,b,bottom_left,a,bottom_right,a,b,bottom_right] if float(side)>0.0 else [a,b,peak,bottom_left,bottom_right,a,a,bottom_right,b]):
            st.set_uv(Vector2(p.x*0.3,p.y*0.3))
            st.add_vertex(p)
    st.generate_normals()
    var gable := MeshInstance3D.new()
    gable.name = "ClosedGableEnds"
    gable.mesh = st.commit()
    root.add_child(gable)
    # Ceiling joists are visible inside, with a clear central walking zone.
    for i in range(4):
        _box(root,"CeilingTie",Vector3(0,height-0.13,-half.y+0.7+float(i)*(size.y-1.4)/3.0),Vector3(size.x-0.25,0.19,0.16),dark)

func _approach(root: Node3D,site: Dictionary) -> void:
    var size: Vector2 = site["size"]
    var edge := size.y*0.5
    var width: float = float(site["opening"])+0.28
    var ramp_length := 3.5
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(concrete)
    var points: Array[Vector3] = []
    for row in [0,1]:
        for side in [-1.0,1.0]:
            var p := Vector3(float(side)*width*0.5,0.01,edge-0.05+float(row)*ramp_length)
            if row==1:
                var world_point := root.to_global(p)
                world_point.y = _ground(Vector2(world_point.x,world_point.z))+0.025
                p = root.to_local(world_point)
            points.append(p)
    for index in [0,1,2,1,3,2]:
        var p := points[index]
        st.set_uv(Vector2(p.x,p.z))
        st.add_vertex(p)
    st.generate_normals()
    var mesh := st.commit()
    var body := StaticBody3D.new()
    body.name = "EntranceRamp"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    body.add_child(visual)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
    # Ground-following gravel apron joins the ramp to the existing road edge.
    var approach := SurfaceTool.new()
    approach.begin(Mesh.PRIMITIVE_TRIANGLES)
    approach.set_material(gravel)
    var center: Vector2 = site["center"]
    var start_x := center.x-edge-ramp_length+0.05
    var finish_x: float = site["road_x"]
    var segments := maxi(1,ceili(absf(start_x-finish_x)))
    for i in range(segments):
        for uv in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
            var x := lerpf(start_x,finish_x,float(uv.x)/float(segments))
            var z := center.y+(float(uv.y)-0.5)*width
            var p := root.to_local(Vector3(x,_ground(Vector2(x,z))+0.04,z))
            approach.set_uv(Vector2(x,z)*0.55)
            approach.set_normal(Vector3.UP)
            approach.add_vertex(p)
    var apron := MeshInstance3D.new()
    apron.name = "RoadsideGravelApproach"
    apron.mesh = approach.commit()
    root.add_child(apron)

func _label(root: Node3D,words: String,at: Vector3,pixel: float) -> void:
    var sign := Label3D.new()
    sign.text = words
    sign.font_size = 64
    sign.pixel_size = pixel
    sign.outline_size = 0
    sign.modulate = Color(0.20,0.25,0.19)
    sign.position = at
    root.add_child(sign)

func _shelf(root: Node3D,at: Vector3,wide: float) -> void:
    var rack := Node3D.new()
    rack.name = "StockShelf"
    rack.position = at
    root.add_child(rack)
    for x in [-wide*0.5+0.035,wide*0.5-0.035]:
        for z in [-0.22,0.22]:
            _box(rack,"SteelUpright",Vector3(x,0.98,z),Vector3(0.055,1.96,0.055),steel)
    for y in [0.17,0.69,1.21,1.73]:
        _box(rack,"TimberShelf",Vector3(0,float(y),0),Vector3(wide,0.045,0.50),timber,true)
        _box(rack,"FrontShelfEdge",Vector3(0,float(y),0.255),Vector3(wide,0.075,0.03),steel)
    _box(rack,"RearCrossRail",Vector3(0,1.92,-0.23),Vector3(wide,0.06,0.05),steel)
    shelving_units += 1

func _crate(root: Node3D,at: Vector3,size: Vector3,solid: bool=false) -> void:
    var crate := Node3D.new()
    crate.name = "SlattedProduceCrate"
    crate.position = at
    root.add_child(crate)
    _box(crate,"CrateBase",Vector3(0,0.025,0),Vector3(size.x,0.05,size.z),timber,solid)
    for side in [-1.0,1.0]:
        for i in range(3):
            var y := (float(i)+0.5)*size.y/3.0
            _box(crate,"LongSlat",Vector3(0,y,float(side)*(size.z*0.5-0.02)),Vector3(size.x,size.y/3.0-0.008,0.035),timber)
            _box(crate,"EndSlat",Vector3(float(side)*(size.x*0.5-0.02),y,0),Vector3(0.035,size.y/3.0-0.008,size.z-0.07),dark)
        for z in [-size.z*0.5+0.035,size.z*0.5-0.035]:
            _box(crate,"CornerCleat",Vector3(float(side)*(size.x*0.5-0.045),size.y*0.5,z),Vector3(0.05,size.y,0.05),dark)
    if solid:
        # The conservative outer envelope prevents entering stacked crates.
        var body := StaticBody3D.new()
        body.collision_layer = 1
        body.collision_mask = 0
        crate.add_child(body)
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        hit.position.y = size.y*0.5
        body.add_child(hit)
    stock_crates += 1

func _shop(root: Node3D,half: Vector2) -> void:
    _box(root,"ShopSignBacking",Vector3(0,2.90,half.y+0.035),Vector3(3.95,0.46,0.09),paint)
    _box(root,"ShopSignFace",Vector3(0,2.90,half.y+0.088),Vector3(3.77,0.34,0.025),paper)
    _label(root,"GENERAL STORE",Vector3(0,2.90,half.y+0.105),0.0045)
    # Counter against the left wall; the central aisle stays over 2m wide.
    _box(root,"CounterCabinet",Vector3(-3.58,0.50,0.52),Vector3(1.04,1.0,2.50),dark,true)
    _box(root,"CounterTop",Vector3(-3.58,1.03,0.52),Vector3(1.16,0.065,2.65),timber)
    for i in range(3):
        _box(root,"CounterPanel",Vector3(-3.04,0.50,-0.30+float(i)*0.80),Vector3(0.04,0.73,0.72),timber)
    for x in [-3.12,0.0,3.12]:
        _shelf(root,Vector3(x,0,-half.y+0.50),2.35)
        for i in range(2):
            _crate(root,Vector3(x-0.59+float(i)*1.18,0.20,-half.y+0.50),Vector3(0.47,0.22,0.35))
    # A small packing table and a few closed paperboard cartons.
    _box(root,"PackingTable",Vector3(3.70,0.44,1.25),Vector3(1.05,0.88,1.85),timber,true)
    for i in range(3):
        _box(root,"CardboardCarton",Vector3(3.70,0.995,0.72+float(i)*0.50),Vector3(0.38,0.23,0.37),paper)
        _box(root,"PackingTape",Vector3(3.70,1.113,0.72+float(i)*0.50),Vector3(0.07,0.004,0.37),dark)

func _depot(root: Node3D,half: Vector2) -> void:
    _box(root,"DepotSign",Vector3(0,3.48,half.y+0.04),Vector3(3.80,0.40,0.08),paper)
    _label(root,"FARM SUPPLIES",Vector3(0,3.48,half.y+0.088),0.0045)
    for side in [-1.0,1.0]:
        var x := float(side)*4.10
        _shelf(root,Vector3(x,0,-half.y+0.65),2.65)
        for row in range(2):
            for col in range(2):
                _crate(root,Vector3(x+float(col)*0.80-0.40,float(row)*0.42,-0.85),Vector3(0.76,0.42,0.66),true)
    # Unpowered workbench and industrial timber pallets.
    _box(root,"RepairBenchTop",Vector3(-4.35,0.92,2.15),Vector3(1.35,0.10,2.15),timber,true)
    for x in [-4.90,-3.80]:
        for z in [1.30,3.00]:
            _box(root,"WorkbenchLeg",Vector3(x,0.435,z),Vector3(0.10,0.87,0.10),dark,true)
    for i in range(2):
        var z := 1.2+float(i)*1.45
        for x in [3.35,3.80,4.25]:
            _box(root,"PalletBearer",Vector3(x,0.05,z),Vector3(0.10,0.10,1.20),dark,true)
        for j in range(6):
            _box(root,"PalletDeckBoard",Vector3(3.80,0.135,z-0.50+float(j)*0.20),Vector3(1.05,0.07,0.18),timber,true)

# Additional permanent destinations: workshop, distribution building and
# agricultural equipment store. Each has a separate visual language.
func _tube(root: Node3D,label: String,a: Vector3,b: Vector3,r0: float,r1: float,mat: Material,segments: int=16) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.height = a.distance_to(b)
    mesh.bottom_radius = r0
    mesh.top_radius = r1
    mesh.radial_segments = segments
    mesh.rings = 1
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.material_override = mat
    part.position = (a+b)*0.5
    part.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
    root.add_child(part)
    return part

func _collision_envelope(root: Node3D,at: Vector3,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = "SolidEnvelope"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position = at
    body.add_child(hit)

func _mesh_faces(root: Node3D,label: String,faces: Array,mat: Material) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mat)
    for quad in faces:
        for index in [0,1,2,0,2,3]:
            var point: Vector3 = quad[index]
            st.set_uv(Vector2(point.x+point.z,point.y))
            st.add_vertex(point)
    st.generate_normals()
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = st.commit()
    root.add_child(visual)

func _section_shell(root: Node3D,label: String,sections: Array,mat: Material) -> void:
    # Eight-sided transverse sections create chamfered sheet-metal corners.
    # Varying width and elevation produces a tapered nose, not a cube car.
    var rings: Array = []
    for section in sections:
        var z: float = section[0]
        var w: float = section[1]
        var low: float = section[2]
        var high: float = section[3]
        var bevel: float = section[4]
        rings.append([Vector3(-w+bevel,low,z),Vector3(w-bevel,low,z),Vector3(w,low+bevel,z),Vector3(w,high-bevel,z),Vector3(w-bevel,high,z),Vector3(-w+bevel,high,z),Vector3(-w,high-bevel,z),Vector3(-w,low+bevel,z)])
    var faces: Array = []
    for i in range(rings.size()-1):
        for j in range(8):
            var k := (j+1)%8
            faces.append([rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k]])
    # Double-sided material avoids missing panels while the mesh is reviewed.
    var coat := mat.duplicate() as StandardMaterial3D
    coat.cull_mode = BaseMaterial3D.CULL_DISABLED
    _mesh_faces(root,label,faces,coat)
    for index in [0,rings.size()-1]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(coat)
        var ring: Array = rings[index]
        var center: Vector3 = (ring[0]+ring[4])*0.5
        for j in range(8):
            var k := (j+1)%8
            for vertex in [center,ring[j],ring[k]]:
                st.add_vertex(vertex)
        st.generate_normals()
        var cap := MeshInstance3D.new()
        cap.name = label+"EndPanel"
        cap.mesh = st.commit()
        root.add_child(cap)

func _tyre(root: Node3D,at: Vector3,rubber: Material) -> void:
    var tire := TorusMesh.new()
    tire.inner_radius = 0.205
    tire.outer_radius = 0.38
    tire.rings = 36
    tire.ring_segments = 14
    var visual := MeshInstance3D.new()
    visual.name = "PneumaticTyre"
    visual.mesh = tire
    visual.material_override = rubber
    visual.rotation.z = PI*0.5
    visual.position = at
    root.add_child(visual)
    _tube(root,"PressedSteelRim",at-Vector3.RIGHT*0.105,at+Vector3.RIGHT*0.105,0.212,0.212,steel,32)
    var outward := 1.0 if at.x>0.0 else -1.0
    var face := at+Vector3.RIGHT*outward*0.112
    _tube(root,"HubCap",face,face+Vector3.RIGHT*outward*0.038,0.104,0.104,steel,24)
    for i in range(5):
        var a := float(i)*TAU/5.0
        var p := face+Vector3(0,cos(a)*0.125,sin(a)*0.125)
        _tube(root,"WheelLug",p,p+Vector3.RIGHT*outward*0.022,0.018,0.018,dark,6)

func _truck(parent: Node3D,at: Vector3) -> void:
    var truck := Node3D.new()
    truck.name = "ParkedFlatbedUtilityTruck"
    truck.position = at
    parent.add_child(truck)
    var body_paint := _mat(Color(0.36,0.43,0.39),0.54)
    body_paint.metallic = 0.27
    var tyre_mat := _mat(Color(0.105,0.108,0.100),0.95)
    var window_mat := _mat(Color(0.20,0.29,0.30),0.22)
    window_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var lamp := _mat(Color(0.79,0.77,0.62),0.28)
    var rear_lamp := _mat(Color(0.40,0.11,0.07),0.44)
    _box(truck,"ChassisRails",Vector3(0,0.47,-0.15),Vector3(1.12,0.17,4.20),steel)
    for axle in [-1.48,1.27]:
        _tube(truck,"Axle",Vector3(-0.95,0.38,axle),Vector3(0.95,0.38,axle),0.075,0.075,steel)
        for side in [-1.0,1.0]:
            _tyre(truck,Vector3(float(side)*0.89,0.38,axle),tyre_mat)
    _section_shell(truck,"StampedCabAndBonnet",[
        [-0.72,0.79,0.77,1.22,0.075],
        [-0.60,0.86,0.77,1.31,0.075],
        [0.48,0.86,0.77,1.31,0.075],
        [0.72,0.84,0.77,1.21,0.08],
        [1.65,0.79,0.77,1.14,0.08],
        [1.87,0.69,0.77,1.04,0.07]
    ],body_paint)
    # Tapered upper cab with a raked windscreen, side glazing and solid pillars.
    var lower_back := -0.61
    var lower_front := 0.67
    var upper_back := -0.52
    var upper_front := 0.33
    var lower_width := 0.79
    var upper_width := 0.67
    var base_y := 1.27
    var top_y := 1.93
    var bl := Vector3(-lower_width,base_y,lower_back)
    var br := Vector3(lower_width,base_y,lower_back)
    var fl := Vector3(-lower_width,base_y,lower_front)
    var fr := Vector3(lower_width,base_y,lower_front)
    var tbl := Vector3(-upper_width,top_y,upper_back)
    var tbr := Vector3(upper_width,top_y,upper_back)
    var tfl := Vector3(-upper_width,top_y,upper_front)
    var tfr := Vector3(upper_width,top_y,upper_front)
    _mesh_faces(truck,"GlazedCab",[[fl,fr,tfr,tfl],[bl,fl,tfl,tbl],[fr,br,tbr,tfr],[br,bl,tbl,tbr]],window_mat)
    _section_shell(truck,"PressedCabRoof",[[-0.60,0.66,1.91,1.99,0.035],[-0.50,0.72,1.91,2.045,0.045],[0.29,0.72,1.91,2.045,0.045],[0.41,0.65,1.91,1.99,0.035]],body_paint)
    for pair in [[bl,tbl],[br,tbr],[fl,tfl],[fr,tfr],[bl,br],[fl,fr],[bl,fl],[br,fr],[tbl,tbr],[tfl,tfr],[tbl,tfl],[tbr,tfr]]:
        _tube(truck,"WindowSeal",pair[0],pair[1],0.034,0.034,body_paint,10)
    _tube(truck,"WindscreenDivider",(fl+fr)*0.5,(tfl+tfr)*0.5,0.019,0.019,body_paint,10)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(truck,"DoorHandle",Vector3(s*0.867,1.19,-0.18),Vector3(0.025,0.035,0.15),steel)
        _box(truck,"DoorSillStep",Vector3(s*0.91,0.62,0.04),Vector3(0.23,0.065,0.70),steel)
        _tube(truck,"MirrorArm",Vector3(s*0.84,1.36,0.54),Vector3(s*1.02,1.42,0.58),0.015,0.015,steel)
        _box(truck,"MirrorHousing",Vector3(s*1.02,1.48,0.58),Vector3(0.13,0.20,0.055),steel)
        _tube(truck,"Headlamp",Vector3(s*0.52,0.97,1.86),Vector3(s*0.52,0.97,1.905),0.115,0.115,lamp,24)
        _box(truck,"RearLamp",Vector3(s*0.74,0.79,-2.29),Vector3(0.19,0.10,0.045),rear_lamp)
    _box(truck,"GrilleRecess",Vector3(0,0.97,1.886),Vector3(0.67,0.21,0.025),tyre_mat)
    for i in range(7):
        _box(truck,"RadiatorSlat",Vector3(-0.28+float(i)*0.093,0.97,1.906),Vector3(0.035,0.18,0.026),steel)
    _box(truck,"FrontBumper",Vector3(0,0.66,1.95),Vector3(1.56,0.14,0.16),steel)
    _box(truck,"RearBumper",Vector3(0,0.59,-2.30),Vector3(1.65,0.12,0.13),steel)
    # An open plank bed: individual boards, pressed rails and stake pockets.
    for i in range(8):
        _box(truck,"CargoBedPlank",Vector3(-0.74+float(i)*0.211,0.85,-1.49),Vector3(0.205,0.085,1.58),timber)
    for side in [-1.0,1.0]:
        for z in [-2.24,-1.49,-0.74]:
            _box(truck,"BedStake",Vector3(float(side)*0.84,1.06,z),Vector3(0.065,0.44,0.065),steel)
        for y in [0.97,1.16]:
            _box(truck,"BedSideSlat",Vector3(float(side)*0.84,float(y),-1.49),Vector3(0.045,0.155,1.61),timber)
    for y in [0.97,1.16]:
        _box(truck,"TailgateSlat",Vector3(0,float(y),-2.28),Vector3(1.69,0.15,0.045),timber)
    _collision_envelope(truck,Vector3(0,1.0,-0.12),Vector3(2.10,2.0,4.35))
    trucks += 1

func _workshop(root: Node3D,half: Vector2) -> void:
    _box(root,"WorkshopSignBoard",Vector3(0,3.48,half.y+0.045),Vector3(4.2,0.43,0.09),paper)
    _label(root,"MOTOR REPAIRS",Vector3(0,3.48,half.y+0.105),0.0047)
    # Open bay door track, concrete apron, tool wall, work area, parked vehicle.
    for side in [-1.0,1.0]:
        _box(root,"RollerDoorGuide",Vector3(float(side)*1.84,1.56,half.y+0.09),Vector3(0.10,3.12,0.11),steel)
    _box(root,"RollerDoorHousing",Vector3(0,3.20,half.y+0.10),Vector3(3.82,0.25,0.30),steel)
    _truck(root,Vector3(2.93,0,-0.42))
    _box(root,"HeavyBenchTop",Vector3(-4.35,0.95,-2.0),Vector3(1.5,0.12,3.3),timber,true)
    for x in [-4.98,-3.72]:
        for z in [-3.42,-0.58]:
            _box(root,"BenchLeg",Vector3(x,0.445,z),Vector3(0.10,0.89,0.10),steel,true)
    _shelf(root,Vector3(-2.9,0,-half.y+0.55),2.6)
    for i in range(3):
        _crate(root,Vector3(-3.65+float(i)*0.75,0.20,-half.y+0.55),Vector3(0.62,0.23,0.39))
    var cabinet := _box(root,"MechanicToolCabinet",Vector3(-4.4,0.55,1.3),Vector3(0.76,1.1,1.1),steel,true)
    for i in range(5):
        _box(cabinet,"DrawerFace",Vector3(0.40,-0.42+float(i)*0.20,0),Vector3(0.035,0.17,0.98),paint)
        _box(cabinet,"DrawerHandle",Vector3(0.43,-0.42+float(i)*0.20,0),Vector3(0.035,0.035,0.50),steel)
    _box(root,"BenchViseBase",Vector3(-4.35,1.035,-1.22),Vector3(0.28,0.065,0.28),steel)
    _box(root,"ViseBody",Vector3(-4.35,1.15,-1.22),Vector3(0.32,0.18,0.19),steel)
    for x in [-4.47,-4.22]:
        _box(root,"ViseJaw",Vector3(x,1.27,-1.22),Vector3(0.09,0.075,0.25),steel)
    _tube(root,"ViseScrew",Vector3(-4.53,1.16,-1.22),Vector3(-4.06,1.16,-1.22),0.025,0.025,steel)
    _tube(root,"ViseHandle",Vector3(-4.07,1.05,-1.22),Vector3(-4.07,1.31,-1.22),0.013,0.013,steel)
    repair_bays += 1

func _utility(root: Node3D,half: Vector2) -> void:
    _box(root,"UtilitySign",Vector3(0,2.62,half.y+0.05),Vector3(2.65,0.30,0.05),paper)
    _label(root,"VILLAGE UTILITIES",Vector3(0,2.62,half.y+0.083),0.0028)
    # Static scenery; no live electrical simulation or interactive switchgear.
    for i in range(3):
        var x := -1.88+float(i)*1.88
        var cabinet := _box(root,"SwitchgearCabinet",Vector3(x,0.98,-half.y+0.54),Vector3(1.18,1.96,0.80),paint,true)
        _box(cabinet,"RecessedDoor",Vector3(0,0,0.414),Vector3(1.06,1.80,0.055),steel)
        _box(cabinet,"InspectionPlate",Vector3(0,0.55,0.447),Vector3(0.30,0.17,0.015),paper)
        for j in range(6):
            _box(cabinet,"VentLouvre",Vector3(0,-0.67+float(j)*0.075,0.447),Vector3(0.76,0.028,0.02),dark)
        _box(cabinet,"DoorLatch",Vector3(0.42,0.02,0.46),Vector3(0.035,0.17,0.055),steel)
        _tube(root,"CableConduit",Vector3(x,1.96,-half.y+0.42),Vector3(x,2.72,-half.y+0.42),0.035,0.035,steel)
        utility_cabinets += 1
    # Low rail enclosure around the sides and back. Each post samples terrain
    # independently; the front gravel walkway and doorway remain unobstructed.
    for side in [-1.0,1.0]:
        for i in range(5):
            var local := Vector3(float(side)*5.0,0,-5.0+float(i)*2.0)
            var world := root.to_global(local)
            world.y = _ground(Vector2(world.x,world.z))
            var foot := root.to_local(world)
            _tube(root,"FencePost",foot,foot+Vector3.UP*1.70,0.045,0.045,steel)
            _collision_envelope(root,foot+Vector3.UP*0.85,Vector3(0.10,1.70,0.10))
            if i<4:
                var next_local := local+Vector3(0,0,2.0)
                var next_world := root.to_global(next_local)
                next_world.y = _ground(Vector2(next_world.x,next_world.z))
                var next_foot := root.to_local(next_world)
                for y in [0.24,1.58]:
                    _tube(root,"FenceRail",foot+Vector3.UP*float(y),next_foot+Vector3.UP*float(y),0.022,0.022,steel)
                for j in range(1,8):
                    var p := foot.lerp(next_foot,float(j)/8.0)
                    _tube(root,"FencePicket",p+Vector3.UP*0.20,p+Vector3.UP*1.61,0.010,0.010,steel,8)
                _collision_envelope(root,(foot+next_foot)*0.5+Vector3.UP*0.90,Vector3(0.07,1.7,2.0))

    # Close the rear of the utility enclosure with grade-following panels.
    for panel in range(5):
        var left := Vector3(-5.0+float(panel)*2.0,0,-5.0)
        var right := left+Vector3.RIGHT*2.0
        var world_left := root.to_global(left)
        var world_right := root.to_global(right)
        world_left.y = _ground(Vector2(world_left.x,world_left.z))
        world_right.y = _ground(Vector2(world_right.x,world_right.z))
        var start := root.to_local(world_left)
        var finish := root.to_local(world_right)
        for rail_y in [0.24,1.58]:
            _tube(root,"RearFenceRail",start+Vector3.UP*float(rail_y),finish+Vector3.UP*float(rail_y),0.022,0.022,steel)
        for picket in range(1,8):
            var p := start.lerp(finish,float(picket)/8.0)
            _tube(root,"RearFencePicket",p+Vector3.UP*0.20,p+Vector3.UP*1.61,0.010,0.010,steel,8)
        if panel>0:
            _tube(root,"RearFencePost",start,start+Vector3.UP*1.70,0.045,0.045,steel)
        _collision_envelope(root,(start+finish)*0.5+Vector3.UP*0.9,Vector3(2.0,1.70,0.07))

func _shed(root: Node3D,half: Vector2) -> void:
    _box(root,"EquipmentSign",Vector3(0,3.20,half.y+0.05),Vector3(2.7,0.20,0.05),paper)
    _label(root,"EQUIPMENT",Vector3(0,3.20,half.y+0.082),0.0028)
    # Long-handled agricultural tools are full-scale, mounted on a timber
    # rack away from the open passage; blade geometry and grips are distinct.
    for side in [-1.0,1.0]:
        var x := float(side)*2.75
        _box(root,"RackUpright",Vector3(x,1.05,-2.50),Vector3(0.10,2.10,0.10),timber)
        _box(root,"RackBackRail",Vector3(x,1.35,-2.42),Vector3(1.6,0.12,0.11),timber)
        _box(root,"RackBottomTray",Vector3(x,0.12,-2.35),Vector3(1.60,0.24,0.45),timber,true)
        for i in range(3):
            var tx := x-0.52+float(i)*0.52
            _tube(root,"AshToolHandle",Vector3(tx,0.47,-2.30),Vector3(tx,1.92,-2.40),0.022,0.019,timber)
            if i==1:
                _box(root,"RakeHead",Vector3(tx,0.46,-2.28),Vector3(0.36,0.07,0.045),steel)
                for tine in range(7):
                    _tube(root,"RakeTine",Vector3(tx-0.15+float(tine)*0.05,0.45,-2.27),Vector3(tx-0.15+float(tine)*0.05,0.29,-2.20),0.008,0.006,steel,8)
            else:
                _mesh_faces(root,"ShapedSpadeBlade",[[Vector3(tx-0.12,0.43,-2.28),Vector3(tx+0.12,0.43,-2.28),Vector3(tx+0.075,0.17,-2.21),Vector3(tx-0.075,0.17,-2.21)]],steel)
                _tube(root,"BladeSocket",Vector3(tx,0.37,-2.28),Vector3(tx,0.59,-2.32),0.032,0.027,steel)
        equipment_racks += 1
    _crate(root,Vector3(-2.74,0,1.35),Vector3(0.84,0.49,0.72),true)
    _crate(root,Vector3(2.74,0,1.35),Vector3(0.84,0.49,0.72),true)

func _architectural_finish(root: Node3D,half: Vector2,height: float,purpose: String) -> void:
    # Distinct exterior details keep the five buildings from reading as clones.
    var front := half.y+0.03
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(root,"FoundationEdge",Vector3(s*(half.x-0.07),0.19,0),Vector3(0.08,0.38,half.y*2.0),concrete)
        _box(root,"ExteriorCornerTrim",Vector3(s*(half.x-0.10),height*0.5,front),Vector3(0.16,height,0.10),dark if purpose in ["AgriculturalDepot","FarmEquipmentShed"] else concrete)
        _tube(root,"RainGutter",Vector3(s*(half.x+0.25),height-0.03,-half.y-0.30),Vector3(s*(half.x+0.25),height-0.03,half.y+0.30),0.065,0.065,steel)
        _tube(root,"Downpipe",Vector3(s*(half.x+0.20),0.25,-half.y+0.28),Vector3(s*(half.x+0.20),height-0.06,-half.y+0.28),0.045,0.045,steel)
    if purpose=="VillageGeneralStore":
        _box(root,"ShopAwning",Vector3(0,2.66,front+0.48),Vector3(half.x*1.8,0.08,0.99),roof,false,Vector3(0.10,0,0))
        for x in [-half.x+0.35,half.x-0.35]:
            _tube(root,"AwningBrace",Vector3(x,2.36,front),Vector3(x,2.62,front+0.88),0.023,0.023,steel)
    elif purpose=="MotorRepairWorkshop":
        for x in [-4.10,4.10]:
            _box(root,"HighVentFrame",Vector3(x,height-0.61,front),Vector3(1.16,0.50,0.07),dark)
            for i in range(5):
                _box(root,"VentBlade",Vector3(x,height-0.80+float(i)*0.09,front+0.055),Vector3(1.02,0.045,0.09),steel,false,Vector3(0.30,0,0))
    elif purpose=="VillageUtilityStation":
        _box(root,"RaisedMasonryPlinth",Vector3(0,0.16,-half.y+0.08),Vector3(half.x*2.0,0.32,0.08),concrete)
        for x in [-1.92,1.92]:
            _box(root,"WeatherproofVentFrame",Vector3(x,1.9,front),Vector3(0.88,0.72,0.07),steel)
            for i in range(7):
                _box(root,"VentLouvre",Vector3(x,1.62+float(i)*0.09,front+0.05),Vector3(0.75,0.052,0.08),dark,false,Vector3(0.30,0,0))
    else:
        for side in [-1.0,1.0]:
            for i in range(7):
                var z := -half.y+0.25+float(i)*(2.0*half.y-0.5)/6.0
                _box(root,"SideWallBatten",Vector3(float(side)*(half.x+0.02),height*0.5,z),Vector3(0.065,height,0.07),dark)

# Commercial dressing: compact, purposeful objects, anchored to shelves,
# counters, or grade-sampled exterior pads. No searchable loot is simulated yet.
func _dress_destination(root: Node3D,half: Vector2,purpose: String) -> void:
    var detail := Node3D.new()
    detail.name = "EverydayLife"
    detail.set_meta("purpose",purpose)
    root.add_child(detail)
    match purpose:
        "VillageGeneralStore": _dress_store(detail,half)
        "AgriculturalDepot":
            _dress_depot(detail,half)
            _farm_trailer(root)
        "MotorRepairWorkshop": _dress_workshop(detail,half)
        "VillageUtilityStation": _dress_utility(detail,half)
        "FarmEquipmentShed": _dress_equipment(detail,half)
    # Familiar static service fixtures high on the rear wall, clear of aisles.
    var fixture_at := Vector3(0,2.30,-half.y+0.255)
    _tube(detail,"WallClockCase",fixture_at,fixture_at+Vector3.BACK*0.055,0.17,0.17,dark,28)
    _tube(detail,"ClockFace",fixture_at+Vector3.BACK*0.056,fixture_at+Vector3.BACK*0.063,0.146,0.146,paper,28)
    _box(detail,"HourHand",fixture_at+Vector3(0.033,0.012,0.071),Vector3(0.076,0.012,0.010),dark,false,Vector3(0,0,0.36))
    _box(detail,"MinuteHand",fixture_at+Vector3(-0.023,0.043,0.071),Vector3(0.012,0.102,0.010),dark,false,Vector3(0,0,0.46))
    destination_dressings += 1

func _small_label(root: Node3D,words: String,at: Vector3,pixel: float,ink: Color=Color(0.17,0.20,0.15)) -> void:
    var label := Label3D.new()
    label.name = "PrintedLegend"
    label.text = words
    label.font_size = 48
    label.pixel_size = pixel
    label.outline_size = 0
    label.modulate = ink
    label.position = at
    root.add_child(label)
    service_labels += 1

func _can(root: Node3D,at: Vector3,kind: int) -> void:
    var can := Node3D.new()
    can.name = "PreservedFoodTin"
    can.position = at
    root.add_child(can)
    var lacquer := _mat([Color(0.63,0.53,0.32),Color(0.45,0.51,0.35),Color(0.63,0.45,0.37)][kind%3],0.64)
    _tube(can,"TinBody",Vector3(0,0.005,0),Vector3(0,0.126,0),0.044,0.044,lacquer,24)
    for y in [0.005,0.125]:
        _tube(can,"RolledSeam",Vector3(0,float(y)-0.004,0),Vector3(0,float(y)+0.004,0),0.047,0.047,steel,24)
    _box(can,"PaperLabel",Vector3(0,0.064,0.044),Vector3(0.058,0.063,0.002),paper)
    shop_stock += 1

func _bottle(root: Node3D,at: Vector3) -> void:
    var bottle := Node3D.new()
    bottle.name = "GreenGlassBottle"
    bottle.position = at
    root.add_child(bottle)
    var green_glass := _mat(Color(0.23,0.34,0.24),0.28)
    _tube(bottle,"GlassBody",Vector3(0,0.006,0),Vector3(0,0.15,0),0.042,0.042,green_glass,24)
    _tube(bottle,"Shoulder",Vector3(0,0.15,0),Vector3(0,0.19,0),0.042,0.016,green_glass,24)
    _tube(bottle,"Neck",Vector3(0,0.19,0),Vector3(0,0.245,0),0.016,0.015,green_glass,20)
    _tube(bottle,"CrimpCap",Vector3(0,0.245,0),Vector3(0,0.256,0),0.020,0.020,steel,20)
    _box(bottle,"PaperLabel",Vector3(0,0.084,0.041),Vector3(0.058,0.064,0.004),paper)
    shop_stock += 1

func _notice(root: Node3D,at: Vector3,title: String,lines: String,yaw: float=0.0) -> void:
    var board := Node3D.new()
    board.name = "NoticeBoard"
    board.position = at
    board.rotation.y = yaw
    root.add_child(board)
    _box(board,"TimberBacking",Vector3.ZERO,Vector3(0.65,0.46,0.035),dark)
    _box(board,"PinnedSheet",Vector3(-0.03,0,0.023),Vector3(0.49,0.38,0.007),paper)
    for x in [-0.24,0.18]:
        _tube(board,"DrawingPin",Vector3(x,0.16,0.025),Vector3(x,0.16,0.035),0.010,0.010,steel,8)
    _small_label(board,title,Vector3(-0.03,0.115,0.033),0.00072)
    _small_label(board,lines,Vector3(-0.03,-0.035,0.033),0.00062)
    notice_boards += 1

func _dress_store(root: Node3D,half: Vector2) -> void:
    var top := Vector3(-3.58,1.063,0.52)
    var till := Node3D.new()
    till.name = "MechanicalCashRegister"
    till.position = top+Vector3(0,0,0.57)
    till.rotation.y = PI*0.5
    root.add_child(till)
    var casing := _mat(Color(0.38,0.43,0.37),0.61)
    _box(till,"CashDrawer",Vector3(0,0.052,0),Vector3(0.38,0.104,0.36),steel)
    _box(till,"DrawerFace",Vector3(0,0.052,0.186),Vector3(0.35,0.078,0.015),casing)
    _box(till,"PullHandle",Vector3(0,0.052,0.201),Vector3(0.12,0.026,0.025),steel)
    _box(till,"SlopingKeyDeck",Vector3(0,0.142,0.04),Vector3(0.35,0.10,0.26),casing,false,Vector3(-0.22,0,0))
    for row in range(4):
        for col in range(5):
            _tube(till,"MechanicalKey",Vector3(-0.11+float(col)*0.055,0.198+float(row)*0.012,0.117-float(row)*0.048),Vector3(-0.11+float(col)*0.055,0.209+float(row)*0.012,0.117-float(row)*0.048),0.018,0.018,paper,12)
    _box(till,"DisplayHousing",Vector3(0,0.252,-0.106),Vector3(0.35,0.11,0.11),casing)
    _box(till,"DisplayGlass",Vector3(0,0.255,-0.047),Vector3(0.27,0.063,0.008),dark)
    _small_label(till,"0.00",Vector3(0,0.255,-0.040),0.00055,Color(0.80,0.80,0.70))
    # Stock occupies the existing shelf boards, not floor or door space.
    for rack in range(3):
        var x := -3.12+float(rack)*3.12
        for i in range(6):
            _can(root,Vector3(x-0.70+float(i)*0.22,0.713,-half.y+0.57),i+rack)
        for i in range(4):
            _bottle(root,Vector3(x-0.60+float(i)*0.31,1.233,-half.y+0.58))
    _notice(root,Vector3(-half.x+0.26,1.82,-0.65),"SHOP HOURS","MON - SAT\n08:00 - 17:00",PI*0.5)

func _sack(root: Node3D,at: Vector3,rotation_y: float) -> void:
    var bag := Node3D.new()
    bag.name = "WovenProduceSack"
    bag.position = at
    bag.rotation.y = rotation_y
    root.add_child(bag)
    var burlap := _mat(Color(0.58,0.49,0.33),0.98)
    var weave := ShaderMaterial.new()
    var fabric_shader := Shader.new()
    fabric_shader.code = "shader_type spatial; render_mode cull_disabled; void fragment(){float warp=sin(UV.x*TAU*160.0); float weft=sin(UV.y*TAU*110.0); float fiber=0.87+0.075*warp+0.055*weft; ALBEDO=vec3(0.35,0.27,0.16)*fiber; ROUGHNESS=0.98;}"
    weave.shader = fabric_shader
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(weave)
    var rings: Array = []
    for row in range(9):
        var u := float(row)/8.0
        var radius := maxf(0.04,sin(u*PI)*0.23+0.025)
        var ring: Array[Vector3] = []
        for j in range(24):
            var a := float(j)*TAU/24.0
            var r := radius*(1.0+0.04*sin(a*5.0+u*9.0))
            ring.append(Vector3(cos(a)*r,0.54*u,sin(a)*r*0.76))
        rings.append(ring)
    for i in range(8):
        for j in range(24):
            var k := (j+1)%24
            for index in [Vector2i(j,i),Vector2i(j+1,i),Vector2i(j,i+1),Vector2i(j+1,i),Vector2i(j+1,i+1),Vector2i(j,i+1)]:
                st.set_uv(Vector2(float(index.x)/24.0,float(index.y)/8.0))
                st.add_vertex(rings[index.y][index.x%24])
    st.generate_normals()
    var mesh := MeshInstance3D.new()
    mesh.name = "GatheredCloth"
    mesh.mesh = st.commit()
    bag.add_child(mesh)
    _tube(bag,"GatheredNeck",Vector3(0,0.50,0),Vector3(0,0.55,0),0.043,0.032,burlap)
    _tube(bag,"TwineTie",Vector3(0,0.51,0),Vector3(0,0.525,0),0.048,0.048,dark)
    sack_stacks += 1

func _dress_depot(root: Node3D,half: Vector2) -> void:
    for i in range(3):
        _sack(root,Vector3(3.50+float(i%2)*0.50,0.17,1.04+float(floori(float(i)*0.5))*0.48),float(i)*0.27)
    for i in range(3):
        _sack(root,Vector3(3.50+float(i%2)*0.50,0.17,2.48+float(i/2)*0.60),float(i)*0.32)
    _notice(root,Vector3(-half.x+0.25,1.85,1.50),"DELIVERY RECORD","MON: SEED\nTHU: FERTILIZER\nSAT: COLLECTION",PI*0.5)

func _dress_workshop(root: Node3D,half: Vector2) -> void:
    # A pressure gauge, portable oil can and metal hand tools on the bench.
    var can := Node3D.new()
    can.name = "WorkshopOilCan"
    can.position = Vector3(-4.65,1.01,-2.8)
    root.add_child(can)
    _tube(can,"OilReservoir",Vector3(0,0,0),Vector3(0,0.16,0),0.093,0.065,paint,24)
    _tube(can,"PumpStem",Vector3(0,0.16,0),Vector3(0,0.245,0),0.019,0.019,steel)
    _tube(can,"CurvedSpoutBase",Vector3(0,0.16,0),Vector3(0.11,0.22,0),0.013,0.012,steel)
    _tube(can,"Spout",Vector3(0.11,0.22,0),Vector3(0.24,0.29,0),0.012,0.006,steel)
    _tube(can,"PumpKnob",Vector3(0,0.245,0),Vector3(0,0.26,0),0.038,0.038,dark)
    workshop_equipment += 1
    for i in range(3):
        var p := Vector3(-4.70+float(i)*0.23,1.027,-2.17)
        _tube(root,"SpannerShank",p-Vector3.FORWARD*0.115,p+Vector3.FORWARD*0.115,0.018,0.014,steel,10)
        for s in [-1.0,1.0]:
            _tube(root,"SpannerRing",p+Vector3.FORWARD*float(s)*0.13-Vector3.UP*0.005,p+Vector3.FORWARD*float(s)*0.13+Vector3.UP*0.009,0.033,0.033,steel,12)
            _tube(root,"RecessedRingCenter",p+Vector3.FORWARD*float(s)*0.13+Vector3.UP*0.009,p+Vector3.FORWARD*float(s)*0.13+Vector3.UP*0.011,0.017,0.017,dark,8)
        workshop_equipment += 1
    _notice(root,Vector3(-half.x+0.25,1.85,-2.5),"WORK ORDER","FLATBED\nBRAKES / OIL\nAWAITING PARTS",PI*0.5)

func _dress_utility(root: Node3D,half: Vector2) -> void:
    _notice(root,Vector3(-half.x+0.25,1.65,-0.3),"SERVICE NOTICE","AUTHORISED STAFF\nPOWER ISOLATED",PI*0.5)
    for i in range(3):
        var x := -1.88+float(i)*1.88
        _small_label(root,"PANEL %02d" % (i+1),Vector3(x,1.53,-half.y+0.994),0.0006,Color(0.75,0.73,0.64))

func _dress_equipment(root: Node3D,half: Vector2) -> void:
    _notice(root,Vector3(-half.x+0.25,1.75,0),"TOOL INVENTORY","SPADES / RAKES\nRETURN AFTER USE",PI*0.5)
    # Coiled irrigation hose on the left crate: concentric actual tubing.
    var hose := _mat(Color(0.23,0.31,0.22),0.81)
    for i in range(3):
        var ring := TorusMesh.new()
        ring.inner_radius = 0.09+float(i)*0.04
        ring.outer_radius = 0.122+float(i)*0.04
        ring.rings = 32
        ring.ring_segments = 8
        var visual := MeshInstance3D.new()
        visual.name = "CoiledIrrigationHose"
        visual.mesh = ring
        visual.material_override = hose
        visual.position = Vector3(-2.74,0.51,1.35)
        root.add_child(visual)

func _farm_trailer(building: Node3D) -> void:
    var trailer := Node3D.new()
    trailer.name = "ParkedFarmTrailer"
    var world_at := building.to_global(Vector3(9.0,0,0))
    # Sample the original terrain at the axle and drawbar support.
    world_at.y = _ground(Vector2(world_at.x,world_at.z))
    building.add_child(trailer)
    trailer.global_position = world_at
    trailer.rotation.y = PI*0.5
    var tyre_mat := _mat(Color(0.105,0.108,0.100),0.95)
    var frame := _mat(Color(0.39,0.43,0.35),0.70)
    frame.metallic = 0.32
    var wheel_centers: Array[Vector3] = []
    for side in [-1.0,1.0]:
        var s := float(side)
        var wheel_point := trailer.to_global(Vector3(s*0.89,0,0))
        var wheel_y := _ground(Vector2(wheel_point.x,wheel_point.z))-world_at.y+0.38
        var wheel_center := Vector3(s*0.89,wheel_y,0)
        wheel_centers.append(wheel_center)
        _tyre(trailer,wheel_center,tyre_mat)
        _tube(trailer,"AxleSupport",Vector3(s*0.55,wheel_y,0),Vector3(s*0.55,0.57,0),0.045,0.045,frame)
        _box(trailer,"ChassisRail",Vector3(s*0.55,0.56,0),Vector3(0.10,0.18,2.38),frame)
        _tube(trailer,"DrawbarBrace",Vector3(s*0.55,0.57,1.18),Vector3(0,0.45,2.1),0.045,0.045,frame)
        for i in range(4):
            _box(trailer,"CargoStake",Vector3(s*0.81,0.93,-1.10+float(i)*0.73),Vector3(0.065,0.55,0.065),frame)
        for y in [0.83,1.10]:
            _box(trailer,"SideBoard",Vector3(s*0.81,float(y),0),Vector3(0.045,0.245,2.35),timber)
    for i in range(7):
        _box(trailer,"DeckBoard",Vector3(-0.70+float(i)*0.23,0.68,0),Vector3(0.222,0.075,2.32),timber)
    for z in [-1.15,1.15]:
        for y in [0.83,1.10]:
            _box(trailer,"EndBoard",Vector3(0,float(y),float(z)),Vector3(1.60,0.245,0.05),timber)
    _tube(trailer,"TowAxle",wheel_centers[0],wheel_centers[1],0.06,0.06,steel)
    _tube(trailer,"Hitch",Vector3(0,0.45,2.03),Vector3(0,0.45,2.27),0.062,0.038,steel)
    var support_world := trailer.to_global(Vector3(0,0,1.85))
    var support_y := _ground(Vector2(support_world.x,support_world.z))-world_at.y
    _tube(trailer,"ParkingStand",Vector3(0,support_y,1.85),Vector3(0,0.45,1.85),0.032,0.032,steel)
    _box(trailer,"StandFoot",Vector3(0,support_y+0.025,1.85),Vector3(0.15,0.05,0.13),steel)
    _collision_envelope(trailer,Vector3(0,0.61,0),Vector3(2.0,1.22,2.40))
    _collision_envelope(trailer,Vector3(0,0.46,1.73),Vector3(0.68,0.25,1.06))
    agricultural_trailers += 1
