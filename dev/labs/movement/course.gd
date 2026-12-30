@tool
extends Node3D
## Dimensions, marked surfaces and return positions share one layout. Only
## the test pieces are solid. Paint and the high gantry never affect a run.
enum Station { SLOPES, STAIRS, BRAKING, CURBS, CLEARANCE }
const TITLES := ["Slopes", "Stairs", "Braking", "Curbs", "Low ceilings"]
const SLOPES := [15, 30, 52, 53]
const STAIRS := [Vector2i(16, 32), Vector2i(20, 45), Vector2i(20, 32)] # rise and tread, cm
const STARTS := [10, 5, 15]
const CURBS := [14, 20, 28, 35]
const CEILINGS := [1.30, 1.82, 1.83]
const PROFILES := [SLOPES, STAIRS, STARTS, CURBS, CEILINGS]
const SPACING := 3.75
const WIDTH := 3.0
const FRONT := -1.0
const LANDING := 3.5
const RUNOUT := 5.0
const STEPS := 5
const FONT := preload("res://assets/ui/fonts/BarlowSemiCondensed-Medium.tres")
const INK := Color("17262b")
const STEEL := Color("35464b")
const DECK := Color("78888a")
const WHITE := Color("eeeade")
const GOLD := Color("ffbe56")
const COLORS := [Color("88b6d5"), Color("68d5bd"), GOLD, Color("f39464"), Color("edd583")]

var board: Label3D
var pistol: Node3D
var _transforms: Array[Transform3D] = []
var _colors: Array[Color] = []

static func lane_x(station: int, index: int) -> float:
    match station:
        Station.SLOPES: return -(STAIRS.size() + 1 + index) * SPACING
        Station.STAIRS: return -(1 + index) * SPACING
        Station.CURBS: return (1 + index) * SPACING
        Station.CLEARANCE: return (CURBS.size() + 1 + index) * SPACING
    return 0.0

static func dimensions(station: int, index: int) -> String:
    match station:
        Station.SLOPES: return "%d°" % SLOPES[index]
        Station.STAIRS: return "%d × %d cm" % [STAIRS[index].x, STAIRS[index].y]
        Station.BRAKING: return "%d m" % STARTS[index]
        Station.CURBS: return "%d cm" % CURBS[index]
        Station.CLEARANCE: return "%.2f m" % CEILINGS[index]
    return ""

# Horizontal run and vertical rise to the start of the upper landing.
static func climb(station: int, index: int) -> Vector2:
    if station == Station.STAIRS:
        return Vector2(STAIRS[index].y, STAIRS[index].x) * STEPS / 100.0
    var angle := deg_to_rad(SLOPES[index])
    return Vector2(cos(angle), sin(angle)) * 4.0

static func start(station: int, index: int, reverse: bool) -> Vector3:
    var x := lane_x(station, index)
    if station == Station.BRAKING:
        return Vector3(0, 0.04, STARTS[index])
    if not reverse:
        return Vector3(x, 0.04, 4)
    if station in [Station.SLOPES, Station.STAIRS]:
        var top := climb(station, index)
        return Vector3(x, top.y + 0.04, FRONT - top.x - LANDING * 0.65)
    return Vector3(x, 0.04, -8)

func _ready() -> void:
    for station in TITLES.size():
        if station == Station.BRAKING:
            _runway()
            _pistol_table()
            continue
        for index in PROFILES[station].size():
            var x := lane_x(station, index)
            var body := StaticBody3D.new()
            body.name = TITLES[station] + str(index + 1)
            add_child(body)
            var paint: Color = COLORS[station]
            var title := dimensions(station, index)
            if station == Station.CLEARANCE:
                _lane(x, paint, "LOW CEILING", title + "   /   CROUCH", "C   CROUCH")
            elif station == Station.SLOPES and SLOPES[index] == 53:
                _lane(x, paint, title, "TOO STEEP", title)
            else:
                _lane(x, paint, title)
            match station:
                Station.SLOPES, Station.STAIRS:
                    _ascent(body, x, station, index, paint)
                Station.CURBS:
                    _platform(body, x, FRONT, CURBS[index] * 0.01, 2.0, paint)
                Station.CLEARANCE:
                    _tunnel(body, x, CEILINGS[index], paint)
    _finish_mesh()
    _hall()
    _finish_mesh(false)

# Tuck the whole bench into the gap beside the 10 m start stripe.
func _pistol_table() -> void:
    var bench := StaticBody3D.new()
    bench.name = "PistolTable"
    bench.set_meta("steel", true)
    add_child(bench)
    var top := Vector3(-2.04, 0.93, 7.76)
    var facing := Basis(Vector3.UP, 0.73)
    _solid(bench, top - Vector3.UP * 0.03, Vector3(0.80, 0.06, 0.52), DECK, facing)
    _box(top + facing * Vector3(0, -0.03, 0.261), Vector3(0.74, 0.02, 0.004), GOLD, facing)
    for x in [-0.35, 0.35]:
        for z in [-0.21, 0.21]:
            _solid(bench, top + facing * Vector3(x, -0.495, z), Vector3(0.05, 0.87, 0.05), STEEL, facing)
        _box(top + facing * Vector3(x, -0.77, 0), Vector3(0.04, 0.04, 0.42), STEEL, facing)
    _box(top + Vector3.UP * 0.002, Vector3(0.40, 0.004, 0.26), WHITE.darkened(0.18), facing)
    pistol = preload("res://assets/models/firearms/pistol.glb").instantiate() as Node3D
    pistol.name = "1911"
    bench.add_child(pistol)
    pistol.basis = facing * Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, -PI / 2)
    pistol.position = top + facing * Vector3(0.052, 0.021, -0.05)

func _ascent(body: StaticBody3D, x: float, station: int, index: int, paint: Color) -> void:
    var top := climb(station, index)
    if station == Station.STAIRS:
        var tread := top.x / STEPS
        for n in STEPS:
            var rise := (n + 1) * top.y / STEPS
            _platform(body, x, FRONT - n * tread, rise, tread, paint)
    else:
        # Offset the centre *along the normal* to put the top face flush
        # with the floor at one end and the upper platform at the other.
        var tilt := Basis(Vector3.RIGHT, deg_to_rad(SLOPES[index]))
        var centre := Vector3(x, top.y * 0.5, FRONT - top.x * 0.5)
        _solid(body, centre - tilt.y * 0.10, Vector3(WIDTH, 0.2, top.length()), DECK, tilt)
        for side in [-1, 1]:
            _box(centre + tilt * Vector3(side * 1.38, 0.002, 0), Vector3(0.10, 0.004, top.length()), paint, tilt)
            for n in range(1, 4):
                var leg := top.y * n * 0.25 - 0.12
                _solid(body, Vector3(x + side * 1.32, leg * 0.5, FRONT - top.x * n * 0.25),
                    Vector3(0.10, leg, 0.10), STEEL)
        for n in range(-3, 4):
            _box(centre + tilt * Vector3(0, 0.002, n * 0.5), Vector3(2.6, 0.004, 0.035), STEEL, tilt)
    _platform(body, x, FRONT - top.x, top.y, LANDING, paint)

func _platform(body: StaticBody3D, x: float, front: float, height: float, depth: float, paint: Color) -> void:
    _solid(body, Vector3(x, height * 0.5, front - depth * 0.5), Vector3(WIDTH, height, depth), DECK)
    _box(Vector3(x, height - 0.033, front + 0.002), Vector3(WIDTH, 0.066, 0.006), STEEL)
    _box(Vector3(x, height - 0.018, front + 0.006), Vector3(WIDTH - 0.12, 0.036, 0.006), paint)
    _box(Vector3(x, height + 0.002, front - 0.035), Vector3(WIDTH - 0.12, 0.004, 0.07), paint)
    if depth >= 1.0:
        _box(Vector3(x, height + 0.002, front - depth + 0.035), Vector3(WIDTH - 0.12, 0.004, 0.07), paint)

func _tunnel(body: StaticBody3D, x: float, gap: float, paint: Color) -> void:
    _solid(body, Vector3(x, gap + 0.15, FRONT - 2), Vector3(WIDTH, 0.30, 4), INK)
    for side in [-1, 1]:
        _solid(body, Vector3(x + side * 1.42, gap * 0.5, FRONT - 2), Vector3(0.16, gap, 4), STEEL)
        _box(Vector3(x + side * 1.335, 0.22, FRONT - 2), Vector3(0.01, 0.06, 4), paint)
        for z in [FRONT, FRONT - 4.0]:
            _box(Vector3(x + side * 1.42, gap * 0.5, z), Vector3(0.17, gap, 0.014), DECK)
    for n in range(-6, 7):
        _box(Vector3(x + n * 0.22, gap + 0.15, FRONT - 2), Vector3(0.105, 0.26, 4.01),
            paint, Basis(Vector3.BACK, -0.46))

func _lane(x: float, paint: Color, title: String, subtitle := "", floor_text := "") -> void:
    for side in [-1, 1]:
        _box(Vector3(x + side * 1.5, 0.003, -2), Vector3(0.05, 0.005, 12), paint)
        _box(Vector3(x + side * 1.26, 0.003, 4), Vector3(0.44, 0.005, 0.12), paint)
    _sign(x, title, paint, subtitle)
    _label(title if floor_text.is_empty() else floor_text, Vector3(x, 0.01, 1.0), 0.54, WHITE, true)

func _sign(x: float, title: String, paint: Color, subtitle := "") -> void:
    _box(Vector3(x, 3.28, -0.55), Vector3(3.42, 0.84, 0.14), INK)
    _box(Vector3(x, 2.90, -0.47), Vector3(3.42, 0.08, 0.045), paint)
    for face in [1, -1]:
        var z := -0.55 + float(face) * 0.09
        var yaw := 0.0 if face == 1 else PI
        if subtitle.is_empty():
            _label(title, Vector3(x, 3.32, z), 0.57, WHITE).rotation.y = yaw
        else:
            _label(title, Vector3(x, 3.47, z), 0.37, WHITE).rotation.y = yaw
            _label(subtitle, Vector3(x, 3.14, z), 0.29, paint).rotation.y = yaw
    for side in [-1, 1]:
        _box(Vector3(x + side * 1.36, 3.96, -0.55), Vector3(0.055, 0.56, 0.055), STEEL)

func _runway() -> void:
    _sign(0, "STOP LINE", GOLD)
    # A sight line beyond the runout stays visible when the stripe is underfoot.
    var display := StaticBody3D.new()
    display.name = "FinishBoard"
    add_child(display)
    _solid(display, Vector3(0, 1.44, -8), Vector3(3.70, 1.92, 0.24), INK)
    _label("BRAKING", Vector3(0, 2.03, -7.85), 0.34, WHITE)
    _box(Vector3(0, 1.80, -7.85), Vector3(3.36, 0.026, 0.02), STEEL)
    board = _label("—", Vector3(0, 1.18, -7.85), 0.57, GOLD)
    for side in [-1, 1]:
        _solid(display, Vector3(1.72 * side, 0.24, -8), Vector3(0.18, 0.48, 0.22), STEEL)
    _box(Vector3(0, 0.004, 0), Vector3(WIDTH, 0.008, 0.18), GOLD)
    _label("STOP", Vector3(0, 0.012, 0.6), 0.65, GOLD, true)
    var longest: float = STARTS.max()
    for side in [-1, 1]:
        var edge := Vector3(side * WIDTH * 0.5, 0.003, (longest - RUNOUT) * 0.5)
        _box(edge, Vector3(0.09, 0.005, longest + RUNOUT), GOLD)
        for n in range(1 - int(RUNOUT * 4), int(longest * 4) + 1):
            if n == 0:
                continue
            var major := n % 4 == 0
            var w := 0.42 if major else 0.18
            _box(Vector3(side * (1.45 - w * 0.5), 0.003, n * 0.25), Vector3(w, 0.005, 0.045 if major else 0.022), WHITE)
        for z in STARTS:
            _label("%d m" % z, Vector3(side * 0.76, 0.012, z), 0.32, WHITE, true)
        for z in [2, 4, 6, 8, 10, 12, 14]:
            _box(Vector3(side * 0.18, 0.004, z), Vector3(0.44, 0.005, 0.085), GOLD, Basis(Vector3.UP, -side * 0.5))
        _solid(display, Vector3(side * 1.76, 1.42, 0), Vector3(0.14, 2.84, 0.16), INK)
        _box(Vector3(side * 1.76, 1.42, 0.085), Vector3(0.08, 2.76, 0.015), GOLD)

func _hall() -> void:
    for edge in [-1, 1]:
        _box(Vector3(0, 0.004, edge * 29.65), Vector3(59.5, 0.008, 0.16), GOLD)
        _box(Vector3(edge * 29.65, 0.004, 0), Vector3(0.16, 0.008, 59.5), GOLD)
    _box(Vector3(0, 10.7, 0), Vector3(62, 0.15, 62), DECK)
    _box(Vector3(0, 4.32, -0.55), Vector3(61, 0.24, 0.28), STEEL)
    for side in [-1, 1]:
        _box(Vector3(0, 5, side * 31), Vector3(63, 12, 0.2), INK)
        _box(Vector3(side * 31, 5, 0), Vector3(0.2, 12, 63), INK)
        for n in range(-4, 5):
            var offset := n * 7.5
            _box(Vector3(offset, 4.7, side * 30.8), Vector3(7.38, 9.4, 0.12), STEEL)
            _box(Vector3(offset, 6.7, side * 30.7), Vector3(6.8, 2.1, 0.10), WHITE)
            for bar in range(-3, 4):
                _box(Vector3(offset + bar * 0.86, 6.7, side * 30.6), Vector3(0.06, 2.1, 0.10), INK)
            _box(Vector3(offset, 6.7, side * 30.6), Vector3(6.8, 0.055, 0.10), INK)
            _box(Vector3(offset, 1.2, side * 30.7), Vector3(7.38, 0.12, 0.10), GOLD)
            _box(Vector3(side * 30.6, 5, offset), Vector3(0.6, 10, 0.36), STEEL)
            _box(Vector3(side * 30.6, 1.3, offset), Vector3(0.66, 2.6, 0.44), DECK)
    for n in range(-4, 5):
        _box(Vector3(0, 9.7, n * 7.5), Vector3(62, 0.6, 0.32), INK)
        _box(Vector3(n * 7.5, 10.4, 0), Vector3(6.4, 0.12, 62), STEEL)
        for side in [-1, 1]:
            _box(Vector3(n * 7.5 + side * 2.6, 10.3, 0), Vector3(0.26, 0.10, 62), WHITE)

func _label(text: String, at: Vector3, height: float, color: Color, flat := false) -> Label3D:
    var label := Label3D.new()
    label.text = text
    label.font = FONT
    label.font_size = 96
    label.outline_size = 0
    label.pixel_size = height / label.font_size
    label.modulate = color
    label.position = at
    label.double_sided = false
    label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if flat:
        label.rotation.x = -PI * 0.5
    add_child(label)
    return label

func _solid(body: StaticBody3D, at: Vector3, size: Vector3, color: Color, basis3 := Basis.IDENTITY) -> void:
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.transform = Transform3D(basis3, at)
    body.add_child(hit)
    _box(at, size, color, basis3)

# Batch static geometry, including the ruler ticks, into one instanced mesh.
func _box(at: Vector3, size: Vector3, color: Color, basis3 := Basis.IDENTITY) -> void:
    _transforms.append(Transform3D(basis3 * Basis.from_scale(size), at))
    _colors.append(color)

func _finish_mesh(shadows := true) -> void:
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.88
    material.uv1_triplanar = true
    material.uv1_world_triplanar = true
    material.uv1_scale = Vector3.ONE * 0.28
    material.albedo_texture = preload("res://assets/materials/concrete_floor_worn_001/albedo.jpg")
    material.albedo_color = Color(1.9, 1.9, 1.9)
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = BoxMesh.new()
    batch.instance_count = _transforms.size()
    for i in _transforms.size():
        batch.set_instance_transform(i, _transforms[i])
        batch.set_instance_color(i, _colors[i])
    var geometry := MultiMeshInstance3D.new()
    geometry.multimesh = batch
    geometry.material_override = material
    if not shadows:
        geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(geometry)
    _transforms.clear()
    _colors.clear()
