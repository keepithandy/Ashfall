extends RefCounted
## Continuous ring mesh in skeleton rest space, with normalized two-bone weights.
const SIDES := 16
const HALF_RINGS := 24
const SLEEVE := preload("res://scripts/player/field_sleeve.gdshader")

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
        if first.begins_with("upper_arm"):
            radius -= 0.009*smoothstep(1.74,1.93,t)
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
    if first.begins_with("upper_arm"):
        var fabric := ShaderMaterial.new()
        fabric.shader = SLEEVE
        mesh.surface_set_material(0, fabric)
    else:
        mesh.surface_set_material(0,material)
    var instance := MeshInstance3D.new()
    instance.name = "Skinned_"+first
    instance.mesh = mesh
    instance.skin = rig.create_skin_from_rest_transforms()
    instance.skeleton = NodePath("..")
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    rig.add_child(instance)
    return instance

## Section through the rolled glove opening, binding and jacket cuff in mm.
static func build_cuff() -> MeshInstance3D:
    var profile := [
        Vector2(-16,21), Vector2(-15,29), Vector2(-12,31), Vector2(-9,31),
        Vector2(-4,30), Vector2(3,31), Vector2(5,33), Vector2(7,33),
        Vector2(8,32), Vector2(9,35), Vector2(11,36), Vector2(13,35),
        Vector2(14,37), Vector2(16,37.5), Vector2(29,38), Vector2(31,38),
        Vector2(32,37), Vector2(36,38), Vector2(40,39), Vector2(44,38),
        Vector2(46,33), Vector2(46,28)
    ]
    const STEPS := 64
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in profile.size():
        var p: Vector2 = profile[j]
        var tangent: Vector2 = profile[mini(j+1,profile.size()-1)]-profile[maxi(j-1,0)]
        for i in STEPS+1:
            var a := TAU*float(i)/STEPS
            var radial := Vector3(cos(a),0,sin(a))
            surface.set_normal((radial*tangent.x-Vector3.UP*tangent.y).normalized())
            surface.set_uv(Vector2(float(i)/STEPS,(p.x+16.0)/62.0))
            surface.add_vertex((radial*p.y+Vector3.UP*p.x)*0.001)
            if j>0 and i>0:
                var k := j*(STEPS+1)+i
                for index in [k-STEPS-2,k-STEPS-1,k,k-STEPS-2,k,k-1]:
                    surface.add_index(index)
    var fabric := ShaderMaterial.new()
    fabric.shader = SLEEVE
    fabric.set_shader_parameter("cuff",true)
    surface.set_material(fabric)
    var cuff := MeshInstance3D.new()
    cuff.name = "GloveCuff"
    cuff.mesh = surface.commit()
    return cuff
