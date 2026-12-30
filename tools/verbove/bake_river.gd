extends SceneTree
const Kit=preload("res://tools/verbove/joinery.gd")
const Land=preload("res://scripts/verbove/land.gd")
const Roads=Land.Roads
const WATER=preload("res://assets/shaders/verbove_river.gdshader")
const FILE:="res://scenes/levels/verbove_water.scn"
var field:=Land.new()
var river:=Node3D.new()
var palette:=Kit.palette()

func _initialize() -> void:
    river.name="River"
    var material:=ShaderMaterial.new()
    material.shader=WATER
    for start in range(-1050,1050,100):
        ribbon(start,material)
    for name: String in Land.Plan.BRIDGES:
        bridge(name,Land.Plan.BRIDGES[name])
    for piece: Node in river.find_children("*","",true,false):
        piece.owner=river
    var scene:=PackedScene.new()
    var ok:=scene.pack(river)==OK and ResourceSaver.save(scene,FILE,ResourceSaver.FLAG_COMPRESS)==OK
    print("RIVER 1.5 km, six physical crossings ",ok)
    river.free()
    quit(0 if ok else 1)

func ribbon(start: int,mat: ShaderMaterial) -> void:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mat)
    for j in 101:
        var z:=float(start+j)
        var cx:=field.creek_x(clampf(z,-750.,750.))
        var level:=field.creek_water_y(z)
        var shade:=1.
        for row: Dictionary in Land.Plan.BRIDGES.values():
            shade=minf(shade,.37+smoothstep(row.width*.43,row.width*.61+.78,absf(z-row.at.y))*.63)
        for i in 21:
            var x:=cx+(i-10)*1.09
            var depth:=level-field.ground(x,z)-Land.fringe(Vector2(x,z))
            var dapple:=.83+.13*sin(z*.21+x*.14)+.04*sin(z*.63)
            st.set_color(Color(clampf(depth,0.,1.),.5,shade*dapple))
            st.set_uv(Vector2(x,z))
            st.set_normal(Vector3.UP)
            st.add_vertex(Vector3(x,level,z))
            if i>0 and j>0:
                var q:=j*21+i
                for n: int in [q-22,q-21,q-1,q,q-1,q-21]: st.add_index(n)
    st.generate_tangents()
    var m:=MeshInstance3D.new()
    m.mesh=st.commit()
    m.name="Reach%04d"%(start+750)
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    river.add_child(m)

func bridge(label: String,data: Dictionary) -> void:
    var root:=Node3D.new()
    root.name=label
    root.position=Vector3(data.at.x,data.deck,data.at.y)
    root.set_meta("deck_size",Vector2(data.span,data.width))
    river.add_child(root)
    var k:=Kit.new(root,palette)
    k.weathered=false
    var paved:bool=data.kind==0
    var l:float=data.span*.5
    var w:float=data.width*.5
    k.solid("Deck",Vector3(0,-.155,0),Vector3(l*2+.11,.31,w*2.))
    if paved:
        k.box("block",Vector3(0,-.417,0),Vector3(data.span,.643,data.width))
        k.box("tar",Vector3(0,-.054,0),Vector3(data.span+.08,.108,data.width-.14))
        for s: float in [-1.,1.]:
            k.box("ash",Vector3(0,.023,s*(w-.339)),Vector3(data.span,.174,.67))
            k.box("oil",Vector3(s*(l-.086),.002,0),Vector3(.088,.013,data.width-.4))
    else:
        var n:=ceili(data.span/.243)
        var size:float=data.span/float(n)
        for i in n:
            k.wash(.62,1.)
            k.box("wood" if i%7 else "oak",Vector3(-l+(i+.5)*size,k.rand(-.081,-.071),.02*sin(float(i))),Vector3(size-.012,.146,data.width+.033),Vector3(0,k.rand(-.003,.003),0))
        k.wash()
        for lane: float in [-.81,0.,.81]:
            k.box("walnut",Vector3(0,-.27,lane*w),Vector3(l*2,.231,.264))
        for lane: float in [-1.,1.]:
            if data.kind==1:
                k.box("oak",Vector3(0,.017,lane*.806),Vector3(data.span,.035,.47))
    for s: float in [-1.,1.]:
        for side: float in [-1.,1.]:
            var p:=Vector3(s*(l*.433),-1.87,side*w*.69)
            if paved:
                k.box("grit",p,Vector3(.803,3.009,.804))
                k.solid("Pier",p,Vector3(.804,3.,.802))
                k.box("ash",p+Vector3.UP*1.046,Vector3(1.05,.458,1.052))
            else:
                k.cylinder("walnut",p,.194,3.311)
                k.solid("Pile",p,Vector3(.341,3.32,.341))
                k.beam("wood",p+Vector3(0,-.233,0),p+Vector3(0,1.59,-side*w*1.36),.128,.167)
        k.box("grit" if paved else "oak",Vector3(s*l*.433,-.51,0),Vector3(.58,.312,w*1.93))
        k.box("block" if paved else "walnut",Vector3(s*(l-1.02),-.825,0),Vector3(1.914,1.49,w*2+.34))
        var n:=ceili(l*2./(2.34 if paved else 1.95))
        var z:=s*(w-.102)
        for j in n+1:
            var x:=lerpf(-l+.088,l-.088,j/float(n))
            var post:=Vector3(x,.466,z)
            k.box("oil" if paved else "wood",post,Vector3(.145,1.369,.139))
            if paved and (j==0 or j==n):
                for q in 5:
                    k.box("washed" if q%2 else "black",Vector3(x,.134+q*.232,z),Vector3(.252,.229,.259))
            if j==n: continue
            var x2:=lerpf(-l+.088,l-.088,(j+1.)/n)
            for h: float in [.485,1.084]:
                k.beam("rust" if paved else "wood",Vector3(x,h,z),Vector3(x2,h,z),.076,.115)
            if paved:
                for c in range(1,6):
                    var at:=lerpf(x,x2,c/6.)
                    k.rod("oil",Vector3(at,.201,z),Vector3(at,1.07,z),.019,5)
            elif j%3:
                k.beam("walnut",Vector3(x,.185,z+s*.056),Vector3(x2,1.032,z+s*.056),.06,.074)
        k.solid("Railing",Vector3(0,.551,z),Vector3(l*2.,1.144,.154))
    k.batch("Causeway",403.)
