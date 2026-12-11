@tool
extends Node3D
## Physical wayfinding only. All directions refer to existing Crossroads routes.
## No HUD markers, navigation mesh changes or invented destinations.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const SIGN_SITES := [
    {"name":"SouthJunctionFingerpost","at":Vector2(8.5,192.0),"yaw":PI,"left":"EAST FARM LANE","right":"WEST CART TRACK"},
    {"name":"NorthJunctionFingerpost","at":Vector2(7.0,-192.0),"yaw":0.0,"left":"WEST CART TRACK","right":"EAST FARM LANE"},
    {"name":"DepotApproachSign","at":Vector2(-88.0,69.8),"yaw":0.0,"left":"","right":"FARM SUPPLIES"},
    {"name":"EquipmentApproachSign","at":Vector2(-88.0,96.8),"yaw":0.0,"left":"","right":"EQUIPMENT SHED"},
    {"name":"WestResidentialFingerpost","at":Vector2(-6.5,-56.0),"yaw":0.0,"left":"WEST LANE","right":""},
    {"name":"NorthHamletFingerpost","at":Vector2(6.5,-124.0),"yaw":0.0,"left":"","right":"HAMLET LANE"},
    {"name":"CentreEastFingerpost","at":Vector2(11.0,19.0),"yaw":0.0,"left":"","right":"EAST LANE"}
]
const MAP_SITE := Vector2(11.5,35.0)
var land = PROFILE.new()
var direction_posts := 0
var sign_panels := 0
var public_boards := 0
var map_residences := 0
var map_destinations := 0
var public_notices := 0
var wood: StandardMaterial3D
var concrete: StandardMaterial3D
var iron: StandardMaterial3D
var cream: StandardMaterial3D
var dark_green: StandardMaterial3D
var map_paper: StandardMaterial3D
var path_tint: StandardMaterial3D
var highway_tint: StandardMaterial3D
var dwelling_tint: StandardMaterial3D
var destination_tint: StandardMaterial3D
var meshes: Dictionary = {}

static func blocks_planting(at: Vector2) -> bool:
    if at.distance_to(MAP_SITE)<1.95:
        return true
    for site in SIGN_SITES:
        var pos: Vector2 = site["at"]
        if at.distance_to(pos)<0.80:
            return true
    return false

func _mat(color: Color,roughness: float=0.9,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _ground(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,solid: bool=false,angle: float=0.0) -> Node3D:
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
        body.add_child(hit)
    else:
        group = Node3D.new()
    group.name = label
    group.position = at
    group.rotation.z = angle
    parent.add_child(group)
    var key := str(size)
    if not meshes.has(key):
        var cube := BoxMesh.new()
        cube.size = size
        meshes[key] = cube
    var mesh := MeshInstance3D.new()
    mesh.mesh = meshes[key] as Mesh
    mesh.material_override = mat
    group.add_child(mesh)
    return group

func _bolt(parent: Node3D,at: Vector3) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.012
    mesh.bottom_radius = 0.012
    mesh.height = 0.008
    mesh.radial_segments = 6
    mesh.rings = 1
    var bolt := MeshInstance3D.new()
    bolt.name = "HexFastener"
    bolt.mesh = mesh
    bolt.material_override = iron
    bolt.position = at
    bolt.rotation.x = PI*0.5
    parent.add_child(bolt)

func _label(parent: Node3D,words: String,at: Vector3,pixel: float,color: Color,yaw: float=0.0) -> void:
    var label := Label3D.new()
    label.name = "PaintedLegend"
    label.text = words
    label.font_size = 48
    label.pixel_size = pixel
    label.outline_size = 0
    label.modulate = color
    label.position = at
    label.rotation.y = yaw
    parent.add_child(label)

func _mount(label: String,at: Vector2,yaw: float) -> Node3D:
    var node := Node3D.new()
    node.name = label
    node.position = _ground(at)
    node.rotation.y = yaw
    add_child(node)
    return node

func build(sites: Array) -> void:
    if get_child_count()>0:
        return
    wood = WOOD.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.74,0.65,0.51)
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    concrete.albedo_color = Color(0.75,0.73,0.65)
    iron = _mat(Color(0.28,0.30,0.27),0.65,0.38)
    cream = _mat(Color(0.79,0.76,0.61),0.75)
    dark_green = _mat(Color(0.22,0.31,0.26),0.76)
    map_paper = _mat(Color(0.80,0.79,0.65),0.94)
    path_tint = _mat(Color(0.53,0.42,0.29))
    highway_tint = _mat(Color(0.28,0.31,0.29))
    dwelling_tint = _mat(Color(0.44,0.38,0.28))
    destination_tint = _mat(Color(0.28,0.43,0.32))
    for site in SIGN_SITES:
        _fingerpost(site)
    _community_board(sites)
    print("CROSSROADS_WAYFINDING: posts=",direction_posts," panels=",sign_panels," boards=",public_boards," homes_on_map=",map_residences," destinations_on_map=",map_destinations," notices=",public_notices)

func _fingerpost(site: Dictionary) -> void:
    var pos: Vector2 = site["at"]
    var root := _mount(str(site["name"]),pos,float(site["yaw"]))
    _box(root,"ConcreteFoot",Vector3(0,0.04,0),Vector3(0.34,0.14,0.34),concrete,true)
    _box(root,"TreatedTimberPost",Vector3(0,1.10,0),Vector3(0.12,2.20,0.12),wood,true)
    _box(root,"WeatherCap",Vector3(0,2.23,0),Vector3(0.17,0.06,0.17),iron)
    var left := str(site["left"])
    var right := str(site["right"])
    if not left.is_empty():
        _finger(root,left,-1.0,1.96)
    if not right.is_empty():
        _finger(root,right,1.0,1.66 if not left.is_empty() else 1.96)
    direction_posts += 1

func _finger(root: Node3D,words: String,side: float,y: float) -> void:
    var face := Node3D.new()
    face.name = "DirectionalSign"
    face.position.y = y
    root.add_child(face)
    # Continuous pointed metal profile: 1.18 m long, 0.24 m tall, with
    # matching print and fasteners. Arrow tip points toward the actual route.
    var outline := [Vector2(-0.12,-0.12),Vector2(0.92,-0.12),Vector2(1.13,0),Vector2(0.92,0.12),Vector2(-0.12,0.12)]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var surface := dark_green.duplicate() as StandardMaterial3D
    surface.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(surface)
    for z in [-0.071,0.071]:
        for i in range(1,4):
            for index in [0,i,i+1]:
                var p: Vector2 = outline[index]
                st.add_vertex(Vector3(side*p.x,p.y,float(z)))
    for i in range(5):
        var j := (i+1)%5
        for index in [Vector2i(i,0),Vector2i(j,0),Vector2i(i,1),Vector2i(j,0),Vector2i(j,1),Vector2i(i,1)]:
            var p: Vector2 = outline[index.x]
            st.add_vertex(Vector3(side*p.x,p.y,-0.071+float(index.y)*0.142))
    st.generate_normals()
    var visual := MeshInstance3D.new()
    visual.name = "PressedDirectionalPlate"
    visual.mesh = st.commit()
    face.add_child(visual)
    _label(face,words,Vector3(side*0.44,0,0.079),0.0019,Color(0.91,0.89,0.78))
    # The reverse is readable as well; the physical arrow retains direction.
    _label(face,words,Vector3(side*0.44,0,-0.079),0.0019,Color(0.91,0.89,0.78),PI)
    _bolt(face,Vector3(side*0.02,0.083,0.080))
    _bolt(face,Vector3(side*0.02,-0.083,0.080))
    sign_panels += 1

func _map_point(world: Vector2) -> Vector2:
    # A north-up local diagram of the playable village, not a world map.
    return Vector2(-0.45+world.x*0.00250,1.52-world.y*0.00250)

func _map_line(root: Node3D,a: Vector2,b: Vector2,width: float,mat: Material) -> void:
    var start := _map_point(a)
    var finish := _map_point(b)
    var middle := (start+finish)*0.5
    var delta := finish-start
    _box(root,"PrintedRoute",Vector3(middle.x,middle.y,0.086),Vector3(delta.length()+0.003,width,0.002),mat,false,atan2(delta.y,delta.x))

func _map_route(root: Node3D,route: Array,width: float,mat: Material) -> void:
    for i in range(route.size()-1):
        var a: Vector2 = route[i]
        var b: Vector2 = route[i+1]
        if maxf(a.y,b.y)<-205.0 or minf(a.y,b.y)>205.0:
            continue
        if absf(b.y-a.y)>0.0001:
            if a.y < -205.0 or a.y > 205.0:
                a = a.lerp(b,(clampf(a.y,-205.0,205.0)-a.y)/(b.y-a.y))
            if b.y < -205.0 or b.y > 205.0:
                b = b.lerp(a,(clampf(b.y,-205.0,205.0)-b.y)/(a.y-b.y))
        _map_line(root,a,b,width,mat)

func _community_board(sites: Array) -> void:
    var root := _mount("CommunityInformationBoard",MAP_SITE,-PI*0.5)
    # Sheltered physical board at the public verge. Posts sample the terrain
    # independently, leaving the surrounding pedestrian route open.
    for side in [-1.0,1.0]:
        var px := float(side)*0.88
        var world := root.to_global(Vector3(px,0,0))
        var foot_y := land.surface_height_at(world.x,world.z)-root.global_position.y
        var height := 2.33-foot_y
        _box(root,"TimberSupport",Vector3(px,foot_y+height*0.5,0),Vector3(0.13,height,0.13),wood,true)
        _box(root,"PostFooting",Vector3(px,foot_y+0.04,0),Vector3(0.24,0.12,0.24),concrete,true)
    _box(root,"SolidBoardBacking",Vector3(0,1.52,0),Vector3(1.87,1.27,0.085),wood,true)
    _box(root,"VillageMapPaper",Vector3(0,1.52,0.060),Vector3(1.73,1.17,0.035),map_paper)
    for x in [-0.91,0.91]:
        _box(root,"SideFrame",Vector3(x,1.52,0.063),Vector3(0.055,1.27,0.09),dark_green)
    for y in [0.91,2.13]:
        _box(root,"FrameRail",Vector3(0,float(y),0.063),Vector3(1.87,0.055,0.09),dark_green)
    # Shallow sloping hood with individual metal folds.
    for i in range(20):
        var px := -0.99+float(i)*0.104
        var panel := _box(root,"HoodRib",Vector3(px,2.25,0.045),Vector3(0.10,0.045,0.50),iron)
        panel.rotation.x = 0.12
    _box(root,"HoodFrontLip",Vector3(0,2.22,0.30),Vector3(2.11,0.055,0.045),iron)
    _map_route(root,PROFILE.MAIN_ROAD,0.023,highway_tint)
    _map_route(root,PROFILE.WEST_CART_TRACK,0.013,path_tint)
    _map_route(root,PROFILE.EAST_FARM_LANE,0.013,path_tint)
    for i in range(PROFILE.DISTRICT_LANES.size()):
        _map_route(root,land.district_lane_path(i),0.010,path_tint)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        _map_route(root,land.district_walk_path(i),0.005,path_tint)
    for site in PROFILE.HOMES:
        var point := _map_point(Vector2(float(site["x"]),float(site["z"])))
        _box(root,"ResidenceMark",Vector3(point.x,point.y,0.091),Vector3(0.025,0.022,0.003),dwelling_tint)
        map_residences += 1
    var codes := ["A","B","C","D","E"]
    for i in range(sites.size()):
        var center: Vector2 = sites[i]["center"]
        var point := _map_point(center)
        _box(root,"DestinationMark",Vector3(point.x,point.y,0.093),Vector3(0.030,0.025,0.003),destination_tint)
        _label(root,codes[i],Vector3(point.x+0.035,point.y,0.099),0.00068,Color(0.15,0.22,0.16))
        map_destinations += 1
    var here := _map_point(MAP_SITE)
    var marker := _mat(Color(0.50,0.23,0.15),0.90)
    _box(root,"BoardLocationMarker",Vector3(here.x,here.y,0.097),Vector3(0.025,0.025,0.003),marker,false,PI*0.25)
    # Leader line anchors a clearly readable locator to the actual board.
    var end := Vector2(-0.12,here.y+0.032)
    var delta := end-here
    _box(root,"LocatorLeader",Vector3((here.x+end.x)*0.5,(here.y+end.y)*0.5,0.097),Vector3(delta.length(),0.004,0.002),marker,false,atan2(delta.y,delta.x))
    _label(root,"YOU ARE\nHERE",Vector3(-0.085,here.y+0.032,0.102),0.00062,Color(0.43,0.20,0.15))
    _label(root,"N",Vector3(-0.77,2.055,0.10),0.0010,Color(0.17,0.22,0.17))
    _label(root,"CROSSROADS",Vector3(0.37,2.04,0.10),0.0014,Color(0.17,0.22,0.17))
    var legend := ["A   GENERAL STORE","B   FARM SUPPLIES","C   MOTOR REPAIRS","D   UTILITIES","E   EQUIPMENT SHED"]
    for i in range(legend.size()):
        _label(root,legend[i],Vector3(0.37,1.90-float(i)*0.105,0.10),0.00094,Color(0.18,0.24,0.18))
    _label(root,"VILLAGE NOTICE",Vector3(0.37,1.30,0.10),0.0011,Color(0.17,0.22,0.17))
    _box(root,"PinnedPublicNotice",Vector3(0.37,1.12,0.086),Vector3(0.57,0.24,0.006),cream)
    _label(root,"FARM COLLECTION\nSATURDAY  08:00",Vector3(0.37,1.12,0.10),0.00095,Color(0.19,0.24,0.18))
    _bolt(root,Vector3(0.12,1.217,0.10))
    _bolt(root,Vector3(0.62,1.217,0.10))
    _label(root,"SOUTH ROAD",Vector3(-0.45,0.955,0.10),0.00084,Color(0.18,0.24,0.18))
    public_notices += 1
    public_boards += 1
