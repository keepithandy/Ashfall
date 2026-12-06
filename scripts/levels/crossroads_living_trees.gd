extends RefCounted
## Shared Crossroads-only meshes. Volumetric, irregular crown lobes follow
## branch directions; no billboards, no imported dependencies or shared edits.
## Build each detail tier once per generator and reuse it across instances.

static func _material() -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    mat.roughness = 1.0
    return mat

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color,normal: Vector3) -> void:
    for p in [a,b,c]:
        st.set_color(color)
        st.set_normal(normal)
        st.add_vertex(p)

static func _lobe(st: SurfaceTool,rng: RandomNumberGenerator,center: Vector3,scale_vec: Vector3,yaw: float,color: Color,sides: int) -> void:
    # Two staggered irregular rings and tapered ends, not flat leaf cards.
    var basis := Basis(Vector3.UP,yaw)
    var lower: Array[Vector3] = []
    var upper: Array[Vector3] = []
    for i in range(sides):
        var theta := TAU*float(i)/float(sides)
        var radius := rng.randf_range(0.79,1.14)
        lower.append(center+basis*(Vector3(cos(theta)*radius,-0.32+rng.randf_range(-0.14,0.12),sin(theta)*radius)*scale_vec))
        var a := theta+0.27
        upper.append(center+basis*(Vector3(cos(a)*radius*0.76,0.39+rng.randf_range(-0.11,0.14),sin(a)*radius*0.76)*scale_vec))
    var tip := center+basis*(Vector3(0.12,0.91,-0.08)*scale_vec)
    var base := center+basis*(Vector3(-0.08,-0.75,0.11)*scale_vec)
    for i in range(sides):
        var j := (i+1)%sides
        var n := ((lower[i]+lower[j]+upper[i])/3.0-center).normalized()
        var tint := color.lerp(color.lightened(0.08),rng.randf())
        _tri(st,base,lower[j],lower[i],tint.darkened(0.19),((lower[i]-base).normalized()-Vector3.UP*0.55).normalized())
        _tri(st,lower[i],lower[j],upper[i],tint,n)
        _tri(st,lower[j],upper[j],upper[i],tint.lightened(0.035),n)
        _tri(st,upper[i],upper[j],tip,tint.lightened(0.09),(n+Vector3.UP*0.85).normalized())

static func _trunk(st: SurfaceTool,height: float,radius: float) -> void:
    # Distant single-mesh trunk; near trees retain existing bark and collision.
    var sides := 7
    for i in range(sides):
        var a := TAU*float(i)/float(sides)
        var b := TAU*float(i+1)/float(sides)
        var normal := Vector3(cos((a+b)*0.5),0,sin((a+b)*0.5))
        var p := Vector3(cos(a)*radius,0,sin(a)*radius)
        var q := Vector3(cos(b)*radius,0,sin(b)*radius)
        var r := Vector3(cos(a)*radius*0.30,height,sin(a)*radius*0.30)
        var s := Vector3(cos(b)*radius*0.30,height,sin(b)*radius*0.30)
        var tint := Color(0.24,0.19,0.13).lightened(float(i%3)*0.035)
        _tri(st,p,q,r,tint,normal)
        _tri(st,q,s,r,tint,normal)

static func crown(kind: String,distant: bool=false,with_trunk: bool=false) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(_material())
    var rng := RandomNumberGenerator.new()
    rng.seed = 5718+kind.hash()+(100 if distant else 0)
    if kind=="pine":
        if with_trunk:
            _trunk(st,8.1,0.19)
        var tiers := 6 if distant else 8
        var count := 5 if distant else 7
        var sides := 5 if distant else 7
        for layer in range(tiers):
            var t := float(layer)/float(tiers-1)
            var height := lerpf(2.05,7.82,t)
            var extent := lerpf(2.30,0.35,pow(t,0.84))
            for i in range(count):
                var theta := TAU*float(i)/float(count)+float(layer)*1.07+rng.randf_range(-0.22,0.22)
                var radial := Vector3(cos(theta),0,sin(theta))
                var at := radial*extent*rng.randf_range(0.43,0.70)+Vector3.UP*(height+rng.randf_range(-0.24,0.23))
                var tint := Color(0.20,0.31,0.15).lerp(Color(0.34,0.43,0.23),rng.randf())
                _lobe(st,rng,at,Vector3(extent*0.62,0.48+extent*0.17,extent*0.34),-theta,tint,sides)
            _lobe(st,rng,Vector3(0,height+0.32,0),Vector3(extent*0.44,0.68,extent*0.44),float(layer),Color(0.25,0.36,0.19),sides)
    elif kind=="broadleaf":
        if with_trunk:
            _trunk(st,5.7,0.19)
        var clusters := 13 if distant else 22
        for i in range(clusters):
            var theta := float(i)*2.399963
            var tier := float(i%4)/3.0
            var spread := lerpf(1.70,0.48,tier)
            var at := Vector3(cos(theta)*spread,3.66+tier*2.38+rng.randf_range(-0.23,0.22),sin(theta)*spread)
            var tint := Color(0.26,0.36,0.16).lerp(Color(0.44,0.52,0.26),rng.randf())
            var radius := rng.randf_range(0.72,1.05)
            _lobe(st,rng,at,Vector3(radius,0.83*radius,radius*0.91),theta,tint,6 if distant else 8)
        _lobe(st,rng,Vector3(0,5.2,0),Vector3(1.18,1.05,1.16),0.3,Color(0.34,0.43,0.20),7)
    else:
        for i in range(9):
            var theta := float(i)*2.399963
            var r := 0.17+float(i%3)*0.13
            var at := Vector3(cos(theta)*r,0.31+float(i%3)*0.15,sin(theta)*r)
            var tint := Color(0.24,0.34,0.16).lerp(Color(0.42,0.49,0.26),rng.randf())
            _lobe(st,rng,at,Vector3(0.30,0.31,0.29),theta,tint,6)
    return st.commit()

static func dress_tree(root: Node3D,mesh: Mesh) -> void:
    # Keep original bark mesh, trunk collider and root transform.
    # Sparse needle and dry-tip geometry is superseded by a full crown.
    for child in root.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if visual.material_override!=null and visual.material_override.resource_path in ["res://assets/nature/foliage.tres","res://assets/nature/dry.tres"]:
            visual.hide()
    var foliage := MeshInstance3D.new()
    foliage.name = "LivingCrown"
    foliage.mesh = mesh
    foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    root.add_child(foliage)
