@tool
extends RefCounted
## Original low-profile forest-floor meshes, no new external assets.
const BARK = preload("res://assets/materials/crossroads_bark.tres")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const KINDS := ["log","branch","roots","moss","fern"]
# Conservative horizontal footprint radii for clearance and grade checks.
const RADII := [1.12,0.91,0.75,0.62,0.80]
static var cache: Dictionary = {}

static func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 1.0
    mat.metallic_specular = 0.04
    return mat

static func _begin(material: Material) -> SurfaceTool:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    return st

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,outward: Vector3,tint: Color) -> void:
    var normal := (b-a).cross(c-a)
    if normal.length_squared()<0.00000001:
        return
    var vertices := [a,b,c] if normal.dot(outward)<0.0 else [a,c,b]
    normal = -normal.normalized() if normal.dot(outward)<0.0 else normal.normalized()
    for vertex in vertices:
        st.set_normal(normal)
        st.set_color(tint)
        st.add_vertex(vertex)

# Curved irregular tapered woody tube. Axis is mostly horizontal; lower bark
# is embedded rather than making a floating perfect cylinder.
static func _tube(st: SurfaceTool,points: Array[Vector3],radii: Array[float],sides: int,phase: float) -> void:
    var rings: Array = []
    for i in range(points.size()):
        var axis := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
        var across := axis.cross(Vector3.UP).normalized()
        if across.length_squared()<0.01:
            across = Vector3.RIGHT
        var up := across.cross(axis).normalized()
        var ring: Array[Vector3] = []
        for j in range(sides):
            var a := TAU*float(j)/float(sides)
            var radius := radii[i]*(1.0+0.09*sin(float(j)*2.4+phase)+0.06*sin(float(i)*1.7+float(j)))
            ring.append(points[i]+(across*cos(a)+up*sin(a))*radius)
        rings.append(ring)
    for i in range(rings.size()-1):
        for j in range(sides):
            var k := (j+1)%sides
            var a: Vector3 = rings[i][j]
            var b: Vector3 = rings[i+1][j]
            var c: Vector3 = rings[i][k]
            var d: Vector3 = rings[i+1][k]
            var normal := (a+c)*0.5-points[i]
            _face(st,a,b,c,normal,Color.WHITE)
            _face(st,c,b,d,normal,Color.WHITE)

# Weathered exposed end grain, broken angular outer rim and offset rings.
static func _end(st: SurfaceTool,center: Vector3,radius: float,sign_x: float,phase: float) -> void:
    var rings := [0.0,0.25,0.46,0.66,0.84,1.0]
    for band in range(5):
        var tint := Color(0.32,0.24,0.15).lerp(Color(0.49,0.39,0.25),0.7 if band%2==0 else 0.15)
        for i in range(10):
            var a := float(i)*TAU/10.0
            var b := float(i+1)*TAU/10.0
            var va := Vector3(0,cos(a),sin(a))*(1.0+0.05*sin(a*3.0+phase))*radius
            var vb := Vector3(0,cos(b),sin(b))*(1.0+0.05*sin(b*3.0+phase))*radius
            var p := center+va*float(rings[band])
            var q := center+va*float(rings[band+1])
            var r := center+vb*float(rings[band])
            var s := center+vb*float(rings[band+1])
            _face(st,p,q,s,Vector3.RIGHT*sign_x,tint)
            _face(st,p,s,r,Vector3.RIGHT*sign_x,tint)

static func _moss(st: SurfaceTool,center: Vector3,scale: float,rng: RandomNumberGenerator) -> void:
    # Uneven low mats, not spheres or emissive green decals.
    for i in range(7):
        var angle := float(i)*2.399963
        var at := center+Vector3(cos(angle),0,sin(angle))*scale*rng.randf_range(0.08,0.36)
        var width := scale*rng.randf_range(0.12,0.23)
        var top := at+Vector3.UP*scale*rng.randf_range(0.025,0.075)
        for j in range(6):
            var a := TAU*float(j)/6.0
            var b := TAU*float(j+1)/6.0
            var p := at+Vector3(cos(a),0,sin(a))*width
            var q := at+Vector3(cos(b),0,sin(b))*width
            var tint := Color(0.15,0.21,0.09).lerp(Color(0.28,0.32,0.13),rng.randf())
            _face(st,p,q,top,Vector3.UP,tint)

static func build(kind: int,variant: int=0) -> ArrayMesh:
    kind = clampi(kind,0,KINDS.size()-1)
    variant = posmod(variant,2)
    var key := "%d:%d" % [kind,variant]
    if cache.has(key):
        return cache[key] as ArrayMesh
    if kind==4:
        var fern := UNDERSTORY.fern(variant)
        cache[key] = fern
        return fern
    var rng := RandomNumberGenerator.new()
    rng.seed = 712019+kind*171+variant*397
    var moss := _begin(_material(Color.WHITE))
    var mesh: ArrayMesh
    if kind==3:
        _moss(moss,Vector3(0,0.012,0),1.0,rng)
        moss.index()
        mesh = moss.commit()
    else:
        var bark := _begin(BARK)
        if kind==0:
            var a := Vector3(-0.91,0.115,0.015)
            var b := Vector3(0.91,0.085,-0.045)
            _tube(bark,[a,Vector3(-0.43,0.135,0.065),Vector3(0.35,0.105,-0.055),b],[0.145,0.14,0.115,0.095],10,float(variant))
            _tube(bark,[Vector3(-0.24,0.15,0.03),Vector3(-0.12,0.23,0.20),Vector3(0.15,0.16,0.33)],[0.052,0.027,0.008],6,1.0)
            var grain := _begin(_material(Color.WHITE))
            _end(grain,a,0.141,-1.0,float(variant))
            _end(grain,b,0.092,1.0,float(variant))
            _moss(moss,Vector3(-0.42,0.257,0.035),0.25,rng)
            _moss(moss,Vector3(0.25,0.201,-0.04),0.21,rng)
            bark.index()
            mesh = bark.commit()
            grain.index()
            grain.commit(mesh)
            moss.index()
            moss.commit(mesh)
        elif kind==1:
            _tube(bark,[Vector3(-0.76,0.045,0),Vector3(-0.26,0.065,0.07),Vector3(0.25,0.04,-0.035),Vector3(0.76,0.023,0.08)],[0.055,0.047,0.03,0.009],7,float(variant))
            for i in range(3):
                var x := -0.43+float(i)*0.29
                var side := -1.0 if i%2==0 else 1.0
                _tube(bark,[Vector3(x,0.052,0.025),Vector3(x+0.12,0.09,side*0.13),Vector3(x+0.23,0.035,side*0.30)],[0.028,0.015,0.004],5,float(i))
            bark.index()
            mesh = bark.commit()
        else:
            for i in range(5):
                var angle := float(i)*2.399963+float(variant)*0.4
                var dir := Vector3(cos(angle),0,sin(angle))
                var across := dir.cross(Vector3.UP)
                var reach := rng.randf_range(0.42,0.63)
                _tube(bark,[dir*0.03+Vector3.UP*0.105,dir*reach*0.42+Vector3.UP*0.085+across*0.06,dir*reach+Vector3.UP*0.004],[0.082,0.044,0.005],7,float(i))
            bark.index()
            mesh = bark.commit()
    cache[key] = mesh
    return mesh
