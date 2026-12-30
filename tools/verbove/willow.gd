extends RefCounted
## Water willows, wind-pruned snags and distant forest silhouettes. A fixed
## branch graph drives all three detail levels, including the bowed whip tips.
const Nursery=preload("res://tools/art/reclamation/nursery.gd")
var st:=SurfaceTool.new()
var rng:=RandomNumberGenerator.new()
var detail:=0
var bark:=Color(.44,.383,.275)
var ink:=Color(.094,.141,.041)

func start(material: Material,seed_value: int) -> void:
    rng.seed=seed_value
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)

func end() -> ArrayMesh:
    st.index()
    return st.commit()

func _v(p: Vector3,n: Vector3,c: Color,u: float,v: float,leaf:=true) -> void:
    st.set_normal(n)
    st.set_color(c)
    st.set_uv(Vector2(u,v))
    st.set_uv2(Vector2.RIGHT if leaf else Vector2(0.,.46))
    st.add_vertex(p)

func twig(a: Vector3,b: Vector3,r: float,s: float,n: int) -> void:
    var axis:=a.direction_to(b)
    var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.93 else Vector3.BACK).normalized()
    for i in n:
        var left:=u.rotated(axis,TAU*i/n)
        var right:=u.rotated(axis,TAU*(i+1)/n)
        var hue:=bark*(.82+.138*sin(i*11.19+a.x))
        _v(a+left*r,left,hue,0,a.y,false)
        _v(a+right*r,right,hue,.25,a.y,false)
        _v(b+left*s,left,hue,0,b.y,false)
        _v(b+left*s,left,hue,0,b.y,false)
        _v(a+right*r,right,hue,.25,a.y,false)
        _v(b+right*s,right,hue,.25,b.y,false)

func plume(a: Vector3,b: Vector3,side: Vector3,tone: Color,up: Vector3) -> void:
    var m:=a.lerp(b,.43)
    _v(a,up,tone*.75,.5,0.)
    _v(m-side,up,tone,0,.51)
    _v(m+side,up,tone,1,.51)
    _v(b,up,tone*1.12,.5,1.)
    _v(m+side,up,tone,1,.51)
    _v(m-side,up,tone,0,.51)

func grow(material: Material,tier: int,dead:=false) -> ArrayMesh:
    start(material,197912)
    detail=tier
    if dead: bark=Color(.294,.236,.156)
    var old:=Vector3(0,-.35,0)
    for j in range(1,7):
        var p:=Vector3(.219*sin(j*.718),j*.681,.081*j)
        twig(old,p,.51-j*.053,.466-j*.053,10 if detail<2 else 5)
        old=p
    if detail==0:
        for i in 7:
            var ray:=Vector3.RIGHT.rotated(Vector3.UP,i*.897)
            twig(Vector3.UP*.414,ray*1.44-Vector3.UP*.163,.248,.082,6)
    for i in 13:
        var ray:=Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
        var angle:=Vector3(-ray.z,0,ray.x)
        var base:=Vector3(.219*sin((i%5+2)*.718),(i%5+2)*.681,.081*(i%5+2))
        var side:=1.02+sin(i*1.765)*.45
        var elbow:=base+ray*side+Vector3.UP*(1.734+.41*cos(2.239*i))
        var peak:=elbow+Vector3.UP*(1.93+.72*cos(5.219*i))+ray*1.094
        if dead:
            peak+=Vector3.UP*(sin(i*3.64)*.86-.46)+angle*cos(i*1.83)*.551
            elbow+=angle*sin(i*7.02)*.28
        twig(base,elbow,.192,.138,7 if detail==0 else 4)
        twig(elbow,peak,.138,.072,6 if detail==0 else 3)
        if dead and i%4==0: continue
        for j in 5:
            if dead and (i+j)%3==1: continue
            var rad:=ray.rotated(Vector3.UP,(j-2)*.42)
            var origin:=peak.lerp(elbow,(j%3)*.246)
            var p:=origin+rad*(1.33+.69*cos(i*1.922-j*7.31))+angle*sin(1.12*i+j*2.31)*.537+Vector3.UP*(1.28+.728*sin(j*2.9+i))
            twig(origin,p,.056,.017,4 if detail==0 else 3)
            if dead:
                if detail<2:
                    var branch:=p+rad*(.351+.299*sin(i*2.+j))+Vector3.UP*(.342+.421*sin(i+j*3.9))
                    twig(p,branch,.023,.008,4)
                    twig(branch,branch+angle*.231+Vector3.UP*.197,.009,.002,3)
                    twig(branch,branch+rad*.286+Vector3.DOWN*.063,.006,.002,3)
                    twig(p,p+angle*.446+Vector3.UP*.073,.014,.003,3)
                continue
            var hue:=ink.lerp(Color(.293,.364,.101),.433+.19*sin(i*7.573+j*2.37)+.033*p.y)
            plume(p-rad*.814-Vector3.UP*.193,p+rad*.619+Vector3.UP*.374,angle*.54,hue,Vector3.UP)
            for q in [6,4,2][detail]:
                var dir:=rad.rotated(Vector3.UP,q*2.39996)
                var step:=p+dir*(.425+.237*sin(2.17*q+i*4.15+j*3.263))
                var length:=1.28+1.227*(1.+sin(q*5.1+j+i*2.01))
                var count:int=[9,5,2][detail]
                var point:=step
                if detail==0:twig(p,step,.018,.008,3)
                for m in count:
                    var fraction:=(m+1.)/count
                    var tip:=step+dir*sqrt(fraction)*.298+Vector3.DOWN*length*fraction
                    var width:float=[.113,.239,.423][detail]
                    var cross:=angle.rotated(Vector3.UP,m*2.123+q)*width*(1.-.576*fraction)
                    var facing:=(dir*1.4+Vector3.UP).normalized()
                    plume(point+Vector3.UP*.087,tip+Vector3.DOWN*.174,cross,hue*(1.-fraction*.28),facing)
                    if detail==0:
                        twig(point,tip,.006,.004,3)
                        plume(point,tip+dir*.129+Vector3.DOWN*.124,dir*.062,hue*.84,facing)
                    point=tip
    return end()

func horizon(material: Material,kind: int) -> ArrayMesh:
    start(material,198021+kind)
    var height:float=[6.16,8.7,8.4,9.1,9.6,8.9][kind]
    var radius:float=[2.62,2.47,2.23,2.12,3.52,3.76][kind]
    var tone:Color=[Color(.11,.17,.046),Color(.183,.235,.067),Color(.106,.187,.052),
        Color(.037,.081,.042),Color(.083,.141,.041),Color(.111,.162,.074)][kind]
    if kind==1: bark=Color(.706,.69,.599)
    twig(Vector3(0,-.17,0),Vector3(0,height*.84,0),.167,.05,4)
    for i in 33:
        var ray:=Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
        var rel:=i/33.
        var crown:=sin(PI*(.12+.88*rel))
        if kind==3: crown=1.-rel
        var start_y:=height*(.336+rel*.575)
        var reach:=radius*crown*rng.randf_range(.78,1.11)
        var a:=Vector3.UP*start_y
        var q:=a+ray*reach
        var up:=(Vector3.UP+ray*.63).normalized()
        var side:=ray.cross(Vector3.UP)*(.32+reach*.287)
        var c:=tone*rng.randf_range(.65,1.28)*(.841+.304*rel)
        var end_y:=.419 if kind==3 else rng.randf_range(.658,1.146)
        var tip:=q+Vector3.UP*end_y
        plume(a-ray*.327-Vector3.UP*.11,tip,side,c,up)
        plume(q-Vector3.UP*.59,q-ray*.32+Vector3.UP*end_y,side*.761,c*.84,up)
        if i%2==0:
            plume(a.lerp(q,.365)-Vector3.UP*.462,tip+side*.467,side*.66,c*.924,up)
            plume(q-side*.412,q+side*.553+Vector3.UP*.574,ray*.472,c,up)
    return end()
