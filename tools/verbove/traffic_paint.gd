extends RefCounted
## Author road paint on the matching physical surface, including bridge decks.
## One draw per occupied 64 m cell. All markings stay collision-free.
const Survey=preload("res://tools/verbove/traffic_survey.gd")
const WHITE:=Color("bfbba8")
const OCHRE:=Color("ce9f37")
var route:Survey
var tiles:Dictionary={}
var markings:Array[Dictionary]=[]
var breaks:Dictionary={}
var solids:Dictionary={}

func _init(survey:Survey) -> void:
    route=survey
    for id in Survey.PAVED:
        breaks[id]=[]
        solids[id]=[]
        for s in route.junctions[id]:gap(id,s,5.8)
    # Two terminating arms meet the trunk. The trunk itself has no endpoint
    # at either T, so these gaps are absent from the side-road mouth list.
    gap("DairyRoad",route.length_of("DairyRoad"),5.65)
    gap("QuarryRoad",0.,5.65)

func gap(id:String,s:float,r:float) -> void:
    breaks[id].append(Vector2(s-r,s+r))

func solid(id:String,s:float,r:float) -> void:
    solids[id].append(Vector2(s-r,s+r))

func _point(st:SurfaceTool,point:Vector2,u:float) -> void:
    st.set_normal(Vector3.UP)
    st.set_uv(Vector2(u,0))
    st.add_vertex(route.land.here(point,.009))

func _stripe(a:Vector2,b:Vector2,w:float,c:=WHITE) -> void:
    var key:=Vector2i(((a+b)/128.).floor())
    if not tiles.has(key):
        var tool:=SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        tiles[key]=tool
    var st:SurfaceTool=tiles[key]
    st.set_color(c)
    var right:=-a.direction_to(b).orthogonal()*w
    var n:=maxi(1,ceili(a.distance_to(b)/.295))
    var lanes:=maxi(1,ceili(w/.24))
    for j in lanes:
        var u:=float(j)/lanes
        var v:=float(j+1)/lanes
        var p:=a+right*(u-.5)
        var q:=a+right*(v-.5)
        for i in n:
            var at:=a.lerp(b,float(i+1)/n)
            var r:=at+right*(u-.5)
            var t:=at+right*(v-.5)
            _point(st,p,u)
            _point(st,r,u)
            _point(st,q,v)
            _point(st,q,v)
            _point(st,r,u)
            _point(st,t,v)
            p=r
            q=t

func halt(id:String,s:float,travel:float) -> void:
    _stripe(route.offset(id,s,travel*.083),route.offset(id,s,travel*(route.half(id)-.14)),.398)
    markings.append({"type":"halt","road":id,"at":s,"dir":travel})

func crossing(id:String,s:float) -> void:
    gap(id,s,2.52)
    var t:=route.tangent(id,s)
    var width:=route.half(id)
    var count:=floori(width*2.)
    for i in count:
        var p:=route.offset(id,s,i-(count-1.)*.5)
        _stripe(p-t*2.,p+t*2.,.412)
    markings.append({"type":"crossing","road":id,"at":s})

func boarding(id:String,s:float) -> void:
    # Westbound boarding zone on the shelter side. Only 1.17 uses yellow.
    var last:Vector2
    for i in 11:
        var p:=route.offset(id,s+(i-5)*1.42,-route.half(id)+(.23 if i%2==0 else 1.23))
        if i>0:_stripe(last,p,.107,OCHRE)
        last=p
    markings.append({"type":"boarding","road":id,"at":s})

func _line(id:String,a:float,b:float) -> void:
    # Clip each dash or solid segment back from the junctions.
    for cut:Vector2 in breaks[id]:
        if cut.y<a or cut.x>b:continue
        if cut.x>a and cut.y<b:
            _line(id,a,cut.x-.001)
            a=cut.y
        elif cut.x<=a:a=maxf(a,cut.y)
        else:b=minf(b,cut.x)
    if b-a<.27:return
    var count:=ceili((b-a)/1.35)
    var last:=route.pos(id,a)
    for i in count:
        var p:=route.pos(id,lerpf(a,b,float(i+1)/count))
        _stripe(last,p,.102)
        last=p

func _centre(id:String) -> void:
    var s:=.0
    var end:=route.length_of(id)
    while s<end:
        var dense:=route.pos(id,s).distance_to(Vector2(66,29))<172.
        var unit:=1.5 if dense else 3.
        var run:=false
        var approaching:=false
        for span:Vector2 in solids[id]:
            if span.x<=s and s<span.y:
                _line(id,s,span.y)
                s=span.y
                run=true
                break
            if s<span.x and s+4.*unit>=span.x:
                _line(id,s,span.x)
                s=span.x
                run=true
                break
            if absf(s-span.x)<27. or absf(s-span.y)<27.:approaching=true
        if run:continue
        _line(id,s,minf(s+(3. if approaching else 1.)*unit,end))
        s+=4.*unit

func finish(parent:Node3D) -> void:
    for id in Survey.PAVED:_centre(id)
    var root:=Node3D.new()
    root.name="RoadPaint"
    root.set_meta("markings",markings)
    parent.add_child(root)
    var coat:=ShaderMaterial.new()
    coat.shader=preload("res://assets/shaders/verbove/road_paint.gdshader")
    for key:Vector2i in tiles:
        var st:SurfaceTool=tiles[key]
        st.index()
        var node:=MeshInstance3D.new()
        node.name="Cell_%d_%d"%[key.x,key.y]
        node.mesh=st.commit()
        node.material_override=coat
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.visibility_range_end=128.
        node.visibility_range_end_margin=10.
        root.add_child(node)
