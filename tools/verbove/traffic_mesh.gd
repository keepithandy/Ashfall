extends RefCounted
## Offline mesh builder. Each furnished site has a single opaque mesh plus simple
## static shapes. No labels, callbacks or extra light controllers run in play.
const WHITE := Color("e8e3cf")
const RED := Color("b23d30")
const YELLOW := Color("e1b542")
const BLUE := Color("24568a")
const INK := Color("202824")
const DARK := Color("36403d")
const ZINC := Color("858982")
const BACK := Color("686f68")
const POST := Color("aaa998")
const ENAMEL := Color("244a60")
const RUBBER := Color("393733")
const OXIDE := Color("89513b")
const TIMBER := Color("957552")

var library: Dictionary
var st := SurfaceTool.new()
var frame := Transform3D.IDENTITY
var body: StaticBody3D
var sources := PackedStringArray()
var surface: Callable
var footing := Transform3D.IDENTITY

func _init(shared: Dictionary) -> void:
    library=shared
    st.begin(Mesh.PRIMITIVE_TRIANGLES)

func solid(at: Vector3, size: Vector3) -> void:
    if not body:
        body=StaticBody3D.new()
        body.name="Structure"
        body.collision_mask=0
    var node:=CollisionShape3D.new()
    node.name="Solid"
    node.shape=BoxShape3D.new()
    node.shape.size=size
    node.transform=frame*Transform3D(Basis.IDENTITY,at)
    body.add_child(node,true)

func _v(p:Vector3,n:Vector3,c:Color) -> void:
    var q:=frame*p
    if surface.is_valid():
        var wp:=footing*q
        q.y+=float(surface.call(wp.x,wp.z))-footing.origin.y
    st.set_normal((frame.basis*n).normalized())
    st.set_color(c)
    st.add_vertex(q)

func _triangle(a:Vector3,b:Vector3,c:Vector3,normal:Vector3,tint:Color) -> void:
    _v(a,normal,tint)
    _v(b,normal,tint)
    _v(c,normal,tint)

func _vertex(p:Vector2,z:float) -> Vector3:
    return Vector3(p.x,p.y,z)

func polygon(points:PackedVector2Array, z:float, color:Color, thickness:=0.) -> void:
    var order:=Geometry2D.triangulate_polygon(points)
    assert(not order.is_empty())
    for i in range(0,order.size(),3):
        var a:=points[order[i]]
        var b:=points[order[i+1]]
        var c:=points[order[i+2]]
        _triangle(_vertex(a,z),_vertex(c,z),_vertex(b,z),Vector3.BACK,color)
        if thickness>0.:
            _triangle(_vertex(a,z-thickness),_vertex(b,z-thickness),_vertex(c,z-thickness),Vector3.FORWARD,BACK)
    if thickness<=0.:return
    if Geometry2D.is_polygon_clockwise(points):points.reverse()
    for i in points.size():
        var a:=points[i-1]
        var b:=points[i]
        var n:=_vertex((b-a).orthogonal().normalized(),0.)
        var p:=_vertex(a,z)
        var q:=_vertex(b,z)
        var u:=_vertex(a,z-thickness)
        var v:=_vertex(b,z-thickness)
        _triangle(u,p,v,n,ZINC)
        _triangle(p,q,v,n,ZINC)

func rect(x:float,y:float,w:float,h:float,z:float,c:Color,thickness:=0.,angle:=0.,radius:=0.) -> void:
    var pts:=PackedVector2Array()
    for i in 4:
        var centre:=Vector2((w*.5-radius)*(1 if i in [0,3] else -1),(h*.5-radius)*(1 if i<2 else -1))
        for j in (4 if radius>0. else 1):
            var v:=centre+Vector2.from_angle((i+j/3.)*PI*.5)*radius
            pts.append(Vector2(x,y)+v.rotated(angle))
    polygon(pts,z,c,thickness)

func disc(x:float,y:float,r:float,z:float,c:Color,sides:=24,phase:=0.,depth:=0.) -> void:
    var pts:=PackedVector2Array()
    for i in sides:
        pts.append(Vector2(x,y)+Vector2.from_angle(phase+TAU*i/sides)*r)
    polygon(pts,z,c,depth)

func line(a:Vector2,b:Vector2,w:float,z:float,c:Color) -> void:
    var middle:=(a+b)*.5
    rect(middle.x,middle.y,a.distance_to(b)+w*.25,w,z,c,0.,(b-a).angle())

func _mesh(mesh:Mesh,t:Transform3D,color:Color,kind:="",part:="",variant:=0.) -> void:
    var arrays:=mesh.surface_get_arrays(0)
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
    var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
    var normal_basis:=t.basis.inverse().transposed()
    for i in range(0,vertices.size() if indices.is_empty() else indices.size(),3):
        var index:=i if indices.is_empty() else indices[i]
        var sample:=t*vertices[index]
        var coat:=color
        var blade:=0
        match kind:
            "stop_sign":
                if part=="Trim" and sample.z>.045: coat=RED
            "traffic_light":
                if part=="Mirror":
                    coat=Color("69241e") if sample.y>3.1 else (Color("735024") if sample.y>2.75 else Color("21493c"))
                elif part=="Trim" and sample.z>.2:coat=INK
            "street_name_sign":
                if sample.y>2.14 and sample.y<2.60:
                    blade=1 if sample.y<2.37 else 2
                else:coat=POST
        # For name blades the second triangle faces out on the far side of the pipe.
        for j in (6 if blade>0 else 3):
            var k:=i+j%3 if indices.is_empty() else indices[i+j%3]
            var p:=t*vertices[k]
            var n:=(normal_basis*normals[k]).normalized()
            if blade==1:
                p.x*=1.35
            elif blade==2:
                p.z*=1.35
                p=p.rotated(Vector3.UP,variant)
                n=n.rotated(Vector3.UP,variant)
            if j>=3:
                p=Vector3(-p.x,p.y,-p.z)
                n=Vector3(-n.x,n.y,-n.z)
            _v(p,n,coat)

func box(at:Vector3,size:Vector3,c:Color) -> void:
    var mesh:=BoxMesh.new()
    mesh.size=size
    _mesh(mesh,Transform3D(Basis.IDENTITY,at),c)

func sleeve(x:float,base:float,top:float,r:float,c:Color) -> void:
    var m:=CylinderMesh.new()
    m.radial_segments=32 if r>.14 else 10
    m.rings=1
    m.height=top-base
    m.top_radius=r
    m.bottom_radius=r
    _mesh(m,Transform3D(Basis.IDENTITY,Vector3(x,(top+base)*.5,0)),c)

func pole(x:float,top:float,r:float=.038) -> void:
    for row in [[-.4,.05,r+.033,BACK],[.05,.62,r+.002,DARK],[.62,top,r,POST]]:
        sleeve(x,row[0],row[1],row[2],row[3])
    solid(Vector3(x,top*.5,0),Vector3(2.*r+.022,top,2.*r+.022))

func text(s:String,x:float,y:float,z:float,width:float,height:float,c:Color) -> void:
    # Bake the glyph outlines into the sign to avoid floating UI, missing fonts
    # in exports and a separate draw for each label.
    var key:="words/"+s
    if not library.has(key):
        var mesh:=TextMesh.new()
        mesh.text=s
        mesh.font=ThemeDB.fallback_font
        mesh.font_size=84
        mesh.pixel_size=.01
        mesh.curve_step=2.
        mesh.depth=0.
        library[key]=mesh
    var mesh:TextMesh=library[key]
    var bounds:=mesh.get_aabb()
    var scale:=Vector3(minf(width/bounds.size.x,1.22*height/bounds.size.y),height/bounds.size.y,1.)
    _mesh(mesh,Transform3D(Basis.from_scale(scale),Vector3(x,y,z)-bounds.get_center()*scale),c)

func prop(id:String,colors:Dictionary,collision:=true,variant:=0.) -> void:
    if not library.has(id):library[id]=load("res://scenes/props/"+id+".tscn")
    var prefab:PackedScene=library[id]
    var source:=prefab.instantiate()
    sources.append(id)
    for child in source.get_children():
        if child is MeshInstance3D:
            var part:=str(child.name)
            var c:Color=colors.get(part,colors.get("*",ZINC))
            _mesh(child.mesh,child.transform,c,id,part,variant)
        elif collision and child is CollisionShape3D:
            if not body:
                body=StaticBody3D.new()
                body.name="Structure"
                body.collision_mask=0
            var shape:=CollisionShape3D.new()
            shape.shape=child.shape.duplicate()
            shape.transform=frame*child.transform
            body.add_child(shape,true)
    source.free()

func finish(site:Node3D,reach:=126.) -> void:
    st.index()
    var mesh:=st.commit()
    if not library.has("finish"):
        var material:=ShaderMaterial.new()
        material.shader=preload("res://assets/shaders/verbove/road_enamel.gdshader")
        library.finish=material
    mesh.surface_set_material(0,library.finish)
    var visual:=MeshInstance3D.new()
    visual.name="Metalwork"
    visual.mesh=mesh
    visual.visibility_range_end=reach
    visual.visibility_range_end_margin=8.
    site.add_child(visual)
    if body:site.add_child(body)
    if not sources.is_empty():site.set_meta("studio",sources)
