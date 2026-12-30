extends "res://tools/verbove/field_shell.gd"
## Exposed pegged trusses. Purlins cross the rafters under the remaining
## roof skin, so there is real depth and a visible underside to every hole.
var roof_outline:Callable

func framing() -> void:
    var bays:=ceili(w*2./(3.47 if big else 2.531))
    var limit:=d+eave
    var gauge:=.14 if big else .096
    var hip:=kind=="thatch"
    var ridge:=w-d*.852 if hip else w
    for i in range(bays+1):
        var x:=lerpf(-w,w,float(i)/bays)
        if hip and absf(x)>ridge:continue
        var heel:=minf(deck(x,d),deck(x,-d))-.341
        var crown:=deck(x,0.)-.173
        wash(.646,.863)
        if not mono:
            beam("wood",Vector3(x,heel,-d),Vector3(x,heel,d),post,post)
            if big:
                var loading_hatch:=kind=="hay" and i==0
                if not loading_hatch:
                    beam("wood",Vector3(x,heel,0.),Vector3(x,crown,0.),post*.81,post*.81)
                for s:float in SIDES:
                    # Paired trimmers carry the roof around the hayloft opening.
                    var start:=.763 if loading_hatch else .086
                    if loading_hatch:
                        beam("oak",Vector3(x,heel,s*start),Vector3(x,deck(x,s*start)-.141,s*start),.154,.162)
                    beam("wood",Vector3(x,heel+.063,s*start),Vector3(x,deck(x,s*d*.57)-.19,s*d*.57),.119,.119)
                    if s<0 or absf(x)>gate+.18:
                        beam("walnut",Vector3(x,heel,s*(d-1.089)),Vector3(x,heel-.919,s*(d-.067)),.127,.136)
                    if absf(x)>gate+.3 and absf(x)<w-.36:
                        _post(0. if s>0 else PI,s*x)
        for s:float in SIDES:
            var end:=s*limit
            if kind=="byre" and s>0. and i==bays:end*=.396
            var root_z:=-limit if mono else 0.
            if mono and s<0.:continue
            beam("walnut",Vector3(x,deck(x,root_z)-.183,root_z),Vector3(x,deck(x,end)-.183,end),gauge,gauge*1.34)
    if hip:
        for s:float in SIDES:
            for t:float in SIDES:
                var outer:=s*(ridge+limit*.852)
                beam("wood",Vector3(s*ridge,deck(s*ridge,0.)-.161,0.),Vector3(outer,deck(outer,t*limit)-.14,t*limit),.153,.176)
            var outer_x:=s*(ridge+limit*.852)
            beam("walnut",Vector3(s*ridge,deck(s*ridge,0.)-.138,0.),Vector3(outer_x,deck(outer_x,0.)-.127,0.),.147,.174)
            beam("wood",Vector3(s*ridge,plate-.271,-d),Vector3(s*ridge,plate-.271,d),.173,.172)
            beam("wood",Vector3(s*ridge,plate-.271,0.),Vector3(s*ridge,deck(s*ridge,0.)-.126,0.),.155,.161)
    var n:=ceili(limit/(.962 if big else .789))
    for j in range(-n,n+1):
        var z:=j*(limit-.144)/n
        var width:float=ridge+absf(z)*.852 if hip else w+eave*.728
        var runs:=ceili(width*2./2.636)
        for i in runs:
            if kind=="byre" and j>n*.196 and i==runs-1:continue
            if kind=="hay" and j<-.41*n and i==1 and j%2==0:continue
            var a:=lerpf(-width,width,float(i)/runs)
            var b:=lerpf(-width,width,float(i+1)/runs)
            wash(.754,.97)
            beam("wood",Vector3(a,deck(a,z)-.057,z),Vector3(b,deck(b,z)-.057,z),.086,.105)
    wash()

func _missing(t:float,y:float,s:float) -> bool:
    # Sheet losses follow a single failure in each roof, plus isolated slips.
    var a:=t if s>0 else 1.-t
    match kind:
        "byre":
            if s>0:return a>.826-y*.131 or ((a-.214)*3.9)**2+((y-.447)*1.89)**2<.306
            return t>.844 and y<.67 or t<.189 and y>.316
        "hay":
            if s>0:return ((a-.697)*4.47)**2+((y-.682)*1.87)**2<.491 or a<.122 and y>.609
            return t<.35 and y>.29 and t>.041 or a<.129 and y<.261
        "timber":return ((a-.286)*5.262)**2+((y-.614)*2.469)**2<.453 or a>.867 and y>.75
        "lean":return (t<.219 if site.id=="Wagon" else t>.832) and y>.311
        "crib":return a<.367 and y>.57 if site.id=="Hops" else a>.669 and y<.484
        "stone":return a>.74 and y>.429 if mono else a<.387 and y>.134
        _:return a>.624 and a<.88 and y>.576

func sheet_roof() -> void:
    var edge:=d+eave
    var width:=w+eave*.753
    var count:=ceili(2*width/1.124)
    var tw:=width*2/count
    var rows:=ceili(Vector2(edge*(2. if mono else 1.),rise).length()/1.833)
    var tin:bool=site.id in ["Wagon","Pear","Barley","Birch","SledWay"]
    for s:float in SIDES:
        if mono and s<0:continue
        for j in rows:
            var u:=(j+.5)/rows
            var start:=-edge if mono else 0.
            var z0:=lerpf(start,edge,float(j)/rows)*s
            var z1:=lerpf(start,edge,float(j+1)/rows)*s
            for i in count:
                var t:=(i+.5)/count
                var x0:=-width+tw*i
                var x1:=x0+tw
                if _missing(t,u,s) or rand(0.,1.)<.037:continue
                var loose:=_missing(t+1./count,u,s) or _missing(t,u+.99/rows,s)
                var skew:=rand(-.096,.107) if loose else rand(-.022,.024)
                var slip:=rand(-.222,.347) if loose else rand(-.044,.05)
                var peel:=rand(-.261,.413) if loose else rand(-.035,.052)
                var coat:="roof" if not tin or i%5!=2 else "zinc"
                if rng.randf()<(.139 if tin else .062):coat="rust"
                if coat=="rust":wash(.63,.871)
                else:wash(.763,1.056)
                # The short corrugations are geometry at the torn lip as well
                # as a normal map. Each remaining plate has its own dropped edge.
                var flutes:=32
                var old_a:=Vector3.ZERO
                var old_b:=Vector3.ZERO
                var edge_a:=Vector3.ZERO
                var edge_b:=Vector3.ZERO
                var bump:=.013*(i%2)+.027*(rows-j)
                for k in range(flutes+1):
                    var t1:=float(k)/flutes
                    var x:=lerpf(x0,x1,t1)
                    var rib:=sin(k*PI*.5)*(.012 if tin else .019)
                    var z_a:=z0+s*(slip*.394-.039)
                    var z_b:=z1+s*(slip+.048+skew*t1)
                    if loose and k<7:z_b-=s*(7-k)*rand(.007,.021)
                    var a:=Vector3(x,deck(x,z_a)+bump+rib,z_a)
                    var b:=Vector3(x+skew,deck(x+skew,z_b)+bump+rib+peel*t1*t1,z_b)
                    if k>0:
                        var n:=(a-old_a).cross(old_b-old_a).normalized()*-s
                        quad(coat,old_a,a,b,old_b,n)
                    # The distant barn keeps the same lifted and missing
                    # panels, with two broad strips per sheet.
                    if k%(flutes/2)==0 and roof_outline.is_valid():
                        if k>0:roof_outline.call(coat,edge_a,a,b,edge_b,pigment)
                        edge_a=a
                        edge_b=b
                    old_a=a
                    old_b=b
    if not mono:
        var runs:=ceili(width*2./1.921)
        for i in runs:
            if (i==runs-2 and big) or (kind=="byre" and i>=runs-2):continue
            var a:=lerpf(-width,width,float(i)/runs)
            var b:=lerpf(-width,width,float(i+1)/runs)
            var sag:=.043 if i%2 else .069
            wash(.583,.86)
            beam("zinc",Vector3(a,deck(a,0.)+sag,0.),Vector3(b,deck(b,0.)+sag,0.),.189,.188)
    wash()

func _hip_point(direction:float,side:bool,u:float,v:float) -> Vector3:
    var radius:=(d+eave)*v
    var width:=w-d*.852+radius*.852
    var x:=direction*width if side else width*u
    var z:=radius*u if side else direction*radius
    var wave:=(.058*sin(1.35*x+z)+.044*sin(2.49*z+x*1.31)+.024*sin(4.143*x+2.413*z))*(.51+.49*v)
    var miss:=.319*(1.-smoothstep(.0,1.619,absf(x-w*.481)))*v*v
    return Vector3(x,deck(x,z)+.272+wave-miss,z)

func thatched_hip() -> void:
    # Four sloping faces are built from common hip rings. Several courses
    # overlap and end in a ragged skirt, with shorter tufts at the rotten lip.
    var bands:=9
    for s:float in SIDES:
        for flank:bool in [false,true]:
            var sun:=Vector3(s, .852*d/rise,0.) if flank else Vector3(0.,d/rise,s)
            var frame:=_axes(sun.normalized())
            var cols:=29 if flank else 55
            var stock:=_batch("straw")
            for i in cols:
                var u:=float(i)*2./cols-1.
                var v:=float(i+1)*2./cols-1.
                for j in bands:
                    var t:=float(j)/bands
                    var t1:=float(j+1)/bands
                    var a:=_hip_point(s,flank,u,t)
                    var b:=_hip_point(s,flank,v,t)
                    var c:=_hip_point(s,flank,v,t1)
                    var e:=_hip_point(s,flank,u,t1)
                    var n:=(c-e).cross(e-a).normalized()
                    if n.dot(sun)<0.:n=-n
                    n=n.lerp(sun.normalized(),.84).normalized()
                    var overlap:=.009 if j<bands-1 else .036
                    c.y+=overlap
                    e.y+=overlap
                    wash(.933,.964)
                    _face(stock,a,b,c,n,frame)
                    _face(stock,a,c,e,n,frame)
                    var thickness:=.425 if j==bands-1 else .018
                    var skirt:=Vector3.DOWN*thickness
                    wash(.693,.918)
                    quad("straw",e,c,c+skirt,e+skirt,sun*Vector3(1,0,1))
                    if j<bands-1:continue
                    for k in 6:
                        var at:=e.lerp(c,(k+.55)/6.)
                        var away:=sun*Vector3(1.,0.,1.)
                        var tip:=at+Vector3.DOWN*rand(.352,.697)+away*rand(.063,.131)
                        var sep:=(c-e).normalized()*rand(.011,.052)
                        wash(.617,.972)
                        tri("straw",at-sep,at+sep,tip,sun.normalized())
            if not flank:
                for i in 14:
                    var u:=i/7.-1.
                    var a:=_hip_point(s,false,u,1.)-Vector3.UP*.354
                    var b:=_hip_point(s,false,u+1./7.,1.)-Vector3.UP*.354
                    beam("walnut",a,b,.102,.116)
    wash(.793,.939)
    var length:=w-d*.852
    for i in 8:
        var a:=lerpf(-length-.19,length+.19,i/8.)
        var b:=lerpf(-length-.19,length+.19,(i+1)/8.)
        var h:=plate+rise+.21-dip*.481
        rod("straw",Vector3(a,h,0.),Vector3(b,h,0.),.237,10)
        for s:float in SIDES:
            beam("walnut",Vector3(a,h+.398,-s*.226),Vector3(a,h-.665,s*1.13),.047,.056)
    wash()
