extends RefCounted
## Dimensions in metres. The grip origin is shared with the fitted hand.
const BLACK := Color("#1b2224")
const RUBBER := Color("#343b39")
const STEEL := Color("#879392")
const WHITE := Color("#e6dfbc")
const ORANGE := Color("#dc6228")
const LCD := Color("#9dfac5")
const ITEMS := {
    "compass": preload("res://dev/labs/equipment/items/compass.tscn"),
    "radio": preload("res://dev/labs/equipment/items/radio.tscn"),
    "uv_light": preload("res://dev/labs/equipment/items/uv_light.tscn"),
    "lantern": preload("res://dev/labs/equipment/items/lantern.tscn"),
    "flare": preload("res://dev/labs/equipment/items/flare.tscn"),
    "decoy": preload("res://dev/labs/equipment/items/decoy.tscn"),
    "water": preload("res://scenes/items/water_bottle.tscn"),
}

static func build(id: String) -> Node3D:
    var prop := ITEMS[id].instantiate() as Node3D
    # A live throwable and its replacement can be visible simultaneously.
    for part in ["Tip", "Pulse", "Lens", "Glass"]:
        var emitter := prop.get_node_or_null(part) as MeshInstance3D
        if emitter:
            emitter.mesh = emitter.mesh.duplicate()
            emitter.mesh.material = emitter.mesh.material.duplicate()
    return prop

static func _part(root: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.72 if color == STEEL else 0.12
    mat.roughness = 0.34 if color == STEEL else 0.65
    if glow > 0:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = glow
    mesh.material = mat
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.position = at
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(part)
    return part

static func _box(root: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _part(root, mesh, at, color)

static func _ring(root: Node3D, radius: float, height: float, y: float, color: Color, glow := 0.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 40
    mesh.rings = 1
    return _part(root, mesh, Vector3.UP * y, color, glow)

static func _print(root: Node3D, value: String, at: Vector3, size: float, color := WHITE) -> Label3D:
    var label := Label3D.new()
    label.text = value
    label.position = at
    label.font_size = 48
    label.pixel_size = size / 48.0
    label.outline_size = 0
    label.modulate = color
    label.shaded = false
    label.double_sided = false
    root.add_child(label)
    return label

static func add_contents(tin: Node3D) -> void:
    # A dark inner rim and a small pile sit above the closed base mesh.
    _ring(tin,0.039,0.002,0.056,BLACK).name = "Opening"
    var food := _ring(tin,0.037,0.002,0.057,Color("#893b19"))
    food.name = "Food"
    for i in 14:
        var angle := i * 2.4
        var at := Vector3(sin(angle),0,cos(angle)) * (0.008 + 0.0019*i)
        var mesh := SphereMesh.new()
        mesh.radius = 0.005
        mesh.height = 0.006
        mesh.radial_segments = 12
        mesh.rings = 5
        var bean := _part(food,mesh,at + Vector3.UP * 0.001,Color("#b05b32") if i%2 else Color("#813d1e"))
        bean.scale.z = 0.65
        bean.rotation.y = angle
