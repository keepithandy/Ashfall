extends RefCounted
## Continuous ring mesh in skeleton rest space, with normalized two-bone weights.
const SIDES := 16
const HALF_RINGS := 8

static func build_limb(rig: Skeleton3D, first: String, middle: String, end: String, radii: Vector3, color: Color) -> MeshInstance3D:
    var a := rig.find_bone(first)
    var b := rig.find_bone(middle)
    var c := rig.find_bone(end)
    var p0 := rig.get_bone_global_rest(a).origin
    var p1 := rig.get_bone_global_rest(b).origin
    var p2 := rig.get_bone_global_rest(c).origin
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uvs := PackedVector2Array()
    var bones := PackedInt32Array()
    var weights := PackedFloat32Array()
    var triangles := PackedInt32Array()
    for ring in range(HALF_RINGS*2+1):
        var t := float(ring)/float(HALF_RINGS)
        var center := p0.lerp(p1,t) if t <= 1.0 else p1.lerp(p2,t-1.0)
        var radius := lerpf(radii.x,radii.y,t) if t <= 1.0 else lerpf(radii.y,radii.z,t-1.0)
        var tangent := (p1-p0).normalized() if t < 1.0 else (p2-p1).normalized()
        if ring == HALF_RINGS:
            tangent = ((p1-p0).normalized()+(p2-p1).normalized()).normalized()
        var u := tangent.cross(Vector3.FORWARD).normalized()
        if u.length_squared() < 0.001:
            u = tangent.cross(Vector3.RIGHT).normalized()
        var v := tangent.cross(u).normalized()
        var blend := smoothstep(0.65,1.35,t)
        for side in range(SIDES+1):
            var angle := TAU*float(side)/float(SIDES)
            var radial := u*cos(angle)+v*sin(angle)
            vertices.append(center+radial*radius)
            normals.append(radial)
            uvs.append(Vector2(float(side)/float(SIDES),t*0.5))
            bones.append_array(PackedInt32Array([a,b,0,0]))
            weights.append_array(PackedFloat32Array([1.0-blend,blend,0.0,0.0]))
    for ring in range(HALF_RINGS*2):
        for side in SIDES:
            var i := ring*(SIDES+1)+side
            var j := i+SIDES+1
            triangles.append_array(PackedInt32Array([i,j,i+1,i+1,j,j+1]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_BONES] = bones
    arrays[Mesh.ARRAY_WEIGHTS] = weights
    arrays[Mesh.ARRAY_INDEX] = triangles
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.86
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0,material)
    var instance := MeshInstance3D.new()
    instance.name = "Skinned_"+first
    instance.mesh = mesh
    instance.skin = rig.create_skin_from_rest_transforms()
    instance.skeleton = NodePath("..")
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    rig.add_child(instance)
    return instance
