extends "res://tools/verbove/barn_carpentry.gd"
## All detail positions are local. Keep the centre aisle clear.


# Round ironwork and rope. Sweep continuous rings, so each tiny bend
# does not add capped cylinders or an extra draw call.
func _cord(key:String,pts:PackedVector3Array,r:float,axis:Vector3,faces:=5) -> void:
    if pts.size()<2:return
    var prior:=PackedVector3Array()
    var closed:=pts[0].is_equal_approx(pts[-1])
    for i in pts.size():
        var pt:=pts[i]
        var last:=pts[i-1] if i>0 else (pts[-2] if closed else pt)
        var next:=pts[i+1] if i<pts.size()-1 else (pts[1] if closed else pt)
        var dir:=(next-last).normalized()
        var radial:=dir.cross(axis).normalized()
        if radial.is_zero_approx():radial=dir.cross(Vector3.UP if absf(dir.y)<.91 else Vector3.RIGHT).normalized()
        var tangent:=dir.cross(radial).normalized()
        var ring:=PackedVector3Array()
        for j in faces:
            var a:=TAU*j/faces
            ring.append(pt+r*(radial*cos(a)+tangent*sin(a)))
        if i>0:
            for j in faces:
                var k:=(j+1)%faces
                var normal:=((ring[j]-pt)+(ring[k]-pt)).normalized()
                quad(key,prior[j],prior[k],ring[k],ring[j],normal)
        prior=ring

func _loop(key:String,c:Vector3,radial:Vector3,up:Vector3,wire:float,n:=13) -> void:
    var ring:=PackedVector3Array()
    for i in range(n+1):
        var a:=i*TAU/n
        ring.append(c+radial*cos(a)+up*sin(a))
    _cord(key,ring,wire,radial.cross(up).normalized(),5)

func _pegs(at:Vector3,face:Basis,sz:float,n:int) -> void:
    # Partially unwound rope slung from a peg. The coils share a high
    # point and open toward the bottom under gravity.
    beam("walnut",at-face.z*.144,at+face*Vector3(0,.057,.283),.067,.061)
    var p:=at+face*Vector3(0.,.057,.086)
    for i in n:
        var offset:=face*Vector3(rand(-.043,.043),0.,i*.023)
        var length:=sz*rand(.871,1.128)
        var points:=PackedVector3Array()
        for j in 17:
            var a:=j*TAU/16.
            var x:=sz*.219*sin(a)*(1.-.486*cos(a))
            var y:=(cos(a)-1.)*length*.5
            points.append(p+offset+face*Vector3(x+y*.074,y,.024*sin(2.*a)-y*.051))
        wash(.649,1.048)
        _cord("fibre",points,.016,face.z)
    var tail:=p+face.z*(n*.018)
    _cord("fibre",[tail,tail+face*Vector3(-.086,-.218,.051),tail+face*Vector3(-.043,-.523,.077),
        tail+face*Vector3(-.071,-sz*.935,.029),tail+face*Vector3(-.097,-sz-.129,-.008)],.014,face.z)

func _straps() -> void:
    for leaf:Dictionary in leaves:
        var s:float=leaf.side
        var length:float=leaf.length
        var h:float=leaf.height
        var angle:float=-s*leaf.angle
        var plane:=Basis(Vector3.UP,angle)
        var axis:=Vector3(s*gate,.039,d+(.349 if leaf.slide else .26))
        var along:=plane.x*s
        var front:=plane.z
        var rot:=Vector3(0.,angle,0.)
        for f:float in [.127,.835]:
            var y:=h*f
            var at:=axis+Vector3.UP*y
            if not leaf.slide:
                # Iron pintles return all the way into the old oak jamb.
                var post_at:=Vector3(s*(gate+.071),at.y,d+.212)
                rod("iron",post_at,at+Vector3.UP*.028,.052,7)
                rod("iron",at-Vector3.UP*.097,at+Vector3.UP*.111,.044,8)
                rod("oil",at+Vector3.UP*.093,at+Vector3.UP*.114,.063,8)
                # A visible tapered backstrap with a rounded forged end.
                var reach:=length*rand(.53,.726)
                for side:float in SIDES:
                    var from:=at+front*(.112 if side>0. else -.039)
                    var to:=from+along*reach
                    var top:=Vector3.UP*.055
                    var width:=Vector3.UP*.021
                    quad("iron",from+top,from-top,to-width,to+width,side*front)
                    rod("iron",to-front*.012,to+front*.012,.049,8)
                    for t:float in [.115,.399,.731,1.]:
                        var rivet:=from.lerp(to,t)
                        rod("oil",rivet-front*.021,rivet+front*.021,.019,6)
            for k in range(2,ceili(length/.179),2):
                var pos:=at+along*((k+.42)*length/ceili(length/.179))
                rod("iron",pos+front*.069,pos+front*.093,.014,5)
        var catch:=axis+along*(length-.191)+Vector3.UP*1.079
        for sign_z:float in SIDES:
            var f:=front*sign_z
            var at:=catch+f*.046
            box("iron",at,Vector3(.106,.264,.026),rot)
            var pin:=at+Vector3.UP*.031
            rod("oil",pin,pin+f*.084,.026,7)
            _loop("iron",pin+f*.072-Vector3.UP*.097,along*.081,Vector3.UP*.107,.014)
            for s1:float in SIDES:
                var n:=at+Vector3.UP*.103*s1
                rod("oil",n,n+f*.029,.013,5)
        if leaf.slide:
            var a:=axis+along*.237+front*.077
            var b:=a+Vector3.UP*1.862
            box("walnut",a+Vector3.UP*(h*.513),Vector3(.131,h*.928,.096),rot)
            var handle:=b+front*.126
            _cord("iron",[b,handle,handle-Vector3.UP*.672,b-Vector3.UP*.672],.024,along,7)
            for height:float in [.21,1.12,2.,3.014]:
                box("iron",a+Vector3.UP*height+front*.046,Vector3(.183,.068,.022),rot)
    wash()


func _straw(at:Vector3,radius_x:float,radius_z:float,height:float) -> void:
    # Settle the core before scattering the long outer stems. Wind pulls
    # the top to one side and the cut ends lie out across the floor.
    var peak:=at+Vector3(radius_x*.085,height,radius_z*.131)
    var ring:=PackedVector3Array()
    var high:=PackedVector3Array()
    var mid:=PackedVector3Array()
    var axis:=Vector3(radius_x,height,radius_z)
    for i in 19:
        var a:=TAU*i/19.
        var r:=rand(.854,1.047)
        ring.append(at+Vector3(cos(a)*r,.013,sin(a)*r)*axis)
        mid.append(at+Vector3(cos(a)*r*.811+.04,.451+.071*sin(a*3.),sin(a)*r*.776+.041)*axis)
        high.append(at+Vector3(cos(a)*r*.493+.11,.829+.063*cos(a*2.),sin(a)*r*.434+.153)*axis)
    for i in 19:
        var k:=(i+1)%19
        var low:=ring[i]
        var next:=ring[k]
        var n:=(next-peak).cross(low-peak).normalized()
        wash(.773,1.074)
        quad("chaff",low,next,mid[k],mid[i],n)
        quad("chaff",mid[i],mid[k],high[k],high[i],n.lerp(Vector3.UP,.317))
        tri("chaff",peak,high[i],high[k],Vector3.UP)
        for j in 9:
            var along:=rand(.0,1.)
            var slope:=rand(-.097,.976)
            var p:=low.lerp(next,along)
            if slope<.56:
                p=p.lerp(mid[i].lerp(mid[k],along),slope/.56)
            else:p=mid[i].lerp(mid[k],along).lerp(high[i].lerp(high[k],along),(slope-.56)/.44)
            p.y=maxf(p.y,at.y+.012)
            var bent:=p+Vector3(rand(-.227,.191),rand(.021,.162),rand(-.171,.174))
            var side:=Vector3(rand(.01,.032),.0,rand(-.03,.013))
            tri("chaff",p-side,p+side,bent,n.lerp(Vector3.UP,.417))
    wash()

func _bale(center:Vector3,yaw:float,lean:float,broken:bool) -> void:
    var rot:=Vector3(lean*.281,yaw,lean)
    var frame:=Basis.from_euler(rot)
    var width:=rand(.958,1.097)
    var size:=Vector3(width,.426,.542)
    wash(.767,1.064)
    round_box("chaff",center,size,.072,rot)
    for s:float in SIDES:
        var at:=center+frame.x*(width*.236*s)
        if broken and s>0.:
            _cord("fibre",[at+frame*Vector3(0.,.205,-.091),at+frame*Vector3(.058,.291,.211),
                at+frame*Vector3(.21,.202,.372),at+frame*Vector3(.25,-.186,.4)],.009,frame.x)
            continue
        var wrap:=PackedVector3Array()
        for pt in [Vector2(.219,.21),Vector2(.144,.275),Vector2(-.161,.275),Vector2(-.219,.201),
                   Vector2(-.219,-.186),Vector2(-.164,-.274),Vector2(.151,-.274),Vector2(.219,-.19),Vector2(.219,.21)]:
            wrap.append(at+frame.y*pt.x+frame.z*pt.y)
        wash(.396,.617)
        _cord("fibre",wrap,.011,frame.x,4)
    # The twine holds the centre. Broken straw bristles at the cut ends.
    for i in (147 if broken else 74):
        var side:=1. if i%2 else -1.
        var end:=i%3==0
        var edge:=Vector3(rand(-.486,.486)*width,rand(-.197,.19),side*.264)
        if end:edge=Vector3(side*width*.492,rand(-.179,.187),rand(-.233,.238))
        var a:=center+frame*edge
        var b:=a+frame*Vector3(side*rand(.021,.161),rand(-.058,.114),side*rand(.016,.062))
        if broken:b+=frame*Vector3(.058,-.064,.034)
        var up:=frame.y*rand(.004,.018)
        wash(.581,1.163)
        tri("fibre" if i%3 else "chaff",a-up,a+up,b,frame.z*side)
    wash()

func _bales() -> void:
    # Behind the slatted east bay, leaving the lane to the opening clear.
    var x:=w-2.173
    var z:=d-.968
    for i in 3:
        _bale(Vector3(x+(i-1)*1.096,.216,z-.06*i),.041*(1-i),.007,i==2)
    for i in 2:_bale(Vector3(x-.574+1.047*i,.634,z-.023),-.037,.013,i==0)
    _bale(Vector3(x+.29,1.046,z-.109),.073,-.064,true)
    _bale(Vector3(x-1.138,.237,z-.782),-.461,-.043,true)
    solid("StoredHay",Vector3(x,.419,z-.052),Vector3(2.883,.843,.556))
    solid("UpperBale",Vector3(x+.29,1.027,z-.109),Vector3(.978,.377,.526))
    solid("SlippedBale",Vector3(x-1.138,.215,z-.782),Vector3(1.009,.431,.536),Vector3(0.,-.461,0.))
    _straw(Vector3(x+1.046,.0,z-.526),.761,.47,.237)
    # Two sheaves on the failing loft sit back from the broken plank ends.
    _bale(Vector3(-w+1.23,plate-.081,1.637),-.214,-.019,false)
    _bale(Vector3(-w+2.399,plate-.064,1.548),.097,.027,true)

func _pulley(at:Vector3,spin:float,drop:float) -> void:
    var f:=Basis(Vector3.UP,spin)
    # Pin, cheek plates and wooden sheave. The end of the line is left
    # up by the loading beam, outside the walking volume.
    rod("iron",at,at-Vector3.UP*.159,.036,7)
    var p:=at-Vector3.UP*.311
    rod("walnut",p-f.z*.057,p+f.z*.057,.144,16)
    rod("iron",p-f.z*.126,p+f.z*.126,.035,8)
    for z:float in SIDES:
        var q:=p+f.z*(.081*z)
        beam("iron",q-Vector3.UP*.106,q+Vector3.UP*.193,.062,.057)
        beam("iron",q+Vector3.UP*.192,p+Vector3.UP*.157,.053,.044)
    var rope:=PackedVector3Array([p+f*Vector3(-.152,-drop,0.),p+f*Vector3(-.162,-drop*.56,.04)])
    for j in 12:
        var a:=j*PI/11.
        rope.append(p+f*Vector3(-.151*cos(a),.151*sin(a),.0))
    rope.append(p+f*Vector3(.151,-drop*.437,-.025))
    rope.append(p+f*Vector3(.127,-drop*.686,-.017))
    _cord("fibre",rope,.019,f.z)
    var hook:=rope[-1]
    rod("iron",hook+Vector3.UP*.035,hook-Vector3.UP*.084,.033,7)
    _cord("iron",[hook,hook-Vector3.UP*.211,hook+f*Vector3(-.072,-.275,0.),hook+f*Vector3(-.153,-.241,0.),hook+f*Vector3(-.171,-.16,0.)],.021,f.z,6)
    for i in 3:
        var a:=rope[0]-Vector3.UP*(i*.035)
        rod("fibre",a,a-Vector3.UP*.038,.037,6)
    wash()


func details() -> void:
    _straps()
    batch("Fastenings",52.)
    match kind:
        "timber":
            _grain()
            # Lean against the bottom shelf, with the near rim on the earth.
            _sieve(Vector3(w-1.81,.358,-d+.963),.34,.128)
            _pegs(Vector3(gate+.16,2.174,d+.27),Basis.IDENTITY,.816,5)
            _pegs(Vector3(.971,1.868,-d+.199),Basis.IDENTITY,1.131,4)
        "byre":
            _byre_lights()
            _eaves_pipe()
            _broken_glass()
        "hay":
            _bales()
            _pulley(_at(-PI*.5,.0,deck(-w,.636)-.142,1.422),-PI*.5,2.362)
            _pegs(Vector3(gate+.041,2.054,d+.264),Basis.IDENTITY,1.137,6)
        "thatch":
            _drying_rack(Vector3(4.264,2.204,d+.307),1.952,8)
            _drying_rack(Vector3(.347,2.158,-d+.382),2.731,10)
            _sieve(Vector3(1.071,1.143,-d+.436),.324,.09)
            _pegs(Vector3(-gate-.031,1.913,d+.256),Basis.IDENTITY,.618,4)
    batch("Implements",81.)

func _shade(p:Vector3,tilt:float,broken:bool) -> void:
    # Unpowered pressed metal lamp with a rolled lip and ceramic socket.
    var f:=Basis.from_euler(Vector3(.035,0.,tilt))
    var edge:=PackedVector2Array([Vector2(.039,.029),Vector2(.043,-.061),
        Vector2(.105,-.083),Vector2(.213,-.171),Vector2(.217,-.198)])
    for j in 14:
        var a:=TAU*j/14.
        var b:=TAU*(j+1)/14.
        var u:=f*Vector3(cos(a),0.,sin(a))
        var v:=f*Vector3(cos(b),0.,sin(b))
        for k in range(1,edge.size()):
            if j in [2,3] and k>=3 and broken:continue
            var r:=edge[k-1]
            var s:=edge[k]
            var n:=((u+v)*.5*(r.y-s.y)+f.y*(s.x-r.x)).normalized()
            quad("iron",p+u*r.x+f.y*r.y,p+v*r.x+f.y*r.y,p+v*s.x+f.y*s.y,p+u*s.x+f.y*s.y,n)
    rod("grit",p-f.y*.087,p-f.y*.177,.043,8)
    if not broken:
        wash(.412,.664)
        ellipsoid("grit",p-f.y*.218,Vector3(.057,.078,.057),f.get_euler(),8)
        wash()

func _byre_lights() -> void:
    var turn:=Vector3(0.,0.,.017)
    var bracket:=Vector3(-gate-.376,2.546,d+.17)
    box("oil",bracket,Vector3(.151,.29,.055),turn)
    var tip:=bracket+Vector3(0.,.134,.617)
    _cord("iron",[bracket,bracket+Vector3(0.,.165,.092),bracket+Vector3(0.,.204,.192),
        tip-Vector3(.0,-.071,.138),tip-Vector3(.0,-.044,.036),tip],.026,Vector3.RIGHT,7)
    _shade(tip,-.236,false)
    var junction:=Vector3(-gate-.387,1.639,d+.227)
    box("teal",junction,Vector3(.273,.371,.131))
    box("iron",junction+Vector3(0.,.021,.076),Vector3(.235,.311,.034))
    for i in 5:
        box("oil",junction+Vector3(0.,.098-i*.029,.103),Vector3(.157,.013,.016),Vector3(-.434,0.,0.))
    var n:=bracket+Vector3(-.026,0.,.014)
    _cord("oil",[n,n+Vector3(-.152,-.089,.02),junction+Vector3(-.093,.366,.0),junction+Vector3(0.,.126,.0)],.016,Vector3.BACK)
    var a:=junction-Vector3.UP*.144
    _cord("iron",[a,a-Vector3.UP*.389,Vector3(-gate-.539,.956,d+.193),Vector3(-gate-.522,.11,d+.187)],.023,Vector3.RIGHT)
    var prior:=Vector3(-w+.166,2.34,.126)
    for i in [1,2,3,4,5]:
        var x:=lerpf(-w,w,i/6.)
        var pt:=Vector3(x,minf(deck(x,d),deck(x,-d))-.4,.145)
        var mid:=prior.lerp(pt,.5)-Vector3.UP*(.301 if i==2 else .158)
        _cord("oil",[prior,prior.lerp(mid,.514)-Vector3.UP*.048,mid,mid.lerp(pt,.48)-Vector3.UP*.047,pt],.012,Vector3.BACK)
        if i%2:
            var end:=pt-Vector3.UP*(.223 if i==3 else .391)
            rod("iron",pt,end,.022,7)
            _shade(end,-.379 if i==5 else .013,i>1)
        prior=pt

func _eaves_pipe() -> void:
    # Remains of the half-round gutter return to the masonry pier.
    var end:=d+eave
    var last:=Vector3.ZERO
    var bend:=Vector3.ZERO
    for j in 11:
        var u:=lerpf(-w-.175,-w*.226,j*.1)
        var c:=Vector3(u,deck(u,end)-.092,end+.068)
        if j==10:c.y-=.193
        if j==1:bend=c
        if j>0:
            for i in 6:
                var t:=PI*i/6.
                var t1:=PI*(i+1)/6.
                var a:=Vector3(.0,-sin(t),cos(t))*.089
                var b:=Vector3(.0,-sin(t1),cos(t1))*.089
                quad("iron",last+a,last+b,c+b,c+a,(a+b).normalized())
            beam("iron",last+Vector3.BACK*.092,c+Vector3.BACK*.092,.018,.021)
        if j%2==0 and j<10:
            beam("oil",c-Vector3.UP*.082,Vector3(c.x,c.y-.126,d+.146),.03,.044)
        last=c
    var base:=Vector3(bend.x,.239,d+.252)
    var joints:=PackedVector3Array([bend,bend-Vector3.UP*.279,Vector3(base.x,bend.y-.54,base.z),
        Vector3(base.x,1.34,base.z),base,base+Vector3(.019,-.117,.251)])
    for i in range(1,joints.size()):
        rod("iron",joints[i-1],joints[i],.069,9)
        var back:=joints[i].direction_to(joints[i-1])
        rod("oil",joints[i]+back*.054,joints[i]+back*.122,.082,9)
    for y:float in [.59,1.794]:
        box("iron",Vector3(base.x,y,d+.187),Vector3(.23,.056,.147))

func _broken_glass() -> void:
    # Remnants above the transoms only. Leave the main sight lines open.
    for turn:float in [0.,PI*.5,-PI*.5,PI]:
        var flank:=absf(sin(turn))>.5
        var stations:=[-d*.5,d*.5] if flank else [-w*.4,.0,w*.4,w*.8]
        if turn==0.:stations=[-(w+gate)*.5-(w-gate)*.25,-gate-(w-gate)*.25,gate+(w-gate)*.25]
        var normal:=Vector3.BACK.rotated(Vector3.UP,turn)
        for u:float in stations:
            for i in 4:
                var left:=u-.619+i*.307
                var right:=left+.293
                if rand(.0,1.)<.336:continue
                var cut:=lerpf(left,right,rand(.285,.817))
                var a:=_at(turn,left,1.998,.087)
                var b:=_at(turn,right,1.998,.087)
                var c:=_at(turn,cut,rand(1.811,1.951),.087)
                tri("glass",a,b,c,normal)
                if i%3==0:beam("steel",b,c,.006,.006)
    wash()


func _drying_rack(center:Vector3,length:float,n:int) -> void:
    var half:=length*.5
    var margin:=.117
    for s:float in SIDES:
        var hanger:=center+Vector3.RIGHT*s*(half-.087)
        beam("walnut",hanger-Vector3.BACK*.278,hanger+Vector3.BACK*.041,.068,.073)
        rod("iron",hanger,hanger+Vector3.BACK*.084,.019,5)
    beam("oak",center-Vector3.RIGHT*half,center+Vector3.RIGHT*half,.07,.055)
    for i in n:
        if i==4:continue
        var x:=-half+margin+(length-2.*margin)*i/(n-1)+rand(-.076,.084)
        var a:=center+Vector3(x,.034,.025)
        var b:=a+Vector3(rand(-.038,.043),rand(-.212,-.127),.039)
        rod("fibre",a,b,.012,5)
        var count:=rng.randi_range(2,5)
        for j in count:
            var s:=1. if j%2 else -1.
            var up:=b+Vector3(.0,-.081*j,.0)
            var tip:=up+Vector3(s*rand(.039,.094),rand(-.166,-.213),rand(-.011,.054))
            rod("fibre",up+Vector3.UP*.023,up-Vector3.UP*.108,.018,5)
            var normal:=(tip-up).normalized()
            var crosswise:=normal.cross(Vector3.BACK).normalized()
            var depth:=normal.cross(crosswise).normalized()
            wash(.746,1.065)
            ellipsoid("seed",up.lerp(tip,.574),Vector3(.034,up.distance_to(tip)*.514,.034),Vector3(.0,.0,s*.29),7)
            for k in 4:
                var t:=k*PI*.5+rand(-.32,.33)
                var out:=crosswise*cos(t)+depth*sin(t)
                var across:=normal.cross(out)*.024
                var mid:=up.lerp(tip,.246)+out*.039
                var stem:=up+out*.082+normal*rand(-.137,.114)
                wash(.547,.982)
                tri("husk",up,mid+across,mid-across,out)
                tri("husk",mid-across,mid+across,stem,out)
    wash()

func _sieve(at:Vector3,r:float,angle:float) -> void:
    var plane:=Basis.from_euler(Vector3(-.231,angle,.081))
    var u:=plane.x
    var v:=plane.y
    var norm:=plane.z
    var first:=at+u*r
    for j in range(1,25):
        var next:=at+r*(u*cos(TAU*j/24.)+v*sin(TAU*j/24.))
        var normal:=(next+first-2.*at).normalized()
        quad("oak",first-norm*.074,next-norm*.074,next+norm*.074,first+norm*.074,normal)
        first=next
    for side:float in SIDES:_loop("walnut",at+norm*side*.069,u*r,v*r,.016,23)
    for j in range(-11,12):
        var span:=j*r/12.
        var extent:=sqrt(r*r-span*span)
        var a:=at+u*span
        var b:=at+v*span
        quad("fibre",a-v*extent-u*.004,a-v*extent+u*.004,a+v*extent+u*.004,a+v*extent-u*.004,norm)
        quad("fibre",b-u*extent-v*.004,b-u*extent+v*.004,b+u*extent+v*.004,b+u*extent-v*.004,norm)

func _sack(at:Vector3,height:float,width:float,yaw:float,tilt:float,striped:bool) -> void:
    # Grain settles into a broad foot. Draw the textile into folds below
    # the knot and flare the short, empty end above the twine.
    var frame:=Basis.from_euler(Vector3(.0,yaw,tilt))
    var radius:=[.72,.91,1.,.996,.954,.962,.873,.688,.464,.231,.152,.338,.436]
    var levels:=[.0,.062,.149,.243,.377,.524,.654,.738,.791,.842,.887,.942,1.]
    var rings:Array[PackedVector3Array]=[]
    var sides:=20
    var pinch:=rand(.0,TAU)
    var lean:=rand(-.035,.071)
    var fullness:=rand(.809,.971)
    var seam:=PackedVector3Array()
    for i in levels.size():
        var reach:float=radius[i]*width
        var t:float=levels[i]
        var c:=at+frame*Vector3(lean*t*t,t*height,-.041*t)
        var ring:=PackedVector3Array()
        for j in sides:
            var a:=j*TAU/sides
            var flute:=sin(3.*a+pinch+t*2.17)*.039+sin(8.*a+pinch+t*1.07)*(.04+.16*smoothstep(.619,.839,t))
            var tuck:=.07*sin(4.*a+pinch-t*9.)*(1.-smoothstep(.16,.521,t))
            var top:=smoothstep(.854,.995,t)
            var y:=(.008*sin(2.*a+pinch+t*1.37)+.006*sin(6.*a+2.6*t))*t+top*rand(-.031,.034)
            var r:=reach*(1.+flute+tuck)
            var p:=c+frame*Vector3(cos(a)*r,y,sin(a)*r*.82)
            # Pin the flat bottom to the boards even on a slouched sack.
            if i==0:p.y=at.y
            ring.append(p)
        rings.append(ring)
        seam.append(ring[0]+frame.x*.003)
        if i==10:
            _loop("hide",c,frame.x*reach*1.26,frame.z*reach*1.07,.012)
            var tie:=c+frame.z*reach
            _cord("fibre",[tie,tie+frame*Vector3(.049,-.035,.018),tie+frame*Vector3(.079,-.101,.071)],.008,frame.x,5)
    var cloth:=_batch("linen")
    var normals:=PackedVector3Array()
    for i in rings.size():
        for j in sides:
            var up:=rings[mini(i+1,rings.size()-1)][j]-rings[maxi(i-1,0)][j]
            var across:=rings[i][(j+1)%sides]-rings[i][(j+sides-1)%sides]
            normals.append(up.cross(across).normalized())
    for i in range(1,rings.size()):
        for j in sides:
            for index:Vector2i in [Vector2i(j,i-1),Vector2i(j+1,i-1),Vector2i(j+1,i),
                    Vector2i(j,i-1),Vector2i(j+1,i),Vector2i(j,i)]:
                var col:=index.x%sides
                var tone:=fullness*(.836 if index.y==10 else 1.)
                cloth.set_color(Color(tone,tone,tone))
                cloth.set_normal(normals[index.y*sides+col])
                cloth.set_uv(Vector2(float(index.x)/sides+float(striped),levels[index.y]))
                cloth.add_vertex(rings[index.y][col])
    _cord("fibre",seam,.006,frame.z,4)
    wash()

func _grain() -> void:
    # Keep the aisle side clear for a pail and the back clear of the wheel.
    var base:=Vector3(w-4.764,.0,-d+.599)
    for s:float in SIDES:box("walnut",base+Vector3(.0,.056,s*.36),Vector3(1.872,.11,.093))
    for j in 9:
        wash(.483,.874)
        box(plank,base+Vector3((j-4)*.207,.127,.0),Vector3(.184,.042,.877))
    for j in 4:
        var p:=base+Vector3(-.678+j*.452,.147,-.179)
        _sack(p,rand(.694,.926),rand(.217,.242),rand(-.193,.291),rand(-.063,.061),j%2==1)
    _sack(base+Vector3(-.241,.147,.218),.625,.215,-.224,.107,true)
    _sack(base+Vector3(.314,.147,.201),.547,.217,.657,-.161,false)
    solid("GrainStore",base+Vector3.UP*.396,Vector3(1.854,.792,.886))
    wash()
