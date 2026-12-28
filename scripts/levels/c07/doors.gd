@tool
extends RefCounted
## C07: one target and one motor per opening. The two entrance leaves share
## their clock and clearance check. D03 and D06 are permanently open passages.

const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
const IDS = {
    "D01": "door_c07_d01", "D02": "door_c07_d02",
    "D04": "door_c07_d04", "D05": "door_c07_d05",
}
const MID_Y: float = 1.0515
const HEIGHT: float = 2.083
const DEPTH: float = 0.060
const PULL_Y: float = 1.030 - MID_Y


class Leaf extends AnimatableBody3D:
    var pivot: Vector3
    var offset: Vector3
    var swing: float
    var guard: BoxShape3D
    var handle_guard: BoxShape3D
    var handle_offset: Vector3

    func pose(amount: float) -> Transform3D:
        var axes: Basis = Basis(Vector3.UP, swing * amount)
        return Transform3D(axes, pivot + axes * offset)


class DoorController extends Node3D:
    const DURATION: float = 0.62
    const SECTORS: int = 48
    var leaves: Array[Leaf] = []
    var opened: bool = false
    var moving: bool = false
    var locked: bool = false
    var openness: float = 0.0
    var initial_open: bool = false
    var _progress: float = 0.0
    var _goal: bool = false
    var _reset_pending: bool = false

    func _place(amount: float) -> void:
        openness = amount
        for leaf in leaves:
            leaf.transform = leaf.pose(amount)

    func _settle(value: bool) -> void:
        _goal = value
        opened = value
        moving = false
        _reset_pending = false
        _progress = 1.0 if value else 0.0
        _place(_progress)
        set_physics_process(false)

    func _clear(first: float, last: float) -> bool:
        if not is_inside_tree():
            return false
        # Each midpoint box covers its entire arc. At a maximum radius of
        # 0.962 m the tip travels <16 mm either side of the midpoint. Keep
        # the extra depth of the handle local to the latch end of the leaf.
        var sectors: int = maxi(1, ceili(absf(last - first) * SECTORS))
        var world: World3D = get_world_3d()
        for i in range(sectors):
            var amount: float = lerpf(first, last, (float(i) + 0.5) / sectors)
            for leaf in leaves:
                var at: Transform3D = global_transform * leaf.pose(amount)
                if not MOTION.clear_shape(world, leaf.guard, at, leaf, true):
                    return false
                var handle := at.translated_local(leaf.handle_offset)
                if not MOTION.clear_shape(world, leaf.handle_guard, handle, leaf, true):
                    return false
        return true

    func request_toggle() -> String:
        if moving:
            return "Door moving."
        if locked and not opened:
            return "Door locked."
        if not _clear(openness, 0.0 if opened else 1.0):
            return "Door blocked."
        _goal = not opened
        moving = true
        set_physics_process(true)
        return "Closing door." if opened else "Opening door."

    func restore() -> void:
        # A reset must not materialize a leaf through a standing character.
        var initial: float = 1.0 if initial_open else 0.0
        if is_equal_approx(openness, initial) or not is_inside_tree() or _clear(initial, initial):
            _settle(initial_open)
        else:
            _reset_pending = true
            moving = true
            set_physics_process(true)

    func _physics_process(delta: float) -> void:
        if not moving:
            return
        if _reset_pending:
            restore()
            return
        var step: float = MOTION.advance(_progress, _goal, DURATION, delta)
        var amount: float = MOTION.eased(step)
        if not _clear(openness, amount):
            # If someone enters mid-turn, retreat along the clear part of
            # the arc. Wait if that path is also occupied. Never push them.
            _goal = opened
            if is_equal_approx(_progress, 1.0 if opened else 0.0):
                _settle(opened)
            return
        _progress = step
        if is_equal_approx(step, 1.0 if _goal else 0.0):
            _settle(_goal)
        else:
            _place(amount)


static func _controller(root: Node3D, id: String) -> DoorController:
    var code: String = id.trim_prefix("door_c07_").to_upper()
    if not is_instance_valid(root) or not IDS.has(code):
        return null
    return root.get_node_or_null("Doors/" + code) as DoorController


static func toggle(root: Node3D, id: String) -> String:
    var door: DoorController = _controller(root, id)
    return door.request_toggle() if door != null else ""


static func prompt(root: Node3D, id: String) -> String:
    var door: DoorController = _controller(root, id)
    if door == null:
        return ""
    if door.moving:
        return "Door moving"
    if door.locked and not door.opened:
        return "[E]  Try locked door"
    return "[E]  Close door" if door.opened else "[E]  Open door"


static func is_open(root: Node3D, id: String) -> bool:
    var door: DoorController = _controller(root, id)
    return door != null and door.opened and not door.moving


static func reset(root: Node3D) -> void:
    for code: String in IDS:
        var door: DoorController = _controller(root, code)
        if door != null:
            door.restore()


static func build(kit) -> void:
    var bank: Node3D = Node3D.new()
    bank.name = "Doors"
    kit.root.add_child(bank)
    # Plan coordinates in metres. N faces swing toward -Z, S toward +Z.
    _opening(kit, bank, "D01", Vector3(5.03, 0, 8.15), 0.88, 1.0, 1.0, true)
    _opening(kit, bank, "D02", Vector3(4.28, 0, -0.25), 0.88, 1.0, 1.0, true)
    _opening(kit, bank, "D04", Vector3(6.69, 0, 5.90), 0.90, -1.0, -1.0, false)
    _opening(kit, bank, "D05", Vector3(3.83, 0, 3.20), 0.96, -1.0, 1.0, false)


static func _opening(kit, bank: Node3D, code: String, hinge: Vector3, span: float,
        along: float, back: float, pair: bool) -> void:
    var door: DoorController = DoorController.new()
    door.name = code
    door.position = hinge + Vector3.RIGHT * along * span * (1.0 if pair else 0.5)
    door.initial_open = not pair
    bank.add_child(door)
    _leaf(kit, door, code, hinge, span, along, back)
    if pair:
        _leaf(kit, door, code, hinge + Vector3.RIGHT * 2.0 * span, span, -along, back)
    door._settle(door.initial_open)


static func _leaf(kit, door: DoorController, code: String, hinge: Vector3, span: float,
        along: float, back: float) -> void:
    var leaf: Leaf = Leaf.new()
    leaf.name = "LeafA" if door.leaves.is_empty() else "LeafB"
    leaf.pivot = hinge - door.position
    leaf.offset = Vector3(along * span * 0.5, MID_Y, back * DEPTH * 0.5)
    leaf.swing = along * back * PI * 0.5
    leaf.sync_to_physics = false
    leaf.collision_layer = 1
    leaf.collision_mask = 0
    METADATA.set_target(leaf, str(IDS[code]))
    door.leaves.append(leaf)
    leaf.transform = leaf.pose(1.0 if door.initial_open else 0.0)
    door.add_child(leaf)

    # Rebate both edges 4 mm. The fitted slab is the ray target from either
    # side. Hardware is protected by the sweep, but cannot snag the capsule.
    var width: float = span - 0.008
    var slab: BoxShape3D = BoxShape3D.new()
    slab.size = Vector3(width, HEIGHT, DEPTH)
    var hit: CollisionShape3D = CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    hit.shape = slab
    leaf.add_child(hit)
    # Include hinge knuckles and midway angular travel. A full-width handle
    # envelope would trap the washroom leaf when reversing near an actor.
    leaf.guard = BoxShape3D.new()
    leaf.guard.size = slab.size + Vector3(0.056, 0.0, 0.064)
    leaf.handle_guard = BoxShape3D.new()
    leaf.handle_guard.size = Vector3(0.198, 0.180, 0.216)
    leaf.handle_offset = Vector3(along * (span * 0.5 - 0.130), PULL_Y - 0.033, 0)
    var visual: Variant = kit.moving(leaf)
    _joinery(visual, code, width)
    _hardware(visual, code, span, along, back)
    visual.finish()


# Local leaf axes are centred on the physical box. Through stiles, three
# rails and rebated panels give both faces the same joinery and shadow lines.
static func _joinery(kit, code: String, width: float) -> void:
    var exterior: bool = code == "D01" or code == "D02"
    var stock: String = "blue" if exterior else ("cream" if code == "D04" else "oak")
    var field: String = "sky" if exterior else ("enamel" if code == "D04" else "pine")
    var stile: float = 0.126 if exterior else 0.114
    var span: float = width - 2.0 * stile
    var top: float = HEIGHT * 0.5 - 0.132
    var bottom: float = -HEIGHT * 0.5 + 0.192
    var upper: float = PULL_Y + 0.074
    var lower: float = PULL_Y - 0.074

    for hand: float in [-1.0, 1.0]:
        kit.box(stock, Vector3(hand * (width - stile) * 0.5, 0, 0), Vector3(stile, HEIGHT, DEPTH))
    kit.box(stock, Vector3(0, top + 0.066, 0), Vector3(span, 0.132, DEPTH))
    kit.box(stock, Vector3(0, PULL_Y, 0), Vector3(span, 0.148, DEPTH))
    kit.box(stock, Vector3(0, bottom - 0.096, 0), Vector3(span, 0.192, DEPTH))

    if code == "D01":
        var middle: float = (top + upper) * 0.5
        var panel_w: float = (span - 0.054) * 0.5
        kit.box(stock, Vector3(0, middle, 0), Vector3(0.054, top - upper, DEPTH))
        for hand: float in [-1.0, 1.0]:
            _panel(kit, stock, field, hand * (panel_w + 0.054) * 0.5, upper, top, panel_w)
    else:
        _panel(kit, stock, field, 0, upper, top, span)
    _panel(kit, stock, field, 0, bottom, lower, span)

    var low_y: float = (bottom + lower) * 0.5
    if code == "D01":
        # The planted diamonds pick up the small lozenges on the window heads.
        var turn: Vector3 = Vector3(0, 0, PI * 0.25)
        kit.box("blue", Vector3(0, low_y, 0.022), Vector3(0.244, 0.244, 0.008), turn)
        kit.box("sky", Vector3(0, low_y, 0.028), Vector3(0.201, 0.201, 0.005), turn)
        kit.box("blue", Vector3(0, low_y, 0.032), Vector3(0.044, 0.044, 0.004), turn)
    elif code == "D02":
        # Narrow boarded fields and a riveted sheet along the yard kick rail.
        for gap in range(1, 5):
            var seam: float = (float(gap) / 5.0 - 0.5) * (span - 0.054)
            kit.box("blue", Vector3(seam, low_y, 0), Vector3(0.004, lower - bottom - 0.054, 0.041))
            kit.box("blue", Vector3(seam, (upper + top) * 0.5, 0), Vector3(0.004, top - upper - 0.054, 0.041))
        kit.box("tin", Vector3(0, bottom - 0.097, -0.032), Vector3(width - 0.047, 0.133, 0.004))
        for rivet in range(4):
            var x: float = (float(rivet) / 3.0 - 0.5) * (width - 0.088)
            kit.cylinder("iron", Vector3(x, bottom - 0.048, -0.035), 0.004, 0.003, Vector3(PI * 0.5, 0, 0), 8)
    elif code == "D04":
        # A shallow two-sided washroom grille with pitched enamel blades.
        kit.box("shadow", Vector3(0, bottom + 0.165, 0), Vector3(0.376, 0.125, 0.042))
        for face: float in [-1.0, 1.0]:
            for i in range(5):
                var y: float = bottom + 0.114 + 0.025 * i
                kit.box("cream", Vector3(0, y, face * 0.027), Vector3(0.382, 0.017, 0.009),
                        Vector3(-face * 0.38, 0, 0))


static func _panel(kit, stock: String, field: String, x: float, lo: float, hi: float, width: float) -> void:
    var mid: float = (lo + hi) * 0.5
    var height: float = hi - lo
    var bead: float = 0.021
    var inside: float = width - 2.0 * bead
    var trim: String = "walnut" if stock == "oak" else stock
    kit.box(trim, Vector3(x, mid, 0), Vector3(width, height, 0.029))
    kit.box(field, Vector3(x, mid, 0), Vector3(inside - 0.012, height - 0.054, 0.038))
    for hand: float in [-1.0, 1.0]:
        var edge_x: float = x + hand * (width - bead) * 0.5
        var edge_y: float = mid + hand * (height - bead) * 0.5
        kit.round_box(trim, Vector3(edge_x, mid, 0), Vector3(bead, height, 0.052), 0.003)
        kit.round_box(trim, Vector3(x, edge_y, 0), Vector3(inside, bead, 0.052), 0.003)


static func _hardware(kit, code: String, span: float, along: float, back: float) -> void:
    var metal: String = "brass" if code == "D01" or code == "D05" else "tin"
    var hinge_x: float = along * (0.006 - span * 0.5)
    for y: float in [-0.827, 0.803]:
        var knuckle: Vector3 = Vector3(hinge_x, y, -back * 0.031)
        kit.cylinder("iron", knuckle, 0.011, 0.131)
        kit.cylinder(metal, knuckle + Vector3.UP * 0.069, 0.012, 0.008)
        kit.box("iron", knuckle + Vector3(along * 0.026, 0, 0), Vector3(0.049, 0.090, 0.004))

    # The stem on each face is at the 1.03 m high, 80 mm setback target.
    var pull_x: float = along * (span * 0.5 - 0.080)
    var axial: Vector3 = Vector3(PI * 0.5, 0, 0)
    for face: float in [-1.0, 1.0]:
        var plate: Vector3 = Vector3(pull_x, PULL_Y - 0.033, face * 0.033)
        kit.round_box(metal, plate, Vector3(0.052, 0.172, 0.006), 0.002)
        for end: float in [-1.0, 1.0]:
            var screw: Vector3 = plate + Vector3(0, end * 0.072, face * 0.004)
            kit.cylinder("iron", screw, 0.0036, 0.003, axial, 8)
        var key: Vector3 = plate + Vector3(0, -0.039, face * 0.004)
        if code == "D04":
            kit.cylinder("iron", key, 0.014, 0.005, axial)
            kit.box(metal, key + Vector3(0, 0, face * 0.007), Vector3(0.024, 0.005, 0.012))
        else:
            kit.cylinder("shadow", key, 0.006, 0.0025, axial)
            kit.box("shadow", key - Vector3.UP * 0.009, Vector3(0.005, 0.012, 0.002))
        var grip: Vector3 = Vector3(pull_x, PULL_Y, face * 0.078)
        kit.cylinder(metal, Vector3(pull_x, PULL_Y, face * 0.040), 0.018, 0.008, axial)
        kit.cylinder("iron", Vector3(pull_x, PULL_Y, face * 0.061), 0.010, 0.037, axial)
        var tip: Vector3 = grip + Vector3(-along * 0.117, -0.007, 0)
        kit.rod(metal, grip + Vector3.RIGHT * along * 0.009, tip, 0.011, 10)
        kit.rod(metal, tip, tip - Vector3.BACK * face * 0.020, 0.010, 10)
