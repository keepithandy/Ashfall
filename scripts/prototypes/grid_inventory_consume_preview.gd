extends Node3D
## Existing eating animation. Its host decides what to do when the bite lands.
signal bite_reached
const HOLD = preload("res://scripts/prototypes/grid_inventory_food_hold.gd")
const BODY_RIG = preload("res://scripts/player/player_rig.gd")
const SKIN = preload("res://scripts/player/player_skin_builder.gd")
const SPOON_GLOVE = preload("res://assets/models/player/glove_spoon_left.glb")
const GLOVE_MATERIAL = preload("res://scripts/player/grip_leather.gdshader")
const FINGERTIPS := {
    "Thumb": Vector3(-0.069, 0.006,0.000),
    "Index": Vector3(-0.064,-0.005,0.001),
    "Middle": Vector3(-0.081,-0.012,0.008),
    "Ring": Vector3(-0.100,-0.015,0.008),
    "Pinky": Vector3(-0.118,-0.018,0.009),
}
const DURATION := 2.45
const SCOOP := 0.80
const BITE := 1.62
const PINCH_POINT := Vector3(-0.070,0.001,0.0)
const BEAT_HOLDS := [4, 7, 8] # Contact at the scoop and a short, steady bite.
var can_pose := Transform3D(Basis(Vector3(-0.07,0.20,-0.03).normalized(),0.31),Vector3(0.13,-0.155,-0.338))
# Camera-local bowl and hand positions. The bowl leads, the wrist follows.
const SPOON_TRACK := [
    [0.00, Vector3(-0.105,-0.28,-0.31), Vector3(0.14,-0.31,-0.19)],
    [0.30, Vector3(-0.031,-0.108,-0.33), Vector3(0.11,-0.12,0.13)],
    [0.55, Vector3(0.096,-0.073,-0.34), Vector3(-0.04,0.09,0.22)],
    [0.70, Vector3(0.111,-0.117,-0.338), Vector3(-0.13,0.04,-0.27)],
    [0.80, Vector3(0.143,-0.119,-0.342), Vector3(-0.04,0.06,-0.24)],
    [1.03, Vector3(0.132,-0.065,-0.318), Vector3(0.14,0.16,0.08)],
    [1.34, Vector3(0.026,-0.044,-0.19), Vector3(0.10,-0.28,0.10)],
    [1.57, Vector3(-0.003,-0.045,-0.107), Vector3(0.10,-0.82,0.12)],
    [1.68, Vector3(-0.003,-0.046,-0.109), Vector3(0.08,-0.80,0.10)],
    [1.93, Vector3(-0.031,-0.100,-0.231), Vector3(0.09,-0.26,-0.06)],
    [2.21, Vector3(-0.115,-0.167,-0.304), Vector3(0.04,-0.15,-0.16)],
    [2.45, Vector3(-0.150,-0.37,-0.31), Vector3(0.10,-0.35,-0.36)],
]
var held: HOLD
var elapsed := -1.0
var spoon: Node3D
var bite: Node3D
var left_hand: Node3D
var glove_mesh: MeshInstance3D
var left_cuff: Node3D
var digits := {}
var arm_rig: BODY_RIG
var use_player_rig := false
var left_sleeve_material: ShaderMaterial

func _ready() -> void:
    _build_spoon()
    if arm_rig == null:
        arm_rig = BODY_RIG.new()
        arm_rig.name = "EatingArmPose"
        add_child(arm_rig)
        arm_rig.build()
    else:
        use_player_rig = true
        # The real skinned sleeve now fills the span to this cuff.
        left_cuff.get_child(0).hide()
        var sleeve := arm_rig.get_node_or_null("Skinned_upper_arm_l") as MeshInstance3D
        if sleeve != null:
            left_sleeve_material = sleeve.get_active_material(0).duplicate() as ShaderMaterial
            sleeve.material_override = left_sleeve_material

func active() -> bool:
    return elapsed >= 0.0

func start() -> bool:
    if active() or held.item_id != "canned_beans" or not is_instance_valid(held.held_model):
        return false
    open_tin(held.held_model)
    elapsed = 0.0
    spoon.visible = false
    bite.visible = false
    return true

func cancel() -> void:
    if is_instance_valid(left_sleeve_material):
        left_sleeve_material.set_shader_parameter("elbow_support",0.0)
    elapsed = -1.0
    spoon.visible = false
    bite.visible = false

func advance(delta: float) -> void:
    if not active():
        return
    if held.item_id != "canned_beans":
        cancel()
        return
    var previous_elapsed := elapsed
    elapsed += delta
    if previous_elapsed < BITE and elapsed >= BITE:
        bite_reached.emit()
    if elapsed >= DURATION:
        cancel()
        return
    var influence := smoothstep(0.0,0.31,elapsed)*(1.0-smoothstep(1.82,DURATION,elapsed))
    # The right hand gives slightly as the spoon clears the tin.
    var give := smoothstep(0.73,0.86,elapsed)*(1.0-smoothstep(0.87,1.13,elapsed))
    var braced := can_pose
    braced.origin.y -= give*0.003
    braced.basis = braced.basis * Basis(Vector3.FORWARD, give*0.035)
    var support := held.transform.interpolate_with(braced,influence)
    # Lower the spent tin after the spoon starts back, before the prop is put away.
    var lower_tin := smoothstep(1.91,DURATION,elapsed)
    support.origin += Vector3(0.012,-0.26,0.0)*lower_tin
    held.transform = support
    spoon.visible = true
    _pose_spoonful()
    for index in range(1,SPOON_TRACK.size()):
        var right: Array = SPOON_TRACK[index]
        if elapsed <= float(right[0]):
            var left: Array = SPOON_TRACK[index-1]
            var t := inverse_lerp(float(left[0]),float(right[0]),elapsed)
            spoon.position = _sample_track(index, t, 1)
            spoon.basis = Basis.from_euler(_sample_track(index, t, 2))
            # Lead into the turn before contact; bring it back gradually on withdrawal.
            var roll := 0.27*smoothstep(1.39,BITE,elapsed)*(1.0-smoothstep(1.72,2.02,elapsed))
            var show_grip := 0.24*smoothstep(1.04,1.15,elapsed)*(1.0-smoothstep(1.24,1.37,elapsed))
            roll += show_grip
            var grip_in_camera := spoon.transform * PINCH_POINT
            spoon.basis = spoon.basis * Basis(Vector3.RIGHT,roll)
            spoon.position = grip_in_camera - spoon.basis*PINCH_POINT
            break
    _seat_spoon_at_tin()
    _prepare_arm_rig()
    _keep_wrists_in_reach()
    _pose_left_hand()
    _pose_sleeves()

func _pose_spoonful() -> void:
    bite.visible = elapsed >= SCOOP and elapsed < BITE
    if not bite.visible:
        return
    # Load below the lip, settle into the bowl, then transfer at the existing bite.
    var load_beans := smoothstep(SCOOP,0.88,elapsed)
    var transfer := smoothstep(1.55,BITE,elapsed)
    var mass := lerpf(0.40,1.0,load_beans)*(1.0-transfer)
    bite.scale = Vector3.ONE*maxf(mass,0.03)
    bite.position = Vector3(0.006*transfer,lerpf(-0.004,0.001,load_beans) + 0.003*transfer,0.0)

func _seat_spoon_at_tin() -> void:
    # Guide the existing scoop relative to the right-hand pose, not the screen.
    var blend := smoothstep(0.47,0.58,elapsed)*(1.0-smoothstep(0.98,1.14,elapsed))
    if blend <= 0.0:
        return
    var hand_in_camera := held.transform
    var tin_center := held.held_model.position
    var dip := smoothstep(0.58,0.73,elapsed)*(1.0-smoothstep(0.81,0.97,elapsed))
    var sweep := smoothstep(0.62,0.86,elapsed)
    var tip := 0.20+0.62*dip
    # Y=.054 is the existing top rim. Keep the handle above it while dipping.
    var bowl := tin_center + Vector3(lerpf(-0.009,0.006,sweep),lerpf(0.083,0.040,dip),-0.004)
    var tin_pose := Transform3D(
        hand_in_camera.basis.orthonormalized()*Basis.from_euler(Vector3(0.07,-0.06,-tip)),
        hand_in_camera*bowl
    )
    spoon.transform = spoon.transform.interpolate_with(tin_pose,blend)

func _sample_track(index: int, t: float, channel: int) -> Vector3:
    var a: Vector3 = SPOON_TRACK[index-1][channel]
    var b: Vector3 = SPOON_TRACK[index][channel]
    var span := float(SPOON_TRACK[index][0]-SPOON_TRACK[index-1][0])
    var from := _tangent(index-1, channel)*span
    var to := _tangent(index, channel)*span
    var t2 := t*t
    var t3 := t2*t
    return a*(2.0*t3-3.0*t2+1.0)+from*(t3-2.0*t2+t)+b*(-2.0*t3+3.0*t2)+to*(t3-t2)

func _tangent(index: int, channel: int) -> Vector3:
    if index <= 0 or index >= SPOON_TRACK.size()-1 or index in BEAT_HOLDS:
        return Vector3.ZERO
    var previous: Vector3 = SPOON_TRACK[index-1][channel]
    var current: Vector3 = SPOON_TRACK[index][channel]
    var next: Vector3 = SPOON_TRACK[index+1][channel]
    var h0 := float(SPOON_TRACK[index][0]-SPOON_TRACK[index-1][0])
    var h1 := float(SPOON_TRACK[index+1][0]-SPOON_TRACK[index][0])
    var left := (current-previous)/h0
    var right := (next-current)/h1
    var w0 := 2.0*h1+h0
    var w1 := h1+2.0*h0
    var tangent := Vector3.ZERO
    # Carry speed through a key, but don't overshoot the hand-built contact poses.
    for axis in 3:
        if left[axis]*right[axis] > 0.0:
            tangent[axis] = (w0+w1)/(w0/left[axis]+w1/right[axis])
    return tangent

func _pose_left_hand() -> void:
    var release := smoothstep(1.72,2.04,elapsed)*(1.0-smoothstep(2.19,DURATION,elapsed))
    if is_instance_valid(glove_mesh) and glove_mesh.get_blend_shape_count() > 0:
        glove_mesh.set_blend_shape_value(0,release)
    for digit in ["Ring","Pinky"]:
        (digits[digit] as Node3D).position = FINGERTIPS[digit] + Vector3(-0.0008,-0.0025,0.0012)*release
func _prepare_arm_rig() -> void:
    if use_player_rig:
        return
    var cam := held.camera
    var torso_forward := -cam.global_basis.z
    var pitch := asin(clampf(torso_forward.y,-1.0,1.0))
    torso_forward.y = 0.0
    if torso_forward.length_squared() < 0.0001:
        torso_forward = Vector3.FORWARD
    # The shoulders follow the torso, not the full camera tilt.
    var lean := signf(pitch)*maxf(0.0,absf(pitch)-0.35)*0.42
    var torso := Basis.looking_at(torso_forward.normalized(),Vector3.UP)*Basis(Vector3.RIGHT,lean)
    arm_rig.global_transform = Transform3D(torso,cam.global_position+torso*Vector3(0,-1.65,0.05))
    arm_rig.pose_upper_body(held.motion.phase,held.motion.strength*0.14,false,false)

func _wrist_limits(suffix: String) -> Vector2:
    var upper := arm_rig.get_bone_rest(arm_rig.find_bone("forearm"+suffix)).origin.length()
    var lower := arm_rig.get_bone_rest(arm_rig.find_bone("hand"+suffix)).origin.length()
    # Leave a small margin inside the shared hand solver's bend and extension limits.
    var folded := sqrt(upper*upper+lower*lower+2.0*upper*lower*cos(2.4))
    return Vector2(folded+0.001,upper+lower-0.001)

func _shoulder(suffix: String) -> Vector3:
    return arm_rig.to_global(arm_rig.get_bone_global_pose(arm_rig.find_bone("upper_arm"+suffix)).origin)

func _fit_wrist(point: Vector3, shoulder: Vector3, limits: Vector2, ease: float = 0.0) -> Vector3:
    var ray := point-shoulder
    var distance := ray.length()
    var dir := ray/distance if distance>0.0001 else -arm_rig.global_basis.y
    var safe := clampf(distance,limits.x,limits.y)
    if ease>0.0:
        if absf(distance-limits.x)<ease:
            var w := distance-limits.x+ease
            safe = limits.x+w*w/(4.0*ease)
        elif absf(distance-limits.y)<ease:
            var w := limits.y-distance+ease
            safe = limits.y-w*w/(4.0*ease)
    return dir*(safe-distance)

func _keep_wrists_in_reach() -> void:
    var left_wrist := left_cuff.global_position
    var right_wrist := held.cuff.global_position
    var left_shoulder := _shoulder("_l")
    var right_shoulder := _shoulder("_r")
    var left_limits := _wrist_limits("_l")
    var right_limits := _wrist_limits("_r")
    var lock_scoop := smoothstep(0.40,0.53,elapsed)*(1.0-smoothstep(1.11,1.24,elapsed))
    var together := Vector3.ZERO
    if lock_scoop>0.0:
        # A shared shift keeps the bowl, spoon, wrists and tin in the same relation
        # during the scoop. Out of contact the two arms are free to settle separately.
        for i in 6:
            together += _fit_wrist(left_wrist+together,left_shoulder,left_limits)
            together += _fit_wrist(right_wrist+together,right_shoulder,right_limits)
        together *= lock_scoop
    var easing := 0.008*(1.0-lock_scoop)
    spoon.global_position += together+_fit_wrist(left_wrist+together,left_shoulder,left_limits,easing)
    held.global_position += together+_fit_wrist(right_wrist+together,right_shoulder,right_limits,easing)

func _pose_sleeves() -> void:
    _aim_cuff(true,left_cuff,Vector3(-0.75,-0.61,0.39),0.87,1.0)
    var blend := smoothstep(0.0,0.27,elapsed)*(1.0-smoothstep(2.14,DURATION,elapsed))
    _aim_cuff(false,held.cuff,Vector3(0.46,-0.65,0.65),1.0,1.0 if use_player_rig else blend)

func _aim_cuff(left: bool, cuff: Node3D, fallback: Vector3, cuff_scale: float, blend: float) -> void:
    var suffix := "_l" if left else "_r"
    var torso := arm_rig.global_basis
    var shoulder := _shoulder(suffix)
    var side := -1.0 if left else 1.0
    var pole := shoulder+torso.x*side*0.17-torso.y*0.42+torso.z*0.12
    arm_rig.solve_hand(left,cuff.global_position,pole)
    var elbow := arm_rig.to_global(arm_rig.get_bone_global_pose(arm_rig.find_bone("forearm"+suffix)).origin)
    var axis := (elbow-cuff.global_position).normalized()
    var rest := held.camera.global_basis * Basis(Quaternion(Vector3.UP,fallback.normalized()))
    var solved := Basis(Quaternion(rest.y,axis))*rest
    var radial := 0.78 if left else lerpf(1.0,0.94,blend)
    if left and is_instance_valid(left_sleeve_material):
        var upper := (elbow-shoulder).normalized()
        var forearm := -axis
        var support := smoothstep(0.45,1.65,upper.angle_to(forearm))
        left_sleeve_material.set_shader_parameter("elbow_support",support)
        radial += 0.06 * support
    cuff.global_basis = rest.slerp(solved,blend)*Basis.from_scale(Vector3(radial,cuff_scale,radial))

func stage_text() -> String:
    if elapsed < 0.30:
        return "Steady the tin"
    if elapsed < SCOOP:
        return "Scoop"
    if elapsed < BITE:
        return "Lift"
    if elapsed < 1.75:
        return "Taste"
    return "Lower"

func open_tin(tin: Node3D) -> void:
    if tin.has_node("PreviewBeanFill"):
        return
    for node_name in ["TopLid","LidPressOuter","LidPressInner"]:
        tin.get_node(node_name).hide()
    var body := tin.get_node("TinBody") as MeshInstance3D
    var shell := body.mesh.duplicate() as CylinderMesh
    shell.cap_top = false
    body.mesh = shell
    var lining := _mat(Color("#6f7066"),0.49,0.62)
    lining.cull_mode = BaseMaterial3D.CULL_FRONT
    _tube(tin, Vector3(0,0.043,0), 0.0409,0.0409,0.021, lining, 48, false)
    var fill := Node3D.new()
    fill.name = "PreviewBeanFill"
    tin.add_child(fill)
    var sauce := _mat(Color("#803d26"),0.37,0.0)
    _tube(fill, Vector3(0,0.032,0),0.0396,0.0396,0.006,sauce,48)
    var mats := [_mat(Color("#a34c30"),0.43,0.0),_mat(Color("#a95b38"),0.39,0.0),_mat(Color("#87422b"),0.48,0.0)]
    for i in range(30):
        var a := float(i)*2.39996
        var radius := 0.034*sqrt((float(i)+0.6)/30.0)
        var bean := _oval(fill, Vector3(cos(a)*radius,0.037+0.0013*sin(float(i)*3.0),sin(a)*radius),Vector3(0.010,0.006,0.007),mats[i%3])
        bean.rotation.y = a

func _build_spoon() -> void:
    # The utensil and left glove share one wrist frame for the entire clip.
    spoon = Node3D.new()
    spoon.name = "SpoonAndLeftHand"
    add_child(spoon)
    _build_spoon_mesh(spoon)
    bite = Node3D.new()
    bite.name = "Spoonful"
    spoon.add_child(bite)
    var red := _mat(Color("#a35a36"),0.44,0.0)
    var dark := _mat(Color("#713521"),0.45,0.0)
    _oval(bite,Vector3(0,0.0000,0),Vector3(0.034,0.007,0.022),dark)
    for i in 5:
        var a := float(i)*1.256637
        var bean := _oval(bite,Vector3(cos(a)*0.010,0.004,sin(a)*0.006),Vector3(0.009,0.005,0.006),red)
        bean.rotation.y = a
    _build_left_glove()

func _build_spoon_mesh(parent: Node3D) -> void:
    # Longitudinal stations: x, half width, rim height, bowl depth.
    # The handle blends into the bowl; no overlapping pieces or visible join.
    const SECTIONS := [
        Vector4(-0.123,0.0006,0.0010,0), Vector4(-0.121,0.0042,0.0010,0),
        Vector4(-0.116,0.0060,0.0010,0), Vector4(-0.106,0.0062,0.0008,0),
        Vector4(-0.091,0.0060,0.0008,0), Vector4(-0.074,0.0059,0.0008,0),
        Vector4(-0.058,0.0055,0.0006,0), Vector4(-0.043,0.0040,0.0000,0),
        Vector4(-0.030,0.0030,-0.0005,0), Vector4(-0.023,0.0046,0.0001,0.0008),
        Vector4(-0.019,0.0082,0.0012,0.0034), Vector4(-0.013,0.0129,0.0020,0.0058),
        Vector4(-0.006,0.0150,0.0027,0.0070), Vector4(0.002,0.0157,0.0028,0.0072),
        Vector4(0.010,0.0145,0.0027,0.0064), Vector4(0.017,0.0113,0.0025,0.0045),
        Vector4(0.022,0.0064,0.0024,0.0020), Vector4(0.024,0.0006,0.0024,0),
    ]
    const STRIPS := 20
    const COLS := STRIPS+1
    var vertices_per_side := COLS*SECTIONS.size()
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in 2:
        for row in SECTIONS.size():
            var section: Vector4 = SECTIONS[row]
            for col in COLS:
                var q := 2.0*float(col)/STRIPS-1.0
                var curve := 1.0-q*q
                var y := section.z - section.w*curve + 0.0011*curve
                if side == 1:
                    y -= (0.00125+0.0012*curve)
                st.add_vertex(Vector3(section.x,y,q*section.y))
                if row == 0 or col == 0:
                    continue
                var a := side*vertices_per_side+(row-1)*COLS+col-1
                var b := a+COLS
                _quad(st,a,b,b+1,a+1,side == 1)
    # Connect the islands along the rim and the tips.
    for row in range(SECTIONS.size()-1):
        for col in [0, STRIPS]:
            var a := row*COLS+int(col)
            _quad(st,a,a+vertices_per_side,a+vertices_per_side+COLS,a+COLS,col == 0)
    for row in [0,SECTIONS.size()-1]:
        for col in STRIPS:
            var a := int(row)*COLS+col
            _quad(st,a,a+1,a+vertices_per_side+1,a+vertices_per_side,row == 0)
    st.generate_normals()
    var steel := _mat(Color("#919790"),0.38,0.58)
    steel.cull_mode = BaseMaterial3D.CULL_DISABLED
    var spoon_mesh := _mesh(parent,Vector3.ZERO,st.commit(),steel)
    spoon_mesh.name = "StampedSpoon"

func _quad(surface: SurfaceTool, a: int, b: int, c: int, d: int, flip: bool) -> void:
    for ix in ([a,c,b,a,d,c] if flip else [a,b,c,a,c,d]):
        surface.add_index(ix)

func _build_left_glove() -> void:
    left_hand = Node3D.new()
    left_hand.name = "LeftHand"
    spoon.add_child(left_hand)
    var glove_root := SPOON_GLOVE.instantiate() as Node3D
    left_hand.add_child(glove_root)
    var leather := ShaderMaterial.new()
    leather.shader = GLOVE_MATERIAL
    for child in glove_root.find_children("*","MeshInstance3D",true,false):
        glove_mesh = child as MeshInstance3D
        glove_mesh.material_override = leather
        glove_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Debug landmarks follow the five real tips and let the preview verify its framing.
    for digit in FINGERTIPS:
        var marker := Marker3D.new()
        marker.name = digit
        left_hand.add_child(marker)
        marker.position = FINGERTIPS[digit]
        digits[digit] = marker
    left_cuff = SKIN.build_cuff()
    left_hand.add_child(left_cuff)
    left_cuff.position = Vector3(-0.135,-0.029,0.005)
    left_cuff.scale = Vector3(0.87,0.87,0.87)
    left_cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var fabric := ShaderMaterial.new()
    fabric.shader = SKIN.SLEEVE
    _tube(left_cuff,Vector3(0,0.136,0),0.053,0.029,0.224,fabric,18)
    spoon.hide()

func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = rough
    material.metallic = metal
    return material

func _oval(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radial_segments = 16
    mesh.rings = 8
    var node := _mesh(parent,at,mesh,material)
    node.scale = size
    return node

func _tube(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, material: Material, segments: int, capped_top: bool = true) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = top
    mesh.bottom_radius = bottom
    mesh.height = height
    mesh.radial_segments = segments
    mesh.cap_top = capped_top
    return _mesh(parent,at,mesh,material)

func _mesh(parent: Node3D, at: Vector3, mesh: Mesh, material: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    node.position = at
    return node
