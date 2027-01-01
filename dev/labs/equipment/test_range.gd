extends Node3D
## Fixed targets for the instruments, plus short-lived physics props.
const Tools = preload("res://dev/labs/equipment/field_tools.gd")
const IMPACT = preload("res://assets/audio/field_foley/metal_1.ogg")
const CHANNELS := ["A", "B", "C"]
const STATIONS := [Vector3(0,1.65,0.012), Vector3(-3.8,1.65,-2.8), Vector3(4.4,1.65,-1.4)]
const MAX_THROWN := 6

var marks: Array[Label3D] = []
var codes := ["--", "--", "--"]
var thrown: Array[RigidBody3D] = []

func _ready() -> void:
    _build_bay()
    for i in STATIONS.size():
        var station: Vector3 = STATIONS[i]
        if i > 0:
            var post := CSGBox3D.new()
            post.size = Vector3(1.2,2.5,0.18)
            post.position = Vector3(station.x,1.25,station.z-0.1)
            post.material = preload("res://assets/materials/shared/concrete.tres")
            post.use_collision = true
            add_child(post)
        for side in [-1,1]:
            var x: float = station.x + side * (1.64 if i == 0 else 0.55)
            var h := 3.2 if i == 0 else 2.5
            Tools._box(self,Vector3(0.085,h,0.02),Vector3(x,h/2,station.z),Tools.BLACK)
            for y in [0.25,0.38,2.16,2.29]:
                Tools._box(self,Vector3(0.086,0.075,0.025),Vector3(x,y,station.z),Tools.ORANGE)
        Tools._box(self,Vector3(0.68,0.73,0.01),station,Tools.BLACK)
        Tools._box(self,Vector3(0.68,0.04,0.01),station+Vector3(0,0.35,0.005),Tools.ORANGE)
        for r in [0.21,0.18,0.12,0.09,0.04]:
            var disk := Tools._ring(self,r,0.004,0,Tools.BLACK if r in [0.18,0.09] else Tools.WHITE)
            disk.rotation.x = PI/2
            disk.position = station + Vector3(0,0.058,0.016-r*0.04)
        var tag := Tools._print(self,"RELAY   /   " + CHANNELS[i],station+Vector3(0,-0.245,0.01),0.09)
        tag.shaded = true
        var mark := Tools._print(self,["07","31","54"][i],station+Vector3(0,-0.58,0.012),0.24,Tools.LCD)
        mark.visible = false
        marks.append(mark)

# Keep the original clearance wall and player routes. The perimeter catches
# stray throws.
func _build_bay() -> void:
    var concrete := preload("res://assets/materials/shared/concrete.tres").duplicate() as StandardMaterial3D
    concrete.albedo_color = Color("#535c60")
    for i in 4:
        var side := Node3D.new()
        add_child(side)
        side.rotation.y = i * PI/2
        var wall := CSGBox3D.new()
        wall.size = Vector3(14,4.6,0.18)
        wall.position = Vector3(0,2.3,-6.91)
        wall.use_collision = true
        wall.material = concrete
        side.add_child(wall)
        Tools._box(side,Vector3(13.6,0.3,0.035),Vector3(0,0.15,-6.79),Tools.BLACK)
        Tools._box(side,Vector3(13.6,0.055,0.035),Vector3(0,1.08,-6.79),Tools.ORANGE)
        for x in range(-6,7,3):
            Tools._box(side,Vector3(0.12,4.6,0.10),Vector3(x,2.3,-6.75),Tools.BLACK)
            Tools._box(side,Vector3(0.9,0.12,0.14),Vector3(x,3.6,-6.72),Tools.STEEL)
        var letter := Tools._print(side,["N","W","S","E"][i],Vector3(0,2.35,-6.68),0.92)
        letter.shaded = true
        Tools._box(side,Vector3(12.8,0.004,0.05),Vector3(0,0.002,-6.4),Tools.WHITE)
    for x in [-2.1,2.1]:
        Tools._box(self,Vector3(0.045,0.004,12.7),Vector3(x,0.002,0),Tools.ORANGE)
        for meter in range(1,7):
            Tools._box(self,Vector3(0.32,0.005,0.04),Vector3(x,0.003,meter),Tools.WHITE)
    for y in [0.16,2.98]:
        Tools._box(self,Vector3(3.2,0.025,0.01),Vector3(0,y,0.004),Tools.BLACK)
    for x in [-1.2,1.2]:
        for n in range(23):
            var width := 0.17 if n % 5 == 0 else 0.065
            Tools._box(self,Vector3(width,0.013,0.007),Vector3(x,0.4+n*0.1,0.005),Tools.RUBBER)
    var title := Tools._print(self,"01    /    FIELD EQUIPMENT",Vector3(0,2.68,0.012),0.155,Tools.BLACK)
    title.shaded = true

func illuminate(beam: SpotLight3D) -> void:
    for i in marks.size():
        var mark := marks[i]
        mark.visible = false
        if not beam or not beam.is_visible_in_tree():
            continue
        var offset := mark.global_position - beam.global_position
        if offset.length() > beam.spot_range or offset.normalized().dot(-beam.global_basis.z) < cos(deg_to_rad(beam.spot_angle)):
            continue
        var ray := PhysicsRayQueryParameters3D.create(beam.global_position,mark.global_position,1)
        mark.visible = get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
        if mark.visible:
            codes[i] = mark.text

func deploy(id: String, camera: Camera3D, velocity: Vector3, hand: Transform3D) -> void:
    if thrown.size() >= MAX_THROWN:
        thrown.pop_front().queue_free()
    var body := RigidBody3D.new()
    body.collision_layer = 8
    body.collision_mask = 1
    body.continuous_cd = true
    body.physics_material_override = PhysicsMaterial.new()
    body.physics_material_override.bounce = 0.28
    body.physics_material_override.friction = 0.85
    var shape := CollisionShape3D.new()
    shape.shape = CapsuleShape3D.new()
    shape.shape.radius = 0.033 if id == "flare" else 0.042
    shape.shape.height = 0.175 if id == "flare" else 0.118
    shape.position.y = 0.02 if id == "flare" else 0.01
    body.add_child(shape)
    var prop := Tools.build(id)
    body.add_child(prop)
    var sound := AudioStreamPlayer3D.new()
    sound.stream = IMPACT
    sound.volume_db = -12
    body.add_child(sound)
    body.contact_monitor = true
    body.max_contacts_reported = 2
    body.body_entered.connect(func(_other): sound.play(), CONNECT_ONE_SHOT)
    add_child(body)
    thrown.append(body)
    # Start at the glove, but keep the whole capsule on the near side of
    # obstructions when using the wall and edge clearance presets.
    var sweep := PhysicsShapeQueryParameters3D.new()
    sweep.shape = SphereShape3D.new()
    sweep.shape.radius = 0.13
    sweep.transform.origin = camera.global_position
    sweep.motion = hand.origin - camera.global_position
    sweep.collision_mask = 1
    var safe := get_world_3d().direct_space_state.cast_motion(sweep)
    body.global_basis = hand.basis
    body.global_position = camera.global_position + sweep.motion * safe[0]
    var aim := camera.global_position - camera.global_basis.z * 3.0
    body.linear_velocity = velocity + body.global_position.direction_to(aim) * 5.2 + Vector3.UP * 1.15
    body.angular_velocity = camera.global_basis.x * -6.5
    var lamp := prop.get_node("Lamp") as OmniLight3D
    lamp.visible = true
    lamp.position.y = 0.08
    var lifetime := create_tween().bind_node(body)
    if id == "flare":
        lamp.light_energy = 3.0
        lifetime.tween_interval(12)
        lifetime.tween_property(lamp,"light_energy",0.0,2)
    else:
        sound.pitch_scale = 1.7
        for pulse in 8:
            lifetime.tween_callback(sound.play)
            lifetime.tween_property(lamp,"light_energy",2.0,0.06)
            lifetime.tween_property(lamp,"light_energy",0.0,0.84)
    lifetime.tween_callback(body.queue_free)

func _physics_process(_delta: float) -> void:
    for i in range(thrown.size()-1,-1,-1):
        if not is_instance_valid(thrown[i]):
            thrown.remove_at(i)
        elif thrown[i].position.y < -2:
            thrown[i].queue_free()
            thrown.remove_at(i)
