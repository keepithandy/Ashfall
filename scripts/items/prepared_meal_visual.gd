extends Node3D
## Deterministic, bounded surface detail; rebuilt only when recipe changes.
## Parent supplies the liquid surface transform and visibility.
var current_recipe := ""

func set_recipe(id: String) -> void:
    if id == current_recipe:
        return
    current_recipe = id
    for child in get_children():
        remove_child(child)
        child.queue_free()
    if id.is_empty() or id == "boil_water_bottle":
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 314159
    if id in ["cook_beans", "cook_stew"]:
        _pieces(rng, 38, Vector3(0.009,0.004,0.005), Color(0.43,0.19,0.09), false)
        if id == "cook_stew":
            _pieces(rng, 15, Vector3(0.011,0.007,0.009), Color(0.34,0.22,0.14), true)
    elif id == "cook_soup":
        _pieces(rng, 18, Vector3(0.007,0.004,0.006), Color(0.66,0.40,0.15), true)
        _pieces(rng, 12, Vector3(0.004,0.002,0.003), Color(0.27,0.32,0.12), false)
    elif id.begins_with("cook_milk_cereal"):
        _pieces(rng, 48, Vector3(0.006,0.002,0.004), Color(0.65,0.48,0.25), false)
    elif id.begins_with("cook_noodles") or id.begins_with("cook_meat_noodles"):
        _noodles(rng)
        if id.begins_with("cook_meat_noodles"):
            _pieces(rng, 15, Vector3(0.010,0.006,0.008), Color(0.34,0.22,0.14), true)

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.43
    mat.vertex_color_use_as_albedo = true
    return mat

func _batch(mesh: Mesh, count: int, color: Color) -> MultiMeshInstance3D:
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = mesh
    batch.instance_count = count
    var node := MultiMeshInstance3D.new()
    node.multimesh = batch
    node.material_override = _material(color)
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node

func _pieces(rng: RandomNumberGenerator, count: int, size: Vector3, color: Color, cubed: bool) -> void:
    var mesh: PrimitiveMesh
    if cubed:
        var cube := BoxMesh.new()
        cube.size = size
        mesh = cube
    else:
        var oval := SphereMesh.new()
        oval.radius = 0.5
        oval.height = 1.0
        oval.radial_segments = 8
        oval.rings = 4
        mesh = oval
    var batch := _batch(mesh,count,color).multimesh
    for i in range(count):
        var angle := rng.randf_range(0.0,TAU)
        var radius := sqrt(rng.randf()) * 0.065
        var basis := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
        if not cubed:
            basis = basis.scaled_local(size)
        batch.set_instance_transform(i,Transform3D(basis,Vector3(cos(angle)*radius,0.001,sin(angle)*radius)))
        var shade := rng.randf_range(0.78,1.0)
        batch.set_instance_color(i,Color(shade,shade,shade))

func _noodles(rng: RandomNumberGenerator) -> void:
    var strand := CylinderMesh.new()
    strand.top_radius = 0.0011
    strand.bottom_radius = 0.0011
    strand.height = 1.0
    strand.radial_segments = 6
    strand.rings = 0
    var batch := _batch(strand,144,Color(0.77,0.63,0.35)).multimesh
    for i in range(18):
        var angle := rng.randf_range(0.0,TAU)
        var radius := sqrt(rng.randf()) * 0.044
        var center := Vector3(cos(angle)*radius,0.002,sin(angle)*radius)
        var direction := Vector3(cos(angle),0,sin(angle))
        var side := Vector3(-direction.z,0,direction.x)
        for j in range(8):
            var a := center + direction * (float(j)-4.0)*0.004 + side*sin(float(j)*1.4)*0.003
            var b := center + direction * (float(j)-3.0)*0.004 + side*sin(float(j+1)*1.4)*0.003
            var delta := b-a
            var basis := Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(1,delta.length()*1.15,1))
            batch.set_instance_transform(i*8+j,Transform3D(basis,(a+b)*0.5))
            batch.set_instance_color(i*8+j,Color.WHITE)
