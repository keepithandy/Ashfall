extends RefCounted
## The old pour follows the 2 m terrain lattice. The ground remains the walk surface.
const JOINTS := [9.2, 10., 12., 14., 16., 18., 19.052]

func build(k) -> void:
    for i in range(JOINTS.size() - 1):
        var first := i == 0
        var last := i == JOINTS.size() - 2
        var start: float = JOINTS[i] + (0. if first else .006)
        var end: float = JOINTS[i + 1] - (0. if last else .006)
        var rake := .35 if last else 0.
        var rim: Array[Vector2] = [
            Vector2(-1, start), Vector2(0, start), Vector2(1, start),
            Vector2(1, end - rake), Vector2(0, end), Vector2(-1, end + rake)]
        # Two broken arrises expose the sod without adding debris.
        if i == 2:
            rim[3] = Vector2(1, end - .13)
            rim.insert(4, Vector2(.92, end))
        elif last:
            rim[5] = Vector2(-.79, end + rake * .79)
            rim.append(Vector2(-1, end + rake - .16))
        var lift: float = k.rand(.017, .022)
        var center := _surface(k, Vector2(0, (start + end) * .5), lift)
        var normal := Vector3(0, end - start, k.grade(0, start) - k.grade(0, end)).normalized()
        k.wash(.88, .98)
        var tint: Color = k.pigment
        for j in rim.size():
            var a := _surface(k, rim[j], lift)
            var b := _surface(k, rim[(j + 1) % rim.size()], lift)
            k.pigment = tint
            k.tri("grit", center, a, b, normal)
            if first and j < 2:
                continue # Closed by the bottom riser.
            var down := Vector3.DOWN * .045
            k.pigment = tint.darkened(.22)
            k.quad("grit", a, b, b + down, a + down, (b - a).cross(down))
    k.wash()


func _surface(k, p: Vector2, lift: float) -> Vector3:
    # Move the walk over by the width of one slab before the roadside birch.
    p.x += 1.28 * clampf((p.y - 9.2) / 4.8, 0., 1.)
    return Vector3(p.x, k.grade(p.x, p.y) + lift, p.y)
