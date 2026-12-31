extends Node3D
## All three glTFs share a grip origin and point along local -Z.
const Specs = preload("res://scripts/firearms/specs.gd")
const Models := [preload("res://assets/models/firearms/pistol.glb"),
    preload("res://assets/models/firearms/double.glb"), preload("res://assets/models/firearms/rifle.glb")]
const Finish = preload("res://scripts/firearms/finish.gdshader")
const Glove = preload("res://assets/models/player/glove_flashlight.glb")
const Reload = preload("res://scripts/firearms/pistol_reload.gd")
const PistolFlash = preload("res://scripts/firearms/pistol_flash.gd")
const PistolGrip = preload("res://assets/models/firearms/pistol_grip.glb")
const Leather = preload("res://scripts/player/grip_leather.gdshader")
const Cloth = preload("res://scripts/player/field_sleeve.gdshader")
const HIP := [Vector3(0.134, -0.099, -0.295), Vector3(0.137, -0.115, -0.292), Vector3(0.129, -0.115, -0.292)]
const SIGHT := [Vector3(0, -0.0225, -0.39), Vector3(0, -0.0215, -0.289), Vector3(0, -0.03, -0.295)]
const MUZZLE := [0.167, 0.757, 0.733]
const KICK := [0.176, 0.32, 0.235]
const WRIST := Vector3(0.061, -0.042, 0.023)
const PISTOL_RIGHT := Vector3(0.043, -0.082, 0.076)
const PISTOL_LEFT := Vector3(-0.054, -0.082, 0.048)

var pistol_only := false
var field_carry := false
var reduced_flash := false
var high_carry := 0.0
var _return_to_grip := 0.0
var models: Array[Node3D] = []
var grip: Node3D
var support: Node3D
var _pistol_right: MeshInstance3D
var _pistol_left: MeshInstance3D
var pistol_flash := PistolFlash.new()
var blast := OmniLight3D.new()
var flame := MeshInstance3D.new()
var parts := {}
var index := 0
var _time := 0.0
var _age := 1.0
var _stride := 0.0
var _run := 0.0
var _finishes := {}

## The desk and first-person versions use the very same meshes and finishes.
func make_model(slot: int, held: bool) -> Node3D:
    var packed: PackedScene = Models[slot]
    var model := packed.instantiate() as Node3D
    for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if held:
            piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if slot != Specs.RIFLE:
            continue # Only the rifle uses the procedural finish.
        for i in piece.mesh.get_surface_count():
            var mat := piece.mesh.surface_get_material(i) as StandardMaterial3D
            var key := mat.resource_name
            if not _finishes.has(key):
                var finish := ShaderMaterial.new()
                finish.shader = Finish
                finish.set_shader_parameter("tint", mat.albedo_color)
                finish.set_shader_parameter("timber", preload("res://assets/materials/architecture/wood_table_001/albedo.jpg"))
                finish.set_shader_parameter("wood", key in ["Walnut", "Grip", "Check"])
                finish.set_shader_parameter("paint", key in ["Black", "Shell", "Canvas", "Wire", "Bakelite"])
                finish.set_shader_parameter("checkered", key == "Check")
                finish.set_shader_parameter("wrap", key == "Canvas")
                finish.set_shader_parameter("luminous", key in ["Pearl", "Bead"])
                _finishes[key] = finish
            piece.set_surface_override_material(i, _finishes[key])
    return model

func _ready() -> void:
    for slot in Models.size():
        if pistol_only and slot > 0:
            break
        var model := make_model(slot, true)
        add_child(model)
        models.append(model)
    var pair := PistolGrip.instantiate()
    _pistol_right = pair.get_node("RightGlove")
    _pistol_left = pair.get_node("LeftGlove")
    grip = _hand(_pistol_right)
    support = _hand(_pistol_left)
    pair.free()
    add_child(pistol_flash)
    add_child(blast)
    blast.light_color = Color("ffb264")
    blast.omni_range = 2.7
    var mesh := SphereMesh.new()
    mesh.radius = 0.022
    mesh.height = 0.044
    var glow := StandardMaterial3D.new()
    glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    glow.albedo_color = Color("ffca79")
    glow.emission_enabled = true
    glow.emission = Color("ffeab7")
    glow.emission_energy_multiplier = 3.0
    mesh.material = glow
    flame.mesh = mesh
    flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(flame)
    equip(0)

func _hand(pistol: MeshInstance3D) -> Node3D:
    var hand := Node3D.new()
    add_child(hand)
    if not pistol_only:
        var field := Glove.instantiate() as Node3D
        field.name = "LongGun"
        hand.add_child(field)
    pistol.owner = null
    pistol.reparent(hand, false)
    pistol.name = "Pistol"
    var leather := ShaderMaterial.new()
    leather.shader = Leather
    for item: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
        item.material_override = leather
        item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Sleeve axes run from the wrist towards the elbow in camera space.
    for cuff in [false, true]:
        var sleeve := MeshInstance3D.new()
        var cloth := ShaderMaterial.new()
        cloth.shader = Cloth
        cloth.set_shader_parameter("cuff", cuff)
        var tube := CylinderMesh.new()
        tube.height = 0.052 if cuff else 0.46
        tube.top_radius = 0.044 if cuff else 0.049
        tube.bottom_radius = 0.051 if cuff else 0.087
        tube.rings = 28
        tube.material = cloth
        sleeve.mesh = tube
        sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(sleeve)
        hand.set_meta("cuff" if cuff else "arm", sleeve)
    return hand

func _sleeve(hand: Node3D) -> void:
    var socket := WRIST
    if index == 0:
        socket = PISTOL_LEFT if hand == support else PISTOL_RIGHT
    var wrist := hand.transform * socket
    var elbow := Vector3(-0.24 if hand == support else 0.29, -0.35, 0.06)
    if index == 0 and hand == grip:
        elbow = elbow.lerp(Vector3(0.308, -0.405, -0.083), high_carry)
    var axis := (elbow - transform * wrist).normalized()
    axis = basis.inverse() * axis
    var along := Basis(Quaternion(Vector3.DOWN, axis))
    if index == 0:
        along = along.scaled_local(Vector3(0.81, 1.0, 0.81))
    hand.get_meta("cuff").transform = Transform3D(along, wrist + axis * 0.014)
    hand.get_meta("arm").transform = Transform3D(along, wrist + axis * 0.263)

func equip(slot: int) -> void:
    index = slot
    _return_to_grip = 0.0
    _age = 1.0
    pistol_flash.visible = false
    blast.visible = false
    flame.visible = false
    for i in models.size():
        models[i].visible = i == index
    parts.clear()
    for part: MeshInstance3D in models[index].find_children("*", "MeshInstance3D", true, false):
        parts[String(part.name)] = part
    for hand: Node3D in [grip, support]:
        hand.transform = Transform3D.IDENTITY
        hand.get_node("Pistol").visible = index == 0
        if not pistol_only:
            hand.get_node("LongGun").visible = index != 0
    if index == Specs.DOUBLE:
        # Follow the slope of the stock so the glove clears the trigger guard.
        grip.position = Vector3(-0.005, -0.052, 0.044)
        grip.basis = Basis(Vector3.RIGHT, -0.63) * Basis(Vector3.BACK, -0.12) * Basis(Vector3.UP, -0.16)
        grip.basis = grip.basis.scaled_local(Vector3(0.94, 0.85, 0.92))
    elif index == Specs.RIFLE:
        grip.position = Vector3(-0.005, -0.059, 0.020)
        grip.basis = Basis(Vector3.RIGHT, -0.34) * Basis(Vector3.UP, -0.12) * Basis.from_scale(Vector3(0.94, 0.9, 1.08))
    _show_support(index != 0)

func _show_support(shown: bool) -> void:
    support.visible = shown
    support.get_meta("arm").visible = shown
    support.get_meta("cuff").visible = shown

func _pistol_grip(aim: float, inspect: float, reload_t: float) -> void:
    # Both gloves were sculpted together in pistol space. Settle before full aim,
    # then peel the support palm away to the left before lowering it out of shot.
    var reach := minf(aim, 1.0 - inspect)
    var loading := reload_t >= Reload.FETCH and reload_t < 0.99
    if loading:
        # Blend from the nearby open palm, bypassing the lowered pose.
        var release := smoothstep(0.83, 0.99, reload_t)
        reach = minf(1.0, aim + 0.78 * _return_to_grip * (1.0 - release))
    var away := 1.0 - smoothstep(0.02, 0.88, reach)
    _show_support(loading or away < 1.0)
    if reach == 1.0:
        support.transform = Transform3D.IDENTITY
    elif field_carry or pistol_only or loading:
        # Approach from below the frame in camera space. The raised pistol
        # can rotate freely until the palm meets the grip.
        var align := smoothstep(0.24, 0.96, reach)
        var release := 1.0 - reach
        var wrist := (SIGHT[0] + PISTOL_LEFT).lerp(transform * PISTOL_LEFT, align)
        wrist += Vector3(-0.112, -0.284, 0.085) * release
        var palm := Basis.from_euler(Vector3(-0.27, 0.20, -0.34)).slerp(basis, align)
        support.transform = transform.affine_inverse() * Transform3D(palm, wrist - palm * PISTOL_LEFT)
    else:
        support.position = Vector3(-0.103, -0.25 * away, 0.014 - 0.04 * away) * away
        support.rotation = Vector3(-0.22, 0.24, -0.16) * away
    var opening := 1.0 - smoothstep(0.68, 1.0, reach) if field_carry or pistol_only or loading else minf(1.0, 4.2 * away)
    var guide := 0.0
    var seat := 0.0
    if loading:
        # The wrist peels around the base of the grip. Keep it nearby until
        # the other hand either presents the sights or settles back at hip.
        var seated := transform * Reload.palm(parts.Mag.transform)
        var peel := smoothstep(Reload.SEAT + 0.014, 0.807, reload_t)
        var join := smoothstep(0.745, 0.876, reload_t)
        var palm := Basis.from_euler(Vector3(0.01, 0.45, -0.34))
        var wrist := transform * PISTOL_LEFT + Vector3(-0.072, -0.053, 0.018)
        wrist += Vector3(-0.041, -0.105, 0.025) * (1.0 - _return_to_grip)
        var target := transform * support.transform
        var curve := Transform3D(palm, wrist - palm * PISTOL_LEFT)
        var contact := seated.interpolate_with(curve, peel)
        contact.origin += Vector3(-0.029, -0.022, 0.0) * (4.0 * peel * (1.0 - peel))
        support.transform = transform.affine_inverse() * contact.interpolate_with(target, join)
        var spread := 1.0 - smoothstep(0.025, 0.092, -parts.Mag.position.y)
        guide = (1.0 - spread) * (1.0 - peel)
        seat = spread * (1.0 - peel)
        opening = lerpf(1.0, opening, join) * peel
    _finger_pose(0, opening)
    _finger_pose(1, guide)
    _finger_pose(2, seat)

func _finger_pose(shape: int, amount: float) -> void:
    if not is_equal_approx(_pistol_left.get_blend_shape_value(shape), amount):
        _pistol_left.set_blend_shape_value(shape, amount)

# Blend the right wrist in camera space. The muzzle sweeps an arc as the
# hand rotates, including a direct path from a run to two-handed aim.
func _carry_pistol(hip: Vector3, aim: float) -> void:
    var low := maxf(0.0, 1.0 - aim - high_carry)
    var rest := Quaternion.from_euler(hip)
    var running := Quaternion.from_euler(Vector3(1.025, 0.83, 0.13))
    var turn := (rest * low + running * high_carry + Quaternion.IDENTITY * aim).normalized()
    var wrist := (HIP[0] + rest * PISTOL_RIGHT) * low
    wrist += (Vector3(0.204, -0.099, -0.272) + running * PISTOL_RIGHT) * high_carry
    wrist += (SIGHT[0] + PISTOL_RIGHT) * aim
    wrist += Vector3(0.006, -0.006, 0.012) * (4.0 * high_carry * low)
    wrist += Vector3(0.010, -0.008, 0.017) * (4.0 * high_carry * aim)
    basis = Basis(turn)
    position = wrist - basis * PISTOL_RIGHT

# The forearm gives first. The muzzle rotates up around the wrist a little
# later, with less travel when the support hand is on the grip.
func _pistol_recoil(aim: float) -> void:
    if _age >= 0.32:
        return
    var pull := _age / 0.029
    var arc := _age / 0.046
    var give := pull * exp(1.0 - pull)
    var lift := arc * arc * exp(2.0 - 2.0 * arc)
    var wrist := transform * PISTOL_RIGHT
    wrist += Vector3(-0.007 * (1.0 - aim), 0.003, 0.018 - aim * 0.004) * give
    var kick: float = KICK[0] * lift * lerpf(1.0, 0.72, aim)
    basis *= Basis.from_euler(Vector3(kick, 0.035 * kick, -0.14 * kick))
    position = wrist - basis * PISTOL_RIGHT

func fire(rounds_left: int) -> void:
    _age = 0.0
    if reduced_flash:
        return
    if index == 0:
        pistol_flash.ignite()
        return
    var barrel := (0.014 if rounds_left == 0 else -0.014) if index == 1 else 0.0
    blast.position = Vector3(barrel, 0, -MUZZLE[index] - 0.036)
    flame.position = blast.position
    flame.scale = Vector3(1.15, 1, 3.8) * (1.6 if index == 1 else 1.0)

func pose(dt: float, aim: float, inspect: float, reload_t: float, bolt_t: float, draw: float,
        rounds: int, speed: float, running: bool, lag: Vector2, return_to_aim := false) -> void:
    _time += dt
    _age += dt
    _stride += speed * dt * 3.65
    _run = move_toward(_run, float(running), dt * 5)
    if index != 0:
        blast.visible = not reduced_flash and _age < 0.06
        blast.light_energy = maxf(0.0, 1.0 - _age / 0.06) * 4.3
        flame.visible = not reduced_flash and _age < 0.036
    var raise := 0.0 if index == 0 else smoothstep(0.0, 0.25, reload_t) * (1.0 - smoothstep(0.72, 1, reload_t))
    var work := Reload.weight(reload_t) if index == 0 else 0.0
    # The weight of the reload replaces the hip pose first, including when
    # aiming is interrupted. Avoid passing through the hip on the way back.
    var sight_weight := minf(1.0 - high_carry, aim / maxf(0.0001, 1.0 - work))
    if bolt_t > 0:
        raise = 0.4 * sin(PI * bolt_t)
    var kick: float = 0.0 if index == 0 else KICK[index] * minf(_age * 47.0, 1.0) * exp(-_age * 12.0)
    var hip := Vector3(0.09, 0.285 if index == 0 else 0.135, 0.035)
    var motion := minf(speed * 0.003, 0.017)
    var sway := Vector3(sin(_stride) * motion, sin(_time * 1.9) * 0.002 + cos(_stride * 2) * motion * 0.52, 0)
    var review := Vector3(0.049, -0.009, -0.282) if index == 0 else Vector3(0.13, -0.058, -0.52)
    if index == 2:
        review = Vector3(0.095, -0.026, -0.55)
    var review_angle := Vector3(0.147, 1.25, -0.34) if index != 2 else Vector3(0.14, 1.06, 0.63)
    if index == 0:
        review_angle = Vector3(0.24, 1.29, -0.22)
    if pistol_only or (index == 0 and field_carry):
        _carry_pistol(hip, sight_weight)
        if inspect > 0.0:
            transform = transform.interpolate_with(Transform3D(Basis.from_euler(review_angle), review), inspect)
    else:
        position = HIP[index].lerp(SIGHT[index], sight_weight).lerp(review, inspect) + sway * (1.0 - aim)
        position += Vector3(-raise * 0.065, -draw * 0.45 - _run * 0.075, kick * 0.24 - raise * 0.07)
        rotation = (hip * (1.0 - sight_weight)).lerp(review_angle, inspect)
        rotation += Vector3(lag.y, lag.x, 0) * (1.0 - aim) + Vector3(kick - _run * 0.34 - draw * 0.47, _run * 0.23, 0)
        rotation += Vector3(0.26 if index != 1 else 0.14, 0.44, -0.59) * raise
    if index == 2:
        # Roll the right side of the action into view for the bolt and loading port.
        position += Vector3(-0.085, 0.087, -0.145) * raise
        rotation += Vector3(-0.19, -0.29, 1.12) * raise
        var t := bolt_t if bolt_t > 0 else reload_t
        var lift := smoothstep(0, 0.18, t) * (1.0 - smoothstep(0.79, 0.96, t))
        var pull := smoothstep(0.17, 0.37 if bolt_t > 0 else 0.28, t) * (1.0 - smoothstep(0.56 if bolt_t > 0 else 0.71, 0.83, t))
        parts.Bolt.rotation.z = 1.07 * lift
        parts.Bolt.position.z = 0.117 * pull
        var reach := smoothstep(0, 0.13, t) * (1.0 - smoothstep(0.86, 1.0, t))
        var knob: Vector3 = parts.Bolt.transform * Vector3(0.055, -0.036, 0.01)
        grip.position = Vector3(-0.005, -0.059, 0.020).lerp(knob, reach)
        support.position = Vector3(0, -0.022, -0.276)
    elif index == 1:
        var hinge := smoothstep(0.08, 0.29, reload_t) * (1.0 - smoothstep(0.72, 0.88, reload_t))
        parts.Breech.rotation.x = -0.54 * hinge
        for i in 2:
            var hull: Node3D = parts["Hull%d" % i]
            var empty := i < 2 - rounds
            var insert := 0.43 + i * 0.16
            var extraction := smoothstep(0.23, 0.37, reload_t)
            if reload_t >= insert:
                extraction = 1.0 - smoothstep(insert, insert + 0.11, reload_t)
            hull.visible = not empty or reload_t < 0.37 or reload_t >= insert
            hull.transform = parts.Breech.transform.translated_local(Vector3(0, 0, 0.093 + (extraction * 0.10 if empty else 0.0)))
            hull.transform = hull.transform.translated_local(Vector3(0, 0.021, 0))
        support.position = parts.Breech.transform * Vector3(0, -0.009, -0.166)
    else:
        _pistol_recoil(aim)
        if work > 0.0:
            transform = transform.interpolate_with(Reload.hold(reload_t, rounds == 0), work)
        parts.Mag.transform = Reload.magazine(reload_t, transform)
        var travel := Reload.slide(reload_t, _age, rounds == 0)
        parts.Slide.position.z = 0.037 * travel
        parts.Hammer.rotation.x = 0.37 * smoothstep(0.0, 0.58, travel)
        var clear := smoothstep(0.0, 0.28, maxf(high_carry, work))
        if not is_equal_approx(_pistol_right.get_blend_shape_value(1), clear):
            _pistol_right.set_blend_shape_value(1, clear)
        var press := (1.0 - smoothstep(0.03, 0.13, _age)) * (1.0 - clear)
        parts.Trigger.position.z = 0.003 * press
        if not is_equal_approx(_pistol_right.get_blend_shape_value(0), press):
            _pistol_right.set_blend_shape_value(0, press)
        _return_to_grip = lerpf(_return_to_grip, float(return_to_aim), 1.0 - exp(-dt * 18.0))
        _pistol_grip(aim, inspect, reload_t)
        if reduced_flash:
            pistol_flash.hide()
        else:
            pistol_flash.advance(dt, global_transform)
    if index != 0:
        support.basis = Basis.FLIP_X * Basis(Vector3.BACK, -1.18) * Basis(Vector3.RIGHT, -PI / 2)
    if index == 1:
        support.basis = parts.Breech.basis * support.basis
    _sleeve(grip)
    if support.visible:
        _sleeve(support)
