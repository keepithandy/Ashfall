extends RefCounted
## One shared crown mesh per detail tier, no opaque solid foliage balls.
## Branch-connected foliage fans with distinct broad leaves and needle sprays.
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

static func _branch(st: SurfaceTool,a: Vector3,b: Vector3,r0: float,r1: float,far: bool) -> void:
    var dir := (b-a).normalized()
    var axis := dir.cross(Vector3.UP)
    if axis.length()<0.01:
        axis = dir.cross(Vector3.RIGHT)
    axis = axis.normalized()
    var second := dir.cross(axis).normalized()
    var sides := 4 if far else 6
    for i in range(sides):
        var t := TAU*float(i)/float(sides)
        var u := TAU*float(i+1)/float(sides)
        var n := axis*cos(t)+second*sin(t)
        var m := axis*cos(u)+second*sin(u)
        var color := Color(0.17,0.135,0.095).lerp(Color(0.25,0.205,0.15),float(i%3)*0.32)
        _tri(st,a+n*r0,a+m*r0,b+n*r1,color,n)
        _tri(st,a+m*r0,b+m*r1,b+n*r1,color,m)

static func _leaf(st: SurfaceTool,at: Vector3,axis: Vector3,side: Vector3,length: float,width: float,tint: Color,far: bool) -> void:
    var n := axis.cross(side).normalized()
    if n.y<0:
        n = -n
    var tip := at+axis*length
    var mid := at+axis*length*0.42+n*width*0.12
    var left := at+axis*length*0.40-side*width*0.5
    var right := at+axis*length*0.40+side*width*0.5
    if far:
        _tri(st,at,left,tip,tint,n)
        _tri(st,at,tip,right,tint,n)
    else:
        _tri(st,at,left,mid,tint.darkened(0.06),n)
        _tri(st,left,tip,mid,tint,n)
        _tri(st,at,mid,right,tint,n)
        _tri(st,mid,tip,right,tint.lightened(0.035),n)

static func _spray(st: SurfaceTool,random: RandomNumberGenerator,start: Vector3,end: Vector3,count: int,size: float,needle: bool,far: bool) -> void:
    var dir := (end-start).normalized()
    var across := dir.cross(Vector3.UP)
    if across.length()<0.01:
        across = Vector3.RIGHT
    across = across.normalized()
    var normal := dir.cross(across).normalized()
    _branch(st,start,end,0.017 if not needle else 0.009,0.003,far)
    for j in range(count):
        var t := (float(j)+0.5)/float(count)
        var around := float(j)*2.399963
        var outward := across*cos(around)+normal*sin(around)
        var leaf_axis := (dir*0.28+outward*0.92+Vector3.UP*0.14).normalized()
        var side := leaf_axis.cross(dir).normalized()
        var at := start.lerp(end,t)
        var tint := Color(0.145,0.205,0.095).lerp(Color(0.245,0.295,0.145),random.randf()) if needle else Color(0.17,0.23,0.105).lerp(Color(0.30,0.34,0.17),random.randf())
        var length := size*random.randf_range(0.72,1.18)
        var width := length*(0.095 if needle else 0.48)
        _leaf(st,at,leaf_axis,side,length,width,tint,far)
        if needle and not far:
            _leaf(st,at,(leaf_axis+dir*0.30).normalized(),side,length*0.9,width,tint.darkened(0.08),true)

static func crown(kind: String,distant: bool=false,with_trunk: bool=false) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(_material())
    var random := RandomNumberGenerator.new()
    random.seed = 5718+kind.hash()+(100 if distant else 0)
    if kind=="pine":
        if with_trunk:
            _branch(st,Vector3.ZERO,Vector3(0.07,8.1,-0.06),0.19,0.026,distant)
        var tiers := 7 if distant else 9
        var count := 5 if distant else 7
        for layer in range(tiers):
            var t := float(layer)/float(tiers-1)
            var h := lerpf(2.10,7.9,t)
            var extent := lerpf(2.42,0.25,pow(t,0.83))
            for i in range(count):
                var angle := float(i)*TAU/float(count)+float(layer)*1.07+random.randf_range(-0.28,0.28)
                var radial := Vector3(cos(angle),0,sin(angle))
                var across := Vector3(-radial.z,0,radial.x)
                var start := Vector3.UP*h
                var end := start+radial*extent*random.randf_range(0.83,1.18)+Vector3.UP*random.randf_range(-0.18,0.42)
                _branch(st,start,end,0.054*(1.0-t*0.65),0.009,distant)
                for j in range(3 if distant else 5):
                    var a := start.lerp(end,0.27+float(j)*0.68/float(2 if distant else 4))
                    var sign_side := -1.0 if j%2==0 else 1.0
                    var b := a+radial*(extent*0.25+0.10)+across*sign_side*extent*0.30+Vector3.UP*random.randf_range(0.13,0.37)
                    _spray(st,random,a,b,7 if distant else 12,0.20 if distant else 0.14,true,distant)
                _spray(st,random,end-radial*0.23,end+Vector3.UP*0.24,10,0.13,true,distant)
    elif kind=="broadleaf":
        if with_trunk:
            _branch(st,Vector3.ZERO,Vector3(0.12,5.9,0.04),0.20,0.04,distant)
        var limbs := 15 if distant else 24
        for i in range(limbs):
            var tier := float(i%5)/4.0
            var angle := float(i)*2.399963+random.randf_range(-0.22,0.22)
            var radial := Vector3(cos(angle),0,sin(angle))
            var tangent := Vector3(-radial.z,0,radial.x)
            var start := Vector3.UP*(2.45+tier*2.13)
            var end := radial*lerpf(2.15,0.75,tier)*random.randf_range(0.82,1.15)+Vector3.UP*(3.7+tier*2.6)
            _branch(st,start,end,0.060,0.014,distant)
            for j in range(4 if distant else 6):
                var a := start.lerp(end,0.30+float(j)*0.70/float(3 if distant else 5))
                var sign_side := -1.0 if j%2==0 else 1.0
                var b := a+radial*random.randf_range(0.20,0.46)+tangent*sign_side*random.randf_range(0.32,0.72)+Vector3.UP*random.randf_range(0.15,0.58)
                _spray(st,random,a,b,13 if distant else 23,0.25 if distant else 0.19,false,distant)
    else:
        for i in range(14):
            var angle := float(i)*2.399963
            var radial := Vector3(cos(angle),0,sin(angle))
            var tangent := Vector3(-radial.z,0,radial.x)
            var start := radial*0.075
            var end := radial*random.randf_range(0.36,0.67)+Vector3.UP*random.randf_range(0.43,0.88)
            _branch(st,start,end,0.018,0.006,distant)
            for j in range(4 if distant else 6):
                var a := start.lerp(end,0.27+float(j)*0.72/float(3 if distant else 5))
                var b := a+radial*0.17+tangent*(0.21 if j%2==0 else -0.21)+Vector3.UP*0.18
                _spray(st,random,a,b,12 if distant else 19,0.11,false,distant)
    return st.commit()

static func dress_tree(root: Node3D,mesh: Mesh,low_mesh: Mesh=null) -> void:
    for child in root.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if visual.material_override!=null and visual.material_override.resource_path in ["res://assets/nature/foliage.tres","res://assets/nature/dry.tres"]:
            visual.hide()
    var foliage := MeshInstance3D.new()
    foliage.name = "LivingCrown"
    foliage.mesh = mesh
    foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    root.add_child(foliage)
    if low_mesh!=null:
        add_distance_tier(root,foliage,low_mesh,68.0)

static func add_distance_tier(root: Node3D,near: MeshInstance3D,low_mesh: Mesh,split: float) -> void:
    var old_end := near.visibility_range_end
    near.visibility_range_end = split
    # Complementary thresholds; no duplicate crowns at the same distance.
    var far := MeshInstance3D.new()
    far.name = str(near.name)+"Distance"
    far.mesh = low_mesh
    far.transform = near.transform
    far.visibility_range_begin = split
    far.visibility_range_end = old_end
    far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(far)
