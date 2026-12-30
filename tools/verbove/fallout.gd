extends RefCounted
## Ground scraps are a single non-interactive mesh per building or verge.
## Split the large pieces on a fold so they catch a little raking light.
var mesh:=SurfaceTool.new()
var rng:=RandomNumberGenerator.new()
var count:=0
var total:=0
var paper_total:=0
var material:=StandardMaterial3D.new()
var colors:=[Color("675f49"),Color("9c8465"),Color("746445"),Color("81714f"),
    Color("4a4c34"),Color("878371"),Color("696555"),Color("544d3e")]
var grade: Callable
var base:=Transform3D.IDENTITY

func _init() -> void:
    rng.seed=2091980
    material.vertex_color_use_as_albedo=true
    material.vertex_color_is_srgb=true
    material.cull_mode=BaseMaterial3D.CULL_DISABLED
    material.roughness=.981
    material.metallic_specular=.113
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    mesh.set_material(material)

func rand(a: float,b: float) -> float: return rng.randf_range(a,b)

func _v(point: Vector3,shade: Color) -> void:
    mesh.set_normal(Vector3.UP)
    mesh.set_color(shade)
    mesh.add_vertex(point)

func _fan(pos: Vector3,rot: float,w: float,d: float,rise: float,color: Color,amount: int) -> void:
    var axis:=Basis(Vector3.UP,rot)
    var mid:=pos+Vector3.UP*rise
    var ring:=PackedVector3Array()
    for j in amount:
        var a:=TAU*j/amount
        var p:=pos+axis*Vector3(cos(a)*w*rand(.764,1.223),rand(0.,rise*.525),sin(a)*d*rand(.59,1.17))
        if grade.is_valid():
            var world:=base*p
            p.y=grade.call(world.x,world.z)-base.origin.y+rand(.004,.009)
        ring.append(p)
    for j in amount:
        var tone:=color.darkened(rand(.01,.231))
        _v(mid,color)
        _v(ring[j],tone)
        _v(ring[(j+1)%amount],tone)
    count+=1
    total+=1

func pieces(pos: Vector3,rad: float,amount: int,exposed: bool) -> void:
    for j in amount:
        var point:=Vector2.from_angle(rand(-PI,PI))*rand(.016,rad)
        var p:=pos+Vector3(point.x,rand(.003,.01),point.y)
        if grade.is_valid():
            var world:=base*p
            p.y=grade.call(world.x,world.z)-base.origin.y+.006
        var tint: Color=colors[rng.randi_range(0,colors.size()-1)]
        var w:=rand(.019,.093)
        var d:=rand(.011,.043)
        var h:=rand(.007,.021)
        if exposed and j%4==0:
            tint=Color("545332").lerp(Color("a0864e"),rand(.18,.8))
            w*=1.44
        elif j%6==0:
            tint=Color("b8b4a0").darkened(rand(.051,.25))
            d*=1.87
            h*=1.39
        elif j%7==0:
            w*=1.89
            d*=.4
        _fan(p,rand(0.,TAU),w,d,h,tint,5 if j%3==0 else 4)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
    for p: Vector3 in [a,b,c,c,d,a]:
        if grade.is_valid():
            var q:=base*p
            p.y+=grade.call(q.x,q.z)-base.origin.y
        _v(p,tint)

func page(p: Vector3,yaw: float,size:=1.,printed:=true) -> void:
    var tint:=Color("cfc29c").darkened(rand(.028,.346))
    var frame:=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),p)
    var r:=rand(.113,.174)
    var w:=rand(.076,.124)
    var corner:=rand(.008,.033)
    var a:=frame*Vector3(-w,.002,-r)
    var b:=frame*Vector3(w,.006,-r)
    var c:=frame*Vector3(w,.006,.44*r)
    var d:=frame*Vector3(-w,.003,.44*r)
    _quad(a,b,c,d,tint)
    _quad(d,c,frame*Vector3(w,corner,r),frame*Vector3(-w,corner*.67,r),tint.darkened(.112))
    if printed:
        for j in 8:
            var start:=-w*.858
            var end:=w*rand(.36,.934)
            var top:=(-.83+j*.146)*r
            var extent:=.011 if j==0 else .003
            var ink:=Color("514639") if j!=0 else Color("744737")
            _quad(frame*Vector3(start,.008,top),frame*Vector3(end,.009,top),
                frame*Vector3(end,.009,top+extent),frame*Vector3(start,.008,top+extent),ink)
    count+=1
    total+=1
    paper_total+=1

func flush(parent: Node3D,reach:=24.) -> void:
    if count==0: return
    var leaves:=MeshInstance3D.new()
    leaves.name="Drift"
    mesh.index()
    leaves.mesh=mesh.commit()
    leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    leaves.visibility_range_end=reach
    leaves.visibility_range_end_margin=3.61
    parent.add_child(leaves,true)
    count=0
    mesh=SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    mesh.set_material(material)
