@tool
extends RefCounted
## Shared curved, tapered trunk scaffold. Same centerline and radius
## functions at all distances; only radial tessellation changes.
const BARK = preload("res://assets/materials/woodland/mature_bark.tres")
static var snag_cache: Dictionary = {}
const RINGS := 12

static func height_for(kind: String) -> float:
    return 8.1 if kind=="pine" else 6.4

static func center_at(kind: String,variant: int,y: float) -> Vector3:
    var t := clampf(y/height_for(kind),0.0,1.0)
    var phase := float(variant)*1.53
    var lean := 0.13 if variant!=3 else 0.23
    # Anchor at the unchanged collision axis, with restrained upper lean.
    return Vector3(sin(t*4.1+phase)*lean*t*t,y,cos(t*3.3+phase)*lean*t*t)

static func radius_at(kind: String,variant: int,t: float) -> float:
    var base := 0.18 if kind=="pine" else 0.20
    if variant==2:
        base *= 0.83
    elif variant==3:
        base *= 1.12
    return lerpf(base,0.018,pow(clampf(t,0.0,1.0),0.78))+base*0.28*exp(-t*18.0)

static func damaged_limb(variant: int,index: int) -> bool:
    return variant==3 and posmod(index*17+5,11)<2

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,tint: Color=Color.WHITE) -> void:
    if (b-a).cross(c-a).length_squared()<0.000000000001:
        return
    var points := [a,b,c] if (b-a).cross(c-a).dot(n)<0.0 else [a,c,b]
    for point in points:
        st.set_color(tint)
        st.set_normal(n.normalized())
        st.add_vertex(point)

static func _ring_point(center: Vector3,radius: float,angle: float,t: float,variant: int) -> Vector3:
    var ridge := 1.0+0.09*sin(angle*5.0+float(variant))+0.045*sin(angle*9.0+t*8.0)
    return center+Vector3(cos(angle),0.0,sin(angle))*radius*ridge

static func append_trunk(st: SurfaceTool,kind: String,variant: int,distant: bool,broken: bool=false) -> void:
    var sides := 6 if distant else 12
    var height := height_for(kind)
    for row in range(RINGS):
        var t0 := float(row)/float(RINGS)
        var t1 := float(row+1)/float(RINGS)
        var a0 := center_at(kind,variant,height*t0-0.035)
        var a1 := center_at(kind,variant,height*t1-0.035)
        var r0 := radius_at(kind,variant,t0)
        var r1 := radius_at(kind,variant,t1)
        if broken:
            r0 = maxf(r0,0.045)
            r1 = maxf(r1,0.045)
        for side in range(sides):
            var u := TAU*float(side)/float(sides)
            var v := TAU*float(side+1)/float(sides)
            var b0 := _ring_point(a0,r0,u,t0,variant)
            var b1 := _ring_point(a0,r0,v,t0,variant)
            var c0 := _ring_point(a1,r1,u,t1,variant)
            var c1 := _ring_point(a1,r1,v,t1,variant)
            if broken and row==RINGS-1:
                c0.y -= 0.09*(0.5+0.5*sin(u*3.0+variant))
                c1.y -= 0.09*(0.5+0.5*sin(v*3.0+variant))
            var n := Vector3(cos((u+v)*0.5),0,sin((u+v)*0.5))
            var tint := Color(0.89,0.86,0.81).lerp(Color.WHITE,0.5+0.5*sin((u+v)*2.5+float(variant)))
            # Localized weathering on old trees and snags, not a repeating
            # damage decal or a brightly colored painted trunk.
            if (variant==3 or broken) and row>=2 and row<=6 and cos((u+v)*0.5+float(variant)*1.53)>0.70:
                tint = Color(1.0,0.92,0.77)
            _face(st,b0,c0,b1,n,tint)
            _face(st,b1,c0,c1,n,tint)
            if row==RINGS-1:
                _face(st,c0,Vector3(a1.x,a1.y-0.04,a1.z),c1,Vector3.UP,Color(0.94,0.84,0.68) if broken else tint)

static func _limb(st: SurfaceTool,a: Vector3,b: Vector3,r0: float,r1: float,distant: bool) -> void:
    var axis := (b-a).normalized()
    var side := axis.cross(Vector3.UP).normalized()
    if side.length_squared()<0.01:
        side = Vector3.RIGHT
    var up := axis.cross(side).normalized()
    var sides := 5 if distant else 8
    for i in range(sides):
        var u := TAU*float(i)/float(sides)
        var v := TAU*float(i+1)/float(sides)
        var n := side*cos(u)+up*sin(u)
        var m := side*cos(v)+up*sin(v)
        var p := a+n*r0
        var q := a+m*r0
        var r := b+n*r1
        var s := b+m*r1
        _face(st,p,r,q,(n+m).normalized())
        _face(st,q,r,s,(n+m).normalized())
        _face(st,r,b,s,axis,Color(0.94,0.84,0.68))

static func append_broken_limb(st: SurfaceTool,start: Vector3,end: Vector3,radius: float,distant: bool) -> void:
    var elbow := start.lerp(end,0.27)+Vector3.UP*0.06
    var tip := start.lerp(end,0.52)-Vector3.UP*0.09
    _limb(st,start,elbow,radius,radius*0.65,distant)
    _limb(st,elbow,tip,radius*0.65,radius*0.22,distant)

static func snag(variant: int,distant: bool=false) -> ArrayMesh:
    variant = posmod(variant,4)
    var key := "%d:%s" % [variant,distant]
    if snag_cache.has(key):
        return snag_cache[key] as ArrayMesh
    var wood := SurfaceTool.new()
    wood.begin(Mesh.PRIMITIVE_TRIANGLES)
    wood.set_material(BARK)
    append_trunk(wood,"broadleaf",variant,distant,true)
    for i in range(9):
        var t := float(i)/8.0
        var y := lerpf(2.1,5.7,t)
        var a := center_at("broadleaf",variant,y)
        var angle := float(i)*2.399963+float(variant)*0.72
        var reach := lerpf(1.65,0.38,t)*(0.8+0.2*sin(float(i)+variant))
        var radial := Vector3(cos(angle),0,sin(angle))
        var b := a+radial*reach*0.54+Vector3.UP*0.28
        var c := a+radial*reach+Vector3.UP*0.52
        _limb(wood,a,b,lerpf(0.10,0.04,t),0.04,distant)
        _limb(wood,b,c,0.04,0.012,distant)
        if i%3==0:
            _limb(wood,b,b+radial.rotated(Vector3.UP,0.62)*0.32+Vector3.UP*0.27,0.028,0.006,distant)
    wood.index()
    var mesh := wood.commit()
    snag_cache[key] = mesh
    return mesh
