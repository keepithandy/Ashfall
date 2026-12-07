@tool
extends RefCounted
## Indexed plant meshes for the existing Crossroads foliage batches.
const FOLIAGE = preload("res://assets/materials/production/foliage.tres")
static var cache: Dictionary = {}

static func _begin() -> SurfaceTool:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(FOLIAGE)
    return st

static func _face(st: SurfaceTool,points: Array[Vector3],uvs: Array[Vector2],tint: Color,up: Vector3) -> void:
    var normal := (points[1]-points[0]).cross(points[2]-points[0])
    if normal.length_squared()<0.000000000001:
        return
    var order := [0,1,2]
    if normal.dot(up)>0.0:
        order = [0,2,1]
        normal = -normal
    normal = -normal.normalized()
    for i in order:
        st.set_normal(normal)
        st.set_color(tint)
        st.set_uv(uvs[i])
        st.add_vertex(points[i])

static func _band(st: SurfaceTool,left: Vector3,right: Vector3,next_left: Vector3,next_right: Vector3,
        uv_u: Vector2,uv_v: Vector2,tint: Color,up: Vector3) -> void:
    var a := Vector2(uv_u.x,uv_v.x)
    var b := Vector2(uv_u.y,uv_v.x)
    var c := Vector2(uv_u.x,uv_v.y)
    var d := Vector2(uv_u.y,uv_v.y)
    _face(st,[left,right,next_left],[a,b,c],tint,up)
    _face(st,[next_left,right,next_right],[c,b,d],tint,up)

static func _frond_point(base: Vector3,forward: Vector3,spread: float,lift: float,t: float) -> Vector3:
    return base+forward*spread*pow(t,1.33)+Vector3.UP*lift*(sin(t*2.17)-0.13*t*t)

static func _pinna(st: SurfaceTool,base: Vector3,tip: Vector3,width: float,color: Color) -> void:
    var side := (tip-base).normalized().cross(Vector3.UP)
    var center := base.lerp(tip,0.42)+Vector3.UP*width*0.22
    var left := base.lerp(tip,0.28)-side*width*0.48
    var right := base.lerp(tip,0.32)+side*width*0.50
    var left_tip := base.lerp(tip,0.69)-side*width*0.32
    var right_tip := base.lerp(tip,0.67)+side*width*0.35
    var v := Vector2(0.5,0.42)
    _face(st,[base,left,center],[Vector2(0.5,0),Vector2(0,0.28),v],color.darkened(0.105),Vector3.UP)
    _face(st,[left,left_tip,center],[Vector2(0,0.28),Vector2(0.17,0.69),v],color,Vector3.UP)
    _face(st,[left_tip,tip,center],[Vector2(0.17,0.69),Vector2(0.5,1),v],color,Vector3.UP)
    _face(st,[base,center,right],[Vector2(0.5,0),v,Vector2(1,0.32)],color,Vector3.UP)
    _face(st,[right,center,right_tip],[Vector2(1,0.32),v,Vector2(0.85,0.67)],color.lightened(0.022),Vector3.UP)
    _face(st,[right_tip,center,tip],[Vector2(0.85,0.67),v,Vector2(0.5,1)],color,Vector3.UP)

static func fern(variant: int=0) -> ArrayMesh:
    var key := "fern_"+str(variant)
    if cache.has(key):
        return cache[key]
    var st := _begin()
    var rng := RandomNumberGenerator.new()
    rng.seed = 97035+variant*71
    for i in range(7):
        var angle := float(i)*2.399963+rng.randf_range(-0.22,0.22)
        var forward := Vector3(cos(angle),0,sin(angle))
        var across := forward.cross(Vector3.UP)
        var base := forward*rng.randf_range(0.012,0.056)-Vector3.UP*0.016
        var spread := rng.randf_range(0.38,0.57)
        var lift := rng.randf_range(0.23,0.53)
        var leaf_tint := Color(0.25,0.35,0.136).lerp(Color(0.37,0.47,0.21),rng.randf())
        if i==6:
            spread *= 0.68
            lift *= 1.08
            leaf_tint = leaf_tint.lerp(Color(0.49,0.43,0.20),0.47)
        for step in range(8):
            var a := float(step)/8.0
            var b := float(step+1)/8.0
            var start := _frond_point(base,forward,spread,lift,a)
            var next := _frond_point(base,forward,spread,lift,b)
            var edge := across*lerpf(0.009,0.001,a)
            var end_edge := across*lerpf(0.009,0.001,b)
            var stem_tint := Color(0.43,0.41,0.207).lerp(leaf_tint,a)
            _band(st,start-edge,start+edge,next-end_edge,next+end_edge,Vector2(0.31,0.69),Vector2(a,b),stem_tint,Vector3.UP)
        for j in range(7):
            for side in [-1.0,1.0]:
                var t := 0.23+float(j)*0.099+0.014*float(side)
                var start := _frond_point(base,forward,spread,lift,t)
                var reach := (0.185-0.118*t)*sin(t*PI)*rng.randf_range(0.87,1.13)
                var tip := start+across*float(side)*reach+forward*reach*0.57-Vector3.UP*reach*0.18
                var tint := leaf_tint.darkened(maxf(0.0,0.18-t*0.25))
                _pinna(st,start,tip,reach*0.44,tint)
        _pinna(st,_frond_point(base,forward,spread,lift,0.87),
            _frond_point(base,forward,spread,lift,1.03),0.034,leaf_tint)
    st.index()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh

static func _sedge_blade(st: SurfaceTool,base: Vector3,forward: Vector3,reach: float,height: float,width: float,tint: Color) -> void:
    var across := forward.cross(Vector3.UP)
    var lean := (forward+Vector3.UP*0.55).normalized()
    var previous := PackedVector3Array()
    for i in range(7):
        var t := float(i)/6.0
        var center := base+forward*reach*t*t+Vector3.UP*height*(t-0.38*pow(t,4.0))
        var wing := across*width*pow(1.0-t,0.71)
        var folded := lean*width*0.30*(1.0-t)
        var row := PackedVector3Array([center-wing-folded,center,center+wing-folded])
        if i>0:
            var v := Vector2(float(i-1)/6.0,t)
            _band(st,previous[0],previous[1],row[0],row[1],Vector2(0,0.5),v,tint.darkened(0.12),lean)
            _band(st,previous[1],previous[2],row[1],row[2],Vector2(0.5,1),v,tint,lean)
        previous = row

static func _seed_head(st: SurfaceTool,at: Vector3,axis: Vector3,height: float,radius: float,tint: Color) -> void:
    var across := axis.cross(Vector3.BACK).normalized()
    var cross := axis.cross(across)
    var mid := at+axis*height*0.45
    var top := at+axis*height
    for i in range(5):
        var a := TAU*float(i)/5.0
        var b := TAU*float(i+1)/5.0
        var p := mid+(across*cos(a)+cross*sin(a))*radius
        var q := mid+(across*cos(b)+cross*sin(b))*radius
        var guide := (p+q)*0.5-mid
        _face(st,[at,p,q],[Vector2(0.5,0.7),Vector2(0,0.82),Vector2(1,0.82)],tint,guide)
        _face(st,[p,top,q],[Vector2(0,0.82),Vector2(0.5,1),Vector2(1,0.82)],tint.lightened(0.035),guide)

static func sedge(variant: int=0) -> ArrayMesh:
    var key := "sedge_"+str(variant)
    if cache.has(key):
        return cache[key]
    var st := _begin()
    var rng := RandomNumberGenerator.new()
    rng.seed = 64318+variant*93
    for i in range(17):
        var angle := float(i)*2.399963+rng.randf_range(-0.36,0.36)
        var forward := Vector3(cos(angle),0,sin(angle))
        var base := forward*rng.randf_range(0.029,0.18)-Vector3.UP*0.018
        var width := rng.randf_range(0.006,0.014)
        var tint := Color(0.294,0.39,0.192).lerp(Color(0.436,0.467,0.259),rng.randf())
        if i%5==0:
            tint = tint.lerp(Color(0.53,0.449,0.288),0.68)
        _sedge_blade(st,base,forward,rng.randf_range(0.18,0.47),rng.randf_range(0.62,1.03),width,tint)
    for i in range(6):
        var angle := float(i)*2.399963
        var radial := Vector3(cos(angle),0,sin(angle))
        var start := radial*(0.088+float(i%3)*0.031)-Vector3.UP*0.015
        var top := start+radial*rng.randf_range(0.078,0.165)+Vector3.UP*rng.randf_range(0.87,1.19)
        var axis := (top-start).normalized()
        var side := radial.cross(Vector3.UP)*0.005
        var straw := Color(0.442,0.42,0.253)
        _band(st,start-side,start+side,top-side*0.40,top+side*0.40,Vector2(0,1),Vector2(0,0.79),straw,radial)
        _seed_head(st,top-axis*0.034,axis,0.109,0.016,Color(0.30,0.267,0.158))
        for j in range(2):
            var branch := (axis+radial*(0.51+float(j)*0.19)).normalized()
            _seed_head(st,top-axis*(0.136+float(j)*0.09),branch,0.094,0.014,Color(0.369,0.317,0.186))
    st.index()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh
