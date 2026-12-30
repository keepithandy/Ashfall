extends "res://tools/verbove/joinery.gd"
## St Michael's. Three timber volumes sharing a nave, an open west porch,
## a narrow icon screen and a separate bell frame above the vestibule.
const EAVE=4.63
const WIDTH=4.38
const END=8.36

func build() -> void:
    interior(WIDTH*2.,END*2.,2.23,"wood")
    block("grit",Vector3(0,-.45,0),Vector3(9.14,.817,17.15))
    block("walnut",Vector3(0,-.038,0),Vector3(8.78,.076,16.77))
    for side: float in [-1.,1.]:
        _long_wall(side)
        _short_wall(side)
    _porch()
    box("walnut",Vector3(0,EAVE-.07,0),Vector3(9.,.22,17.05))
    for exterior: float in [-1.,1.]:
        _hip(exterior*5.78,EAVE,4.99,3.22,1.71,1.45,2.29,"roof")
        _tower(exterior*5.78,6.85,1.66,1.54,exterior>0.)
    _hip(0,EAVE+.26,5.37,3.98,3.19,2.75,2.77,"roof")
    _lantern(0,7.32,2.89,3.38)
    _hip(0,10.58,3.38,3.33,1.62,1.62,2.04,"copper")
    _dome(0,12.42,1.93,4.64)
    batch("StMichael",620.)
    _joinery()
    _sanctuary()
    batch("NaveAndBelltower",147.)
    _dressing()
    batch("FlowersAndWax",69.)
    _churchyard()
    batch("BurialGround",155.)

func _long_wall(s: float) -> void:
    var yaw:=s*PI*.5
    var x:=s*WIDTH
    var sill:=1.31
    var high:=3.65
    block("board",Vector3(x,sill*.5,0),Vector3(.28,sill,END*2.))
    block("board",Vector3(x,(high+EAVE)*.5,0),Vector3(.28,EAVE-high,END*2.))
    var z:=-END
    for index in 5:
        var centre:=(index-2)*3.16
        var gap:=.59
        block("board",Vector3(x,(sill+high)*.5,(z+centre-gap)*.5),Vector3(.28,high-sill,centre-gap-z))
        window(Vector3(x+s*.11,(sill+high)*.5,centre),gap*2.,high-sill,yaw,"washed",2 if index==1 and s>0. else index%2)
        for f: float in [-1.,1.]:
            box("trim",Vector3(x+s*.17,(sill+high)*.5,centre+.708*f),Vector3(.12,high-sill+.31,.134))
            beam("washed",Vector3(x+s*.224,high+.08,centre+.866*f),Vector3(x+s*.224,high+.412,centre),.143,.113)
        box("teal",Vector3(x+s*.211,high+.135,centre),Vector3(.135,.166,1.81))
        box("washed",Vector3(x+s*.231,high+.234,centre),Vector3(.055,.199,.199),Vector3(PI*.25,0,0))
        z=centre+gap
    block("board",Vector3(x,(sill+high)*.5,(z+END)*.5),Vector3(.28,high-sill,END-z))
    for i in range(7):
        var a:=lerpf(-END+.03,END-.03,i/6.)
        box("blue",Vector3(x+s*.197,EAVE*.506,a),Vector3(.243,EAVE+.11,.253))
        box("washed",Vector3(x+s*.319,EAVE*.49,a),Vector3(.066,EAVE-.42,.104))
        for j in 3:
            box("washed",Vector3(x+s*.209,EAVE-.53+.145*j,a),Vector3(.342+j*.06,.091,.35+j*.02))
    box("blue",Vector3(x+s*.139,.234,0),Vector3(.119,.39,END*2.))
    box("washed",Vector3(x+s*.16,.49,0),Vector3(.162,.092,END*2.))
    box("trim",Vector3(x+s*.253,EAVE-.23,0),Vector3(.303,.28,END*2.+.38))

func _short_wall(s: float) -> void:
    var z:=END*s
    if s<0.:
        block("board",Vector3(0,EAVE*.5,z),Vector3(8.86,EAVE,.284))
    else:
        for a: float in [-1.,1.]:
            block("board",Vector3(a*2.806,EAVE*.5,z),Vector3(3.336,EAVE,.285))
            box("blue",Vector3(a*1.198,1.506,z+.167),Vector3(.214,3.014,.23))
            box("washed",Vector3(a*1.298,1.49,z+.245),Vector3(.097,2.96,.14))
            box("walnut",Vector3(a*1.21,1.357,z-.69),Vector3(.106,2.71,1.332))
            for h: float in [.29,1.91,2.51]:
                box("oil",Vector3(a*1.15,h,z-.713),Vector3(.035,.099,1.185))
        block("board",Vector3(0,3.701,z),Vector3(2.288,1.866,.285))
        box("washed",Vector3(0,2.85,z+.196),Vector3(2.79,.187,.25))
    for i in range(-4,5):
        var x:=float(i)*.94
        if s>0. and absf(x)<1.48: continue
        box("teal",Vector3(x,EAVE*.5,z+s*.143),Vector3(.059,EAVE,.05))
    box("trim",Vector3(0,EAVE-.22,z+s*.185),Vector3(9.23,.265,.22))
    for x: float in [-3.15,3.15]:
        var surface:=z+s*.204
        box("teal",Vector3(x,2.358,surface),Vector3(1.33,2.67,.127))
        box("blue",Vector3(x,2.377,surface+s*.086),Vector3(1.05,2.375,.062))
        _cross(Vector3(x,2.427,surface+s*.129),1.77,"washed")
        for a: float in [-1.,1.]:
            box("trim",Vector3(x,2.36+a*1.377,surface),Vector3(1.5,.123,.22))

func _cross(p: Vector3,h: float,metal: String,tilt:=0.) -> void:
    var axis:=Vector3.UP.rotated(Vector3.BACK,tilt)
    box(metal,p,Vector3(h*.071,h,h*.062),Vector3(0.,0.,tilt))
    for seg: Array in [[.113,.66,0.],[.338,.365,0.],[-.233,.421,.235]]:
        box(metal,p+axis*(seg[0]*h),Vector3(h*seg[1],h*.057,h*.063),Vector3(0,0,tilt+seg[2]))

func _porch() -> void:
    block("ash",Vector3(0,-.112,9.637),Vector3(4.66,.212,2.583))
    for s: float in [-1.,1.]:
        var x:=s*1.969
        for z: float in [8.841,10.586]:
            block("blue",Vector3(x,1.58,z),Vector3(.233,3.16,.251))
            box("trim",Vector3(x,.35,z),Vector3(.334,.638,.342))
            box("washed",Vector3(x,2.95,z),Vector3(.441,.15,.41))
            beam("trim",Vector3(x,2.33,z),Vector3(x-s*.73,3.038,z),.123,.13)
        box("teal",Vector3(x,.854,9.671),Vector3(.155,.131,1.816))
        for j in 10:
            box("washed",Vector3(x,.429,8.86+.181*j),Vector3(.082,.747,.076),Vector3(0,.74,0))
        box("blue",Vector3(x,3.103,9.655),Vector3(.214,.243,2.358))
    box("board",Vector3(0,3.11,9.654),Vector3(4.44,.183,2.51))
    gable(Vector3(0,3.221,9.63),2.333,1.262,1.024,"copper","blue")
    box("teal",Vector3(0,3.153,11.054),Vector3(4.624,.373,.117))
    box("washed",Vector3(0,2.952,11.048),Vector3(4.763,.069,.149))
    _cross(Vector3(0,3.53,10.945),.496,"brass")
    text3("СВЯТО-МИХАЙЛІВСЬКА  ЦЕРКВА",Vector3(0,3.148,11.12),.132)
    for i in 17:
        box("trim",Vector3(-2.096+i*.262,2.902,11.019),Vector3(.11,.107,.085),Vector3(0,0,PI*.25))

func _hip(z: float,y: float,w: float,d: float,uw: float,ud: float,h: float,metal: String) -> void:
    var bottom: Array[Vector3]=[]
    var top: Array[Vector3]=[]
    for p: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
        bottom.append(Vector3(p.x*w,y,z+p.y*d))
        top.append(Vector3(p.x*uw,y+h,z+p.y*ud))
    for i in 4:
        var a:=bottom[i]
        var b:=bottom[(i+1)%4]
        var c:=top[(i+1)%4]
        var e:=top[i]
        quad(metal,a,b,c,e,(b-a).cross(e-a))
        beam("oil",a,e,.119,.134)
        beam("blue",a,b,.22,.258)
        beam("washed",a-Vector3.UP*.168,b-Vector3.UP*.168,.193,.072)
        var n:=ceili(a.distance_to(b)/.548)
        for t in n:
            var f:=(t+.5)/float(n)
            beam("steel",a.lerp(b,f)+Vector3.UP*.018,e.lerp(c,f)+Vector3.UP*.02,.029,.032)
    box("walnut",Vector3(0,y-.021,z),Vector3(w*2,.103,d*2))
    box("oil",Vector3(0,y+h,z),Vector3(uw*2,.12,ud*2))

func _lantern(z: float,y: float,r: float,h: float) -> void:
    cylinder("board",Vector3(0,y+h*.5,z),r,h,Vector3(0,PI/8.,0),8)
    for i in 8:
        var rot:=i*PI*.25
        var forward:=Vector3(sin(rot),0,cos(rot))
        var t:=Vector3(cos(rot),0,-sin(rot))
        var p:=Vector3(0,y+h*.5,z)+forward*r*.932
        var turn:=Vector3(0,rot,0)
        box("blue",p+t*r*.37,Vector3(.164,h,.19),turn)
        box("washed",p,Vector3(r*.371,h*.702,.172),turn)
        box("ink",p+forward*.069,Vector3(r*.297,h*.601,.09),turn)
        for v: float in [-1.,1.]:
            box("trim",p+forward*.1+Vector3.UP*v*h*.44,Vector3(r*.819,.121,.178),turn)
        box("trim",p+forward*.145,Vector3(.069,h*.592,.066),turn)
        box("trim",p+forward*.15+Vector3.UP*h*.061,Vector3(r*.281,.085,.058),turn)

func _tower(z: float,y: float,r: float,h: float,bell: bool) -> void:
    if not bell:
        _lantern(z,y,r,h)
    else:
        for x: float in [-1.17,1.17]:
            for s: float in [-1.17,1.17]:
                box("blue",Vector3(x,y+h*.5,z+s),Vector3(.27,h,.27))
                box("trim",Vector3(x,y+.257,z+s),Vector3(.334,.227,.34))
                beam("washed",Vector3(x,y+.86,z+s),Vector3(x*.57,y+h,z+s),.144,.148)
        rod("oil",Vector3(-1.15,y+1.27,z),Vector3(1.15,y+1.27,z),.071)
        for i in 6:
            cylinder("brass",Vector3(0,y+1.173-i*.109,z),.23+.015*i*i,.124,Vector3.ZERO,16)
        rod("oil",Vector3(0,y+.65,z),Vector3(0,y+.332,z),.067)
        cylinder("brass",Vector3(0,y+.28,z),.107,.12)
    _hip(z,y+h,1.92,1.92,.87,.87,1.23,"copper")
    _dome(z,y+h+1.16,1.06 if bell else .947,2.89 if bell else 2.47)

func _dome(z: float,y: float,r: float,h: float) -> void:
    var section:=[Vector2(.67,0),Vector2(.78,.045),Vector2(.79,.122),Vector2(.942,.203),
        Vector2(1.,.317),Vector2(.977,.402),Vector2(.867,.508),Vector2(.656,.589),
        Vector2(.398,.677),Vector2(.199,.77),Vector2(.142,.886),Vector2(.194,.928),
        Vector2(.195,.963),Vector2(.063,1.)]
    var sides:=24
    var centre:=Vector3(0,y,z)
    for i in sides:
        var a:=Vector3(sin(i*TAU/sides),0,cos(i*TAU/sides))
        var b:=a.rotated(Vector3.UP,TAU/sides)
        for j in range(1,section.size()):
            var u: Vector2=section[j-1]
            var v: Vector2=section[j]
            var p:=centre+a*u.x*r+Vector3.UP*u.y*h
            var q:=centre+b*u.x*r+Vector3.UP*u.y*h
            var k:=centre+b*v.x*r+Vector3.UP*v.y*h
            var m:=centre+a*v.x*r+Vector3.UP*v.y*h
            wash(.81,1.)
            quad("copper" if j<11 else "brass",p,q,k,m,(q-p).cross(m-p))
            if i%2==0: rod("oil",p,m,.021,5)
    wash()
    ellipsoid("brass",centre+Vector3.UP*h,Vector3.ONE*(r*.151))
    _cross(centre+Vector3.UP*(1.28*h),.553*h,"brass")

func _joinery() -> void:
    is_inside=true
    for i in range(-5,6):
        var z:=1.47*i
        box("walnut",Vector3(0,4.37,z),Vector3(WIDTH*2,.192,.213))
        for s: float in [-1.,1.]:
            beam("oak",Vector3(s*4.24,3.29,z),Vector3(s*3.04,4.405,z),.161,.165)
    for s: float in [-1.,1.]:
        for i in 6:
            var z:=-2.933+i*1.412
            var x:=s*2.29
            var p:=Vector3(x,.497,z)
            box("oak",p,Vector3(2.46,.099,.464))
            box("walnut",p+Vector3(0,.356,.198),Vector3(2.47,.576,.089),Vector3(.085,0,0))
            box("oak",p+Vector3(0,.665,.222),Vector3(2.536,.072,.143))
            for a: float in [-1.,1.]:
                box("walnut",p+Vector3(a*1.184,-.04,0),Vector3(.093,.917,.477))
                box("oak",p+Vector3(a*1.187,.45,-.012),Vector3(.122,.073,.539))
            solid("Pew",Vector3(x,.549,z),Vector3(2.49,1.10,.501))
    for k in range(25):
        wash(.72,1.)
        box("oak",Vector3((k-12)*.338,.001,0),Vector3(.336,.012,16.31))
    wash()
    box("mat",Vector3(0,.012,.9),Vector3(1.79,.012,14.2))
    for s: float in [-1.,1.]:
        box("ochre",Vector3(s*.777,.021,.9),Vector3(.024,.01,14.2))
    is_inside=false

func _sanctuary() -> void:
    for s: float in [-1.,1.]:
        var x:=s*2.64
        block("walnut",Vector3(x,1.497,-5.18),Vector3(3.17,2.998,.198))
        for j in 3:
            var u:=x+(j-1)*1.004
            box("brass",Vector3(u,1.777,-5.058),Vector3(.861,1.799,.074))
            box("crimson",Vector3(u,1.773,-5.01),Vector3(.776,1.691,.039))
            box("walnut",Vector3(u,1.751,-4.975),Vector3(.651,1.486,.036))
            _cross(Vector3(u,1.82,-4.918),.767,"brass")
            for end: float in [-1.,1.]:
                box("oak",Vector3(u+end*.49,1.581,-5.032),Vector3(.078,2.871,.204))
    box("walnut",Vector3(0,3.06,-5.12),Vector3(8.51,.277,.397))
    _cross(Vector3(0,3.38,-4.862),1.64,"brass")
    block("walnut",Vector3(0,.528,-6.747),Vector3(1.629,1.052,.759))
    box("washed",Vector3(0,1.083,-6.747),Vector3(1.816,.066,.863))
    rod("oil",Vector3(0,4.52,.27),Vector3(0,3.088,.27),.031)
    for i in 12:
        var vec:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.)
        var pt:=Vector3(0,3.022,.27)+vec*1.111
        var next:=Vector3(0,3.022,.27)+vec.rotated(Vector3.UP,TAU/12.)*1.111
        rod("brass",pt,next,.039)
        if i%3==0: rod("oil",pt,Vector3(0,4.1,.27),.019,5)
        rod("brass",pt,pt+Vector3.UP*.181,.021)
        cylinder("wax",pt+Vector3.UP*.237,.046,.131)
    store("linen","AltarLinen",-2.716,-7.672)
    store("sideboard","Vestry",2.792,-7.675)
    store("entry","OfferingBox",3.53,6.45,-PI*.5)
    store("bench","CandleBox",-3.54,6.071,PI*.5)

func _dressing() -> void:
    for i in 37:
        var p:=Vector3(rand(-.736,.736),1.119,-6.747+rand(-.315,.31))
        var tall:=rand(.039,.24)
        cylinder("wax",p+Vector3.UP*tall*.5,.026,tall,Vector3.ZERO,7)
        rod("black",p+Vector3.UP*tall,p+Vector3.UP*(tall+.017),.004,4)
    for i in 28:
        var p:=Vector3(rand(-1.,1.),.027,rand(2.2,7.9))
        wash(.6,.98)
        box("enamel",p,Vector3(.124,.002,.171),Vector3(0,rand(-1.2,1.2),0))
    wash()
    creeper(Vector3(3.196,4.54,8.694),1.86,3.678)
    creeper(Vector3(-4.63,4.52,1.223),4.,4.391,-PI*.5)
    creeper(Vector3(4.637,4.51,-4.262),3.25,3.681,PI*.5)
    creeper(Vector3(-1.69,3.119,11.129),.903,2.79)

func _churchyard() -> void:
    # Graves run east of the sanctuary. Every cross follows the garden grade.
    for row in 4:
        for i in 6:
            if (row*7+i)%11==1: continue
            var x:=(i-2.51)*2.136+rand(-.16,.16)
            var z:=-12.55-row*2.87+rand(-.25,.25)
            var y:=grade(x,z)
            wash(.73,1.02)
            var tilt:=rand(-.201,.171)
            box("grit",Vector3(x,y+.058,z),Vector3(.651,.288,.462),Vector3(0,0,tilt))
            var h:=rand(.901,1.57)
            if i%3==1:
                box("grit",Vector3(x,y+.529,z),Vector3(.61,.914,.14),Vector3(0,0,tilt))
                _cross(Vector3(x,y+.529,z+.097)+Vector3.UP.rotated(Vector3.BACK,tilt)*.132,.473,"oil",tilt)
            else:
                if i==2 and row==1:tilt=-.427
                _cross(Vector3(x,y,z)+Vector3.UP.rotated(Vector3.BACK,tilt)*h*.5,h,"wood" if row%2 else "oil",tilt)
            solid("Memorial",Vector3(x,y,z)+Vector3.UP.rotated(Vector3.BACK,tilt)*.47,Vector3(.434,1.125,.255),Vector3(0.,0.,tilt))
            var f:=grade(x,z+1.14)
            box("block",Vector3(x,(y+f)*.5+.008,z+.61),Vector3(.792,.127,1.744),Vector3(atan((y-f)/1.14),0,0))
    wash()
    for side: float in [-1.,1.]:
        _rails(Vector2(7.96*side,11.3),Vector2(7.96*side,-23.5))
        _rails(Vector2(7.96*side,11.3),Vector2(3.56*side,11.3))
    _rails(Vector2(-7.96,-23.5),Vector2(7.96,-23.5))

func _rails(a: Vector2,b: Vector2) -> void:
    var count:=ceili(a.distance_to(b)/2.45)
    var prev:=Vector3.ZERO
    for i in count+1:
        var q:=a.lerp(b,i/float(count))
        var p:=Vector3(q.x,grade(q.x,q.y),q.y)
        box("grit",p+Vector3.UP*.49,Vector3(.193,1.328,.193))
        box("oil",p+Vector3.UP*1.181,Vector3(.24,.068,.24))
        if i>0 and i%9!=7:
            for y: float in [.38,.954]:
                rod("oil",prev+Vector3.UP*y,p+Vector3.UP*y,.034,6)
            for j in range(1,10):
                var v:=prev.lerp(p,j*.10)
                rod("oil",v+Vector3.UP*.15,v+Vector3.UP*1.068,.022,5)
            var diff:=p-prev
            solid("Rail",(p+prev)*.5+Vector3.UP*.49,Vector3(.107,1.095,diff.length()),Vector3(0,atan2(diff.x,diff.z),0))
        elif i>0:
            # A missing span is an actual gap. Short corroded ends still hang
            # against the post and leave the centre of the breach passable.
            var broken:=prev.lerp(p,.263)
            rod("oil",prev+Vector3.UP*.954,broken+Vector3.UP*.573,.034,6)
            rod("oil",prev+Vector3.UP*.38,broken+Vector3.UP*.051,.034,6)
            rod("oil",broken+Vector3.UP*.04,broken+Vector3.UP*.649,.022,5)
        prev=p
