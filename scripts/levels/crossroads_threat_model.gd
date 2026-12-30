extends Node3D
## D04 original workwear/covered-face art candidate. Articulation is a
## procedural rigid-part rig; collision and threat decisions stay external.
var torso: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var legs: Array[Node3D] = []
var shins: Array[Node3D] = []
var ankles: Array[Node3D] = []
const CONTACT_SPACING := 0.88
const UPPER_LEG := 0.44
const LOWER_LEG := 0.44
const ANKLE_GROUND := 0.0675
var gait := 0.0
var locomotion_weight := 0.0
var pose_clock := 0.0
var pose_state := "idle"
var support_foot := 0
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

# Original deterministic woven-fabric texture; no downloaded or borrowed art.
func _weave_texture() -> ImageTexture:
    var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
    for y in range(64):
        for x in range(64):
            var grain := float(posmod(x*73+y*151+x*y*19,31))/30.0
            var weave := 0.035 if (x+y)%2==0 else -0.035
            var broad := 0.035*sin(float(x)*TAU/64.0)*cos(float(y)*TAU/64.0)
            var tone := clampf(0.84+grain*0.12+weave+broad,0.0,1.0)
            image.set_pixel(x,y,Color(tone,tone,tone,1.0))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func build() -> void:
    cloth = _mat(Color(0.27,0.30,0.25))
    trousers = _mat(Color(0.20,0.22,0.20))
    leather = _mat(Color(0.13,0.14,0.12),0.82)
    hood = _mat(Color(0.30,0.31,0.27))
    face = _mat(Color(0.10,0.12,0.10),0.90)
    seams = _mat(Color(0.19,0.21,0.17))
    hardware = _mat(Color(0.38,0.38,0.31),0.74,0.33)
    var weave := _weave_texture()
    for m in [cloth,trousers,hood,leather]:
        m.cull_mode = BaseMaterial3D.CULL_DISABLED
    for m in [cloth,trousers,hood]:
        m.albedo_texture = weave
        m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    torso = _joint(self,"TorsoPivot",Vector3(0,0.98,0))
    _shell(torso,"HeavyWorkCoat",[[-0.12,0.20,0.14,0],[0.05,0.22,0.145,0],[0.22,0.235,0.14,-0.015],[0.48,0.285,0.155,-0.035],[0.62,0.235,0.135,-0.055],[0.69,0.12,0.10,-0.055]],cloth)
    # Asymmetric repaired collar/shoulder and coat tail: recognizable in
    # silhouette, without an emissive face or additional equipment.
    _shell(torso,"LeftShoulderRepair",[[0.39,0.085,0.12,0],[0.50,0.14,0.16,-0.006],[0.62,0.08,0.10,-0.025]],seams)
    var patch := _box(torso,"OffsetShoulderPatch",Vector3(-0.217,0.50,0.024),Vector3(0.165,0.19,0.24),hood,Vector3(0,0,-0.22))
    patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    _box(torso,"BackRepairStrip",Vector3(0.08,0.29,0.15),Vector3(0.055,0.45,0.014),seams,Vector3(0,0,-0.09))
    _box(torso,"UnevenCoatHem",Vector3(-0.13,-0.095,0.075),Vector3(0.16,0.17,0.10),cloth,Vector3(0.09,0,0.10))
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
    _box(head,"OffsetHoodRepair",Vector3(-0.091,0.235,-0.097),Vector3(0.075,0.105,0.065),seams,Vector3(0.15,0,-0.25))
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
        var ankle := _joint(shin,"Ankle",Vector3(0,-LOWER_LEG,0))
        _ellipsoid(ankle,"BootUpper",Vector3(0,0.022,-0.043),Vector3(0.17,0.16,0.27),leather)
        _box(ankle,"BootOutsole",Vector3(0,-0.050,-0.043),Vector3(0.17,0.035,0.27),seams)
        for lace in range(3):
            _box(ankle,"Lace",Vector3(0,0.08,-0.11-float(lace)*0.013),Vector3(0.085,0.012,0.012),hardware)
        legs.append(leg)
        shins.append(shin)
        ankles.append(ankle)
    reset_pose()

func reset_pose() -> void:
    basis = Basis.IDENTITY
    _fall_start.clear()
    for i in 2:
        arms[i].rotation.z = -0.14 if i==0 else 0.14
    locomotion_weight = 0.0
    pose_clock = 0.0
    animate(0.0,0.0,false,false,0,0.0,false,-1.0,0.0,0.0)

# Contact phase follows actual displacement and the controller's existing
# 0.88 m contact cadence. The support boot counter-moves in local Z while
# the other lifts. Sagittal two-link IK keeps the sole level on the modeled
# plane; real slope/turn/sideways skating still needs visual review.
func _pose_leg(index: int,hip_y: float,z: float,lift: float) -> void:
    var down := maxf(0.05,hip_y-ANKLE_GROUND-lift)
    var reach := clampf(Vector2(down,z).length(),0.05,UPPER_LEG+LOWER_LEG-0.001)
    var bend := acos(clampf((reach*reach-UPPER_LEG*UPPER_LEG-LOWER_LEG*LOWER_LEG)/(2.0*UPPER_LEG*LOWER_LEG),-1.0,1.0))
    var upper := atan2(-z,down)+atan2(LOWER_LEG*sin(bend),UPPER_LEG+LOWER_LEG*cos(bend))
    legs[index].position.y = hip_y
    legs[index].rotation.x = upper
    shins[index].rotation.x = -bend
    ankles[index].rotation.x = bend-upper

func animate(delta: float,speed: float,pursuing: bool,attacking: bool,contacts: int=0,contact_distance: float=0.0,searching: bool=false,windup: float=-1.0,recovery: float=0.0,turn: float=0.0) -> void:
    pose_clock = fposmod(pose_clock+maxf(0.0,delta),120.0)
    var desired := clampf(speed/0.65,0.0,1.0)
    locomotion_weight = move_toward(locomotion_weight,desired,maxf(0.0,delta)*7.0)
    var phase := clampf(contact_distance/CONTACT_SPACING,0.0,0.999999)
    gait = (float(posmod(contacts,2))+phase)*PI
    support_foot = posmod(contacts,2)
    var feet: Array[Vector2] = []
    var max_reach := 0.0
    for i in range(2):
        var cycle := fposmod(gait/TAU+float(i)*0.5,1.0)
        var stance := cycle<0.5
        var swing := clampf((cycle-0.5)*2.0,0.0,1.0)
        var z := lerpf(-CONTACT_SPACING*0.5,CONTACT_SPACING*0.5,cycle*2.0) if stance else lerpf(CONTACT_SPACING*0.5,-CONTACT_SPACING*0.5,smoothstep(0.0,1.0,swing))
        var lift := 0.0 if stance else sin(swing*PI)*(0.14 if pursuing else 0.09)
        z *= locomotion_weight
        lift *= locomotion_weight
        feet.append(Vector2(z,lift))
        max_reach = maxf(max_reach,absf(z))
    var hip_y := minf(0.94,ANKLE_GROUND+sqrt(maxf(0.01,pow(UPPER_LEG+LOWER_LEG-0.012,2)-max_reach*max_reach)))
    torso.position.y = hip_y+0.02
    pose_state = "pursuit" if pursuing and desired>0.1 else ("walk" if desired>0.1 else ("search" if searching else "idle"))
    var brace := clampf(windup,0.0,1.0)
    var recovering := clampf(recovery,0.0,1.0)
    if windup>=0.0:
        pose_state = "windup"
    elif recovering>0.0:
        pose_state = "recovery"
    elif attacking:
        pose_state = "windup"
    torso.rotation.x = -0.075-0.13*locomotion_weight*(1.0 if pursuing else 0.35)+0.10*brace-0.17*recovering
    torso.rotation.z = sin(gait)*0.035*locomotion_weight+clampf(turn*0.8,-0.10,0.10)
    head.rotation.x = 0.035+0.018*sin(pose_clock*2.0)-0.06*brace
    head.rotation.y = sin(pose_clock*1.35)*0.36 if searching and windup<0.0 and recovering<=0.0 else clampf(turn*1.8,-0.22,0.22)
    for i in range(2):
        _pose_leg(i,hip_y,feet[i].x,feet[i].y)
        var swing := cos(gait+float(i)*PI)
        var shoulder := -swing*0.38*locomotion_weight
        var elbow := 0.16+0.12*locomotion_weight
        if pose_state=="windup":
            shoulder = lerpf(-0.20,-0.72,brace)
            elbow = lerpf(0.45,0.95,brace)
        elif pose_state=="recovery":
            shoulder = lerpf(shoulder,1.04,recovering)
            elbow = lerpf(elbow,0.45,recovering)
        arms[i].rotation.x = shoulder
        forearms[i].rotation.x = elbow

func stagger(delta: float, progress: float, contacts: int, distance: float) -> void:
    animate(delta,0.0,false,false,contacts,distance)
    var kick := smoothstep(0.0,0.18,progress)*(1.0-smoothstep(0.18,1.0,progress))
    torso.rotation.x += kick*0.32
    torso.rotation.z -= kick*0.15
    head.rotation.x -= kick*0.29
    arms[0].rotation.x += kick*0.54
    arms[1].rotation.x += kick*0.19
    forearms[1].rotation.x += kick*0.66
    pose_state = "stagger"

var _fall_start: Array[Transform3D] = []

func begin_fall() -> void:
    _fall_start.clear()
    for joint: Node3D in [torso,head,arms[0],arms[1],forearms[0],forearms[1],legs[0],legs[1],shins[0],shins[1],ankles[0],ankles[1]]:
        _fall_start.append(joint.transform)

func collapse(t: float, rest: Basis) -> void:
    var drop := smoothstep(0.04,0.69,t)
    var tip := smoothstep(0.18,0.81,t)
    var settle := smoothstep(0.68,1.0,t)
    var recoil := smoothstep(0.0,0.15,t)*(1.0-smoothstep(0.16,0.55,t))
    var hip_y := lerpf(0.92,0.152,drop)
    basis = Basis.IDENTITY.slerp(rest,smoothstep(0.0,0.60,t))
    pose_state = "down" if t>=1.0 else "falling"
    torso.position.y = hip_y+0.014
    torso.rotation = Vector3(0.31*recoil+1.675*tip-0.049*settle,0.0,-0.09*recoil)
    head.rotation = Vector3(-0.16*recoil,-0.63*tip,0.0)
    for i in 2:
        var side := -1.0 if i==0 else 1.0
        # Knees fold first. Leave one knee bent and let the other heel slide.
        var reach := lerpf(0.08,0.66+0.13*side,smoothstep(0.06,0.83,t))
        _pose_leg(i,hip_y,-reach,0.047*tip)
        ankles[i].rotation.x += 1.37*tip
        arms[i].rotation = Vector3(0.23*recoil-0.17*tip,0.0,side*(0.14+0.42*tip-0.19*settle)+0.12*tip)
        forearms[i].rotation.x = 0.18+0.55*recoil+0.15*side*tip
    # Blend out of the actual stride, attack or flinch that was interrupted.
    if t<0.21:
        var joints := [torso,head,arms[0],arms[1],forearms[0],forearms[1],legs[0],legs[1],shins[0],shins[1],ankles[0],ankles[1]]
        for i in joints.size():
            joints[i].transform = _fall_start[i].interpolate_with(joints[i].transform,smoothstep(0.0,0.21,t))
