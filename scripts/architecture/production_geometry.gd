extends RefCounted
## Reusable metre-scale geometry. These helpers never create collision.
static var bevel_cache: Dictionary = {}

static func bevelled_box(size: Vector3,radius: float=0.004) -> ArrayMesh:
    var r := minf(radius,minf(size.x,minf(size.y,size.z))*0.24)
    var key := str(size)+":"+str(r)
    if bevel_cache.has(key):
        return bevel_cache[key] as ArrayMesh
    var half := size*0.5
    var core := half-Vector3.ONE*r
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
        var n: Vector3 = axis
        var u := Vector3.RIGHT if absf(n.x)<0.5 else Vector3.BACK
        var v := n.cross(u)
        var hu := u.abs().dot(half)
        var hv := v.abs().dot(half)
        var face := n*n.abs().dot(half)
        var us := [-hu,-hu+r*0.293,-hu+r,hu-r,hu-r*0.293,hu]
        var vs := [-hv,-hv+r*0.293,-hv+r,hv-r,hv-r*0.293,hv]
        for row in range(5):
            for col in range(5):
                for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
                    var s: float = us[col+corner.x]
                    var t: float = vs[row+corner.y]
                    var p := face+u*s+v*t
                    var center := p.clamp(-core,core)
                    var normal := (p-center).normalized()
                    st.set_normal(normal)
                    st.set_uv(Vector2(s+hu,t+hv))
                    st.add_vertex(center+normal*r)
    st.generate_tangents()
    var mesh := st.commit()
    bevel_cache[key] = mesh
    return mesh

static func tube(points: Array[Vector3],radius: float,sides: int=12) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings: Array[PackedVector3Array] = []
    var normals: Array[PackedVector3Array] = []
    var lengths: Array[float] = []
    var total := 0.0
    for i in range(points.size()):
        var direction := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
        var u := direction.cross(Vector3.UP)
        if u.length_squared()<0.01:
            u = direction.cross(Vector3.RIGHT)
        u = u.normalized()
        var v := direction.cross(u).normalized()
        var ring := PackedVector3Array()
        var ns := PackedVector3Array()
        for j in range(sides):
            var angle := TAU*float(j)/sides
            var n := u*cos(angle)+v*sin(angle)
            ring.append(points[i]+n*radius)
            ns.append(n)
        if i>0:
            total += points[i].distance_to(points[i-1])
        lengths.append(total)
        rings.append(ring)
        normals.append(ns)
    for i in range(points.size()-1):
        for j in range(sides):
            var k := (j+1)%sides
            for at in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,k),Vector2i(i,k),Vector2i(i+1,j),Vector2i(i+1,k)]:
                st.set_normal(normals[at.x][at.y])
                st.set_uv(Vector2(float(at.y)/sides,lengths[at.x]))
                st.add_vertex(rings[at.x][at.y])
    st.generate_tangents()
    return st.commit()

static func merge_direct(parent: Node3D,label: String="JoinedSurfaces") -> int:
    # Operable drawers/doors stay separate. Only immediate static visual
    # children are merged; physics bodies and original nodes remain intact.
    var by_material: Dictionary = {}
    var sources: Array[MeshInstance3D] = []
    for child in parent.get_children():
        var source := child as MeshInstance3D
        if source==null or not source.visible or source.mesh==null:
            continue
        sources.append(source)
        for surface in range(source.mesh.get_surface_count()):
            var material := source.get_active_material(surface)
            var key := material.get_instance_id() if material!=null else 0
            if not by_material.has(key):
                var st := SurfaceTool.new()
                st.begin(Mesh.PRIMITIVE_TRIANGLES)
                st.set_material(material)
                by_material[key] = st
            var tool: SurfaceTool = by_material[key]
            # append_from does not reconcile mixed indexed/non-indexed
            # surfaces. Expand each input first or the final index buffer
            # can silently omit generated handles, panels and bevels.
            var expanded := SurfaceTool.new()
            expanded.create_from(source.mesh,surface)
            expanded.deindex()
            tool.append_from(expanded.commit(),0,source.transform)
    for key in by_material:
        var visual := MeshInstance3D.new()
        visual.name = label+str(key)
        var tool: SurfaceTool = by_material[key]
        visual.mesh = tool.commit()
        parent.add_child(visual)
    for source in sources:
        source.hide()
    return sources.size()-by_material.size()

static func rainwater_channel(length: float,radius: float=0.085) -> ArrayMesh:
    var key := "gutter:"+str(length)+":"+str(radius)
    if bevel_cache.has(key):
        return bevel_cache[key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    const STEPS := 16
    for surface in range(2):
        var r := radius-float(surface)*0.005
        for i in range(STEPS):
            var corners: Array[Vector3] = []
            var ns: Array[Vector3] = []
            for at in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,1)]:
                var angle := PI*float(at.x)/STEPS
                var n := Vector3(cos(angle),-sin(angle),0)
                corners.append(n*r+Vector3.BACK*(float(at.y)-0.5)*length)
                ns.append(n*(1.0 if surface==0 else -1.0))
            var indices := [0,1,2,1,3,2]
            if (corners[1]-corners[0]).cross(corners[2]-corners[0]).dot(ns[0])>0.0:
                indices = [0,2,1,1,2,3]
            for j in indices:
                st.set_normal(ns[j])
                st.set_uv(Vector2(float(i)/STEPS,corners[j].z))
                st.add_vertex(corners[j])
    # Close the thin sheet at both ends. The open semicircular top remains
    # a trough; no box cap seals the channel or its visible concavity.
    for side in [-1.0,1.0]:
        for i in range(STEPS):
            var corners: Array[Vector3] = []
            for at in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,1)]:
                var angle := PI*float(at.x)/STEPS
                var r := radius-float(at.y)*0.005
                corners.append(Vector3(cos(angle)*r,-sin(angle)*r,float(side)*length*0.5))
            var normal := Vector3.BACK*float(side)
            var indices := [0,1,2,1,3,2]
            if (corners[1]-corners[0]).cross(corners[2]-corners[0]).dot(normal)>0.0:
                indices = [0,2,1,1,2,3]
            for j in indices:
                st.set_normal(normal)
                st.set_uv(Vector2(corners[j].x,corners[j].y))
                st.add_vertex(corners[j])
    st.generate_tangents()
    var mesh := st.commit()
    bevel_cache[key] = mesh
    return mesh
