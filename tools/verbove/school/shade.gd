extends RefCounted
## Soft contact shadows in vertex colour. This is a static bake from the same
## opaque triangles used by the sun. Clear panes do not artificially block light.
const RAYS := 32
const REACH := 1.75
const FINISHES := ["coat", "lime", "jade", "ceiling", "washed", "grit", "wood", "oak", "trim"]
var enclosure := TriangleMesh.new()
var directions := PackedVector3Array()

func apply(building: Node3D) -> void:
    var faces := PackedVector3Array()
    for part in building.get_children():
        if part is MeshInstance3D and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            faces.append_array(part.mesh.get_faces())
    if not enclosure.create_from_faces(faces):
        push_error("Missing school shell for contact shading")
        return
    # Cosine-weighted disk, fixed across coincident edges and across bakes.
    for i in RAYS:
        var t := (i + .5) / float(RAYS)
        var disk := Vector2.from_angle(2.39996323 * i) * sqrt(t)
        directions.append(Vector3(disk.x, disk.y, sqrt(1. - t)) * REACH)
    for part in building.get_children():
        if part is MeshInstance3D and part.name in [&"Masonry", &"Interior", &"Exterior"]:
            part.mesh = _shade(part.mesh)

func _shade(mesh: ArrayMesh) -> ArrayMesh:
    var lit := ArrayMesh.new()
    for surface in mesh.get_surface_count():
        var key := mesh.surface_get_name(surface)
        var arrays := mesh.surface_get_arrays(surface)
        if key in FINISHES:
            var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
            var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
            for i in positions.size():
                var p := positions[i]
                if key in ["lime", "coat", "jade", "ceiling"] or absf(p.y) < .15:
                    var ao := _visibility(p, normals[i])
                    var gain := (1. - ao) * (.63 if key != "lime" else .54)
                    colors[i] *= Color(1. - gain, 1. - gain * .976, 1. - gain * .934)
            arrays[Mesh.ARRAY_COLOR] = colors
        lit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        lit.surface_set_name(surface, key)
        lit.surface_set_material(surface, mesh.surface_get_material(surface))
    return lit

func _visibility(p: Vector3, normal: Vector3) -> float:
    var along := Vector3.UP if absf(normal.y) < .99 else Vector3.RIGHT
    var lateral := normal.cross(along).normalized()
    var frame := Basis(lateral, normal.cross(lateral), normal)
    # Sample beyond skirting and dado rails. Their own contact shadows are
    # smaller than the vertex spacing and would spread into broad bands.
    var start := p + normal * .12
    var weight := 0.
    for ray in directions:
        var hit := enclosure.intersect_segment(start, start + frame * ray)
        if hit.is_empty():
            continue
        var gap := start.distance_to(hit.position)
        weight += 1. - smoothstep(.01, REACH, gap)
    return 1. - weight / RAYS
