extends RefCounted
## Original measured vehicle surfaces. Meshes only; no placement or collision.
static var cache: Dictionary = {}

static func _vertex(st: SurfaceTool,p: Vector3,n: Vector3) -> void:
    st.set_normal(n)
    st.set_uv(Vector2(p.x+p.z,p.y))
    st.add_vertex(p)

static func _quad(st: SurfaceTool,p: Array[Vector3],guide: Vector3,normals: Array[Vector3]=[]) -> void:
    var normal := (p[1]-p[0]).cross(p[2]-p[0]).normalized()
    if normal.dot(guide)<0:
        normal = -normal
    var indices := [0,1,2,1,3,2]
    if (p[1]-p[0]).cross(p[2]-p[0]).dot(normal)>0:
        indices = [0,2,1,1,2,3]
    for i in indices:
        _vertex(st,p[i],normal if normals.is_empty() else normals[i])

static func _curve(a: float,b: float,c: float,d: float,t: float) -> float:
    var value := 0.5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
    return clampf(value,minf(b,c),maxf(b,c))

static func rounded_shell(sections: Array) -> ArrayMesh:
    var key := "shell:"+str(sections)
    if cache.has(key):
        return cache[key]
    var sampled: Array = []
    for i in range(sections.size()-1):
        for j in range(4):
            var t := float(j)/4.0
            var section: Array[float] = [lerpf(sections[i][0],sections[i+1][0],t)]
            for k in range(1,5):
                section.append(_curve(sections[maxi(0,i-1)][k],sections[i][k],sections[i+1][k],sections[mini(sections.size()-1,i+2)][k],t))
            sampled.append(section)
    sampled.append(sections[-1])
    var rings: Array = []
    for section in sampled:
        var z: float = section[0]
        var w: float = section[1]
        var low: float = section[2]
        var high: float = section[3]
        var r := minf(float(section[4])*1.6,(high-low)*0.40)
        var ring: Array[Vector3] = []
        for corner in range(4):
            var angle := float(corner)*PI*0.5
            var center := Vector2(w-r,high-r) if corner==0 else (Vector2(-w+r,high-r) if corner==1 else (Vector2(-w+r,low+r) if corner==2 else Vector2(w-r,low+r)))
            for step in range(5):
                var theta := angle+PI*0.5*float(step)/4.0
                ring.append(Vector3(center.x+r*cos(theta),center.y+r*sin(theta),z))
        rings.append(ring)
    var normals: Array = []
    for i in range(rings.size()):
        var row: Array[Vector3] = []
        for j in range(20):
            var across: Vector3 = rings[i][(j+1)%20]-rings[i][(j+19)%20]
            var along: Vector3 = rings[mini(i+1,rings.size()-1)][j]-rings[maxi(0,i-1)][j]
            row.append(across.cross(along).normalized())
        normals.append(row)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(rings.size()-1):
        for j in range(20):
            var k := (j+1)%20
            _quad(st,[rings[i][j],rings[i+1][j],rings[i][k],rings[i+1][k]],normals[i][j],[normals[i][j],normals[i+1][j],normals[i][k],normals[i+1][k]])
    for end in [0,rings.size()-1]:
        var section: Array = sampled[end]
        var center := Vector3(0,(float(section[2])+float(section[3]))*0.5,section[0])
        var n := Vector3.FORWARD if end==0 else Vector3.BACK
        for j in range(20):
            var a: Vector3 = rings[end][j]
            var b: Vector3 = rings[end][(j+1)%20]
            if (a-center).cross(b-center).dot(n)>0:
                var swap := a
                a = b
                b = swap
            for p in [center,a,b]:
                _vertex(st,p,n)
    st.generate_tangents()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh

static func wheel_fender(radius: float,width: float,sweep: float) -> ArrayMesh:
    var key := "fender:"+str([radius,width,sweep])
    if cache.has(key):
        return cache[key]
    # The inner face clears the tyre. The ends of the cross-section turn
    # down to form the rolled edge of the pressed mudguard.
    var edge := width*0.5
    var section: Array[Vector2] = [Vector2(-edge,radius+0.006),
        Vector2(-edge+0.025,radius+0.028),Vector2(0,radius+0.047),
        Vector2(edge-0.025,radius+0.028),Vector2(edge,radius+0.006),
        Vector2(edge-0.008,radius),Vector2(edge-0.03,radius+0.014),
        Vector2(0,radius+0.029),Vector2(-edge+0.03,radius+0.014),Vector2(-edge+0.008,radius)]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(28):
        var a := lerpf(-sweep,sweep,float(i)/28.0)
        var b := lerpf(-sweep,sweep,float(i+1)/28.0)
        for j in range(section.size()):
            var p := section[j]
            var q := section[(j+1)%section.size()]
            var n := _radial(p.y-q.y,q.x-p.x,(a+b)*0.5).normalized()
            _quad(st,[_radial(p.x,p.y,a),_radial(q.x,q.y,a),
                _radial(p.x,p.y,b),_radial(q.x,q.y,b)],n)
    st.generate_tangents()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh

static func _radial(x: float,r: float,angle: float) -> Vector3:
    return Vector3(x,cos(angle)*r,sin(angle)*r)

static func _lathe(st: SurfaceTool,profile: Array[Vector2],steps: int=64) -> void:
    profile = profile.duplicate()
    var area := 0.0
    for i in range(profile.size()):
        area += profile[i].cross(profile[(i+1)%profile.size()])
    if area>0.0:
        profile.reverse()
    for i in range(profile.size()):
        var k := (i+1)%profile.size()
        var a := profile[i]
        var b := profile[k]
        var ta := profile[k]-profile[(i+profile.size()-1)%profile.size()]
        var tb := profile[(i+2)%profile.size()]-profile[i]
        var na := Vector2(-ta.y,ta.x).normalized()
        var nb := Vector2(-tb.y,tb.x).normalized()
        for j in range(steps):
            var theta := TAU*float(j)/steps
            var next := TAU*float(j+1)/steps
            var ns: Array[Vector3] = [_radial(na.x,na.y,theta),_radial(nb.x,nb.y,theta),_radial(na.x,na.y,next),_radial(nb.x,nb.y,next)]
            _quad(st,[_radial(a.x,a.y,theta),_radial(b.x,b.y,theta),_radial(a.x,a.y,next),_radial(b.x,b.y,next)],ns[0],ns)

static func _tread(st: SurfaceTool,radius: float,width: float,x0: float,x1: float,angle: float,half_angle: float,chevron: bool) -> void:
    var top: Array[Vector3] = []
    var bottom: Array[Vector3] = []
    for p in [Vector2(x0,-1),Vector2(x1,-1),Vector2(x0,1),Vector2(x1,1)]:
        var skew: float = (absf(p.x)/width-0.025)*0.30 if chevron else 0.0
        var theta: float = angle+p.y*half_angle+skew
        var r := radius*(1.0-0.12*pow(p.x/width,2))
        top.append(_radial(p.x,r,theta))
        bottom.append(_radial(p.x,radius*(0.92 if chevron else 0.965),theta))
    var radial := _radial(0,1,angle)
    var tangent := _radial(0,1,angle+PI*0.5)
    _quad(st,top,radial)
    _quad(st,[bottom[0],top[0],bottom[2],top[2]],Vector3.LEFT)
    _quad(st,[bottom[1],bottom[3],top[1],top[3]],Vector3.RIGHT)
    _quad(st,[bottom[0],bottom[1],top[0],top[1]],-tangent)
    _quad(st,[bottom[2],top[2],bottom[3],top[3]],tangent)

static func tyre(radius: float,width: float,tractor: bool=false) -> ArrayMesh:
    var key := "tyre:"+str(radius)+":"+str(width)+str(tractor)
    if cache.has(key):
        return cache[key]
    var crown := 0.94 if tractor else 0.986
    var profile: Array[Vector2] = []
    var bead := 0.51 if tractor else 0.57
    for p in [Vector2(-0.46,bead),Vector2(-0.50,0.73),Vector2(-0.45,0.93),Vector2(-0.35,0.980),Vector2(-0.18,1),Vector2(0.18,1),Vector2(0.35,0.980),Vector2(0.45,0.93),Vector2(0.50,0.73),Vector2(0.46,bead)]:
        profile.append(Vector2(p.x*width,p.y*radius*(crown if absf(p.x)<0.40 else 1.0)))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    _lathe(st,profile)
    var count := 24 if tractor else 48
    for i in range(count):
        var angle := TAU*float(i)/count
        if tractor:
            for side in [-1.0,1.0]:
                var a := width*0.025*float(side)
                var b := width*0.46*float(side)
                _tread(st,radius,width,minf(a,b),maxf(a,b),angle,0.035,true)
        else:
            for band in [-1,0,1]:
                var center := float(band)*width*0.24
                _tread(st,radius,width,center-width*0.10,center+width*0.10,angle+float(band%2)*0.035,TAU/96.0-0.006,false)
    st.generate_tangents()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh

static func _plate(st: SurfaceTool,r0: float,r1: float,x0: float,x1: float,start: float,finish: float,steps: int) -> void:
    for i in range(steps):
        var a := lerpf(start,finish,float(i)/steps)
        var b := lerpf(start,finish,float(i+1)/steps)
        _quad(st,[_radial(x0,r0,a),_radial(x1,r1,a),_radial(x0,r0,b),_radial(x1,r1,b)],Vector3.RIGHT)
    for angle in [start,finish]:
        var direction := _radial(0,1,angle+PI*0.5)*(1 if angle==finish else -1)
        _quad(st,[_radial(x0-0.012,r0,angle),_radial(x1-0.012,r1,angle),_radial(x0,r0,angle),_radial(x1,r1,angle)],direction)

static func steel_rim(radius: float,tractor: bool=false) -> ArrayMesh:
    var key := "rim:"+str(radius)+str(tractor)
    if cache.has(key):
        return cache[key]
    var r := radius*(0.52 if tractor else 0.56)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var lip: Array[Vector2] = [Vector2(-0.025,r*0.84),Vector2(-0.012,r*0.96),Vector2(0.007,r),Vector2(0.006,r*1.035),Vector2(-0.004,r*1.05),Vector2(-0.017,r),Vector2(-0.035,r*0.84)]
    _lathe(st,lip,64)
    _plate(st,0.001,r*0.64,-0.016,-0.030,0,TAU,64)
    for i in range(10):
        var angle := TAU*float(i)/10.0
        _plate(st,r*0.64,r*0.84,-0.030,-0.025,angle+0.075,angle+TAU/10.0-0.075,4)
    st.generate_tangents()
    var mesh := st.commit()
    cache[key] = mesh
    return mesh
