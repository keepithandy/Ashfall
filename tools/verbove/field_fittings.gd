extends "res://tools/verbove/field_roofs.gd"
## Fixed agricultural fittings, with an unbroken centre aisle. Hand tools,
## hay and broken crockery have no collision. Fixed racks and worktops do.

func _rake(x:float,z:float,pitchfork:bool) -> void:
    var start:=Vector3(x,.039,z)
    var dir:=Vector3(rand(-.241,.278),1.674,-.339)
    var b:=start+dir
    rod("oak",start+dir*.157,b,.023,7)
    if pitchfork:
        rod("oil",start+dir*.157,start+dir*.259,.024,7)
        for s:float in [-1.,0.,1.]:
            var p:=start+dir*.136+Vector3.RIGHT*s*.103
            rod("oil",p,start+dir*.172,.012,5)
            rod("oil",p,start+Vector3.RIGHT*s*.121,.009,5)
    else:
        var center:=start+dir*.026
        box("walnut",center,Vector3(.597,.053,.046))
        rod("wood",center,start+dir*.296,.023,6)
        for i in 11:
            var tooth:=center+Vector3.RIGHT*(i-5)*.052
            rod("wood",tooth,tooth+Vector3(0,-.05,.119),.009,5)

func _wheel(hub:Vector3,radius:float,yaw:float,broken:bool) -> void:
    var frame:=Basis.from_euler(Vector3(-.184,yaw,.137))
    var spokes:=12
    for i in spokes*2:
        if broken and i in [2,3,4]:continue
        var angle:=i*PI/spokes
        var next:=(i+1)*PI/spokes
        var a:=frame*Vector3(cos(angle),sin(angle),0.)
        var b:=frame*Vector3(cos(next),sin(next),0.)
        wash(.713,.927)
        beam("oak",hub+a*radius,hub+b*radius,.062,.069)
        rod("oil",hub+a*(radius+.034),hub+b*(radius+.034),.016,5)
        if i%2==0:
            var pivot:=hub+a*.063
            rod("wood",pivot,hub+a*radius,.024,6)
    wash()
    rod("walnut",hub-frame.z*.131,hub+frame.z*.146,.094,10)
    rod("rust",hub+frame.z*.116,hub+frame.z*.164,.071,10)

func _bench(from:Vector3,length:float) -> void:
    # Local origin at the centre of the floor under the bench.
    for s:float in SIDES:
        for t:float in SIDES:
            var foot:=from+Vector3(s*(length*.5-.108),0.,t*.252)
            beam("walnut",foot+Vector3(.025,0.,t*.061),foot+Vector3.UP*.793,.079,.084)
        box("walnut",from+Vector3(0.,.627,s*.252),Vector3(length,.112,.058))
    for i in 4:
        wash(.68,.957)
        box("wood",from+Vector3(0.,.761,(i-1.5)*.178),Vector3(length+rand(.024,.113),.078,.169))
    wash()
    solid("Worktop",from+Vector3(0,.4,0),Vector3(length,.8,.67))

func _rack(x:float,z:float,length:float,tiers:int) -> void:
    for s:float in SIDES:
        for k:float in SIDES:
            box("walnut",Vector3(x+s*(length-.093)*.5,1.031,z+k*.239),Vector3(.067,2.062,.067))
    for i in tiers:
        var level:=.168+i*.475
        for j in 3:
            wash(.632,.956)
            if i==tiers-1 and j==2:continue
            box("oak",Vector3(x,level,z+.148*(j-1)),Vector3(length,.054,.143))
        box("wood",Vector3(x,level-.069,z+.237),Vector3(length,.074,.041))
    wash()
    solid("Rack",Vector3(x,1.021,z),Vector3(length,2.043,.563))
    beam("wood",Vector3(x-length*.5,.08,z-.285),Vector3(x+length*.5,1.951,z-.285),.08,.039)
    if length>1.2:crate(Vector3(x-.196,.195,z),.105)
    if tiers>2:crate(Vector3(x+.19,1.145,z),-.059)

func _manger(x:float,z:float,length:float,damaged:bool) -> void:
    var start:=x-length*.5
    for s:float in SIDES:
        var post_x:=x+s*(length-.122)*.5
        box("walnut",Vector3(post_x,.877,z-.217),Vector3(.137,1.752,.114))
        box("wood",Vector3(post_x,.419,z+.162),Vector3(.094,.511,.764))
        box("walnut",Vector3(post_x,.25,z+.411),Vector3(.104,.5,.101))
        box("walnut",Vector3(x,.384,z+.155+s*.315),Vector3(length,.376,.054),Vector3(-s*.261,0,0))
        beam("wood",Vector3(post_x,.594,z-.081),Vector3(post_x,1.495,z+.49),.087,.081)
    box("wood",Vector3(x,.197,z+.161),Vector3(length,.052,.646))
    box("wood",Vector3(x,1.505,z+.49),Vector3(length,.095,.103),Vector3(0,0,-.059 if damaged else 0.))
    box("wood",Vector3(x,.578,z-.081),Vector3(length,.097,.111))
    var bars:=ceili(length/.209)
    for i in bars:
        if damaged and (i>bars*.56 or i==3):continue
        if rand(.0,1.)<.098:continue
        wash(.649,.958)
        var u:=start+(i+.5)*length/bars
        rod("oak",Vector3(u,.58,z-.071),Vector3(u+rand(-.057,.044),1.49,z+.49),.026,6)
    wash()
    solid("Manger",Vector3(x,.737,z+.118),Vector3(length,1.47,.786))

func _stalls() -> void:
    for i in 4:
        var x:=-w+2.63+i*4.243
        _manger(x,-d+.681,3.16,i==1 or i==3)
        _straw(Vector3(x,.232,-d+.868),1.272,.269,.486 if i!=2 else .241)
    for i in 6:
        var x:=-w+1.168+i*3.122
        if absf(x)<gate+.47:continue
        var len:=rand(2.481,3.52)
        var start:=Vector3(x,.0,-d+1.411)
        var end:=start+Vector3.BACK*len
        rod("oil",start,start+Vector3.UP*1.142,.056,7)
        rod("oil",end,end+Vector3.UP*1.182,.056,7)
        for h:float in [.478,1.073]:
            rod("rust",start+Vector3.UP*h,end+Vector3.UP*(h-.07),.041,7)
        solid("Stall",(start+end)*.5+Vector3.UP*.568,Vector3(.103,1.136,len))
    for i in 2:
        var at:=Vector3(-w+1.531,0.,d-1.678-i*1.263)
        _straw(at,1.149,.97,.378)
    _wall_hooks(-w*.657,d-.182,4)

func _wall_hooks(x:float,z:float,n:int) -> void:
    box("wood",Vector3(x,1.553,z),Vector3(.229*n,.097,.076))
    for i in n:
        var p:=Vector3(x+.229*(i-(n-1)*.5),1.551,z)
        rod("oil",p,p+Vector3(0,.039,-.163),.014,5)

func _straw(at:Vector3,radius_x:float,radius_z:float,height:float) -> void:
    # Broken clumps of the old hay crop with wisped, irregular edges.
    var centre:=at+Vector3(radius_x*.085,height,radius_z*.131)
    var ring:Array[Vector3]=[]
    for i in 19:
        var t:=TAU*i/19.
        var r:=rand(.854,1.047)
        ring.append(at+Vector3(cos(t)*radius_x,.01,sin(t)*radius_z)*r)
    for i in 19:
        var low:=ring[i]
        var next:=ring[(i+1)%19]
        var n:=(next-centre).cross(low-centre).normalized()
        wash(.701,1.084)
        tri("straw",centre,low,next,n)
        for j in 9:
            var p:=low.lerp(next,rand(0.,1.)).lerp(centre,rand(-.097,.976))
            p.y=maxf(p.y,at.y+.009)
            var bent:=p+Vector3(rand(-.191,.164),rand(.018,.146),rand(-.169,.162))
            var side:=Vector3(rand(.01,.037),.0,rand(-.03,.013))
            tri("straw",p-side,p+side,bent,Vector3.UP)
    wash()

func _loft(sign_x:float) -> void:
    var inner:=sign_x*(gate+1.131)
    var outer:=sign_x*(w-.213)
    var level:=plate-.461
    var seats:=4
    for i in seats:
        var z:=lerpf(-d+.308,d-.279,float(i)/(seats-1))
        var from:=Vector3(inner,level,z)
        var to:=Vector3(outer,level,z)
        beam("walnut",from,to,.162,.176)
        for p in [from,to]:
            var foot:=Vector3(p.x,0.,p.z)
            block("walnut",foot+Vector3.UP*level*.5,Vector3(.162,level,.161))
            beam("wood",p-Vector3.UP*.896,p+Vector3.RIGHT*signf(inner+outer-2.*p.x)*.984,.124,.116)
    for x:float in [inner,outer]:
        box("walnut",Vector3(x,level,0.),Vector3(.148,.197,2.*d-.454))
    var n:=ceili(absf(outer-inner)/.229)
    var width:=absf(outer-inner)/n
    for j in n:
        var x:=inner+sign_x*(j+.5)*width
        wash(.644,.92)
        var start:=-d+.161
        var end:=d-.111
        if j%7==0 or j==2:end-=rand(1.21,3.021)
        if j>n-4:start+=rand(.141,3.15)
        box(plank,Vector3(x,level+.117,(start+end)*.5),Vector3(width-.013,.058,end-start))
    wash()
    for k in 2:
        var x:=lerpf(inner,outer,.67)
        var z:=-1.8+k*2.281
        _straw(Vector3(x,level+.154,z),1.13,1.014,.739)
    # Failed front rim, tied back at the third post.
    beam("wood",Vector3(inner,level+.191,d-.389),Vector3(outer,level-.416,d-.184),.127,.093)
    var edge:=Vector3(inner,level+.174,-d+.379)
    beam("walnut",edge,edge+Vector3.UP*.832,.095,.097)
    beam("wood",edge+Vector3.UP*.769,edge+Vector3(.08,.271,d*1.313),.099,.091)

func _hive(p:Vector3,yaw:float,finish:String) -> void:
    var turn:=Vector3(0,yaw,0)
    var face:=Basis(Vector3.UP,yaw)
    for s:float in SIDES:
        box("walnut",p+face*Vector3(.218*s,.113,0.),Vector3(.082,.232,.563),turn)
    box("wood",p+Vector3.UP*.243,Vector3(.713,.085,.619),turn)
    for i in 4:
        wash(.685,.901)
        box(finish,p+Vector3.UP*(.314+i*.119),Vector3(.632,.114,.527),turn)
    wash()
    box("oil",p+face*Vector3(.0,.343,.268),Vector3(.337,.04,.033),turn)
    box("oak",p+face*Vector3(.0,.302,.329),Vector3(.46,.031,.192),turn)
    box("wood",p+Vector3.UP*.776,Vector3(.683,.089,.621),turn)
    box("zinc",p+face*Vector3(.042,.84,-.031),Vector3(.738,.054,.693),Vector3(-.057,yaw,-.076))
    solid("Hive",p+Vector3.UP*.411,Vector3(.64,.83,.58),turn)

func _case_stack(x:float,z:float,n:int) -> void:
    var angle:=rand(-.19,.19)
    for i in n:crate(Vector3(x+rand(-.027,.027),.284*i,z),angle+rand(-.111,.111))
    if n>=2:solid("Crates",Vector3(x,n*.139,z),Vector3(.623,n*.28,.418),Vector3(0.,angle,0.))

func _woodpile(x:float,z:float,n:int) -> void:
    var layers:=mini(5,n)
    for j in layers:
        for i in n-j:
            var p:=Vector3(x+(i-(n-j-1)*.5)*.201,.094+j*.165,z)
            var delta:=Vector3.BACK*rand(.247,.369)
            wash(.68,1.041)
            rod("walnut",p-delta,p+delta,rand(.081,.107),7)
            rod("oak",p+delta,p+delta+Vector3.BACK*.006,.073,7)
    wash()
    solid("Firewood",Vector3(x,layers*.081,z),Vector3(n*.168,layers*.164,.571))

func fittings() -> void:
    match site.id:
        "LongStubble":
            _loft(-1.)
            _woodpile(-w+1.811,-d+.719,11)
            _straw(Vector3(-w+2.,0.,-.461),1.723,1.944,.968)
            _straw(Vector3(-w+2.471,.0,1.486),1.397,1.272,.394)
            _wheel(Vector3(w-3.152,.68,-d+.491),.642,-.074,false)
            _rack(w-1.458,-d+.546,2.184,4)
            _bench(Vector3(w-1.716,0.,.412),2.21)
            _rake(1.867,-d+.653,false)
            _rake(1.517,-d+.871,true)
            _case_stack(-1.078,-d+.529,3)
            _case_stack(-1.804,-d+.62,1)
        "Barley":
            _loft(-1.)
            for i in 3:
                _straw(Vector3(-w+2.486,0.,-d+2.061+2.457*i),1.923,1.89,rand(.654,1.412))
            _manger(w-2.238,-d+.676,3.331,true)
            _straw(Vector3(w-2.153,.21,-d+.852),1.416,.268,.498)
            _straw(Vector3(w-2.469,.0,-d+2.462),1.878,1.354,.36)
            _straw(Vector3(.126,0.,-d+1.391),1.483,1.12,.579)
            _rake(-2.341,-d+.692,true)
            _rake(-2.74,-d+.697,false)
            _case_stack(-1.82,-d+.985,2)
        "SledWay":_stalls()
        "HighRidge":
            _bench(Vector3(.387,.0,-d+.674),2.12)
            _rack(-w+1.469,-d+.662,2.151,3)
            _woodpile(-w+1.672,d-.67,9)
            _straw(Vector3(w-1.768,0.,-d+1.623),1.368,1.313,.926)
            _straw(Vector3(w-2.074,0.,.551),1.52,1.354,.443)
            _wheel(Vector3(-2.028,.607,-d+.573),.57,.0,true)
            _case_stack(2.176,-d+.696,3)
            _case_stack(2.9,-d+.948,2)
            _rake(3.613,-d+.594,false)
        "Wagon":
            _wheel(Vector3(-1.52,.547,-d+.552),.51,-.227,true)
            _bench(Vector3(.788,0.,-d+.737),1.829)
            _wall_hooks(-1.641,d-.178,4)
        "Bee":
            _hive(Vector3(-1.441,.0,-d+.663),-.08,"teal")
            _hive(Vector3(-.498,.0,-d+.716),.096,"trim")
            _rack(1.048,-d+.616,1.628,3)
        "Milk":
            _bench(Vector3(-.341,0.,-d+.712),2.133)
            _case_stack(1.328,-d+.576,2)
        "LowerChalk":
            _bench(Vector3(-1.471,.0,-d+.714),2.216)
            _woodpile(1.469,-d+.716,9)
        "Hops":
            _rack(-1.316,-d+.655,2.11,4)
            _case_stack(.844,-d+.669,3)
            _case_stack(1.546,-d+.753,4)
            _case_stack(1.019,-d+1.216,1)
        "Pear":
            _rack(1.132,-d+.651,1.791,4)
            for i in 3:_case_stack(-1.784+i*.691,-d+.618,[2,4,3][i])
            _case_stack(-1.326,-d+1.194,2)
        "Birch":
            _woodpile(-1.311,-d+.569,9)
            _bench(Vector3(1.21,0.,-d+.697),1.805)
            _wall_hooks(1.672,d-.172,5)
        "Rye":
            _bench(Vector3(-1.469,0.,-d+.648),1.977)
            _rake(.813,-d+.673,true)
            _rake(1.33,-d+.698,false)
            _straw(Vector3(1.969,.0,-d+.701),.562,.484,.397)
    batch("Fittings",178. if big else 123.)
