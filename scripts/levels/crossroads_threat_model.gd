extends Node3D
## First enemy art candidate: layered, weathered workwear and a covered face.
## Procedural geometry, articulated walk/pursuit animation, no external art.
var torso: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var gait := 0.0
var cloth: StandardMaterial3D
var trousers: StandardMaterial3D
var leather: StandardMaterial3D
var hood: StandardMaterial3D
var face: StandardMaterial3D
var seams: StandardMaterial3D
var hardware: StandardMaterial3D

func _mat(tint: Color,rough: float=0.94,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.roughness = rough
    m.metallic = metallic
    return m

func _joint(root: Node3D,label: String,at: Vector3) -> Node3D:
    var part := Node3D.new()
    part.name = label
    part.position = at
    root.add_child(part)
    return part

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,angle: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    node.position = at
    node.rotation = angle
    node.material_override = mat
    root.add_child(node)
    return node

func _ellipsoid(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 24
    mesh.rings = 12
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    node.material_override = mat
    node.position = at
    node.scale = size
    root.add_child(node)
    return node

func _shell(root: Node3D,label: String,profiles: Array,mat: Material) -> void:
    # Elliptical cross-sections give limbs and workwear tapered silhouettes.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mat)
    var rings: Array = []
    for p in profiles:
        var ring: Array[Vector3] = []
        for i in range(24):
            var angle := float(i)*TAU/24.0
            var fold := 1.0+0.027*sin(angle*5.0+float(p[0])*12.0)
            ring.append(Vector3(cos(angle)*float(p[1])*fold,float(p[0]),sin(angle)*float(p[2])*fold+float(p[3])))
        rings.append(ring)
    for i in range(rings.size()-1):
        for j in range(24):
            for index in [Vector2i(j,i),Vector2i(j,i+1),Vector2i(j+1,i),Vector2i(j+1,i),Vector2i(j,i+1),Vector2i(j+1,i+1)]:
                st.set_uv(Vector2(float(index.x)/24.0,float(index.y)/float(rings.size()-1)))
                st.add_vertex(rings[index.y][index.x%24])
    for end in [0,rings.size()-1]:
        var ring: Array = rings[end]
        var center: Vector3 = (ring[0]+ring[12])*0.5
        for j in range(24):
            var order := [center,ring[j],ring[(j+1)%24]] if end==0 else [center,ring[(j+1)%24],ring[j]]
            for point in order:
                st.add_vertex(point)
    st.generate_normals()
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = st.commit()
    node.material_override = mat
    root.add_child(node)

func build() -> void:
    cloth = _mat(Color(0.27,0.30,0.25))
    trousers = _mat(Color(0.20,0.22,0.20))
    leather = _mat(Color(0.13,0.14,0.12),0.82)
    hood = _mat(Color(0.30,0.31,0.27))
    face = _mat(Color(0.10,0.12,0.10),0.90)
    seams = _mat(Color(0.19,0.21,0.17))
    hardware = _mat(Color(0.38,0.38,0.31),0.74,0.33)
    for m in [cloth,trousers,hood,leather]:
        m.cull_mode = BaseMaterial3D.CULL_DISABLED
    torso = _joint(self,"TorsoPivot",Vector3(0,0.98,0))
    _shell(torso,"HeavyWorkCoat",[[-0.12,0.20,0.14,0],[0.05,0.22,0.145,0],[0.22,0.235,0.14,-0.015],[0.48,0.285,0.155,-0.035],[0.62,0.235,0.135,-0.055],[0.69,0.12,0.10,-0.055]],cloth)
    _box(torso,"CoatClosure",Vector3(0,0.29,-0.166),Vector3(0.032,0.65,0.014),seams,Vector3(-0.055,0,0))
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(torso,"PocketFlap",Vector3(s*0.137,0.27,-0.156),Vector3(0.14,0.063,0.025),seams,Vector3(0,0,s*0.07))
        _box(torso,"PocketPanel",Vector3(s*0.137,0.18,-0.151),Vector3(0.13,0.13,0.018),cloth)
        _box(torso,"ShoulderSeam",Vector3(s*0.22,0.56,-0.135),Vector3(0.027,0.19,0.014),seams,Vector3(0,0,-s*0.28))
    for i in range(5):
        _ellipsoid(torso,"CoatFastener",Vector3(0.018,0.04+float(i)*0.112,-0.178),Vector3(0.025,0.025,0.014),hardware)
    _shell(torso,"RaisedCollar",[[0.58,0.13,0.12,-0.045],[0.72,0.12,0.11,-0.065]],seams)
    head = _joint(torso,"HeadPivot",Vector3(0,0.69,-0.055))
    _ellipsoid(head,"WeatheredHood",Vector3(0,0.15,-0.022),Vector3(0.30,0.36,0.29),hood)
    _ellipsoid(head,"RecessedFaceCovering",Vector3(0,0.12,-0.133),Vector3(0.208,0.24,0.076),face)
    _box(head,"FilterClothSeam",Vector3(0,0.08,-0.179),Vector3(0.17,0.021,0.012),seams)
    _box(head,"BrowShadow",Vector3(0,0.20,-0.175),Vector3(0.20,0.040,0.018),leather)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(head,"HoodEdge",Vector3(s*0.105,0.16,-0.13),Vector3(0.028,0.22,0.055),seams,Vector3(0,0,-s*0.13))
        var arm := _joint(torso,"Shoulder",Vector3(s*0.25,0.53,-0.035))
        arm.rotation.z = s*0.14
        _shell(arm,"UpperSleeve",[[-0.34,0.067,0.073,0],[-0.22,0.088,0.083,0],[-0.06,0.104,0.098,0],[0.02,0.09,0.09,0]],cloth)
        var forearm := _joint(arm,"Elbow",Vector3(0,-0.33,0))
        _shell(forearm,"LowerSleeve",[[-0.31,0.059,0.061,-0.014],[-0.14,0.077,0.073,0],[0.02,0.068,0.068,0]],cloth)
        _shell(forearm,"Cuff",[[-0.33,0.060,0.063,-0.014],[-0.28,0.064,0.066,-0.014]],seams)
        _ellipsoid(forearm,"GlovedHand",Vector3(0,-0.39,-0.026),Vector3(0.105,0.15,0.095),leather)
        _ellipsoid(forearm,"Thumb",Vector3(-s*0.045,-0.37,-0.07),Vector3(0.046,0.085,0.045),leather)
        arms.append(arm)
        forearms.append(forearm)
        var leg := _joint(self,"Hip",Vector3(s*0.116,0.96,0.02))
        _shell(leg,"WorkTrouserThigh",[[-0.46,0.085,0.086,0],[-0.25,0.105,0.11,0],[0.0,0.113,0.117,0]],trousers)
        var shin := _joint(leg,"Knee",Vector3(0,-0.44,0))
        _shell(shin,"WorkTrouserCalf",[[-0.37,0.072,0.075,0],[-0.16,0.088,0.085,0],[0.015,0.085,0.087,0]],trousers)
        _shell(shin,"BootShaft",[[-0.40,0.078,0.085,0],[-0.24,0.075,0.080,0]],leather)
        _ellipsoid(shin,"BootUpper",Vector3(0,-0.418,-0.043),Vector3(0.17,0.16,0.27),leather)
        _box(shin,"BootOutsole",Vector3(0,-0.490,-0.043),Vector3(0.17,0.035,0.27),seams)
        for lace in range(3):
            _box(shin,"Lace",Vector3(0,-0.36,-0.11-float(lace)*0.013),Vector3(0.085,0.012,0.012),hardware)
        legs.append(leg)
        shins.append(shin)

func animate(delta: float,speed: float,pursuing: bool,attacking: bool) -> void:
    var moving := clampf(speed/4.2,0.0,1.0)
    gait += delta*(4.1+moving*5.5)
    torso.position.y = 0.98+absf(sin(gait))*0.026*moving
    torso.rotation.x = -0.10-(0.12 if pursuing else 0.0)
    torso.rotation.z = sin(gait)*0.035*moving
    head.rotation.x = 0.06+sin(gait*0.5)*0.025
    for i in range(2):
        var swing := sin(gait+float(i)*PI)
        legs[i].rotation.x = swing*0.56*moving
        shins[i].rotation.x = maxf(0.0,-swing)*0.65*moving
        arms[i].rotation.x = (-0.75 if attacking else -swing*0.40*moving)
        forearms[i].rotation.x = -0.22-(0.55 if attacking else 0.10*moving)
