extends RefCounted
## Both finishes use the village plaster shader. The two wall surfaces
## already meet at the dado, so the shader's second paint line stays off.

func build(k) -> void:
    for child in k.root.get_children():
        if not child is MeshInstance3D:
            continue
        var walls := child.mesh as ArrayMesh
        if not walls:
            continue
        var upper := walls.surface_find_by_name("coat")
        var lower := walls.surface_find_by_name("jade")
        if upper < 0 or lower < 0:
            continue
        var coat := walls.surface_get_material(upper) as ShaderMaterial
        var jade := walls.surface_get_material(lower) as ShaderMaterial
        if not coat or not jade:
            continue

        # Spalled heads at the wet end of the hall, a broken rear pier,
        # and smaller patches over the rear exit and south classroom.
        coat.set_shader_parameter("rail_height", 0.)
        coat.set_shader_parameter("colour", Color("b7b19a"))
        coat.set_shader_parameter("failures", PackedVector4Array([
            Vector4(12.47, 3.26, 5.61, 1.82), Vector4(9.36, 3.44, 2.68, 1.43),
            Vector4(7.64, 3.15, -5.64, 1.78), Vector4(3.58, 2.86, -5.53, 1.08),
            Vector4(-11.83, 3.31, -5.56, 1.46)]))

        # Only this wall batch gets a plaster-backed copy of the jade
        # finish. Other enamelled fixtures keep their shared material.
        var dado := coat.duplicate() as ShaderMaterial
        dado.resource_name = str(k.root.name) + " / dado"
        dado.set_shader_parameter("colour", Color("69867b"))
        dado.set_shader_parameter("tide", .76)
        dado.set_shader_parameter("failures", PackedVector4Array([
            Vector4(12.54, .10, 5.62, 1.57), Vector4(8.10, .07, 2.69, .97),
            Vector4(8.14, .19, -5.59, 1.74), Vector4(3.50, .13, -5.55, 1.17),
            Vector4(-10.41, .09, -5.60, 1.05)]))
        # The interrupted glazing lets rain in at these seven sill ends.
        dado.set_shader_parameter("sills", PackedVector4Array([
            Vector4(11., .96, 5.668, .88), Vector4(5.5, .96, 5.668, .88),
            Vector4(12.668, .96, 4.12, .89), Vector4(6.5, .96, -5.668, .92),
            Vector4(8.84, .96, -5.668, .92), Vector4(11.18, .96, -5.668, .92),
            Vector4(-11.18, .96, -5.668, .92)]))
        walls.surface_set_material(lower, dado)
        _fissures(k)
        return

# Fractures follow the load over lintels and widen near the washed-out corner.
# All are embedded in the building batch. No decals or free-standing detail.
func _fissures(k) -> void:
    _split(k, Vector3(7.28, 2.48, 2.615), Vector3.BACK, Vector2(.81, 1.14), .017)
    _split(k, Vector3(-3.18, 2.48, 2.615), Vector3.BACK, Vector2(-.29, .66), .010)
    _split(k, Vector3(-11.88, .96, 5.665), Vector3.FORWARD, Vector2(.22, -.84), .012)
    _split(k, Vector3(11.9, .96, 5.665), Vector3.FORWARD, Vector2(-.45, -.86), .016)
    _split(k, Vector3(12.665, 2.98, 1.51), Vector3.LEFT, Vector2(-.82, -1.66), .015)
    _split(k, Vector3(-12.665, 3.62, -4.48), Vector3.RIGHT, Vector2(-.58, -1.25), .017)
    _split(k, Vector3(-5.9, 2.47, 2.385), Vector3.FORWARD, Vector2(-.45, 1.14), .015)
    _split(k, Vector3(-4.795, 3.61, -1.72), Vector3.RIGHT, Vector2(-.6, -.94), .012)
    _split(k, Vector3(1.28, 2.93, 6.004), Vector3.BACK, Vector2(.74, .87), .018)
    _split(k, Vector3(9.11, .96, 6.004), Vector3.BACK, Vector2(.49, -.9), .018)
    k.wash()

func _split(k, start: Vector3, normal: Vector3, run: Vector2, width: float) -> void:
    var across := Vector3.UP.cross(normal)
    var p := start
    var half := width * .5
    for i in 15:
        var t := (i + 1.) / 15.
        var strand: float = run.x * t + sin(t * PI) * k.rand(-.053, .069)
        var end := start + across * strand + Vector3.UP * run.y * t
        var tip: float = maxf(.0003, (1. - t) * width * k.rand(.2, .85))
        k.wash(.43, .65)
        k.quad("walnut", p - across * half, p + across * half,
            end + across * tip, end - across * tip, normal)
        if i == 5:
            var spur := p - across * signf(run.x) * .13 + Vector3.UP * run.y * .14
            k.tri("walnut", p, p + Vector3.UP * .013, spur, normal)
        half = tip
        p = end
