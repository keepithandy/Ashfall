extends RefCounted
## Run after the masonry batch, which owns this building's lime finish.

func build(k) -> void:
    if k.weathered:
        _weather(k.patina.cache[str(k.root.name) + "lime"])

    # A single plank on the lane. More of the lower lights were closed up
    # behind the stripped classroom, leaving their transoms open to the sky.
    _plank(k, 11., 6., 1.72, 1.53, .153, .077)
    _plank(k, 6.5, -6., 1.29, 1.36, .187)
    _plank(k, 6.5, -6., 1.56, 1.6, .142)
    _plank(k, 6.5, -6., 1.87, 2.14, .169)
    _plank(k, 8.84, -6., 1.49, 1.27, .184)
    _plank(k, 8.84, -6., 1.79, 1.75, .139, .103)
    # The same creeping stems as the village houses, rooted at the eave.
    k.creeper(Vector3(-12.23, 3.76, 6.012), 1.08, 3.14)
    k.creeper(Vector3(13.012, 3.81, -3.23), .84, 2.19, PI * .5)
    k.wash()

func _weather(lime: ShaderMaterial) -> void:
    lime.set_shader_parameter("colour", Color("cebfa6"))
    lime.set_shader_parameter("tide", .93)
    # The plaster shader follows wall corners and exposes its own brick scan.
    # A failed downpipe has washed out both the eave and the footing below.
    lime.set_shader_parameter("failures", PackedVector4Array([
        Vector4(12.54, 3.19, 5.97, 1.98),
        Vector4(12.86, .14, 5.69, 1.75),
        Vector4(-9.11, .07, 6., 1.57),
        Vector4(-1.85, .09, 6., 1.18),
        Vector4(4.15, .17, -6., 1.84)]))
    # Sill centres and half spans drive both the runoff and the hairline
    # cracks below the jambs. Keep the entrance and most returns dry.
    lime.set_shader_parameter("sills", PackedVector4Array([
        Vector4(-8.25, .96, 6., .88), Vector4(-2.75, .96, 6., .88),
        Vector4(5.5, .96, 6., .88), Vector4(11., .96, 6., .88),
        Vector4(-2.5, .96, -6., 1.125), Vector4(8.84, .96, -6., .92),
        Vector4(13., .96, 4.12, .89)]))

# Heights are measured at the two jambs. The sawn ends overlap solid masonry.
func _plank(k, x: float, z: float, y0: float, y1: float, width: float, split := 0.) -> void:
    var opening := 1.76 if z > 0. else 1.84
    var along := Vector3(opening, y1 - y0, 0.).normalized()
    var up := Vector3(-along.y, along.x, 0.)
    var out := Vector3(0., 0., signf(z))
    var bed := Vector3(x, (y0 + y1) * .5, z) - out * .003
    var depth: Vector3 = out * k.rand(.031, .038)
    var jamb := .5 * opening / along.x
    var left: float = jamb + k.rand(.126, .183)
    var right: float = jamb + k.rand(.153, .192)
    # Keep the fastener in sound wood even where a check runs in from the end.
    right = maxf(right, jamb + split + .105)
    var h := width * .5
    var cut := PackedVector2Array([Vector2(-left, -h), Vector2(right, -h)])
    if split > 0.:
        var check: float = k.rand(-.44, .44) * h
        cut.append(Vector2(right, check - .005))
        cut.append(Vector2(right - split, check + .002))
        cut.append(Vector2(right - .013, check + .006))
    cut.append(Vector2(right - k.rand(.003, .022), h))
    cut.append(Vector2(-left + k.rand(-.014, .015), h))

    # Carry splits through the board, including the side seen from the room.
    var back := PackedVector3Array()
    for p in cut:
        back.append(bed + along * p.x + up * p.y)
    k.wash(.81, .99)
    var indices := Geometry2D.triangulate_polygon(cut)
    for i in range(0, indices.size(), 3):
        var a := back[indices[i]]
        var b := back[indices[i + 1]]
        var c := back[indices[i + 2]]
        k.tri("wood", a, b, c, -out)
        k.tri("wood", a + depth, b + depth, c + depth, out)
    for i in back.size():
        var a := back[i - 1]
        var b := back[i]
        k.quad("wood", a, b, b + depth, a + depth, (b - a).cross(Vector3.BACK))
    k.wash(.7, .84)
    for side: float in [-1., 1.]:
        var nail: Vector3 = bed + depth + along * side * (jamb + k.rand(.058, .081))
        nail += up * k.rand(-.033, .031)
        k.rod("oil", nail - out * .002, nail + out * .003, .0055, 6)
