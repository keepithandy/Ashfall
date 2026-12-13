@tool
extends RefCounted
## Original low-profile forest-floor meshes, no new external assets.
const BARK = preload("res://assets/materials/crossroads_bark.tres")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const KINDS := ["log","branch","roots","moss","fern","sapling","fungi","woodland_flower","stump"]
# Conservative horizontal footprint radii for clearance and grade checks.
const RADII := [1.12,0.91,0.75,0.62,0.80,0.75,0.43,0.50,0.68]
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
    if kind>=5:
        var ecology_mesh := _ecology(kind,variant,rng)
        cache[key] = ecology_mesh
        return ecology_mesh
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

# Small curved leaf/petal with a central vein. Geometry rather than a card.
static func _blade(st: SurfaceTool,base: Vector3,tip: Vector3,width: float,tint: Color) -> void:
    var axis := (tip-base).normalized()
    var across := axis.cross(Vector3.UP).normalized()
    if across.length_squared()<0.01:
        across = Vector3.RIGHT
    var center := base.lerp(tip,0.48)+Vector3.UP*width*0.16
    var l := base.lerp(tip,0.42)-across*width*0.5
    var r := base.lerp(tip,0.42)+across*width*0.5
    _face(st,base,l,center,Vector3.UP,tint.darkened(0.08))
    _face(st,l,tip,center,Vector3.UP,tint)
    _face(st,base,center,r,Vector3.UP,tint)
    _face(st,center,tip,r,Vector3.UP,tint.lightened(0.04))

static func _ecology(kind: int,variant: int,rng: RandomNumberGenerator) -> ArrayMesh:
    var mat := _material(Color.WHITE)
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var plant := _begin(mat)
    if kind==5:
        var height := 1.12+float(variant)*0.20
        var top := Vector3(0.06,height,-0.04)
        _tube(plant,[Vector3(0,-0.025,0),Vector3(-0.02,height*0.52,0.035),top],[0.035,0.019,0.006],7,float(variant))
        for i in range(9):
            var t := 0.28+float(i)*0.076
            var angle := float(i)*2.399963+float(variant)*0.75
            var direction := Vector3(cos(angle),0,sin(angle))
            var side := direction.cross(Vector3.UP)
            var base := Vector3(0,height*t,0)
            var tip := base+direction*lerpf(0.40,0.16,t)+Vector3.UP*0.16
            _tube(plant,[base,tip],[0.012,0.003],5,float(i))
            for j in range(5):
                var at := base.lerp(tip,0.20+float(j)*0.18)
                var out := (direction*0.50+side*(-1.0 if j%2==0 else 1.0)*0.86).normalized()
                var tint := Color(0.19,0.27,0.105).lerp(Color(0.30,0.39,0.16),rng.randf())
                _blade(plant,at,at+out*0.17+Vector3.UP*0.05,0.105,tint)
    elif kind==6:
        # Small fictional woodland fungi: no edible/species claim.
        for i in range(5):
            var angle := float(i)*2.399963+float(variant)*0.4
            var at := Vector3(cos(angle),0,sin(angle))*rng.randf_range(0.03,0.22)
            var height := rng.randf_range(0.075,0.17)
            var radius := height*rng.randf_range(0.53,0.88)
            _tube(plant,[at-Vector3.UP*0.01,at+Vector3.UP*height],[0.012,0.008],6,angle)
            var center := at+Vector3.UP*height
            for j in range(12):
                var a := TAU*float(j)/12.0
                var b := TAU*float(j+1)/12.0
                var ra := Vector3(cos(a),0,sin(a))*radius
                var rb := Vector3(cos(b),0,sin(b))*radius
                var p := center+ra
                var q := center+rb
                var m := center+ra*0.56+Vector3.UP*radius*0.36
                var n := center+rb*0.56+Vector3.UP*radius*0.36
                var top := center+Vector3.UP*radius*0.48
                var tint := Color(0.31,0.23,0.14).lerp(Color(0.51,0.38,0.22),rng.randf())
                _face(plant,p,q,m,Vector3.UP,tint)
                _face(plant,q,n,m,Vector3.UP,tint)
                _face(plant,m,n,top,Vector3.UP,tint.lightened(0.09))
                _face(plant,q,p,center-Vector3.UP*0.008,Vector3.DOWN,Color(0.48,0.42,0.30))
    elif kind==7:
        # Restrained spring-style forest flowers; not a blooming meadow.
        for i in range(4):
            var angle := float(i)*2.399963
            var base := Vector3(cos(angle),0,sin(angle))*rng.randf_range(0.05,0.21)
            var top := base+Vector3.UP*rng.randf_range(0.15,0.29)
            _tube(plant,[base,top],[0.006,0.003],5,angle)
            for j in range(3):
                var a := angle+float(j)*TAU/3.0
                var dir := Vector3(cos(a),0,sin(a))
                var at := base+Vector3.UP*0.10
                _blade(plant,at,at+dir*0.14+Vector3.UP*0.022,0.075,Color(0.20,0.31,0.13))
            for j in range(3 if variant==0 else 5):
                var petals := 3 if variant==0 else 5
                var a := angle+float(j)*TAU/float(petals)
                var dir := Vector3(cos(a),0,sin(a))
                _blade(plant,top,top+dir*0.041+Vector3.UP*0.009,0.031,Color(0.60,0.61,0.50) if variant==0 else Color(0.47,0.43,0.50))
    else:
        # Broken, irregular stump with root collar and dark recessed crown.
        var height := 0.31+float(variant)*0.14
        var bark := _begin(BARK)
        _tube(bark,[Vector3(0,-0.035,0),Vector3(0,height*0.25,0),Vector3(0.025,height,0.02)],[0.24,0.18,0.145],12,float(variant))
        for j in range(5):
            var a := float(j)*2.399963
            var d := Vector3(cos(a),0,sin(a))
            _tube(bark,[d*0.10+Vector3.UP*0.12,d*0.28+Vector3.UP*0.045,d*0.49],[0.09,0.045,0.005],6,a)
        for j in range(12):
            var a := TAU*float(j)/12.0
            var b := TAU*float(j+1)/12.0
            var p := Vector3(0.025,height+0.025*sin(a*3.0+variant),0.02)+Vector3(cos(a),0,sin(a))*0.145
            var q := Vector3(0.025,height+0.025*sin(b*3.0+variant),0.02)+Vector3(cos(b),0,sin(b))*0.145
            _face(plant,p,q,Vector3(0.025,height-0.045,0.02),Vector3.UP,Color(0.29,0.22,0.14).lerp(Color(0.46,0.34,0.21),rng.randf()))
        bark.index()
        var mesh := bark.commit()
        plant.index()
        plant.commit(mesh)
        return mesh
    plant.index()
    return plant.commit()
