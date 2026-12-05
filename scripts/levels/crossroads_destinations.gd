@tool
extends Node3D
## Two permanent-purpose rural destinations. Existing houses, road geometry
## and terrain are not moved. All construction uses the retained materials.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const PLASTER = preload("res://assets/materials/rough_plaster_brick_02/albedo.jpg")
const ROOF = preload("res://assets/materials/rusty_corrugated_iron/albedo.jpg")
const SITES := [
    {"name":"VillageGeneralStore","center":Vector2(18,95),"size":Vector2(10,8),"yaw":-PI*0.5,"road_x":4.5,"opening":1.8},
    {"name":"AgriculturalDepot","center":Vector2(-66,65),"size":Vector2(12,10),"yaw":-PI*0.5,"road_x":-90.0,"opening":3.2}
]
var land = PROFILE.new()
var buildings := 0
var entrances := 0
var shelving_units := 0
var stock_crates := 0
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
    print("CROSSROADS_DESTINATIONS: buildings=",buildings," entrances=",entrances," shelves=",shelving_units," crates=",stock_crates)

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false,turn: Vector3=Vector3.ZERO) -> Node3D:
    var group := Node3D.new()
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
    var store := str(site["name"])=="VillageGeneralStore"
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
    var height := 3.25 if store else 3.8
    var skin: Material = plaster if store else timber
    for side in [-1.0,1.0]:
        _box(root,"SideWall",Vector3(float(side)*(half.x-0.12),height*0.5,0),Vector3(0.24,height,size.y),skin,true)
    _box(root,"RearWall",Vector3(0,height*0.5,-half.y+0.12),Vector3(size.x-0.48,height,0.24),skin,true)
    var entry_height := 2.24 if store else 3.10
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
    _roof(root,size,height)
    _approach(root,site)
    if store:
        _shop(root,half)
    else:
        _depot(root,half)
    buildings += 1
    entrances += 1

func _roof(root: Node3D,size: Vector2,height: float) -> void:
    var half := size*0.5
    var rise := 1.24
    var run := half.x+0.30
    var angle := atan2(rise,run)
    var length := Vector2(run,rise).length()
    for side in [-1.0,1.0]:
        _box(root,"PitchedRoof",Vector3(float(side)*run*0.5,height+rise*0.5,0),Vector3(length,0.12,size.y+0.65),roof,true,Vector3(0,0,-float(side)*angle))
        _box(root,"EaveFascia",Vector3(float(side)*run,height,0),Vector3(0.13,0.17,size.y+0.65),dark)
    _box(root,"RidgeCap",Vector3(0,height+rise+0.07,0),Vector3(0.24,0.10,size.y+0.65),steel)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(plaster)
    for side in [-1.0,1.0]:
        var face_z := float(side)*half.y
        var a := Vector3(-half.x,height,face_z)
        var b := Vector3(half.x,height,face_z)
        var c := Vector3(0,height+rise,face_z)
        for p in ([a,c,b] if float(side)>0.0 else [a,b,c]):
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
