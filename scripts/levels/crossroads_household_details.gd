extends RefCounted
## Crossroads-specific residential identity. All small articles sit on existing
## furniture. New furniture is positioned in reserved side-room pockets.
const WOOD = preload("res://assets/materials/shared/wood.tres")
const FURNITURE_TIMBER = preload("res://assets/materials/architecture/timber.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const FIXTURES = preload("res://scripts/architecture/production_household_fixtures.gd")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const CASE_SURFACE = preload("res://assets/shaders/household_case_surface.gdshader")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const KITCHENS = ["chicken-yard","small-vegetable","vegetable","garden","well","laundry"]
const WORKSHOPS = ["firewood","workyard","equipment","stacked-wood"]
# Local, fictional traces of a hurried evacuation. No monster lore implied.
const HOUSE_NOTES := {
    "SouthWhiteYard":"Supper at six.\nLeave a plate for Dad.",
    "BlueSillSouth":"The bus never came.\nTry the south road.",
    "LonghouseNorthGarden":"Wood in the shed.\nKeep the door shut.",
    "OchreOrchard":"Keys on the table.\nBack before dark.",
    "BrickAndLeanTo":"Repair still unpaid.\nLeave the tools here.",
    "GreenWellsYard":"Water in the jugs.\nDo not use the well.",
    "WornWhiteHouse":"Washing still outside.\nTake the warm coats.",
    "BluePorchNorth":"Porch light on.\nWait for the others.",
    "OchreCollapsedFence":"Fence broke again.\nTake the back path.",
    "TheOldBrick":"Generator won't start.\nNeed a spare fuse.",
    "LastGreenCottage":"Lock up when you go.\nI'll be at the store.",
    "NorthernWhiteResidence":"No answer on radio.\nLeave this note here."
}
var timber: StandardMaterial3D
var dark: StandardMaterial3D
var enamel: StandardMaterial3D
var ceramic: StandardMaterial3D
var rim: StandardMaterial3D
var paper: StandardMaterial3D
var leather: StandardMaterial3D
var metal: StandardMaterial3D
var glass: StandardMaterial3D
var cloth: ShaderMaterial
var cache: Dictionary = {}
var fixtures = FIXTURES.new()
# Deliberately authored scenes rather than random clutter. Each property has
# a different sign of interruption, tied to its existing written story.
const EVACUATION_SCENES := {
    "SouthWhiteYard":"interrupted_meal",
    "BlueSillSouth":"packed_luggage",
    "LonghouseNorthGarden":"abandoned_repair",
    "OchreOrchard":"interrupted_meal",
    "BrickAndLeanTo":"abandoned_repair",
    "GreenWellsYard":"water_warning",
    "WornWhiteHouse":"packed_luggage",
    "BluePorchNorth":"packed_luggage",
    "OchreCollapsedFence":"broken_frame",
    "TheOldBrick":"abandoned_repair",
    "LastGreenCottage":"interrupted_meal",
    "NorthernWhiteResidence":"broken_frame",
}

func _mat(color: Color,roughness: float,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _init() -> void:
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.65,0.57,0.46)
    timber.ao_light_affect = 0.12
    dark = WOOD.duplicate() as StandardMaterial3D
    dark.albedo_color = Color(0.40,0.35,0.29)
    dark.ao_light_affect = 0.12
    enamel = _mat(Color(0.78,0.80,0.72),0.42)
    ceramic = _mat(Color(0.90,0.85,0.71),0.38)
    rim = _mat(Color(0.15,0.25,0.34),0.47)
    paper = _mat(Color(0.79,0.72,0.57),0.94)
    leather = _mat(Color(0.32,0.19,0.12),0.83)
    metal = _mat(Color(0.21,0.23,0.22),0.55,0.55)
    glass = _mat(Color(0.28,0.42,0.26),0.27)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.albedo_color.a = 0.77
    var shader := Shader.new()
    shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(0.62,0.66,0.48,1.0);
uniform float draft_strength = 0.0;
void vertex(){
    // Fixed rod, restrained movement toward the free lower hem.
    float hem=UV.y*UV.y;
    vec3 origin=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
    float gust=sin(TIME*0.74+origin.x*0.18+origin.z*0.11);
    VERTEX.z+=hem*draft_strength*(0.65*gust+0.35*sin(TIME*1.33+UV.x*3.7));
}
void fragment(){
    float warp=sin(UV.x*450.0)*sin(UV.y*580.0);
    float stripe=smoothstep(0.36,0.46,abs(sin(UV.x*41.0)));
    ALBEDO=tint.rgb*(0.89+0.11*stripe+0.045*warp);
    ROUGHNESS=0.96;
}
"""
    cloth = ShaderMaterial.new()
    cloth.shader = shader

func _visual(parent: Node3D,label: String,mesh: Mesh,at: Vector3,mat: Material,turn: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = mesh
    v.material_override = mat
    v.position = at
    v.rotation = turn
    parent.add_child(v)
    return v

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,turn: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _visual(parent,label,mesh,at,mat,turn)

func _tube(parent: Node3D,label: String,a: Vector3,b: Vector3,r0: float,r1: float,mat: Material) -> void:
    var length := a.distance_to(b)
    var mesh := CylinderMesh.new()
    mesh.height = length
    mesh.bottom_radius = r0
    mesh.top_radius = r1
    mesh.radial_segments = 12
    mesh.rings = 1
    var v := _visual(parent,label,mesh,(a+b)*0.5,mat)
    var axis := (b-a).normalized()
    v.basis = Basis(Quaternion(Vector3.UP,axis))

func _ring(parent: Node3D,label: String,at: Vector3,inner: float,outer: float,mat: Material,turn: Vector3=Vector3.ZERO) -> void:
    var mesh := TorusMesh.new()
    mesh.inner_radius = inner
    mesh.outer_radius = outer
    mesh.rings = 24
    mesh.ring_segments = 10
    _visual(parent,label,mesh,at,mat,turn)

func _lathe(key: String,profile: Array[Vector2]) -> ArrayMesh:
    if cache.has(key):
        return cache[key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    const SIDES := 32
    for j in range(profile.size()-1):
        var a := profile[j]
        var b := profile[j+1]
        var slope := b-a
        var n2 := Vector2(slope.y,-slope.x).normalized()
        for i in range(SIDES):
            for index in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
                var angle := float(index.x)*TAU/float(SIDES)
                var p := profile[index.y]
                st.set_normal(Vector3(cos(angle)*n2.x,n2.y,sin(angle)*n2.x))
                st.set_uv(Vector2(float(index.x)/SIDES,float(index.y)/float(profile.size()-1)))
                st.add_vertex(Vector3(cos(angle)*p.x,p.y,sin(angle)*p.x))
    var result := st.commit()
    cache[key] = result
    return result

func _cup(root: Node3D,at: Vector3,paint: Material) -> void:
    var profile: Array[Vector2] = [Vector2(0.001,0),Vector2(0.033,0),Vector2(0.039,0.005),Vector2(0.047,0.069),Vector2(0.049,0.083),Vector2(0.046,0.087),Vector2(0.042,0.083),Vector2(0.041,0.016),Vector2(0.030,0.008),Vector2(0.001,0.008)]
    var cup := Node3D.new()
    cup.name = "EnamelMug"
    cup.position = at
    root.add_child(cup)
    _visual(cup,"HollowVessel",_lathe("mug",profile),Vector3.ZERO,paint)
    _ring(cup,"RolledRim",Vector3(0,0.085,0),0.044,0.050,rim)
    _ring(cup,"LoopHandle",Vector3(0.067,0.046,0),0.021,0.029,paint,Vector3(PI*0.5,0,0))

func _plate(root: Node3D,at: Vector3) -> void:
    var profile: Array[Vector2] = [Vector2(0.001,0),Vector2(0.060,0),Vector2(0.067,0.006),Vector2(0.118,0.022),Vector2(0.122,0.027),Vector2(0.118,0.031),Vector2(0.104,0.028),Vector2(0.062,0.010),Vector2(0.001,0.010)]
    _visual(root,"GlazedPlate",_lathe("plate",profile),at,ceramic)
    _ring(root,"PaintedEdge",at+Vector3.UP*0.028,0.114,0.120,rim)

func _jar(root: Node3D,at: Vector3) -> void:
    var profile: Array[Vector2] = [Vector2(0.001,0),Vector2(0.043,0),Vector2(0.051,0.011),Vector2(0.051,0.120),Vector2(0.037,0.139),Vector2(0.037,0.154),Vector2(0.034,0.154),Vector2(0.034,0.140),Vector2(0.047,0.118),Vector2(0.047,0.012),Vector2(0.001,0.012)]
    _visual(root,"PreserveJar",_lathe("jar",profile),at,glass)
    _tube(root,"MetalLid",at+Vector3.UP*0.151,at+Vector3.UP*0.164,0.039,0.039,rim)
    _ring(root,"LidLip",at+Vector3.UP*0.153,0.036,0.041,rim)

func _book(root: Node3D,at: Vector3,yaw: float,cover: Material) -> void:
    var book := Node3D.new()
    book.name = "Notebook"
    book.position = at
    book.rotation.y = yaw
    root.add_child(book)
    _box(book,"Pages",Vector3(0,0.016,0),Vector3(0.15,0.024,0.218),paper)
    for y in [0.003,0.031]:
        _box(book,"ClothCover",Vector3(0,float(y),0),Vector3(0.164,0.006,0.229),cover)
    _box(book,"BoundSpine",Vector3(-0.079,0.016,0),Vector3(0.012,0.032,0.229),cover)
    for i in range(5):
        _box(book,"PageEdge",Vector3(0.075,0.007+float(i)*0.004,0),Vector3(0.0008,0.0011,0.210),dark)

func _tools(root: Node3D,at: Vector3) -> void:
    var tool := Node3D.new()
    tool.name = "HandTools"
    tool.position = at
    tool.rotation.y = -0.25
    root.add_child(tool)
    _tube(tool,"HammerHandle",Vector3(-0.14,0.020,0),Vector3(0.10,0.020,0),0.013,0.017,timber)
    _box(tool,"HammerHead",Vector3(0.10,0.026,0),Vector3(0.055,0.049,0.12),IRON)
    _tube(tool,"ScrewdriverGrip",Vector3(-0.14,0.015,0.10),Vector3(-0.035,0.015,0.10),0.014,0.017,leather)
    _tube(tool,"ScrewdriverShaft",Vector3(-0.035,0.015,0.10),Vector3(0.10,0.015,0.10),0.004,0.004,metal)
    _box(tool,"FlatTip",Vector3(0.108,0.015,0.10),Vector3(0.018,0.002,0.009),metal)

func _body(root: Node3D,label: String,at: Vector3,size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position.y = size.y*0.5
    body.add_child(hit)
    return body

func _chair(root: Node3D,at: Vector3) -> void:
    var body := _body(root,"KitchenChair",at,Vector3(0.47,0.94,0.48))
    # Seat faces the table (-Z); the back faces the nearby front wall.
    for x in [-0.18,0.18]:
        for z in [-0.18,0.18]:
            _tube(body,"TaperedLeg",Vector3(x*1.10,0.012,z*1.10),Vector3(x,0.44,z),0.019,0.027,timber)
        _tube(body,"BackUpright",Vector3(x,0.38,0.18),Vector3(x,0.91,0.215),0.027,0.022,dark)
        _tube(body,"SideStretcher",Vector3(x,0.20,-0.19),Vector3(x,0.20,0.19),0.014,0.014,dark)
    var seat_mat := FURNITURE_TIMBER.duplicate() as StandardMaterial3D
    seat_mat.albedo_color = Color(0.66,0.56,0.44)
    seat_mat.roughness = 0.96
    for i in range(3):
        _visual(body,"SeatBoard",GEOMETRY.bevelled_box(Vector3(0.137,0.035,0.43),0.006),Vector3(-0.139+float(i)*0.139,0.445,0),seat_mat)
    for h in [0.63,0.86]:
        _visual(body,"BackRail",GEOMETRY.bevelled_box(Vector3(0.39,0.085,0.031),0.006),Vector3(0,float(h),0.20),seat_mat)
    for x in [-0.18,0.18]:
        for z in [-0.18,0.18]:
            _box(body,"SeatJointPeg",Vector3(x,0.463,z),Vector3(0.013,0.002,0.013),dark)
    GEOMETRY.merge_direct(body,"ChairJoinerySurfaces")

func _range(root: Node3D,at: Vector3,half_depth: float,kind: String) -> void:
    var body := _body(root,"EnamelCookingRange",at,Vector3(0.74,0.91,0.61))
    fixtures.cook_range(body,kind)
    fixtures.kitchen_sink(root,at,half_depth,kind)

func _curtain(root: Node3D,x: float,z: float,top: float,window_width: float,material: ShaderMaterial) -> void:
    var mount := Node3D.new()
    mount.name = "WindowCurtains"
    mount.position = Vector3(x,top,z)
    root.add_child(mount)
    _tube(mount,"CurtainRod",Vector3(-window_width*0.64,0,0),Vector3(window_width*0.64,0,0),0.012,0.012,metal)
    for side in [-1.0,1.0]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        # Fabric folds, drape taper, curved hem and visible woven texture.
        for row in range(12):
            for col in range(20):
                for index in [Vector2i(col,row),Vector2i(col+1,row),Vector2i(col,row+1),Vector2i(col+1,row),Vector2i(col+1,row+1),Vector2i(col,row+1)]:
                    var u := float(index.x)/20.0
                    var v := float(index.y)/12.0
                    var edge := window_width*(0.54-u*0.30)+sin(v*PI)*u*0.055
                    var fold := sin(u*TAU*4.0)*0.026*(0.7+v*0.3)
                    st.set_uv(Vector2(u,v))
                    st.add_vertex(Vector3(float(side)*edge,-v*1.21+sin(u*TAU*4.0)*0.012*v, -0.035+fold))
        st.generate_normals()
        _visual(mount,"PleatedPanel",st.commit(),Vector3.ZERO,material)
        for i in range(5):
            var px := float(side)*window_width*(0.54-float(i)*0.075)
            _ring(mount,"CurtainRing",Vector3(px,-0.012,0),0.011,0.015,metal,Vector3(0,0,PI*0.5))

# Compact domestic objects occupy the clear front-right corner of the
# existing 1.30 x 0.72 m tabletop. No new physics or expedition targets.
func _domestic_trace(parent: Node3D,table_top: Vector3,mode: String,site_name: String) -> void:
    var trace := Node3D.new()
    trace.name = "DomesticTrace"
    trace.position = table_top+Vector3(0.47,0,0.23)
    parent.add_child(trace)
    var variant := posmod(site_name.hash(),4)
    if mode=="kitchen":
        trace.set_meta("kind","folded_kitchen_cloth")
        var tint := [Color(0.48,0.49,0.42),Color(0.49,0.40,0.35),Color(0.36,0.44,0.43),Color(0.57,0.53,0.44)]
        var textile := _mat(tint[variant],0.99)
        for i in range(3):
            _visual(trace,"FoldedLayer",GEOMETRY.bevelled_box(Vector3(0.19-float(i)*0.009,0.013,0.15),0.005),Vector3(0,0.0065+float(i)*0.012,0),textile)
        for x in [-0.066,0.066]:
            _box(trace,"WovenBorder",Vector3(x,0.037,0),Vector3(0.008,0.001,0.135),paper)
    elif mode=="workshop":
        trace.set_meta("kind","folding_rule")
        for i in range(3):
            _visual(trace,"RuleSegment",GEOMETRY.bevelled_box(Vector3(0.18,0.008,0.023),0.002),Vector3(0,0.004+float(i)*0.008,float(i)*0.006),timber)
        for i in range(9):
            var length := 0.012 if i%4==0 else 0.007
            _box(trace,"Graduation",Vector3(-0.075+float(i)*0.018,0.024,0.011),Vector3(0.001,0.001,length),dark)
        _tube(trace,"BrassPivot",Vector3(-0.078,0.023,0.012),Vector3(-0.078,0.027,0.012),0.005,0.005,metal)
    else:
        trace.set_meta("kind","stopped_clock")
        _visual(trace,"ClockCase",GEOMETRY.bevelled_box(Vector3(0.17,0.13,0.075),0.015),Vector3(0,0.075,0),dark)
        _tube(trace,"ClockBezel",Vector3(0,0.079,0.036),Vector3(0,0.079,0.044),0.055,0.055,metal)
        _tube(trace,"Dial",Vector3(0,0.079,0.044),Vector3(0,0.079,0.046),0.048,0.048,ceramic)
        for i in range(12):
            var angle := float(i)*TAU/12.0
            var offset := Vector3(sin(angle)*0.040,cos(angle)*0.040,0)
            _box(trace,"HourMark",Vector3(0,0.079,0.047)+offset,Vector3(0.002,0.007,0.001),dark,Vector3(0,0,-angle))
        var hour_angle := 1.6+float(variant)*0.42
        var minute_angle := 4.3-float(variant)*0.31
        for hand in [Vector2(hour_angle,0.023),Vector2(minute_angle,0.034)]:
            var a := Vector3(0,0.079,0.049)
            var b := a+Vector3(sin(hand.x)*hand.y,cos(hand.x)*hand.y,0)
            _tube(trace,"StoppedHand",a,b,0.0015,0.0015,dark)
        for x in [-0.055,0.055]:
            _box(trace,"ClockFoot",Vector3(x,0.005,0),Vector3(0.025,0.010,0.065),metal)
    GEOMETRY.merge_direct(trace,"DomesticTraceSurfaces")

func _case_material(tint: Color,woven: bool,roughness: float) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = CASE_SURFACE
    material.set_shader_parameter("base_tint",tint)
    material.set_shader_parameter("woven",woven)
    material.set_shader_parameter("surface_roughness",roughness)
    return material

func _case_piece(root: Node3D,label: String,at: Vector3,size: Vector3,radius: float,material: Material,turn: Vector3=Vector3.ZERO) -> void:
    _visual(root,label,GEOMETRY.bevelled_box(size,radius),at,material,turn)

func _case_piping(root: Node3D,label: String,y: float,half_x: float,half_z: float,material: Material) -> void:
    var points: Array[Vector3] = []
    var radius := 0.018
    for i in range(4):
        var angle := float(i)*PI*0.5
        var center := Vector2(signf(cos(angle+PI*0.25))*(half_x-radius),signf(sin(angle+PI*0.25))*(half_z-radius))
        for j in range(5):
            var a := angle+float(j)*PI/8.0
            points.append(Vector3(center.x+cos(a)*radius,y,center.y+sin(a)*radius))
    points.append(points[0])
    _visual(root,label,GEOMETRY.tube(points,0.0026,8),Vector3.ZERO,material)

# A real shallow travel case, open on its rear hinge. It remains a decorative
# evacuation trace, never a search source or obstruction.
func _packed_case(bag: Node3D,site_name: String) -> void:
    var variant := posmod(site_name.hash(),3)
    var shell := _case_material([Color(0.27,0.16,0.095),Color(0.23,0.155,0.105),Color(0.30,0.20,0.125)][variant],false,0.84)
    var binding := _case_material(Color(0.115,0.075,0.05),false,0.88)
    var liner := _case_material(Color(0.41,0.37,0.29),true,0.97)
    var shirt := _case_material(Color(0.39,0.40,0.34),true,0.97)
    var knit := _case_material(Color(0.20,0.265,0.30),true,0.98)
    var hardware := _mat(Color(0.29,0.25,0.17),0.63,0.62)
    var stitch := _mat(Color(0.46,0.37,0.25),0.98)
    bag.set_meta("asset_revision","lined_travel_case_v2")
    # Separate bottom and four walls; the contents actually sit in a cavity.
    _case_piece(bag,"ShellFloor",Vector3(0,0.012,0),Vector3(0.32,0.024,0.31),0.008,shell)
    for side in [-1.0,1.0]:
        var sign_side := float(side)
        _case_piece(bag,"LongShellWall",Vector3(sign_side*0.150,0.065,0),Vector3(0.020,0.102,0.31),0.005,shell)
        _case_piece(bag,"EndShellWall",Vector3(0,0.065,sign_side*0.145),Vector3(0.28,0.102,0.020),0.005,shell)
        _case_piece(bag,"LinedSide",Vector3(sign_side*0.138,0.065,0),Vector3(0.004,0.085,0.275),0.0008,liner)
        _case_piece(bag,"LinedEnd",Vector3(0,0.065,sign_side*0.133),Vector3(0.276,0.085,0.004),0.0008,liner)
    _case_piece(bag,"LinedFloor",Vector3(0,0.026,0),Vector3(0.276,0.005,0.266),0.001,liner)
    _case_piping(bag,"BottomBinding",0.016,0.158,0.153,binding)
    _case_piping(bag,"UpperBinding",0.117,0.158,0.153,binding)
    # Rim stitch lines are subtle at normal gameplay distance.
    for i in range(22):
        var x := -0.128+float(i)*0.012
        for z in [-0.156,0.156]:
            _box(bag,"RimStitch",Vector3(x,0.102,z),Vector3(0.006,0.0016,0.0018),stitch)
    var lid := Node3D.new()
    lid.name = "RearHingeLid"
    lid.position = Vector3(0,0.117,-0.145)
    lid.rotation.x = -1.18
    bag.add_child(lid)
    _case_piece(lid,"LeatherLid",Vector3(0,0.011,0.145),Vector3(0.32,0.024,0.30),0.010,shell)
    _case_piece(lid,"RecessedLidLining",Vector3(0,-0.003,0.145),Vector3(0.282,0.006,0.263),0.001,liner)
    var lid_trim := Node3D.new()
    lid_trim.position.z = 0.145
    lid.add_child(lid_trim)
    _case_piping(lid_trim,"LidBinding",0.0,0.158,0.148,binding)
    _case_piece(lid,"LiningPocket",Vector3(0,-0.010,0.158),Vector3(0.235,0.011,0.14),0.003,liner)
    _case_piece(lid,"PocketHem",Vector3(0,-0.016,0.222),Vector3(0.238,0.004,0.010),0.001,binding)
    for x in [-0.105,0.105]:
        _case_piece(bag,"HingeLeaf",Vector3(x,0.091,-0.157),Vector3(0.040,0.039,0.006),0.0015,hardware)
        _tube(bag,"HingePin",Vector3(x-0.021,0.117,-0.150),Vector3(x+0.021,0.117,-0.150),0.005,0.005,hardware)
        _case_piece(lid,"LidHingeLeaf",Vector3(x,0.013,0.018),Vector3(0.039,0.007,0.035),0.0015,hardware)
        _case_piece(bag,"LatchBackplate",Vector3(x,0.084,0.158),Vector3(0.035,0.042,0.005),0.002,hardware)
        _case_piece(bag,"OpenLatch",Vector3(x,0.063,0.166),Vector3(0.024,0.036,0.008),0.002,hardware,Vector3(0.40,0,0))
        for y in [0.072,0.096]:
            _tube(bag,"LatchRivet",Vector3(x,float(y),0.161),Vector3(x,float(y),0.164),0.0025,0.0025,hardware)
    var handle_points: Array[Vector3] = [Vector3(-0.065,0.053,0.158),Vector3(-0.057,0.044,0.178),Vector3(-0.038,0.039,0.189),Vector3(0.038,0.039,0.189),Vector3(0.057,0.044,0.178),Vector3(0.065,0.053,0.158)]
    _visual(bag,"CurvedLeatherHandle",GEOMETRY.tube(handle_points,0.009,10),Vector3.ZERO,binding)
    for x in [-0.067,0.067]:
        _case_piece(bag,"HandleMount",Vector3(x,0.052,0.159),Vector3(0.025,0.027,0.006),0.002,hardware)
    # The fabric is rounded and layered, with a folded edge and seam.
    _case_piece(bag,"FoldedSweater",Vector3(-0.038,0.052,0.019),Vector3(0.18,0.043,0.20),0.010,knit,Vector3(0,0.05,0))
    _case_piece(bag,"SweaterFold",Vector3(-0.038,0.071,0.092),Vector3(0.17,0.021,0.035),0.005,knit)
    _case_piece(bag,"FoldedShirt",Vector3(-0.040,0.092,0.012),Vector3(0.167,0.037,0.174),0.008,shirt,Vector3(0,-0.09,0))
    _case_piece(bag,"ShirtFold",Vector3(-0.043,0.108,0.071),Vector3(0.148,0.013,0.047),0.003,shirt)
    _case_piece(bag,"PaperDocument",Vector3(0.083,0.047,-0.012),Vector3(0.075,0.011,0.126),0.002,paper,Vector3(0,0.12,0))
    _case_piece(bag,"DocumentCover",Vector3(0.083,0.054,-0.012),Vector3(0.079,0.004,0.130),0.001,liner,Vector3(0,0.12,0))
    _case_piece(bag,"LuggageTag",Vector3(0.086,0.112,0.055),Vector3(0.050,0.004,0.074),0.001,paper,Vector3(0,-0.3,0))
    GEOMETRY.merge_direct(lid_trim,"LidEdgeSurfaces")
    GEOMETRY.merge_direct(lid,"LidSurfaces")
    GEOMETRY.merge_direct(bag,"LuggageSurfaces")

func _household_letter(details: Node3D,bed: Node3D,table_top: Vector3,site_name: String) -> void:
    var text: String = HOUSE_NOTES.get(site_name,"")
    if text.is_empty():
        return
    # The benchmark keeps its existing bedside letter. Other homes put the
    # letter on the clear front-left tabletop, above the table collision.
    var note_at := bed.position+Vector3(0.12,0.58,-0.04)
    if site_name!="SouthWhiteYard":
        note_at = table_top+Vector3(-0.28,0.010,0.21)
    var note := _box(details,"AbandonedFoldedLetter",note_at,Vector3(0.16,0.009,0.12),paper,Vector3(0,-0.38,0))
    _box(note,"FoldSeam",Vector3(0,0.005,0),Vector3(0.15,0.001,0.002),dark)
    var writing := Label3D.new()
    writing.name = "HouseholdNote"
    writing.text = text
    writing.font_size = 48
    writing.pixel_size = 0.00022
    writing.modulate = Color(0.16,0.13,0.10)
    writing.outline_size = 0
    writing.rotation.x = -PI*0.5
    writing.position.y = 0.0065
    writing.shaded = true
    note.add_child(writing)
    # Retain lore text and the original prop for later restoration.
    note.hide()
    details.set_meta("story_note",writing.text)
    if site_name!="SouthWhiteYard":
        var clue := StaticBody3D.new()
        clue.name = "LetterTarget"
        clue.position.y = 0.006
        clue.collision_layer = 0
        clue.collision_mask = 0
        METADATA.set_target(clue,"clue_home_"+site_name)
        clue.set_meta(METADATA.CLUE_TEXT,writing.text)
        note.add_child(clue)
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.16,0.014,0.12)
        hit.shape = shape
        clue.add_child(hit)

# Grounded signs of a hurried departure, attached to existing furniture.
# No new lights, collision, loot, or threat stimuli.
func _evacuation_trace(details: Node3D,bed: Node3D,table_top: Vector3,cabinet: Node3D,site_name: String,scene: String) -> void:
    var trace := Node3D.new()
    trace.name = "EvacuationTrace"
    details.add_child(trace)
    trace.set_meta("scene",scene)
    var soot := _mat(Color(0.19,0.17,0.13),0.98)
    var faded := _mat(Color(0.48,0.43,0.34),0.94)
    var dull_glass := _mat(Color(0.40,0.43,0.40),0.45)
    match scene:
        "packed_luggage":
            # Bed-foot left pocket; replaces the earlier unfinished bundle.
            var bag := Node3D.new()
            bag.name = "HalfPackedCase"
            bag.position = bed.position+Vector3(-0.23,0.568,0.67)
            trace.add_child(bag)
            _packed_case(bag,site_name)
        "interrupted_meal":
            # Behind the existing plate and mug arrangement, not the letter.
            var at := table_top+Vector3(-0.26,0,-0.285)
            var napkin := _box(trace,"CrumpledNapkin",at+Vector3(0,0.011,0),Vector3(0.12,0.022,0.10),faded,Vector3(0,-0.28,0))
            for j in range(3):
                _box(napkin,"Crease",Vector3(-0.041+float(j)*0.035,0.013,0),Vector3(0.009,0.007,0.08),paper,Vector3(0,0.18,0))
            # A simple chipped spoon beside the napkin.
            _tube(trace,"SpoonHandle",at+Vector3(0.092,0.009,-0.015),at+Vector3(0.17,0.009,-0.015),0.005,0.006,metal)
            var bowl_mesh := SphereMesh.new()
            bowl_mesh.radius = 0.018
            bowl_mesh.height = 0.036
            bowl_mesh.radial_segments = 12
            bowl_mesh.rings = 6
            var spoon := _visual(trace,"SpoonBowl",bowl_mesh,at+Vector3(0.183,0.009,-0.015),metal)
            spoon.scale = Vector3(1.3,0.15,0.70)
        "abandoned_repair":
            # A cabinet-top maintenance scene, isolated from drawer pulls.
            var at := cabinet.position+Vector3(-0.24,1.52,0.145)
            _box(trace,"DisconnectedFuse",at+Vector3(0,0.013,0),Vector3(0.075,0.026,0.029),ceramic)
            for x in [-0.036,0.036]:
                _box(trace,"FuseContact",at+Vector3(x,0.013,0),Vector3(0.009,0.027,0.030),metal)
            _box(trace,"FrayedInsulation",at+Vector3(0.12,0.013,0),Vector3(0.085,0.019,0.031),soot,Vector3(0,-0.34,0))
            for j in range(4):
                _tube(trace,"ExposedWire",at+Vector3(0.155,0.012,float(j)*0.004-0.007),at+Vector3(0.195,0.013,float(j)*0.008-0.013),0.0014,0.0014,metal)
        "water_warning":
            # Label the existing washing bowl; no real liquid simulation.
            var at := cabinet.position+Vector3(0.17,1.527,-0.16)
            var tag := _box(trace,"WaterWarningTag",at,Vector3(0.13,0.007,0.09),paper)
            var warning := Label3D.new()
            warning.name = "DoNotDrink"
            warning.text = "DO NOT DRINK"
            warning.font_size = 36
            warning.pixel_size = 0.00019
            warning.modulate = Color(0.23,0.12,0.09)
            warning.outline_size = 0
            warning.shaded = true
            warning.rotation.x = -PI*0.5
            warning.position.y = 0.005
            tag.add_child(warning)
            tag.hide()
        "broken_frame":
            # Reuse the back edge of the bed rather than litter the floor.
            var at := bed.position+Vector3(0.23,0.57,0.32)
            var frame := _box(trace,"BrokenPhotoFrame",at,Vector3(0.18,0.023,0.13),dark,Vector3(0,0.27,0))
            _box(frame,"FadedBacking",Vector3(0,0.014,0),Vector3(0.145,0.004,0.098),paper)
            for j in range(3):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                for p in [Vector3(-0.064+float(j)*0.043,0.018,-0.04),Vector3(-0.021+float(j)*0.043,0.018,-0.031),Vector3(-0.05+float(j)*0.043,0.018,0.029)]:
                    st.set_normal(Vector3.UP)
                    st.add_vertex(p)
                _visual(frame,"CrackedGlazing",st.commit(),Vector3.ZERO,dull_glass)
            _box(frame,"MissingCornerScar",Vector3(0.083,0.016,0.05),Vector3(0.023,0.008,0.022),faded)
    trace.set_meta("source_story",site_name)
    # Preserve children of the frame, napkin and warning tag; hiding their
    # parent meshes during batching would hide their details as well.

func dress(root: Node3D,room: Node3D,kind: String,dimensions: Vector2,y: float,site: Dictionary) -> Dictionary:
    var details := Node3D.new()
    details.name = "HouseholdDetails"
    root.add_child(details)
    var table := room.get_node("WorkTable") as Node3D
    var cabinet := room.get_node("StorageCabinet") as Node3D
    var half := dimensions*0.5
    var site_name := str(site["name"])
    var identity := str(site.get("garden",""))
    var mode := "kitchen" if identity in KITCHENS else ("workshop" if identity in WORKSHOPS else "quiet_home")
    details.set_meta("identity",mode)
    var ceiling := 2.99 if kind in ["blue_sill","lane_brick"] else 3.07
    fixtures.ceiling_fixture(details,Vector3(table.position.x,ceiling,table.position.z),mode)
    var table_top := table.position+Vector3.UP*0.82
    _cup(details,table_top+Vector3(-0.40,0,-0.10),enamel)
    # Everyday wash articles on the cabinet top, never on walking surfaces.
    if identity in ["laundry","well","chicken-yard"]:
        var at := cabinet.position+Vector3(0.23,1.52,0.05)
        fixtures.bowl(details,at,0.151,0.087)
    if mode=="kitchen":
        _plate(details,table_top+Vector3(0.10,0,0.10))
        _plate(details,table_top+Vector3(0.38,0,-0.09))
        _box(details,"BreadBoard",table_top+Vector3(-0.10,0.014,-0.14),Vector3(0.27,0.028,0.17),timber)
        _jar(details,cabinet.position+Vector3(-0.27,1.52,0))
        _jar(details,cabinet.position+Vector3(-0.05,1.52,0.04))
        var stove_x := -(half.x+1.4)*0.5
        if kind=="blue_sill":
            stove_x = -half.x+1.15
        _range(details,Vector3(stove_x,y,half.y-0.82),half.y,kind)
    elif mode=="workshop":
        _tools(details,table_top+Vector3(0.10,0,0.03))
        _book(details,table_top+Vector3(0.45,0,-0.08),0.35,leather)
        _box(details,"SmallPartsTray",cabinet.position+Vector3(0.13,1.535,0),Vector3(0.27,0.03,0.17),metal)
    else:
        _book(details,table_top+Vector3(0.16,0,0.10),-0.28,rim)
        _book(details,cabinet.position+Vector3(0.10,1.52,0),0.20,leather)
        _jar(details,cabinet.position+Vector3(-0.20,1.52,0.04))
    _domestic_trace(details,table_top,mode,site_name)
    _chair(details,Vector3(table.position.x,y,table.position.z+0.73))
    if site_name!="SouthWhiteYard":
        var keys := table_top+Vector3(-0.51,0.012,0.18)
        _ring(details,"ForgottenKeyring",keys,0.014,0.020,metal)
        for i in range(2):
            var turn := Vector3(0,0.4+float(i)*0.7,0)
            _box(details,"KeyBlank",keys+Vector3(0.027+float(i)*0.019,0.003,0.005),Vector3(0.045,0.004,0.012),metal,turn)
            _box(details,"KeyShoulder",keys+Vector3(0.041+float(i)*0.019,0.003,0.012),Vector3(0.014,0.004,0.018),metal,turn)
    # Abandonment is expressed through belongings already present in the
    # rooms. Keep all new small articles on furniture, outside walking lanes.
    var bed := room.get_node("TimberBed") as Node3D
    var scene_variant := posmod(site_name.hash(),3)
    var cover := leather if scene_variant==0 else (rim if scene_variant==1 else dark)
    _book(details,bed.position+Vector3(-0.22,0.59,0.29),0.42,cover)
    _household_letter(details,bed,table_top,site_name)
    var evacuation: String = EVACUATION_SCENES.get(site_name,"")
    if scene_variant==0 and evacuation!="packed_luggage":
        # A half-packed cloth bundle at the foot of the bed.
        _box(details,"UnfinishedPacking",bed.position+Vector3(-0.22,0.62,0.69),Vector3(0.30,0.13,0.25),leather,Vector3(0,0.12,0))
        _box(details,"BundleFold",bed.position+Vector3(-0.22,0.69,0.69),Vector3(0.27,0.025,0.10),timber)
    elif scene_variant==1 and evacuation!="broken_frame":
        # A fallen photograph frame, placed flat on the table at its back edge.
        var frame := table_top+Vector3(0.05,0.018,-0.29)
        _box(details,"DiscardedPhotoFrame",frame,Vector3(0.13,0.025,0.18),dark,Vector3(0,0.25,0))
        _box(details,"FadedPhotograph",frame+Vector3.UP*0.014,Vector3(0.10,0.003,0.14),paper,Vector3(0,0.25,0))
    elif scene_variant==2:
        # Small wooden toy left on the bed; no added floor obstacles.
        var toy := bed.position+Vector3(-0.25,0.61,0.02)
        _box(details,"AbandonedToyBody",toy,Vector3(0.12,0.055,0.07),timber)
        _box(details,"AbandonedToyCab",toy+Vector3(0.025,0.045,0),Vector3(0.055,0.045,0.065),dark)
        for x in [-0.04,0.04]:
            _tube(details,"ToyAxle",toy+Vector3(x,-0.018,-0.052),toy+Vector3(x,-0.018,0.052),0.025,0.025,metal)
    if not evacuation.is_empty():
        _evacuation_trace(details,bed,table_top,cabinet,site_name,evacuation)
    var window_positions: Array[float] = [-2.3,2.3]
    var width := 1.45
    var top := 2.56
    if kind=="blue_sill":
        window_positions = [-4.0,4.0]
        width = 1.62
        top = 2.25
    elif kind=="lane_brick":
        window_positions = [2.0]
        width = 1.62
        top = 2.25
    var fabric := cloth.duplicate() as ShaderMaterial
    var colors := [Color(0.73,0.72,0.57),Color(0.59,0.66,0.63),Color(0.68,0.55,0.43),Color(0.70,0.66,0.60)]
    fabric.set_shader_parameter("tint",colors[posmod(site_name.hash(),colors.size())])
    var draft := site_name in ["WornWhiteHouse","OchreOrchard","LonghouseNorthGarden"]
    fabric.set_shader_parameter("draft_strength",0.022 if draft else 0.0)
    details.set_meta("draft_curtains",draft)
    for x in window_positions:
        _curtain(details,x,half.y-0.25,top,width,fabric)
    # Interior barricades on existing glazed sections only, not the entrance.
    # Leave wall/door collision intact and keep boards out of room traversal.
    if site_name in ["OchreCollapsedFence","TheOldBrick","NorthernWhiteResidence"]:
        var barricade := Node3D.new()
        barricade.name = "ImprovisedWindowBarricade"
        barricade.position = Vector3(window_positions[0],top-0.55,half.y-0.34)
        details.add_child(barricade)
        for i in range(3):
            var board := _box(barricade,"SalvagedBoard",Vector3(0,-0.31+float(i)*0.31,0),Vector3(width+0.18,0.15,0.045),dark,Vector3(0,0,0.08 if i==1 else -0.035))
            for side in [-1.0,1.0]:
                _box(board,"IronFastener",Vector3(float(side)*(width*0.5-0.05),0,-0.026),Vector3(0.015,0.015,0.006),metal)
        # Uneven boards, loose fasteners and a split repair splint stay on the window plane.
        _box(barricade,"SplinteredRepair",Vector3(-width*0.29,-0.12,-0.034),Vector3(0.09,0.36,0.025),timber,Vector3(0,0,-0.29))
        _box(barricade,"LooseFastener",Vector3(width*0.21,0.20,-0.042),Vector3(0.008,0.047,0.008),metal,Vector3(0,0,0.22))
        details.set_meta("barricaded",true)
    return {"identity":mode,"chairs":1,"ranges":1 if mode=="kitchen" else 0,"curtains":window_positions.size(),"abandoned":1}
