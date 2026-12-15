extends RefCounted
## Metre-scale fittings for the existing Crossroads households.
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const SECTIONS := 32
const PROFILE_TRIANGLES: Array[Vector2i] = [
    Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1),
]
const COUNTER_HEIGHT := 0.88
const COUNTER_DEPTH := 0.61

var ceramic := _material(Color(0.78,0.77,0.71),0.40,0.0)
var enamel := _material(Color(0.69,0.70,0.63),0.47,0.05)
var stainless := _material(Color(0.55,0.57,0.55),0.34,0.63)
var chrome := _material(Color(0.60,0.62,0.59),0.28,0.71)
var iron := _material(Color(0.22,0.23,0.20),0.79,0.21)
var recess := _material(Color(0.12,0.13,0.12),0.76,0.0)
var opal := _material(Color(0.69,0.70,0.65),0.57,0.0)
var grout := _material(Color(0.47,0.46,0.42),0.92,0.0)
var profiles: Dictionary = {}

static func _material(color: Color,roughness: float,metallic: float) -> StandardMaterial3D:
    var finish := StandardMaterial3D.new()
    finish.albedo_color = color
    finish.roughness = roughness
    finish.metallic = metallic
    finish.metallic_specular = 0.28
    return finish

func _mesh(parent: Node3D,label: String,mesh: Mesh,at: Vector3,finish: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.position = at
    part.material_override = finish
    parent.add_child(part)
    return part

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,finish: Material,radius: float=0.005) -> MeshInstance3D:
    return _mesh(parent,label,GEOMETRY.bevelled_box(size,radius),at,finish)

func _tube(parent: Node3D,label: String,points: Array[Vector3],radius: float,finish: Material) -> void:
    _mesh(parent,label,GEOMETRY.tube(points,radius,12),Vector3.ZERO,finish)

func _cylinder(parent: Node3D,label: String,at: Vector3,radius: float,height: float,finish: Material) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.height = height
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.radial_segments = 20
    mesh.rings = 0
    return _mesh(parent,label,mesh,at,finish)

# Profile rows hold height, X radius, Z radius and Z offset. The same mesh
# builder forms ceramic interiors, metal pans and the rounded light shades.
func _outline(row: Vector4,corner_radius: float) -> PackedVector3Array:
    var points := PackedVector3Array()
    if corner_radius<=0.0:
        for i in range(SECTIONS):
            var angle := float(i)*TAU/SECTIONS
            points.append(Vector3(cos(angle)*row.y,row.x,sin(angle)*row.z+row.w))
        return points
    var steps := floori(float(SECTIONS)/4.0)
    var radius := minf(corner_radius,minf(row.y,row.z)*0.94)
    var signs := [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]
    for quarter in range(4):
        var offset: Vector2 = signs[quarter]*Vector2(row.y-radius,row.z-radius)
        for i in range(steps):
            var angle := (float(quarter)+float(i)/float(steps-1))*PI*0.5
            points.append(Vector3(offset.x+cos(angle)*radius,row.x,offset.y+sin(angle)*radius+row.w))
    return points

func _loft(key: String,rows: Array[Vector4],corner_radius: float=0.0) -> ArrayMesh:
    if profiles.has(key):
        return profiles[key] as ArrayMesh
    var rings: Array[PackedVector3Array] = []
    for row in rows:
        rings.append(_outline(row,corner_radius))
    var surfaces := SurfaceTool.new()
    surfaces.begin(Mesh.PRIMITIVE_TRIANGLES)
    for band in range(rings.size()-1):
        for step in range(SECTIONS):
            for corner in PROFILE_TRIANGLES:
                var row := band+corner.y
                var s := (step+corner.x)%SECTIONS
                var ring := rings[row]
                var around := ring[(s+1)%SECTIONS]-ring[posmod(s-1,SECTIONS)]
                var along := rings[mini(row+1,rings.size()-1)][s]-rings[maxi(row-1,0)][s]
                surfaces.set_normal(along.cross(around).normalized())
                surfaces.set_uv(Vector2(float(step+corner.x)/SECTIONS,float(row)/float(rings.size()-1)))
                surfaces.add_vertex(ring[s])
    surfaces.index()
    var mesh := surfaces.commit()
    profiles[key] = mesh
    return mesh

func _tile_course(parent: Node3D,label: String,at: Vector3,size: Vector2,tiles: Vector2i,color: Color,turn: Vector3,roughness: float) -> void:
    var root := Node3D.new()
    root.name = label
    root.position = at
    root.rotation = turn
    parent.add_child(root)
    _box(root,"GroutBed",Vector3(0,0,-0.004),Vector3(size.x,size.y,0.008),grout,0.001)
    var finish := _material(Color.WHITE,roughness,0.0)
    finish.vertex_color_use_as_albedo = true
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var pitch := size/Vector2(tiles)
    var tile := pitch-Vector2.ONE*0.0036
    for row in range(tiles.y):
        for col in range(tiles.x):
            var center := -size*0.5+pitch*Vector2(float(col)+0.5,float(row)+0.5)
            var variant := (float(posmod(row*19+col*23+row*col*7,17))/16.0-0.5)*0.078
            var tint := color.lightened(maxf(0.0,variant)).darkened(maxf(0.0,-variant))
            _tile(st,center,tile*0.5,tint)
    st.index()
    _mesh(root,"CeramicTileFaces",st.commit(),Vector3.ZERO,finish)

func _tile(st: SurfaceTool,center: Vector2,half: Vector2,tint: Color) -> void:
    var inset := half-Vector2.ONE*0.0018
    var signs := [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]
    var outer: Array[Vector3] = []
    var face: Array[Vector3] = []
    for sign_value in signs:
        var edge: Vector2 = center+sign_value*half
        var top: Vector2 = center+sign_value*inset
        outer.append(Vector3(edge.x,edge.y,0.001))
        face.append(Vector3(top.x,top.y,0.0034))
    _quad(st,face[0],face[1],face[2],face[3],tint)
    for i in range(4):
        var j := (i+1)%4
        _quad(st,outer[i],outer[j],face[j],face[i],tint)

func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for point in [a,b,c,a,c,d]:
        var p: Vector3 = point
        st.set_normal(normal)
        st.set_color(color)
        st.set_uv(Vector2(p.x,p.y))
        st.add_vertex(p)

func cook_range(body: StaticBody3D,kind: String) -> void:
    var paint := enamel.duplicate() as StandardMaterial3D
    if kind=="blue_sill":
        paint.albedo_color = Color(0.62,0.70,0.67)
    elif kind=="green":
        paint.albedo_color = Color(0.72,0.70,0.63)
    var glass := _material(Color(0.29,0.33,0.32,0.31),0.23,0.0)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    # The split steel liner and projecting oven frame leave a visible cavity.
    for x in [-0.328,0.328]:
        _box(body,"PressedEnamelSide",Vector3(float(x),0.48,0.008),Vector3(0.042,0.736,0.54),paint,0.012)
    _box(body,"RearPanel",Vector3(0,0.48,0.256),Vector3(0.64,0.736,0.042),paint)
    _box(body,"OvenLiner",Vector3(0,0.378,-0.129),Vector3(0.56,0.48,0.029),recess)
    _box(body,"BaseApron",Vector3(0,0.119,-0.169),Vector3(0.64,0.081,0.24),iron,0.009)
    _box(body,"ControlFascia",Vector3(0,0.759,-0.276),Vector3(0.70,0.112,0.046),paint,0.011)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(body,"OvenStile",Vector3(s*0.275,0.385,-0.273),Vector3(0.079,0.472,0.044),paint,0.011)
        _box(body,"OvenRail",Vector3(0,0.385+s*0.192,-0.273),Vector3(0.49,0.087,0.044),paint,0.011)
        _box(body,"InteriorRack",Vector3(0,0.384+s*0.082,-0.206),Vector3(0.46,0.009,0.14),iron)
        for z in [-0.222,0.222]:
            _cylinder(body,"LevelingFoot",Vector3(s*0.283,0.045,float(z)),0.039,0.09,iron)
    _box(body,"OvenGlass",Vector3(0,0.382,-0.27),Vector3(0.48,0.296,0.006),glass,0.001)
    _tube(body,"OvenGrip",[
        Vector3(-0.218,0.577,-0.288),Vector3(-0.218,0.577,-0.311),
        Vector3(-0.199,0.577,-0.331),Vector3(0.199,0.577,-0.331),
        Vector3(0.218,0.577,-0.311),Vector3(0.218,0.577,-0.288)
    ],0.011,iron)
    _box(body,"DrawnCooktop",Vector3(0,0.851,0),Vector3(0.74,0.043,0.61),paint,0.011)
    for x in [-0.178,0.178]:
        for z in [-0.128,0.132]:
            var p := Vector3(float(x),0.877,float(z))
            _cylinder(body,"BurnerWell",p,0.092,0.009,iron)
            _cylinder(body,"BurnerHub",p+Vector3.UP*0.011,0.043,0.023,stainless)
            _cylinder(body,"BurnerCrown",p+Vector3.UP*0.024,0.046,0.010,iron)
            for spoke in range(4):
                var angle := (float(spoke)+0.5)*PI*0.5
                var dir := Vector3(cos(angle),0,sin(angle))
                var grate := _box(body,"CastPanSupport",p+dir*0.080+Vector3.UP*0.026,Vector3(0.071,0.019,0.018),iron,0.003)
                grate.rotation.y = -angle
    for i in range(4):
        var x := -0.22+float(i)*0.147
        var dial := _cylinder(body,"BakeliteDial",Vector3(x,0.757,-0.307),0.026,0.026,iron)
        dial.rotation.x = -PI*0.5
        _box(body,"DialMark",Vector3(x,0.77,-0.322),Vector3(0.006,0.010,0.004),opal,0.001)
    GEOMETRY.merge_direct(body,"RangeSurfaces")

func kitchen_sink(parent: Node3D,stove: Vector3,half_depth: float,kind: String) -> void:
    var width := 1.08 if kind=="green" else 0.88
    var side := 1.0 if kind=="blue_sill" else -1.0
    var body := StaticBody3D.new()
    body.name = "KitchenSinkCabinet"
    body.position = Vector3(stove.x+side*(0.37+width*0.5+0.045),stove.y,half_depth-0.57)
    body.collision_layer = 1
    body.collision_mask = 0
    parent.add_child(body)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(width,COUNTER_HEIGHT,COUNTER_DEPTH)
    collision.shape = box
    collision.position.y = COUNTER_HEIGHT*0.5
    body.add_child(collision)
    var casing := TIMBER.duplicate() as StandardMaterial3D
    casing.albedo_color = Color(0.73,0.71,0.63)
    var doors := TIMBER.duplicate() as StandardMaterial3D
    doors.albedo_color = Color(0.64,0.70,0.65) if kind=="blue_sill" else Color(0.74,0.68,0.57)
    var depth := COUNTER_DEPTH
    _box(body,"CabinetBase",Vector3(0,0.381,0.012),Vector3(width-0.038,0.631,depth-0.050),casing,0.008)
    _box(body,"RecessedPlinth",Vector3(0,0.046,0.024),Vector3(width-0.047,0.091,depth-0.16),recess)
    _box(body,"RearSinkRail",Vector3(0,0.783,0.279),Vector3(width-0.016,0.174,0.031),casing,0.004)
    for x in [-width*0.5+0.011,width*0.5-0.011]:
        _box(body,"CabinetEnd",Vector3(float(x),0.470,0),Vector3(0.022,0.797,depth-0.026),casing,0.004)
    for x in [-width*0.25,width*0.25]:
        var door_x := float(x)
        _box(body,"CabinetDoor",Vector3(door_x,0.456,-depth*0.5+0.018),Vector3(width*0.5-0.018,0.696,0.028),doors,0.009)
        for side_sign in [-1.0,1.0]:
            _box(body,"DoorRail",Vector3(door_x,0.456+float(side_sign)*0.297,-depth*0.5+0.004),
                Vector3(width*0.5-0.058,0.052,0.011),casing,0.002)
        _tube(body,"DrawerGrip",[
            Vector3(door_x-0.065,0.718,-0.303),Vector3(door_x-0.065,0.718,-0.323),
            Vector3(door_x+0.065,0.718,-0.323),Vector3(door_x+0.065,0.718,-0.303)
        ],0.006,iron)
    var basin_x := -width*0.5+0.244
    var top := Vector3(basin_x,COUNTER_HEIGHT-0.010,0)
    var pan := _loft("PressedSteelBowl",[
        Vector4(-0.015,0.230,0.296,0),Vector4(-0.006,0.239,0.305,0),
        Vector4(0.004,0.240,0.305,0),Vector4(0.008,0.233,0.298,0),
        Vector4(0.007,0.195,0.233,-0.018),Vector4(-0.014,0.185,0.224,-0.018),
        Vector4(-0.139,0.161,0.184,-0.018),Vector4(-0.158,0.139,0.159,-0.018),
        Vector4(-0.165,0.014,0.014,-0.018)
    ],0.043)
    _mesh(body,"RecessedSteelBowl",pan,top,stainless)
    _strainer(body,top+Vector3(0,-0.165,-0.018),0.026)
    var board_width := width-0.478
    var board_x := width*0.5-board_width*0.5
    _box(body,"DrainingBoard",Vector3(board_x,top.y-0.003,0),Vector3(board_width,0.020,depth),stainless,0.008)
    for i in range(6):
        var z := -0.207+float(i)*0.074
        var fold := _box(body,"PressedDrainRib",Vector3(board_x+0.009,top.y+0.010,z),Vector3(board_width-0.105,0.006,0.010),stainless,0.002)
        fold.rotation.z = 0.014
    _tap(body,top+Vector3(0,0.007,0.259),false)
    _box(body,"WallScribedCounterEdge",Vector3(0,0.881,0.345),Vector3(width,0.018,0.085),stainless,0.004)
    _box(body,"CounterUpstand",Vector3(0,0.907,0.377),Vector3(width,0.036,0.024),stainless,0.004)
    _tile_course(body,"SinkSplashback",Vector3(0,1.048,0.388),Vector2(width+0.038,0.32),Vector2i(5,2),
        Color(0.68,0.70,0.64),Vector3(0,PI,0),0.56)
    tea_towel(body,Vector3(width*0.23,0.716,-0.325),0.0,Color(0.58,0.56,0.46))
    _sink_finish(body,width,board_x,top.y)
    GEOMETRY.merge_direct(body,"SinkSurfaces")
    body.set_meta("kitchen_finish_revision","domestic_joinery_v2")

func _tap(parent: Node3D,at: Vector3,compact: bool) -> void:
    var rad := 0.012 if compact else 0.014
    var rise := 0.102 if compact else 0.16
    var reach := 0.138 if compact else 0.223
    _cylinder(parent,"TapEscutcheon",at+Vector3.UP*0.007,0.031,0.016,chrome)
    var course: Array[Vector3] = [
        at,at+Vector3.UP*(rise-0.037),at+Vector3(0,rise-0.011,-0.016),
        at+Vector3(0,rise,-0.048),at+Vector3(0,rise-0.012,-reach+0.024),
        at+Vector3(0,rise-0.029,-reach+0.004),at+Vector3(0,rise-0.047,-reach)
    ]
    _tube(parent,"BentSpout",course,rad,chrome)
    _cylinder(parent,"Aerator",course[-1],rad+0.003,0.013,chrome)
    _cylinder(parent,"AeratorOpening",course[-1]-Vector3.UP*0.007,rad-0.003,0.002,recess)
    for x in [-0.082,0.082]:
        _cylinder(parent,"TapControlSocket",at+Vector3(float(x),0.014,0),0.024,0.026,chrome)
        _box(parent,"TapLever",at+Vector3(float(x),0.029,-0.014),Vector3(0.026,0.014,0.056),chrome,0.005)

func _strainer(parent: Node3D,at: Vector3,radius: float) -> void:
    _cylinder(parent,"DrainSeat",at+Vector3.UP*0.003,radius,0.006,chrome)
    for i in range(6):
        var angle := TAU*float(i)/6.0
        var p := at+Vector3(cos(angle)*radius*0.55,0.0065,sin(angle)*radius*0.55)
        _cylinder(parent,"DrainPerforation",p,0.0031,0.0018,recess)

func washroom_surfaces(bath: Node3D) -> void:
    var floor_finish := Color(0.46,0.49,0.45)
    var wall_finish := Color(0.75,0.75,0.68)
    _tile_course(bath,"CeramicFloor",Vector3(3.53,0.008,-2.051),Vector2(1.46,1.84),Vector2i(6,8),
        floor_finish,Vector3(-PI*0.5,0,0),0.78)
    _tile_course(bath,"ToiletSplashback",Vector3(3.53,0.705,-2.972),Vector2(1.46,1.19),Vector2i(6,6),
        wall_finish,Vector3.ZERO,0.53)
    _tile_course(bath,"BasinSplashback",Vector3(4.284,0.975,-1.83),Vector2(1.10,0.678),Vector2i(5,4),
        wall_finish,Vector3(0,-PI*0.5,0),0.50)
    for placement in [Vector3(3.53,1.307,-2.966),Vector3(4.273,1.320,-1.83)]:
        var at: Vector3 = placement
        var back_wall := at.x<4.0
        _box(bath,"TileEdgeTrim",at,Vector3(1.47,0.025,0.020) if back_wall else Vector3(0.018,0.028,1.115),ceramic)
    var sill := CONCRETE.duplicate() as StandardMaterial3D
    sill.normal_scale = 0.14
    sill.ao_light_affect = 0.09
    _box(bath,"StoneThreshold",Vector3(3.515,0.005,-1.071),Vector3(0.918,0.010,0.158),sill,0.002)

func toilet(parent: Node3D) -> void:
    var toilet_profile := _loft("CeramicPan",[
        Vector4(0.001,0.101,0.147,-0.040),Vector4(0.014,0.115,0.157,-0.040),
        Vector4(0.053,0.122,0.163,-0.037),Vector4(0.195,0.108,0.124,-0.042),
        Vector4(0.255,0.129,0.163,-0.019),Vector4(0.300,0.163,0.201,0.009),
        Vector4(0.392,0.181,0.241,0.041),Vector4(0.414,0.180,0.243,0.042),
        Vector4(0.423,0.170,0.235,0.042),Vector4(0.423,0.143,0.197,0.043),
        Vector4(0.406,0.137,0.187,0.044),Vector4(0.357,0.114,0.156,0.036),
        Vector4(0.283,0.068,0.091,0.014),Vector4(0.258,0.039,0.049,-0.005),
        Vector4(0.249,0.011,0.015,-0.012)
    ])
    _mesh(parent,"CeramicPan",toilet_profile,Vector3.ZERO,ceramic)
    _cylinder(parent,"TrapOpening",Vector3(0,0.247,-0.012),0.021,0.011,recess)
    var rim := _loft("SoftSeatRing",[
        Vector4(0.426,0.174,0.234,0.041),Vector4(0.434,0.181,0.242,0.041),
        Vector4(0.445,0.179,0.241,0.041),Vector4(0.452,0.164,0.226,0.041),
        Vector4(0.449,0.142,0.197,0.043),Vector4(0.442,0.135,0.193,0.043),
        Vector4(0.425,0.140,0.197,0.043),Vector4(0.426,0.174,0.234,0.041),
    ])
    _mesh(parent,"SeatRing",rim,Vector3.ZERO,opal)
    _box(parent,"FormedCistern",Vector3(0,0.632,-0.145),Vector3(0.355,0.374,0.173),ceramic,0.032)
    _box(parent,"CisternGasket",Vector3(0,0.809,-0.145),Vector3(0.347,0.009,0.166),recess,0.003)
    _box(parent,"CisternLid",Vector3(0,0.828,-0.145),Vector3(0.369,0.029,0.180),opal,0.012)
    _cylinder(parent,"FlushButton",Vector3(0,0.847,-0.145),0.025,0.009,chrome)
    for side in [-1.0,1.0]:
        _box(parent,"MetalHinge",Vector3(float(side)*0.108,0.455,-0.153),Vector3(0.062,0.033,0.047),chrome,0.009)
    _tube(parent,"SupplyPipe",[
        Vector3(-0.14,0.075,-0.277),Vector3(-0.14,0.246,-0.277),
        Vector3(-0.16,0.403,-0.267),Vector3(-0.128,0.495,-0.230)
    ],0.009,stainless)
    GEOMETRY.merge_direct(parent,"ToiletSurfaces")

func basin(parent: Node3D) -> void:
    var basin_profile := _loft("CompactCeramicBasin",[
        Vector4(0,0.071,0.108,0),Vector4(0.035,0.119,0.164,0),
        Vector4(0.084,0.168,0.223,0),Vector4(0.110,0.179,0.230,0),
        Vector4(0.125,0.175,0.224,0),Vector4(0.128,0.153,0.203,0),
        Vector4(0.113,0.142,0.194,0),Vector4(0.056,0.092,0.138,0),
        Vector4(0.039,0.019,0.020,0),
    ],0.063)
    _mesh(parent,"CeramicBasin",basin_profile,Vector3(0,0.738,0),ceramic)
    _strainer(parent,Vector3(0,0.777,0),0.025)
    var deck := Node3D.new()
    deck.name = "WallTapDeck"
    deck.position = Vector3(0.126,0.863,0)
    deck.rotation.y = PI*0.5
    parent.add_child(deck)
    _tap(deck,Vector3.ZERO,true)
    GEOMETRY.merge_direct(deck,"TapSurfaces")
    _tube(parent,"WasteTrap",[
        Vector3(0,0.742,0),Vector3(0,0.530,0),Vector3(0.026,0.479,0),
        Vector3(0.076,0.479,0),Vector3(0.123,0.531,0),Vector3(0.189,0.531,0)
    ],0.019,stainless)
    for z in [-0.151,0.151]:
        _box(parent,"WallBracket",Vector3(0.131,0.759,float(z)),Vector3(0.102,0.036,0.023),iron)
    GEOMETRY.merge_direct(parent,"BasinSurfaces")

func bowl(parent: Node3D,at: Vector3,radius: float,height: float) -> void:
    var profile: Array[Vector4] = [
        Vector4(0,0.002,0.002,0),Vector4(0,radius*0.55,radius*0.55,0),
        Vector4(height*0.36,radius*0.76,radius*0.76,0),Vector4(height*0.84,radius*0.96,radius*0.96,0),
        Vector4(height*0.94,radius,radius,0),Vector4(height,radius*0.97,radius*0.97,0),
        Vector4(height*0.97,radius*0.93,radius*0.93,0),Vector4(height*0.78,radius*0.90,radius*0.90,0),
        Vector4(height*0.17,radius*0.52,radius*0.52,0),Vector4(height*0.12,0.002,0.002,0),
    ]
    _mesh(parent,"FormedEnamelBowl",_loft("Bowl%.3f:%.3f" % [radius,height],profile),at,enamel)

func planter(parent: Node3D,at: Vector3,radius: float,clay: Material) -> void:
    var profile: Array[Vector4] = [
        Vector4(0,radius*0.60,radius*0.60,0),Vector4(0.012,radius*0.61,radius*0.61,0),
        Vector4(0.145,radius,radius,0),Vector4(0.155,radius*1.05,radius*1.05,0),
        Vector4(0.171,radius*1.05,radius*1.05,0),Vector4(0.173,radius*0.91,radius*0.91,0),
        Vector4(0.162,radius*0.87,radius*0.87,0),Vector4(0.017,radius*0.49,radius*0.49,0),
        Vector4(0.015,0.013,0.013,0),
    ]
    _mesh(parent,"TerracottaPot",_loft("Pot%.3f" % radius,profile),at,clay)

func tea_towel(parent: Node3D,at: Vector3,yaw: float,tint: Color) -> void:
    var finish := _material(Color.WHITE,0.98,0.0)
    finish.cull_mode = BaseMaterial3D.CULL_DISABLED
    finish.vertex_color_use_as_albedo = true
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    const CORNERS: Array[Vector2i] = [
        Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),
    ]
    for row in range(12):
        for column in range(16):
            for corner in CORNERS:
                var u := float(column+corner.x)/16.0
                var v := float(row+corner.y)/12.0
                var x := (u-0.5)*(0.212+v*0.016)
                var d := sin(u*TAU*3.0+v*0.53)*(0.006+v*0.013)
                var fold := sin(v*PI)*0.017
                var edging := u<0.1 or u>0.90 or v>0.90
                st.set_color(tint.darkened(0.16) if edging else tint)
                st.set_uv(Vector2(u,v))
                st.add_vertex(Vector3(x,-v*0.273+sin(u*TAU)*0.006*v,-d-fold))
    st.generate_normals()
    st.index()
    var towel := _mesh(parent,"BoundClothTowel",st.commit(),at,finish)
    towel.rotation.y = yaw

func ceiling_fixture(parent: Node3D,at: Vector3,mode: String) -> void:
    var fixture := Node3D.new()
    fixture.name = "DomesticCeilingFixture"
    fixture.position = at
    parent.add_child(fixture)
    _cylinder(fixture,"CeilingRose",Vector3(0,-0.023,0),0.074,0.046,ceramic)
    var drop := 0.17 if mode=="workshop" else 0.28
    _tube(fixture,"PendantStem",[Vector3(0,-0.03,0),Vector3(0,-drop,0)],0.012,iron)
    var shade := _loft("EnamelShade",[
        Vector4(-0.12,0.179,0.179,0),Vector4(-0.114,0.185,0.185,0),
        Vector4(-0.102,0.183,0.183,0),Vector4(-0.070,0.158,0.158,0),
        Vector4(-0.018,0.096,0.096,0),Vector4(0.005,0.043,0.043,0),
        Vector4(0.005,0.032,0.032,0),Vector4(-0.024,0.088,0.088,0),
        Vector4(-0.080,0.156,0.156,0),Vector4(-0.113,0.175,0.175,0),
        Vector4(-0.12,0.179,0.179,0),
    ])
    var shade_paint := iron if mode=="workshop" else enamel
    _mesh(fixture,"SpunShade",shade,Vector3(0,-drop,0),shade_paint)
    _cylinder(fixture,"LampHolder",Vector3(0,-drop-0.014,0),0.034,0.058,ceramic)
    var diffuser := SphereMesh.new()
    diffuser.radius = 0.059
    diffuser.height = 0.107
    diffuser.radial_segments = 20
    diffuser.rings = 8
    _mesh(fixture,"OpalBulb",diffuser,Vector3(0,-drop-0.083,0),opal)
    GEOMETRY.merge_direct(fixture,"FittingSurfaces")


# Existing cabinet collision and appliance positions remain authoritative.
# Detail stays on the door faces or above the draining board.
func _sink_finish(body: Node3D,width: float,board_x: float,top_y: float) -> void:
    var group := Node3D.new()
    group.name = "KitchenFinish"
    body.add_child(group)
    var frame := TIMBER.duplicate() as StandardMaterial3D
    frame.albedo_color = Color(0.58,0.55,0.48)
    var inset := TIMBER.duplicate() as StandardMaterial3D
    inset.albedo_color = Color(0.68,0.65,0.58)
    var oxidized := _material(Color(0.30,0.29,0.24),0.74,0.42)
    for side in [-1.0,1.0]:
        var x := float(side)*width*0.25
        var door_width := width*0.5-0.018
        # Recess-like inset field framed by two narrow upright stiles.
        _box(group,"DoorInset",Vector3(x,0.435,-0.304),Vector3(door_width-0.102,0.47,0.008),inset,0.002)
        for edge in [-1.0,1.0]:
            _box(group,"DoorStile",Vector3(x+float(edge)*(door_width*0.5-0.024),0.456,-0.309),Vector3(0.042,0.59,0.012),frame,0.003)
        for y in [0.21,0.63]:
            _box(group,"HingePlate",Vector3(x+float(side)*(door_width*0.5-0.022),float(y),-0.318),Vector3(0.026,0.044,0.005),oxidized,0.002)
    # Soap and sponge sit against the rear edge of the draining board,
    # never in the bowl, tap controls, or interaction approach.
    var soap := _material(Color(0.52,0.55,0.43),0.88,0.0)
    var sponge := _material(Color(0.48,0.43,0.25),0.99,0.0)
    _box(group,"SoapTray",Vector3(board_x,top_y+0.016,0.205),Vector3(0.115,0.015,0.077),enamel,0.006)
    _box(group,"WornSoap",Vector3(board_x-0.012,top_y+0.038,0.205),Vector3(0.077,0.030,0.048),soap,0.012)
    _box(group,"WornSponge",Vector3(board_x,top_y+0.026,-0.195),Vector3(0.083,0.032,0.063),sponge,0.006)
    GEOMETRY.merge_direct(group,"KitchenDetailSurfaces")

# Hollow pressed enamel bath; existing box collision proxies are retained
# by the caller. Rounded profile follows their 0.72 x 1.65 m footprint.
func cottage_bathtub(tub: Node3D) -> void:
    for child in tub.get_children():
        if child is StaticBody3D:
            var old := child.get_node_or_null("Surface") as MeshInstance3D
            if old!=null:
                old.hide()
    for label in ["Drain","TapBlock"]:
        var old := tub.get_node_or_null(label) as MeshInstance3D
        if old!=null:
            old.hide()
    var finish := Node3D.new()
    finish.name = "EnamelBathFinish"
    tub.add_child(finish)
    var pan := _loft("CottageDeepEnamelBath",[
        Vector4(0.13,0.27,0.67,0),Vector4(0.19,0.30,0.71,0),
        Vector4(0.43,0.345,0.805,0),Vector4(0.55,0.36,0.825,0),
        Vector4(0.575,0.355,0.82,0),Vector4(0.575,0.31,0.775,0),
        Vector4(0.545,0.299,0.755,0),Vector4(0.32,0.245,0.67,0.025),
        Vector4(0.242,0.205,0.60,0.025),Vector4(0.232,0.05,0.12,0.48),
        Vector4(0.232,0.012,0.012,0.54)
    ],0.125)
    _mesh(finish,"HollowEnamelBath",pan,Vector3.ZERO,enamel)
    for x in [-0.22,0.22]:
        for z in [-0.54,0.54]:
            _box(finish,"BathFoot",Vector3(x,0.07,z),Vector3(0.09,0.14,0.10),iron,0.012)
    _strainer(finish,Vector3(0,0.234,0.54),0.027)
    _tap(finish,Vector3(0,0.575,0.785),true)
    _cylinder(finish,"OverflowCover",Vector3(0,0.443,0.752),0.027,0.012,chrome).rotation.x=PI*0.5
    GEOMETRY.merge_direct(finish,"EnamelBathSurfaces")
    tub.set_meta("bath_finish_revision","pressed_enamel_v2")

func cottage_washroom(bath: Node3D) -> void:
    # Original floor remains the only floor collider; replace its visual
    # tile slab with individually beveled tiles and real grout gaps.
    var slab := bath.get_node_or_null("TiledFloor") as MeshInstance3D
    if slab!=null:
        slab.hide()
    _tile_course(bath,"CeramicFloor",Vector3(2.70,0.008,-2.51),Vector2(3.25,4.72),Vector2i(13,19),
        Color(0.49,0.51,0.47),Vector3(-PI*0.5,0,0),0.78)
    _tile_course(bath,"BasinWallTiles",Vector3(4.354,0.97,-1.35),Vector2(1.06,0.84),Vector2i(5,4),
        Color(0.70,0.72,0.66),Vector3(0,-PI*0.5,0),0.55)
    _tile_course(bath,"BathWallTiles",Vector3(4.354,0.78,-3.78),Vector2(1.82,1.16),Vector2i(8,5),
        Color(0.70,0.72,0.66),Vector3(0,-PI*0.5,0),0.55)
    _tile_course(bath,"ToiletWallTiles",Vector3(2.35,0.59,-4.857),Vector2(0.90,1.08),Vector2i(4,5),
        Color(0.70,0.72,0.66),Vector3.ZERO,0.55)
    var trim := _material(Color(0.48,0.49,0.45),0.66,0.0)
    _box(bath,"BathTileTopTrim",Vector3(4.344,1.374,-3.78),Vector3(0.022,0.028,1.84),trim,0.003)
    _box(bath,"BasinTileTopTrim",Vector3(4.344,1.404,-1.35),Vector3(0.022,0.028,1.08),trim,0.003)
    # Frame on the existing mirror, no fake live reflection or extra lights.
    for side in [-1.0,1.0]:
        _box(bath,"MirrorFrameEdge",Vector3(4.306,1.48,float(side)*0.25-1.35),Vector3(0.035,0.59,0.032),TIMBER,0.004)
        _box(bath,"MirrorFrameRail",Vector3(4.306,1.48+float(side)*0.285,-1.35),Vector3(0.035,0.032,0.50),TIMBER,0.004)
    var holder := Vector3(1.025,0.73,-4.15)
    _tube(bath,"RollHolder",[holder,holder+Vector3(0.07,0,0),holder+Vector3(0.07,0,0.14)],0.009,iron)
    var roll := _cylinder(bath,"PaperRoll",holder+Vector3(0.07,0,0.07),0.046,0.10,opal)
    roll.rotation.x = PI*0.5
    bath.set_meta("washroom_finish_revision","tiled_wet_room_v2")
