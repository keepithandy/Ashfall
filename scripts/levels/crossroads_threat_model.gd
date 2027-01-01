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
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const CONTACT_SPACING := Motor.CONTACT_SPACING
# Optional local ground sampler, supplied by a physics body for uneven terrain.
var floor_sample: Callable
var _step_offset := 0.0
var _foot_height: Array[float] = [0.0,0.0]
const Footwork = preload("res://scripts/levels/npc_footwork.gd")
var feet := Footwork.new()
var braking := false
var _pace := 0.0
var _turn_rate := 0.0
var _direction := Vector3.FORWARD
var _normal := Vector3.UP
var _targets: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var _soles: Array[Basis] = [Basis.IDENTITY,Basis.IDENTITY]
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
    var patch := _box(torso,"OffsetShoulderPatch",Vector3(-0.178,0.49,0.075),Vector3(0.105,0.13,0.019),hood,Vector3(-0.19,-0.45,-0.15))
    patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    _box(torso,"BackRepairStrip",Vector3(0.08,0.29,0.122),Vector3(0.055,0.45,0.014),seams,Vector3(-0.057,0,-0.09))
    _box(torso,"UnevenCoatHem",Vector3(-0.13,-0.095,0.075),Vector3(0.16,0.17,0.10),cloth,Vector3(0.09,0,0.10))
    _box(torso,"CoatClosure",Vector3(0,0.29,-0.166),Vector3(0.032,0.65,0.014),seams,Vector3(-0.055,0,0))
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(torso,"PocketFlap",Vector3(s*0.137,0.27,-0.156),Vector3(0.14,0.063,0.025),seams,Vector3(0,0,s*0.07))
        _box(torso,"PocketPanel",Vector3(s*0.137,0.18,-0.151),Vector3(0.13,0.13,0.018),cloth)
        _box(torso,"ShoulderSeam",Vector3(s*0.19,0.53,-0.14),Vector3(0.022,0.113,0.014),seams,Vector3(0,s*0.4,s*0.24))
    for i in range(5):
        _ellipsoid(torso,"CoatFastener",Vector3(0.018,0.04+float(i)*0.112,-0.178),Vector3(0.025,0.025,0.014),hardware)
    _shell(torso,"RaisedCollar",[[0.58,0.13,0.12,-0.045],[0.72,0.12,0.11,-0.065]],seams)
    head = _joint(torso,"HeadPivot",Vector3(0,0.645,-0.046))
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
        _shell(arm,"UpperSleeve",[[-0.34,0.067,0.073,0],[-0.22,0.088,0.083,0],[-0.06,0.104,0.098,0],[0.015,0.093,0.094,0],[0.055,0.064,0.069,0],[0.072,0.025,0.032,0]],cloth)
        var forearm := _joint(arm,"Elbow",Vector3(0,-0.33,0))
        _ellipsoid(forearm,"ElbowFold",Vector3.ZERO,Vector3(0.142,0.149,0.147),cloth)
        _shell(forearm,"LowerSleeve",[[-0.31,0.059,0.061,-0.014],[-0.14,0.077,0.073,0],[0.02,0.068,0.068,0]],cloth)
        _shell(forearm,"Cuff",[[-0.33,0.060,0.063,-0.014],[-0.28,0.064,0.066,-0.014]],seams)
        _ellipsoid(forearm,"GlovedHand",Vector3(0,-0.39,-0.026),Vector3(0.105,0.15,0.095),leather)
        _ellipsoid(forearm,"Thumb",Vector3(-s*0.045,-0.37,-0.07),Vector3(0.046,0.085,0.045),leather)
        arms.append(arm)
        forearms.append(forearm)
        var leg := _joint(self,"Hip",Vector3(s*0.116,0.96,0.02))
        _shell(leg,"WorkTrouserThigh",[[-0.46,0.085,0.086,0],[-0.25,0.105,0.11,0],[0.0,0.113,0.117,0]],trousers)
        var shin := _joint(leg,"Knee",Vector3(0,-0.44,0))
        _ellipsoid(shin,"KneeFold",Vector3.ZERO,Vector3(0.168,0.182,0.175),trousers)
        _shell(shin,"WorkTrouserCalf",[[-0.37,0.072,0.075,0],[-0.16,0.088,0.085,0],[0.015,0.085,0.087,0]],trousers)
        _shell(shin,"BootShaft",[[-0.40,0.078,0.085,0],[-0.24,0.075,0.080,0]],leather)
        var ankle := _joint(shin,"Ankle",Vector3(0,-LOWER_LEG,0))
        _ellipsoid(ankle,"BootUpper",Vector3(0,0.022,-0.043),Vector3(0.137,0.16,0.27),leather)
        _box(ankle,"BootOutsole",Vector3(0,-0.050,-0.043),Vector3(0.137,0.035,0.27),seams)
        for lace in range(3):
            _box(ankle,"Lace",Vector3(0,0.08,-0.11-float(lace)*0.013),Vector3(0.085,0.012,0.012),hardware)
        legs.append(leg)
        shins.append(shin)
        ankles.append(ankle)
    reset_pose()

func reset_pose() -> void:
    basis = Basis.IDENTITY
    _fall_start.clear()
    _step_offset = 0.0
    _foot_height.fill(0.0)
    feet.reset()
    braking = false
    _pace = 0.0
    _turn_rate = 0.0
    _direction = Vector3.FORWARD
    _normal = Vector3.UP
    for i in 2:
        arms[i].rotation.z = -0.14 if i==0 else 0.14
    locomotion_weight = 0.0
    pose_clock = 0.0
    animate(0.0,0.0,false,false,0,0.0,false,-1.0,0.0,0.0)

# Solve both links in a plane through the requested boot position.
# Rotating that plane about Z allows lateral travel without twisting knees.
func _pose_leg(index: int,hip_y: float,foot: Vector3,sole: Basis) -> void:
    var hip := legs[index]
    hip.position.y = hip_y
    var offset := foot-hip.position
    var down := Vector2(offset.x,offset.y).length()
    var reach := clampf(offset.length(),0.05,UPPER_LEG+LOWER_LEG-0.001)
    var bend := acos(clampf((reach*reach-UPPER_LEG*UPPER_LEG-LOWER_LEG*LOWER_LEG)/(2.0*UPPER_LEG*LOWER_LEG),-1.0,1.0))
    var upper := atan2(-offset.z,down)+atan2(LOWER_LEG*sin(bend),UPPER_LEG+LOWER_LEG*cos(bend))
    hip.basis = Basis(Vector3.BACK,atan2(offset.x,-offset.y))*Basis(Vector3.RIGHT,upper)
    shins[index].rotation.x = -bend
    ankles[index].basis = (hip.basis*shins[index].basis).transposed()*sole

# A collision body must clear a curb in one tick. Let the pelvis catch up
# over several frames and preserve each boot's world height across the lift.
func absorb_step(rise: float) -> void:
    _step_offset = clampf(_step_offset-rise,-0.20,0.20)
    for i in 2:
        _foot_height[i] = clampf(_foot_height[i]-rise,-0.30,0.30)

func animate(delta: float,speed: float,pursuing: bool,attacking: bool,contacts: int=0,contact_distance: float=0.0,searching: bool=false,windup: float=-1.0,recovery: float=0.0,turn: float=0.0,local_motion: Vector3=Vector3.ZERO,ground: Vector3=Vector3.UP) -> void:
    pose_clock += maxf(0.0,delta)
    var desired := smoothstep(0.03,0.65,speed)
    locomotion_weight = move_toward(locomotion_weight,desired,delta*7.0)
    var blend := 1.0-exp(-14.0*delta)
    var rate := turn/maxf(delta,0.0001)
    _turn_rate = lerpf(_turn_rate,clampf(rate,-4.0,4.0),blend)
    _pace = lerpf(_pace,speed,blend)
    if local_motion.length_squared()>0.000001 and speed>0.03:
        _direction = _direction.lerp(local_motion.normalized(),blend)
    # Static pose fixtures can request an exact phase with no root motion.
    var driven := local_motion.length_squared()>0.0 or speed<=0.025
    feet.begin_tick(delta,local_motion,turn,speed,contacts,contact_distance/CONTACT_SPACING,braking)
    var slope := ground if ground.y>0.72 else Vector3.UP
    _normal = _normal.rotated(Vector3.UP,-turn).lerp(slope,blend).normalized()
    var floor_basis := Basis(Quaternion(Vector3.UP,_normal))
    var run := smoothstep(Motor.WALK,Motor.RUN,_pace)
    var phase := clampf(contact_distance/CONTACT_SPACING,0.0,0.999999)
    support_foot = posmod(contacts,2)^feet.parity
    gait = (float(support_foot)+phase)*PI
    var weight := locomotion_weight
    var brisk := smoothstep(Motor.RELAXED,Motor.WALK,_pace)
    var sway := -sin(gait)*lerpf(0.035,0.017,run)*weight
    if driven:
        sway = lerpf(sway,feet.loading,clampf(absf(feet.loading)/0.041,0.0,1.0))
    var breath := sin(pose_clock*2.6)
    # Lowest point at weight acceptance. Rise over the straightening
    # support leg, then let the pelvis settle as the next heel arrives.
    var low := lerpf(0.897,0.879,brisk)
    var walk_height := lerpf(low,0.944,pow(sin((phase-0.005)*PI),2.0))
    var hip_y := lerpf(0.945+0.0006*breath,walk_height,weight)
    hip_y = lerpf(hip_y,0.845-0.038*cos(TAU*(phase-0.32)),run*weight)
    hip_y -= feet.bend+absf(feet.loading)*0.23
    _step_offset = move_toward(_step_offset,0.0,delta*1.55)
    hip_y += _step_offset
    # One cycle spans two steps. A walking heel lands before the
    # other toe leaves the ground. At running speed there is flight.
    var stance := lerpf(lerpf(1.21,1.11,brisk),0.64,run)
    var landing := lerpf(0.47,0.32,run)
    var last_height := legs[0].position.y
    if delta>0.0:
        hip_y = minf(hip_y,last_height+1.15*delta)
    for i in 2:
        var side := -1.0 if i==0 else 1.0
        var cycle := phase+(0.0 if i==support_foot else 1.0)
        var swing := clampf((cycle-stance)/(2.0-stance),0.0,1.0)
        var arc := sin(PI*swing)
        # Heel rises early. The toe passes low at mid-swing, then
        # clears the ground again as the knee extends for landing.
        var early := sin(PI*minf(1.0,swing/0.54))
        var late := sin(PI*maxf(0.0,(swing-0.53)/0.47))
        var clearance := 0.018*arc*arc+0.075*early*early+0.011*late*late
        var lift := lerpf(clearance,0.235*arc*arc,run)
        # Fold the trailing heel under the thigh before driving the knee.
        var fold := run*pow(sin(PI*minf(1.0,swing/0.72)),2.0)
        lift += 0.10*fold
        var pitch := arc*(-lerpf(0.02,0.36,run)*cos(PI*swing)-0.14*run)-0.51*fold
        # Heel roll at landing and toe roll before release. Raise the
        # ankle around the corresponding edge of the rectangular sole.
        var heel := lerpf(0.21,0.12,run)
        pitch += heel*(1.0-smoothstep(0.0,0.18,cycle))
        pitch += heel*smoothstep(1.80,2.0,cycle)
        var push := lerpf(0.83,0.19,run)
        var release := smoothstep(stance-lerpf(lerpf(0.40,0.27,brisk),0.16,run),stance,cycle)
        pitch -= push*release*(1.0-smoothstep(0.0,lerpf(0.64,0.43,run),swing))
        pitch *= weight
        var boot := feet.boots[i]
        if driven:
            if speed>0.025:
                feet.stride(i,contacts,cycle,swing,lift,pitch,_direction,speed,landing,braking)
            boot.hold_contact()
        else:
            # Seeking a static phase has no earlier contact to transport.
            var along := landing-cycle
            if swing>0.0:
                along = lerpf(landing-stance,landing,smoothstep(0.0,1.0,swing))
            boot.anchor = Vector3(side*0.081,0.0,0.02-along*Motor.spacing(_pace)*weight)
            boot.pitch = pitch
            boot.yaw = 0.0
            boot.lift = lift
        var foot := boot.ankle(floor_basis)
        var surface := -clampf(_normal.dot(boot.anchor)/_normal.y,-0.19,0.19)
        if floor_sample.is_valid():
            surface = floor_sample.call(boot.anchor,surface)
        _foot_height[i] = move_toward(_foot_height[i],surface,delta*2.6)
        foot.y += _foot_height[i]
        _targets[i] = foot
        _soles[i] = floor_basis*Basis(Vector3.UP,boot.yaw)*Basis(Vector3.RIGHT,boot.pitch)
        var hip := legs[i]
        hip.position.x = side*0.116+sway
        # Counter-rotate the hip line against the shoulders.
        hip.position.z = 0.02+side*0.014*cos(gait)*weight+feet.surge
        var span := Vector2(foot.x-hip.position.x,foot.z-hip.position.z)
        if driven and not boot.planted and boot.lift>0.0005:
            var down := maxf(0.0,hip_y-foot.y)
            var reach := sqrt(maxf(0.0,0.879*0.879-down*down))
            span = span.lerp(span.limit_length(reach),smoothstep(0.0005,0.016,boot.lift))
            _targets[i].x = hip.position.x+span.x
            _targets[i].z = hip.position.z+span.y
        # A planted sole is a hard constraint. Adjust the pelvis, never
        # clamp the ankle sideways while its supporting edge is on the floor.
        hip_y = minf(hip_y,foot.y+sqrt(maxf(0.01,0.879*0.879-span.length_squared())))
    torso.position = Vector3(sway,hip_y+0.02,feet.surge)
    pose_state = "pursuit" if pursuing and desired>0.1 else ("walk" if desired>0.1 else ("search" if searching else "idle"))
    var brace := clampf(windup,0.0,1.0)
    var recovering := clampf(recovery,0.0,1.0)
    if windup>=0.0:
        pose_state = "windup"
    elif recovering>0.0:
        pose_state = "recovery"
    elif attacking:
        pose_state = "windup"
    # The coat is cut 55 mm forward at its collar. Counter that slope
    # so the neutral spine stacks over the pelvis, including during walk.
    var neutral := atan2(0.055,0.69)
    torso.rotation.x = neutral-feet.surge*1.25-0.135*run*weight+0.004*breath+0.08*brace-0.22*recovering
    torso.rotation.y = cos(gait)*weight*(0.085+0.05*run)+0.035*_turn_rate
    # Shoulders counterbalance the loaded hip while the head stays level.
    var transfer := feet.loading*(1.0-weight)
    torso.rotation.z = sin(gait)*0.032*weight+0.028*_turn_rate*weight-0.42*transfer
    head.rotation.z = -0.65*torso.rotation.z
    head.rotation.x = -neutral+feet.surge*0.95+0.10*run*weight+0.008*sin(pose_clock*2.0)-0.06*brace
    head.rotation.y = sin(pose_clock*1.35)*0.36 if searching and windup<0.0 and recovering<=0.0 else 0.08*_turn_rate-0.75*torso.rotation.y
    for i in range(2):
        _pose_leg(i,hip_y,_targets[i],_soles[i])
        var swing := cos(gait+float(i)*PI)
        var shoulder := -neutral-swing*(0.255+0.105*brisk+0.26*run)*weight-0.24*run*weight+0.012*breath
        var side := -1.0 if i==0 else 1.0
        shoulder += side*(transfer*1.65-0.028*_turn_rate)+feet.bend*0.9
        var elbow := 0.16+weight*(0.13+0.71*run-0.095*swing)+feet.bend*1.9
        arms[i].rotation.z = side*(0.14+absf(transfer)*0.7+feet.bend*1.3)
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
    torso.position = Vector3(0,hip_y+0.014,0)
    torso.rotation = Vector3(0.31*recoil+1.675*tip-0.049*settle,0.0,-0.09*recoil)
    head.rotation = Vector3(-0.16*recoil,-0.63*tip,0.0)
    for i in 2:
        var side := -1.0 if i==0 else 1.0
        # Knees fold first. Leave one knee bent and let the other heel slide.
        var reach := lerpf(0.08,0.66+0.13*side,smoothstep(0.06,0.83,t))
        legs[i].position = Vector3(side*0.116,hip_y,0.02)
        _pose_leg(i,hip_y,Vector3(side*0.116,ANKLE_GROUND+0.047*tip,0.02-reach),Basis.IDENTITY)
        ankles[i].rotation.x += 1.37*tip
        arms[i].rotation = Vector3(0.23*recoil-0.17*tip,0.0,side*(0.14+0.42*tip-0.19*settle)+0.12*tip)
        forearms[i].rotation.x = 0.18+0.55*recoil+0.15*side*tip
    # Blend out of the actual stride, attack or flinch that was interrupted.
    if t<0.21:
        var joints := [torso,head,arms[0],arms[1],forearms[0],forearms[1],legs[0],legs[1],shins[0],shins[1],ankles[0],ankles[1]]
        for i in joints.size():
            joints[i].transform = _fall_start[i].interpolate_with(joints[i].transform,smoothstep(0.0,0.21,t))
