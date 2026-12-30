extends "res://tools/verbove/field_fittings.gd"

func build(spec:Dictionary) -> void:
    _building(spec)
    _yards()
    _collapse()
    _tangle()

func _building(spec:Dictionary) -> void:
    configure(spec)
    footings()
    batch("ThreshingFloor",405.)
    walls()
    doors()
    framing()
    if kind=="thatch":thatched_hip()
    else:sheet_roof()
    batch("StructureMesh",985. if big else 674.)
    # Fit one static shell collider to the actual framing, doors and roof.
    # Shots through missing boards and windows travel through those gaps.
    # Keep the floor and slope as simple boxes for the walking controller.
    var shell:=root.get_node("StructureMesh") as MeshInstance3D
    var part:=CollisionShape3D.new()
    var shape:=shell.mesh.create_trimesh_shape()
    shape.backface_collision=true
    part.shape=shape
    part.name="Shell"
    _solid_body.add_child(part)
    fittings()

# Independent map-only elements. Keep the barn's local origin and scene
# resources free of road coordinates, sloping terrain and fence collisions.
func surround(spec:Dictionary,yard_state:int) -> void:
    configure(spec)
    var base:=-.258
    for x in [-w,0.,w]:
        for z in [-d,0.,d]:base=minf(base,grade(x,z)-.127)
    if base<-.259:
        wash(.61,.71)
        var lip:=.269 if masonry else .047
        block("brick" if masonry else "grit",Vector3(0.,(base-.253)*.5,0.),Vector3(2*w+lip,-base-.253,2*d+lip))
    wash(.653,.748)
    _threshold(root.get_meta("floor_sound"))
    batch("GroundJoin",405.)
    rng.state=yard_state
    _yards()
    if masonry:
        _rubble(Vector3(w-1.815,0.,d+.417),1.77,68,false)
        batch("ExteriorRubble",58.)

func _open(p:Vector3,margin:float) -> bool:
    var q:=root.transform*p
    var pt:=Vector2(q.x,q.z)
    return Land.Roads.lot_at(pt,margin)<0 and not Land.Roads.reserved(pt,margin) and not Sites.reserved(pt,margin) and not Land.Roads.Fields.access_reserved(pt,margin)

func _fence(start:Vector2,dir:Vector2,runs:int,broken:int) -> void:
    if site.id in ["HighRidge","Bee"]:
        _wattle(start,dir,runs)
        return
    var last:=Vector3.ZERO
    var height:=0.
    for i in range(runs+1):
        var pt:=start+dir*i
        var foot:=Vector3(pt.x,grade(pt.x,pt.y),pt.y)
        if not _open(foot,.393) or (i>0 and not _open((last+foot)*.5,.453)):break
        var h:=rand(.945,1.359)
        if i==broken:h*=.466
        var end:=foot+Vector3(rand(-.168,.168),h,rand(-.113,.114))
        wash(.594,.974)
        beam("walnut",foot-Vector3.UP*.156,end,.137,.128)
        solid("FencePost",(foot+end)*.5,Vector3(.142,h,.135))
        if i>0:
            var a:=last-Vector3.UP*(height*.499)
            var b:=end-Vector3.UP*(h*.5)
            beam("wood",a,b,.066,.119)
            var rot:=atan2(-dir.y,dir.x)
            if i!=broken and i!=broken+1:
                beam("oak",last-Vector3.UP*.19,end-Vector3.UP*.17,.076,.114)
                if i%2==1:
                    beam("wood",a-Vector3.UP*.23,end-Vector3.UP*.172,.064,.094)
            elif i==broken:
                var drop:=last.lerp(end,.78)
                drop.y=grade(drop.x,drop.z)+.056
                beam("oak",last-Vector3.UP*.14,drop,.091,.068)
            var mid:=(a+b)*.5
            solid("Fence",mid,Vector3(a.distance_to(b),maxf(.467,(h+height)*.446),.119),Vector3(0.,rot,0.))
        last=end
        height=h
    wash()

func _yards() -> void:
    match site.id:
        "LongStubble":
            _fence(Vector2(-w-1.18,d-1.316),Vector2(-.447,2.111),5,3)
            _fence(Vector2(w+1.236,d-.206),Vector2(.351,1.889),3,1)
        "Barley":
            _fence(Vector2(w+1.129,d-1.198),Vector2(1.873,-.187),4,2)
        "SledWay":
            _fence(Vector2(w+1.063,d-.193),Vector2(-.066,1.781),4,3)
            _fence(Vector2(-w-1.12,d+.147),Vector2(-.382,1.514),3,2)
        "HighRidge":
            _fence(Vector2(-w+.173,d+2.216),Vector2(.234,1.91),4,3)
            _wattle(Vector2(w-.681,d+2.485),Vector2(-.138,2.14),2)
        "Bee":
            _fence(Vector2(-w-.883,d-.062),Vector2(-.167,1.72),3,2)
            for i in 2:
                var p:=Vector3(-w-.341+i*1.06,0.,d+4.112+i*.573)
                p.y=grade(p.x,p.z)
                if _open(p,.497):_hive(p,rand(.294,.566),"wood" if i else "teal")
        "Birch":
            _fence(Vector2(w+.815,d-1.39),Vector2(1.736,-.533),3,1)
    # Lean salvaged planks against a wall. The rest of the windfall stays
    # under the eaves and outside the approach from the nearest lane.
    var s:=1. if site.field%2 else -1.
    var u:=maxf(gate+.549,w-.872)
    if kind=="hay" or kind=="byre":s=1.
    if site.id=="Birch":s=1.
    if site.id not in ["Pear","Bee","Milk","Rye"]:
        for j in rng.randi_range(3,6):
            var p:=Vector3(s*(u+rand(-.326,.419)),0.,d+rand(.513,.93))
            p.y=grade(p.x,p.z)
            var height:=rand(1.326,2.386) if big else rand(.646,1.719)
            var end:=Vector3(p.x+rand(-.334,.241),height,d+(.16 if masonry else .13))
            wash(.683,1.106)
            beam(plank,p,end,rand(.113,.21),.035)
    wash()
    if site.id in ["LongStubble","Wagon"]:
        var pt:=Vector3(-w+.918,0.,d+.337)
        pt.y=grade(pt.x,pt.z)+.574
        _wheel(pt,.529,-.087,site.id!="LongStubble")
    batch("OuterYard",198.)

func _rubble(p:Vector3,r:float,count:int,inside:bool) -> void:
    for i in count:
        var u:=rand(0.,TAU)
        var reach:=rand(.08,r)
        var q:=p+Vector3(cos(u),0.,sin(u))*reach
        if inside and (absf(q.x)>w-.219 or absf(q.z)>d-.212 or (absf(q.x)<gate-.22 and q.z>d-2.21)):continue
        if not inside and (q.z<d+.186 or absf(q.x)<gate+.531):continue
        var size:=rand(.061,.293)
        var ht:=rand(.049,.136)
        q.y=(0. if inside else grade(q.x,q.z))+ht*rand(.22,.431)
        wash(.524,1.024)
        box("brick" if i%3 else "grit",q,Vector3(size,ht,size*.542),Vector3(rand(-.294,.372),rand(0.,PI),rand(-.24,.351)))

func _collapse(include_yard:=true) -> void:
    if masonry:
        if include_yard:_rubble(Vector3(w-1.815,0.,d+.417),1.77,68,false)
        _rubble(Vector3(w-1.351,0.,d-.971),1.614,49,true)
        _rubble(Vector3(-w+1.369,0.,-d+.676),1.266,32,true)
    var n:=6 if big else 2
    for i in n:
        var sign_x:=1. if i%2==0 else -1.
        var x:=sign_x*rand(1.04,w-.66)
        var z:=rand(-d*.74,d*.612)
        var at:=Vector3(x,0.,z)
        for j in rng.randi_range(3,7):
            var center:=at+Vector3(rand(-.43,.46),.02+j*.009,rand(-.316,.293))
            var dir:=rand(-1.,1.)
            var len:=rand(.498,1.979)*(1. if big else .637)
            if absf(center.x)+len*.54>w-.153 or absf(center.z)+len*.54>d-.222:continue
            wash(.454,.971)
            box(plank if j%3==0 else "walnut",center,Vector3(len,.033,rand(.044,.139)),Vector3(.093,dir,rand(-.028,.031)))
        if big:
            # Sloughed thatch and old chaff, in small wisps rather than bales.
            for j in 153:
                var a:=at+Vector3(rand(-1.41,1.28),rand(.006,.019),rand(-1.029,1.19))
                if absf(a.x)>w-.2 or absf(a.z)>d-.22:continue
                var incline:=rand(-1.01,.996)
                var b:=a+Vector3(rand(.032,.286),rand(.003,.033),incline*.192)
                wash(.64,1.191)
                tri("straw",a,b,b+Vector3(-.019,.003,.014),Vector3.UP)
    wash()
    batch("UnderTheHoles",58.)

func _vine(turn:float,x:float,width:float,length:float) -> void:
    var z:=.195 if masonry else .128
    var height:=minf(_wall_top(turn,x)-.226,plate-.169)
    var origin:=_at(turn,x,height,z)
    var stem:=_at(turn,x-.164,0.,z)
    stem.y=grade(stem.x,stem.z)
    for i in range(1,10):
        var p:=_at(turn,x+sin(i*.934)*.19,lerpf(stem.y,height,i/9.),z+.027)
        rod("walnut",stem,p,.019,4)
        stem=p
    creeper(origin,width,length,turn)
    creeper(_at(turn,x-.211,height*.527,z),width*.663,height*.57,turn)

func _tangle() -> void:
    var s:float=-1. if site.id in ["LongStubble","SledWay","Bee","Birch","Rye","Pear"] else 1.
    var extent:=minf(w-gate-.211,2.468)
    _vine(0.,s*lerpf(gate,w,.697),extent*.96,plate*.913)
    if big:
        if kind!="thatch":
            var center:=s*(w-.934)
            var a:=Vector3(center,deck(center,d)-.264,d+.154)
            var b:=Vector3(center+.144,deck(center,d+eave)+.026,d+eave)
            beam("walnut",a,b,.019,.022)
            creeper(b,1.987,1.346)
        _vine(0.,-s*(w-.716),1.266,plate*.61)
        _vine(-s*PI*.5,d*.649,2.935,plate*.883)
        _vine(PI,rand(-w*.63,w*.64),2.742,plate*.77)
        if kind!="thatch":
            creeper(Vector3(w*.317,deck(w*.317,-d*.266)-.232,-d*.266),1.217,1.814,0.)
    else:
        _vine(-s*PI*.5,.223,1.337,plate*.826)
        _vine(PI,s*.649,1.59,plate*.866)
    batch("OldRunners",83.)

# Deep, three-lobed blades on curling runners. Fold each blade into the
# light, with younger leaves at the growing tip and gaps in the oldest runs.
func creeper(from:Vector3,width:float,drop:float,yaw:=0.) -> void:
    var old:=rng.state
    var face:=Basis(Vector3.UP,yaw)
    rng.seed=hash(str(root.name)+str(from)+" ivy")
    var runs:=ceili(width*6.24)
    for i in runs:
        var x:=rand(-width*.527,width*.528)
        var p:=Vector3(x,.012,rand(.01,.046))
        var n:=ceili(drop*rand(.372,1.091)/.108)
        var growth:=rand(-.065,.063)
        var side:float=1. if rng.randi()%2 else -1.
        var wave:=rand(.0,TAU)
        var tone:=rand(.724,1.038)
        for j in n:
            var strength:=1.-float(j)/n
            var q:=p+Vector3(.037*sin(j*.417+wave)+growth+rand(-.027,.023),-rand(.081,.153),rand(-.018,.029))
            q.x=clampf(q.x,-width*.757,width*.756)
            q.z=clampf(q.z,.011,.176)
            var a:=from+face*p
            var b:=from+face*q
            var delta:=face.x*(.003+.004*strength)
            quad("walnut",a-delta,a+delta,b+delta,b-delta,face.z)
            side*=-1.
            var foliage:=2 if rand(.0,1.)<strength*.68 else 1
            for k in foliage:
                if rand(.0,1.)>.757+strength*.245:continue
                var sign_x:=side if k==0 else -side
                var dir:=face*Vector3(sign_x*rand(.332,1.),-rand(.417,1.121),rand(.17,.867)).normalized()
                var reach:=rand(.069,.178)*(.772+.31*strength)
                var axis:=dir*reach
                var normal:=(face.z-Vector3.UP*rand(-.156,.612)).normalized()
                var across:=normal.cross(dir).normalized()*reach*rand(.452,.717)
                var base:=b+axis*.071
                var mid:=base+axis*.428+face.z*(reach*.146)
                var tip:=base+axis
                var key:="ivy" if rng.randf()<.691 else "vine"
                for s:float in SIDES:
                    var side_lobe:=base+s*across+axis*.497
                    var heel:=base+s*across*.62+axis*.069
                    var inner:=base+s*across*.428+axis*.439
                    var nick:=base+s*across*.437+axis*.223
                    var nrm:=(normal+dir*.336+across.normalized()*s*.391).normalized()
                    wash(tone*.75,tone*1.061)
                    tri(key,base,mid,heel,nrm)
                    tri(key,heel,mid,nick,nrm)
                    tri(key,nick,mid,side_lobe,nrm)
                    tri(key,side_lobe,mid,inner,nrm)
                    wash(tone*.794,tone*1.16)
                    tri(key,inner,mid,tip,nrm)
            p=q
    pigment=Color.WHITE
    rng.state=old

func _wattle(start:Vector2,dir:Vector2,runs:int) -> void:
    # Thin split willow with missing bands near the sagging end.
    var prev:=Vector3.ZERO
    var prev_top:=Vector3.ZERO
    var normal:=Vector3(-dir.y,0.,dir.x).normalized()
    var count:=ceili(runs*dir.length()/.467)
    var rot:=atan2(-dir.y,dir.x)
    for i in range(count+1):
        var t:=float(i)/count
        var pt:=start+dir*runs*t
        var at:=Vector3(pt.x,grade(pt.x,pt.y),pt.y)
        if not _open(at,.43):break
        var height:=1.05-.419*smoothstep(.547,.866,t)+rand(-.11,.122)
        var tip:=at+normal*rand(-.104,.137)+Vector3.UP*height
        wash(.671,.928)
        rod("walnut",at-Vector3.UP*.15,tip,.041,6)
        if i>0:
            for j in 17:
                var u:=.06+j*.049
                if j>10 and t>.56 and rand(.0,1.)<.67:continue
                var bend:=.057 if (i+j)%2 else -.057
                var a:=prev.lerp(prev_top,u)-normal*bend
                var b:=at.lerp(tip,u)+normal*bend
                var mid:=a.lerp(b,.541)+Vector3.UP*rand(-.026,.026)
                wash(.528,.867)
                var color:="oak" if j%4 else "walnut"
                rod(color,a,mid,.019,4)
                rod(color,mid,b,.019,4)
            solid("Wattle",(prev+at+prev_top+tip)*.25,Vector3(at.distance_to(prev),height*.851,.118),Vector3(0.,rot,0.))
        prev=at
        prev_top=tip
    wash()
