extends RefCounted
## Small visual-only discarded objects, batched by material.
## Geometry is generated in metre units; no inventory items or collision.
const COLORS := [
    Color(0.14,0.24,0.15), Color(0.31,0.22,0.14),
    Color(0.53,0.49,0.38), Color(0.39,0.20,0.13), Color(0.31,0.24,0.16)
]

static func _material(kind: int) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = [0.37,0.70,0.96,0.95,0.94][kind]
    mat.metallic = 0.28 if kind == 1 else 0.0
    return mat

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, pose: Transform3D) -> void:
    for p in [a,b,c]:
        st.set_color(tint)
        st.add_vertex(pose*p)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, pose: Transform3D) -> void:
    _tri(st,a,b,c,tint,pose)
    _tri(st,a,c,d,tint,pose)

# Radial profile along horizontal X. A recessed rim is part of the profile.
static func _lathe(st: SurfaceTool, profile: Array[Vector2], tint: Color, pose: Transform3D, rng: RandomNumberGenerator) -> void:
    const SIDES := 12
    for i in range(profile.size()-1):
        var a := profile[i]
        var b := profile[i+1]
        for j in range(SIDES):
            var t := TAU*float(j)/SIDES
            var u := TAU*float(j+1)/SIDES
            var p := Vector3(a.x,cos(t)*a.y,sin(t)*a.y)
            var q := Vector3(a.x,cos(u)*a.y,sin(u)*a.y)
            var r := Vector3(b.x,cos(u)*b.y,sin(u)*b.y)
            var s := Vector3(b.x,cos(t)*b.y,sin(t)*b.y)
            if p.distance_squared_to(q)>0.00000001:
                _tri(st,p,q,r,tint.darkened(rng.randf_range(0.0,0.17)),pose)
            if r.distance_squared_to(s)>0.00000001:
                _tri(st,p,r,s,tint,pose)

static func _slab(st: SurfaceTool, outline: Array[Vector2], thickness: float, tint: Color, pose: Transform3D) -> void:
    var center := Vector2.ZERO
    for p in outline:
        center += p
    center /= float(outline.size())
    for i in range(outline.size()):
        var p := outline[i]
        var q := outline[(i+1)%outline.size()]
        var a := Vector3(p.x,0.0,p.y)
        var b := Vector3(q.x,0.0,q.y)
        var c := a+Vector3.UP*thickness
        var d := b+Vector3.UP*thickness
        _quad(st,a,b,d,c,tint.darkened(0.22),pose)
        _tri(st,Vector3(center.x,thickness,center.y),c,d,tint,pose)

static func _object(st: SurfaceTool, kind: int, center: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
    var scale_factor := rng.randf_range(0.75,1.20)
    var pose := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor),center)
    var tint: Color = COLORS[kind]
    tint = tint.lerp(Color(0.35,0.31,0.24),rng.randf_range(0.0,0.27))
    match kind:
        0:
            pose.origin.y += 0.034*scale_factor
            var profile: Array[Vector2] = [Vector2(-0.13,0),Vector2(-0.13,0.030),Vector2(-0.12,0.034),Vector2(0.038,0.034),Vector2(0.072,0.015),Vector2(0.12,0.013),Vector2(0.125,0.016),Vector2(0.132,0.016),Vector2(0.132,0.009),Vector2(0.116,0.009),Vector2(0.116,0)]
            _lathe(st,profile,tint,pose,rng)
        1:
            pose.origin.y += 0.032*scale_factor
            var profile: Array[Vector2] = [Vector2(-0.055,0),Vector2(-0.055,0.031),Vector2(-0.048,0.033),Vector2(0.048,0.030),Vector2(0.055,0.033),Vector2(0.057,0.028),Vector2(0.049,0.025),Vector2(0.044,0)]
            _lathe(st,profile,tint,pose,rng)
        2:
            var a := Vector3(-0.09,0.002,-0.065)
            var b := Vector3(0.085,0.008,-0.07)
            var c := Vector3(0.10,0.022,0.06)
            var d := Vector3(-0.08,0.003,0.065)
            var fold := Vector3(0.015,0.015,-0.008)
            _tri(st,a,b,fold,tint,pose)
            _tri(st,b,c,fold,tint.darkened(0.13),pose)
            _tri(st,c,d,fold,tint.lightened(0.06),pose)
            _tri(st,d,a,fold,tint,pose)
        3:
            var outline: Array[Vector2] = [Vector2(-0.10,-0.045),Vector2(0.075,-0.045),Vector2(0.10,-0.022),Vector2(0.066,0.046),Vector2(-0.09,0.046),Vector2(-0.11,0.025)]
            _slab(st,outline,0.055,tint,pose)
        4:
            var outline: Array[Vector2] = [Vector2(-0.30,-0.043),Vector2(0.28,-0.043),Vector2(0.24,-0.016),Vector2(0.32,0.012),Vector2(0.25,0.043),Vector2(-0.28,0.043),Vector2(-0.24,0.012)]
            _slab(st,outline,0.022,tint,pose)

static func build(preset: int, width: float, depth: float, seed_value: int, sample: Callable) -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var mesh := ArrayMesh.new()
    var mixed := preset == 13
    var kinds: Array[int] = []
    if mixed:
        for kind in range(5):
            kinds.append(kind)
    else:
        kinds.append(preset-8)
    for kind in kinds:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(_material(kind))
        var accepted := 0
        var count := mini(60,maxi(1,ceili(width*depth*(0.65 if mixed else 2.0))))
        for i in range(count):
            var angle := rng.randf_range(0.0,TAU)
            var radius := sqrt(rng.randf())*0.72
            var x := cos(angle)*radius*width*0.5
            var z := sin(angle)*radius*depth*0.5
            var at: Vector3 = sample.call(x,z)
            if not at.is_finite():
                continue
            _object(st,kind,at,rng.randf_range(0.0,TAU),rng)
            accepted += 1
        if accepted > 0:
            st.generate_normals()
            st.commit(mesh)
    return mesh if mesh.get_surface_count()>0 else null
