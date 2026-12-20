extends Node3D
## Presentation only: movement, collision and input remain owned by the host.
@onready var body: Node3D = $Body
@onready var wrist: Node3D = $Viewmodel/LeftWrist
@onready var torch_model: Node3D = $Viewmodel/RightHandGrip
@onready var legs: Node3D = $Body/LowerBody
var boots: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var torso: Node3D
var glance := 0.0
var stride := 0.0

func _ready() -> void:
    _build_viewmodel()
    _build_lower_body()
    _update_watch(false, 0.0)

func update_pose(delta: float, camera: Camera3D, beam: SpotLight3D, velocity: Vector3, grounded: bool, crouched: bool, inspecting: bool) -> void:
    $Viewmodel.global_transform = camera.global_transform
    _update_watch(inspecting, delta)
    torch_model.transform = camera.global_transform.affine_inverse() * beam.global_transform
    var speed := Vector2(velocity.x, velocity.z).length()
    if grounded and speed > 0.15:
        stride += delta * (5.0 + speed)
    var amplitude := minf(speed * 0.025, 0.14) if grounded else 0.0
    _pose_body(amplitude, crouched)

func _pose_body(amplitude: float, crouched: bool) -> void:
    var bend := 0.62 if crouched else 0.0
    legs.position.y = -0.16 if crouched else 0.0
    torso.position.y = -0.16 if crouched else 0.0
    torso.rotation.x = -0.18 if crouched else 0.0
    for i in thighs.size():
        var swing := sin(stride + float(i) * PI) * amplitude * 3.0
        thighs[i].rotation.x = -bend + swing
        shins[i].rotation.x = bend * 1.8 + maxf(0.0, -swing)
        boots[i].rotation.x = -thighs[i].rotation.x - shins[i].rotation.x

func reset_pose() -> void:
    glance = 0.0
    stride = 0.0
    _update_watch(false, 0.0)
    _pose_body(0.0, false)

func _update_watch(inspecting: bool, delta: float) -> void:
    glance = move_toward(glance, 1.0 if inspecting else 0.0, delta * 4.5)
    var eased := smoothstep(0.0, 1.0, glance)
    wrist.position = Vector3(-0.36, -0.42, -0.35).lerp(Vector3(-0.16, -0.11, -0.43), eased)
    wrist.rotation_degrees = Vector3(-23.0, -22.0, -34.0).lerp(Vector3(-12.0, 7.0, -12.0), eased)

func _build_viewmodel() -> void:
    var cloth := Color("#4d5144")
    var glove := Color("#343937")
    _segment(wrist, Vector3(0,-0.29,0.015), Vector3(0,-0.035,0), 0.066, 0.046, cloth)
    _gloved_hand(wrist, Vector3(0,0.015,0), glove, false)
    _ellipsoid(wrist, Vector3(0.11,0.038,0.09), Color("#282821"), Vector3(0,-0.02,0))

    var watch: Node3D = $Viewmodel/LeftWrist/WatchSocket
    watch.position = Vector3(0.0,-0.019,0.046)
    _box(watch, Vector3(0.095,0.066,0.026), Color("#242522"), Vector3.ZERO)
    var display := _box(watch, Vector3(0.077,0.045,0.003), Color("#453622"), Vector3(0.0,0.0,0.014))
    var face := display.material_override as StandardMaterial3D
    face.emission_enabled = true
    face.emission = Color("#553d22")
    var digits := Label3D.new()
    digits.text = "23:47"
    digits.font_size = 80
    digits.pixel_size = 0.00023
    digits.modulate = Color("#ffd18a")
    digits.outline_size = 0
    digits.position.z = 0.017
    watch.add_child(digits)

    var torch := CylinderMesh.new()
    torch.top_radius = 0.028
    torch.bottom_radius = 0.028
    torch.height = 0.19
    torch.radial_segments = 12
    var barrel := _mesh(torch_model, torch, Color("#323734"), Vector3(0.02,-0.065,-0.13))
    barrel.rotation_degrees.x = 90.0
    _gloved_hand(torch_model, Vector3(0.021,-0.096,-0.10), glove, true)
    _segment(torch_model, Vector3(0.06,-0.16,0.18), Vector3(0.021,-0.096,-0.06), 0.065, 0.045, cloth)

func _build_lower_body() -> void:
    var cloth := Color("#4d5144")
    var jacket := Color("#55594b")
    var boot_color := Color("#292927")
    torso = Node3D.new()
    torso.name = "TorsoAssembly"
    body.add_child(torso)
    _ellipsoid(torso, Vector3(0.34,0.24,0.23), cloth, Vector3(0,0.91,0.025))
    _ellipsoid(torso, Vector3(0.38,0.43,0.24), jacket, Vector3(0,1.19,0.025))
    _ellipsoid(torso, Vector3(0.43,0.22,0.23), jacket, Vector3(0,1.37,0.035))
    _ellipsoid(torso, Vector3(0.35,0.055,0.245), boot_color, Vector3(0,0.99,0.025))
    # Head and upper arms are hidden in the local view; separate rig phase will bind them.
    var head_proxy := _ellipsoid(torso, Vector3(0.16,0.23,0.19), Color("#a88b73"), Vector3(0,1.655,0))
    head_proxy.name = "HeadProxy"
    head_proxy.visible = false
    var neck := _segment(torso, Vector3(0,1.43,0), Vector3(0,1.56,0), 0.062,0.052, jacket)
    neck.visible = false
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        var arm := _segment(torso, Vector3(side*0.205,1.39,0), Vector3(side*0.26,1.09,0), 0.085,0.057,jacket)
        arm.name = "UpperArmProxy%d" % i
        arm.visible = false
        var thigh := Node3D.new()
        thigh.name = "Thigh%d" % i
        legs.add_child(thigh)
        thigh.position = Vector3(side*0.105,0.88,0.025)
        thighs.append(thigh)
        _segment(thigh, Vector3.ZERO, Vector3(0,-0.40,0), 0.105,0.075,cloth)
        var shin := Node3D.new()
        shin.name = "Shin%d" % i
        thigh.add_child(shin)
        shin.position.y = -0.40
        shins.append(shin)
        _ellipsoid(shin, Vector3(0.15,0.15,0.15), cloth, Vector3.ZERO)
        _segment(shin, Vector3.ZERO, Vector3(0,-0.36,0), 0.077,0.055,cloth)
        var boot := Node3D.new()
        boot.name = "Boot%d" % i
        shin.add_child(boot)
        boot.position.y = -0.36
        boots.append(boot)
        _ellipsoid(boot, Vector3(0.15,0.18,0.18), boot_color, Vector3(0,0.015,0))
        _ellipsoid(boot, Vector3(0.155,0.115,0.285), boot_color, Vector3(0,-0.045,-0.055))
        _box(boot, Vector3(0.145,0.025,0.25), Color("#1d201e"), Vector3(0,-0.105,-0.055))

func _gloved_hand(parent: Node3D, at: Vector3, color: Color, curled: bool) -> void:
    _ellipsoid(parent, Vector3(0.083,0.095,0.045), color, at)
    for i in 4:
        var x := (float(i)-1.5)*0.019
        var length := 0.061 - absf(float(i)-1.4)*0.008
        var base := at + Vector3(x,0.034,0)
        var tip := base + Vector3(0,length*(0.55 if curled else 1.0),-0.032 if curled else 0.0)
        _segment(parent, base, tip, 0.010,0.008,color)
    _segment(parent, at+Vector3(-0.032,-0.01,0), at+Vector3(-0.052,0.027,-0.012),0.015,0.011,color)

func _ellipsoid(parent: Node3D, dimensions: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
    var shape := SphereMesh.new()
    shape.radius = 0.5
    shape.height = 1.0
    shape.radial_segments = 16
    shape.rings = 8
    var instance := _mesh(parent, shape, color, at)
    instance.scale = dimensions
    return instance

func _segment(parent: Node3D, start: Vector3, finish: Vector3, start_radius: float, end_radius: float, color: Color) -> MeshInstance3D:
    var direction := finish-start
    var shape := CylinderMesh.new()
    shape.height = direction.length()
    shape.bottom_radius = start_radius
    shape.top_radius = end_radius
    shape.radial_segments = 16
    shape.rings = 2
    var instance := _mesh(parent, shape, color, (start+finish)*0.5)
    instance.quaternion = Quaternion(Vector3.UP, direction.normalized())
    return instance

func _box(parent: Node3D, size: Vector3, color: Color, at: Vector3, shadows: bool = false) -> MeshInstance3D:
    var box := BoxMesh.new()
    box.size = size
    return _mesh(parent,box,color,at,shadows)

func _mesh(parent: Node3D, geometry: Mesh, color: Color, at: Vector3, shadows: bool = false) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = geometry
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.86
    instance.material_override = material
    if not shadows:
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)
    instance.position = at
    return instance
