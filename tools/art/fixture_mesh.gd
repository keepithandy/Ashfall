extends RefCounted
## Small offline mesh builder for hard-surface props. Coordinates in metres.
## Each finish uses one indexed surface. Vertex RGB carries the paint and
## crevice shading, and alpha controls the polish of the fittings.
var st := SurfaceTool.new()
var count := 0

func _init() -> void:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _point(v: Vector3, n: Vector3, c: Color) -> void:
    st.set_color(c)
    st.set_normal(n)
    st.add_vertex(v)

func _tri(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,paint: Color) -> void:
    var face := (b-a).cross(c-a)
    if face.length_squared()<1e-19:
        return
    count += 1
    _point(a,na,paint)
    if face.dot(na+nb+nc)<0.0:
        _point(b,nb,paint)
        _point(c,nc,paint)
    else:
        _point(c,nc,paint)
        _point(b,nb,paint)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,paint: Color) -> void:
    _tri(a,b,c,n,n,n,paint)
    _tri(a,c,d,n,n,n,paint)

# Flat faces, with chamfered edges kept distinct from the face normals.
func block(at: Vector3,size: Vector3,paint: Color,bevel:=0.0) -> void:
    var h := size*0.5
    var r := minf(bevel,h[h.min_axis_index()]*0.88)
    var inner := h-Vector3.ONE*r
    for k in 3:
        var u := (k+1)%3
        var v := (k+2)%3
        for s: float in [-1.0,1.0]:
            var a := Vector3.ZERO
            a[k] = h[k]*s
            var x := Vector3.ZERO
            var y := Vector3.ZERO
            x[u] = inner[u]
            y[v] = inner[v]
            quad(at+a-x-y,at+a+x-y,at+a+x+y,at+a-x+y,a.normalized(),paint)
            if r<=0.0:
                continue
            for t: float in [-1.0,1.0]:
                var b := at+a+x*t
                var edge := Vector3.ZERO
                edge[k] = -s*r
                edge[u] = t*r
                quad(b-y,b+y,b+y+edge,b-y+edge,(a.normalized()+x.normalized()*t).normalized(),paint)
    if r<=0.0:
        return
    for i in 8:
        var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        var p := at+inner*n
        var normal := n.normalized()
        _tri(p+Vector3.RIGHT*r*n.x,p+Vector3.UP*r*n.y,p+Vector3.BACK*r*n.z,normal,normal,normal,paint)

func tube(a: Vector3,b: Vector3,radius: float,paint: Color,sides:=12,end_radius:=-1.0,flat:=false) -> void:
    var axis := a.direction_to(b)
    var u := axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()
    var v := axis.cross(u)
    var r2 := radius if end_radius<0 else end_radius
    var slope := (radius-r2)/a.distance_to(b)
    for j in sides:
        var t := TAU*j/sides
        var s := TAU*(j+1)/sides
        var d := u*cos(t)+v*sin(t)
        var e := u*cos(s)+v*sin(s)
        var pa := a+radius*d
        var pb := a+radius*e
        var pc := b+r2*e
        var pd := b+r2*d
        var n := (d+axis*slope).normalized()
        var m := (e+axis*slope).normalized()
        if flat:
            n = (n+m).normalized()
            m = n
        _tri(pa,pb,pc,n,m,m,paint)
        _tri(pa,pc,pd,n,m,n,paint)
        _tri(a,pa,pb,-axis,-axis,-axis,paint)
        _tri(b,pc,pd,axis,axis,axis,paint)

# Sweep a succession of rings. Each row specifies height, lateral radius,
# depth radius, optional depth offset, and optional superellipse exponent.
# Rows go up the outside and back down through an open bowl.
func turn(at: Vector3,rows: Array,paint: Color,steps:=20) -> void:
    var previous := PackedVector3Array()
    for row: Array in rows:
        var ring := PackedVector3Array()
        var power: float = row[4] if row.size()>4 else 1.0
        var offset: float = row[3] if row.size()>3 else 0.0
        for j in steps:
            var t := TAU*j/steps
            var x := signf(cos(t))*pow(absf(cos(t)),power)
            var z := signf(sin(t))*pow(absf(sin(t)),power)
            ring.append(at+Vector3(x*float(row[1]),row[0],z*float(row[2])+offset))
        if not previous.is_empty():
            for j in steps:
                var k := (j+1)%steps
                var n := ((previous[j]-ring[j]).cross((previous[k]-previous[j])+(ring[k]-ring[j]))).normalized()
                # The sides of flutes and undersides receive less indirect light.
                var occlusion := 0.18*absf(n.x)+0.19*maxf(n.y,0.0)
                quad(previous[j],previous[k],ring[k],ring[j],-n,paint.darkened(occlusion))
        previous = ring

func save(stem: String) -> void:
    st.index()
    var mesh := st.commit()
    mesh.resource_name = stem.capitalize()
    var path := "res://assets/models/fixtures/"+stem+".res"
    var err := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
    if err!=OK:
        push_error("Cannot save "+path)
    print(stem,"  triangles=",count,"  vertices=",mesh.surface_get_array_len(0))
