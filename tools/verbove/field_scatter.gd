extends RefCounted
## Small, streamed yard and interior dressing, using the same CC0 source
## meshes and texture budgets as Verbove's houses, hedges and river banks.
const Land=preload("res://scripts/verbove/land.gd")
const Sites=preload("res://scripts/terrain/verbove_farmsteads.gd")
const Salvage=preload("res://tools/verbove/salvage.gd")
const Fallout=preload("res://tools/verbove/fallout.gd")
var land:Land
var stock:Salvage
var drift:Fallout
var rng:=RandomNumberGenerator.new()
var site:Dictionary
var transform:Transform3D
var yaw:float
var w:float
var d:float
var big:bool
var props:int
var green:int

func rand(a:float,b:float) -> float:
    return rng.randf_range(a,b)

func scatter(parent:Node3D,ground:Land,assets:Salvage,scraps:Fallout) -> Dictionary:
    land=ground
    stock=assets
    drift=scraps
    var counts:={}
    for item:Dictionary in Sites.SITES:
        site=item
        yaw=deg_to_rad(site.angle)
        transform=Sites.foundation(site,land)
        w=site.span.x*.5
        d=site.span.y*.5
        big=Sites.barn(site)
        var anchor:=Node3D.new()
        anchor.name="Yard"+str(site.id)
        anchor.transform=transform
        parent.add_child(anchor)
        rng.seed=hash(site.id+"/drift")
        drift.rng.seed=hash(site.id+"/rain")
        drift.base=transform
        drift.grade=Callable()
        var old:=drift.total
        props=0
        green=0
        _floor()
        _workshop()
        drift.grade=land.ground
        _eaves()
        _yard()
        _windbreaks()
        drift.flush(anchor,39.)
        counts[site.id]=[props,green,drift.total-old]
    print("FIELD DRESSING ",counts)
    return counts

func _floor() -> void:
    # Wind along the edges of the floor, and vegetation where the damaged
    # back bays are exposed to daylight. The centre stays navigable.
    for i in (17 if big else 7):
        var s:=1. if i%2==0 else -1.
        var side:=rand(-d+.513,d-.497)
        var at:=Vector3(s*(w-rand(.37,1.321)),.0,side)
        if i%3==0:at=Vector3(rand(-w+.438,w-.438),.0,-d+rand(.327,1.153))
        if not big and at.z>d-.911 and absf(at.x)<1.35:continue
        drift.pieces(at,rand(.311,1.218),rng.randi_range(27,58),true)
        if i%4==0:drift.page(at+Vector3.UP*.006,rand(0.,PI),rand(.51,.937),i%8==0)
        var exposure:=rand(.0,1.)<(.517 if big else .379)
        if exposure:
            var limit:=3 if site.kind in ["timber","thatch","byre"] else 1
            for j in limit:
                var p:=at+Vector3(rand(-.321,.367),-.01,rand(-.274,.318))
                if absf(p.x)<(1.4 if big else 1.1) and p.z>-.91:continue
                var kind:="grass" if j==1 else ("nettles" if j==2 else "weed")
                stock.place(kind,transform*p,rand(.78,1.576),rand(-PI,PI))
                green+=1
    if big:
        for i in 6:
            var centre:=Vector3(rand(-w+.88,w-.88),0.,rand(-d+.946,d-.684))
            drift.pieces(centre,rand(.48,1.58),rng.randi_range(32,77),i%2==0)

func _inside(kind:String,x:float,z:float,y:=.0,angle:=.0,fallen:=false,scale:=1.) -> void:
    var roll:=0.
    var tilt:=0.
    if kind=="saw" or kind=="broom" or kind=="spade":
        tilt=PI*.5
        y+=.056*scale if kind=="broom" else .022*scale
    if fallen:
        roll=PI*.5
        y+=float({"tin":.059,"seat":.219,"drum":.315,"pail":.192,"milk":.105}[kind])*scale
    stock.place(kind,transform*Vector3(x,y,z),scale,angle+yaw,roll,-1,tilt)
    props+=1

func _bench(x:float,z:float,mode:String) -> void:
    match mode:
        "repair":
            _inside("oiler",x-.51,z+.081,.802,.2)
            _inside("saw",x+.206,z,.802,-.178)
            _inside("tin",x+.551,z-.125,.801,-1.49,true)
            _inside("oil",x-.286,z-.109,.803,-.38)
            _inside("stool",x+.151,z+.877,0.,.492)
        "milk":
            _inside("pot",x-.172,z,.8,.32)
            _inside("milk",x+.417,z+.067,.8,-.856)
            _inside("tin",x-.558,z+.067,.802,.046)
            _inside("milk",x+.351,z+.829,.0,-.214,true)
            _inside("pail",x-.149,z+.618)
        "seed":
            _inside("clay",x-.367,z-.06,.802,.38)
            _inside("water",x+.273,z+.022,.803,1.459)
            _inside("tin",x+.411,z+.161,.802,-1.058,true)
            _inside("seat",x-.17,z+.915,0.,.301,site.id=="HighRidge")
    drift.pieces(Vector3(x,0.,z+.697),.678,43,false)

func _workshop() -> void:
    match site.id:
        "LongStubble":
            _bench(w-1.716,.412,"repair")
            _inside("drum",w-1.11,-1.568,0.,-.258)
            _inside("drum",w-2.214,-1.792,0.,-1.307,true)
            _inside("broom",-.788,-d+1.617,0.,1.071)
            _inside("seat",-w+2.728,d-1.635,0.,1.524,true)
            _inside("pail",2.839,-d+1.283)
            _inside("oil",w-1.211,-d+.551,.674,.182)
        "SledWay":
            _inside("milk",2.59,-1.364)
            _inside("milk",2.226,-.877,0.,1.37,true)
            _inside("pail",3.323,-1.339,0.,.188,true)
            _inside("spade",-2.783,-.884,0.,-.388)
            _inside("broom",-2.718,-1.184,0.,-1.863)
            _inside("seat",-w+2.301,.467,0.,1.312,true)
            _inside("drum",w-1.31,-.082)
            _inside("tin",w-1.967,-.237,0.,1.761,true)
        "Barley":
            _inside("spade",-3.871,-1.786,0.,.618)
            _inside("oil",-3.245,-1.47)
            _inside("drum",w-1.172,1.169,.0,.392,true)
            _inside("pail",w-1.291,.284)
            _inside("stool",w-2.977,-.461)
            _inside("tin",w-2.412,-.453,0.,-.524,true)
        "HighRidge":
            _bench(.387,-d+.674,"seed")
            _inside("pail",-w+1.07,-d+1.415)
            _inside("broom",-w+2.619,-d+1.793,.0,.922)
            _inside("clay",-w+1.201,-d+.638,.675)
            _inside("water",w-2.784,d-1.028,0.,1.217)
        "Wagon":
            _bench(.788,-d+.737,"repair")
            _inside("pail",-1.168,-.411)
        "Bee":
            _inside("tin",1.06,-d+.631,.674,.4)
            _inside("pot",1.486,-d+.559,.674,-.224)
            _inside("stool",-1.127,-.311,.0,-.536)
            _inside("milk",-1.817,.118,.0,.819,true)
        "Milk":
            _bench(-.341,-d+.712,"milk")
            _inside("broom",1.438,-.693,.0,.391)
        "LowerChalk":
            _bench(-1.471,-d+.714,"repair")
            _inside("drum",2.431,-.154,0.,.433)
            _inside("oil",2.103,.326)
        "Hops":
            _inside("water",-1.507,-d+.655,.674,1.339)
            _inside("clay",-1.113,-d+.656,.674)
            _inside("pail",1.808,-.524)
            _inside("broom",-1.636,-1.181,.0,.211)
        "Pear":
            _inside("pot",1.221,-d+.612,.674)
            _inside("tin",.811,-d+.581,.674,.717,true)
            _inside("clay",1.327,-.259)
            _inside("pail",-1.746,-.031)
        "Birch":
            _bench(1.21,-d+.697,"repair")
            _inside("spade",-1.576,-.628,0.,.323)
        "Rye":
            _bench(-1.469,-d+.648,"seed")
            _inside("pail",1.751,-.41,.0,1.367,true)
            _inside("broom",.877,-.126,.0,.457)
    for i in (8 if big else 3):
        var side:=1. if i%2 else -1.
        _inside("tin",side*rand(w*.67,w-.28),rand(-d+.614,d-.481),0.,rand(-PI,PI),i%3!=0,rand(.798,1.))

func _outside(kind:String,loc:Vector2,scale:float,angle:=INF,roll:=0.) -> void:
    var p:Vector2=site.at+loc.rotated(-yaw)
    var edge:=maxf(absf(loc.x)-w,absf(loc.y)-d)
    if edge<.086 or Land.Roads.reserved(p,.263) or Land.Roads.Fields.access_reserved(p,.52):return
    var width:=1.51 if big else 1.001
    if kind in ["thorn","drum","stump","limb","rock","seat"]:width+=.778*scale
    if Geometry2D.get_closest_point_to_segment(p,site.lane,Sites.threshold(site)).distance_to(p)<width:return
    if Land.Roads.lot_at(p,.041) in [0,1,2]:return
    var facing:=rand(0.,TAU) if is_inf(angle) else angle+yaw
    var offset:=-.018 if kind in Salvage.GREEN else -.004
    var tilt:=0.
    if kind=="spade":
        tilt=PI*.5
        offset=.024
    if roll!=0.:
        offset={"drum":.309,"tin":.062,"seat":.22,"pail":.18}[kind]
    var pos:=land.here(p,offset*scale)
    stock.place(kind,pos,scale,facing,roll,-1,tilt)
    if kind in Salvage.GREEN:green+=1
    else:props+=1

func _eaves() -> void:
    var phase:=rand(0.,TAU)
    for side in 4:
        var s:float=-1. if side%2 else 1.
        var extent:=w if side<2 else d
        var count:=ceili(extent*4.32)
        for i in count:
            var t:=lerpf(-extent,extent,(i+rand(.013,.987))/count)
            if side==0 and absf(t)<site.opening*.5+.642:continue
            var radial:=Vector2(0,s) if side<2 else Vector2(s,0)
            var at:=Vector2(t,d*s) if side<2 else Vector2(w*s,t)
            var mass:=.57+.28*sin(t*1.063+phase+side)+.176*cos(t*.541+phase)
            if rand(0.,1.)>mass+.154:continue
            var spot:=at+radial*rand(.173,.789)
            if mass>.689 and rng.randf()<.39:
                _outside("thorn",spot+radial*rand(.337,.922),rand(.572,1.08))
            elif rng.randf()<.14:
                _outside("twig",spot,rand(.677,1.091))
            for j in rng.randi_range(4,7):
                var q:=spot+radial*rand(-.283,.56)+radial.orthogonal()*rand(-.569,.569)
                var key:String=["grass","nettles","grass","weed","fern","nettles","grass"][j]
                var size:=rand(.97,1.968)
                if key=="nettles":size*=1.784
                elif key=="fern":size*=.806
                _outside(key,q,size)
            if i%3==0:
                drift.pieces(Vector3(spot.x,0.,spot.y),.747,27,true)
    for i in (6 if big else 3):
        var s:=1. if i%2==0 else -1.
        var spot:=Vector2(s*rand(w-.331,w+.871),rand(-d,d+1.148))
        _outside("rock" if i%2 else "thorn",spot+Vector2(s*.652,0.),rand(.171,.388) if i%2 else rand(.792,1.148))
        for j in 7:_outside("grass",spot+Vector2.from_angle(rand(.0,TAU))*rand(.09,1.481),rand(1.051,2.099))

func _yard() -> void:
    var s:float=1. if site.id in ["LongStubble","HighRidge","Bee","Rye","Pear","Wagon"] else -1.
    var spot:=Vector2(s*(w-.964),d+1.362)
    if site.id=="LowerChalk":spot=Vector2(-w+.451,d+.871)
    if site.id=="Wagon":spot=Vector2(w+.149,d+1.318)
    var recipes:={"LongStubble":["drum","pail","tin"],"HighRidge":["clay","water","pail"],
        "SledWay":["pail","milk","tin"],"Barley":["stump","twig","oil"],"Rye":["spade","stump","tin"],
        "Wagon":["drum","oil","tin"],"Milk":["milk","pail","pot"],"Birch":["stump","twig","tin"],
        "Pear":["pail","water","clay"],"Hops":["spade","clay","twig"],"Bee":["clay","stump","pot"],
        "LowerChalk":["drum","oil","tin"]}
    var outside:Array=recipes[site.id]
    for i in outside.size():
        var key:String=outside[i]
        var q:=spot+Vector2((i-1)*s*.633,rand(-.418,.426))
        var tip:=PI*.5 if key=="tin" or (site.id=="Wagon" and key=="drum") else .0
        _outside(key,q,rand(.874,1.117),rand(-PI,PI),tip)
    drift.pieces(Vector3(spot.x,0.,spot.y),1.468,73,true)
    if big:
        var sideways:=Vector2((w+1.497)*s,rand(-d,d))
        _outside("limb",sideways,rand(.692,.948),PI*.5+.112)
        _outside("stump",sideways+Vector2(.49*s,-1.892),.853)
        _outside("thorn",sideways+Vector2(.34,1.761),1.18)
        # A broken grass seam either side of the lane with plant-free ruts.
        var door:=Vector2(0.,d)
        var lane:Vector2=(site.lane-site.at).rotated(yaw)
        var axis:=door.direction_to(lane)
        for i in ceili(lane.distance_to(door)*1.387):
            var bank:=1. if i%2 else -1.
            var q:=door.lerp(lane,rand(.101,.994))+axis.orthogonal()*bank*rand(1.837,3.413)
            _outside("grass",q,rand(1.013,2.1))
            _outside("nettles",q+axis*.236,rand(1.223,2.911))
            if i%6==0:_outside("fern",q-axis*.24,1.16)

func _windbreaks() -> void:
    # Taller, less regular clumps collect at fence returns, drip lines and
    # the collapsed end of the byre. A break in front links each lane to its door.
    var pockets:Array
    match site.id:
        "LongStubble":pockets=[[-w-.443,d-.729],[-w-1.93,d+2.337],[w-.18,d+.655],[w+.726,-1.361]]
        "SledWay":pockets=[[w-2.371,d+.671],[-w+1.517,d+.271],[w+.618,d+3.755],[-w-1.613,.21]]
        "HighRidge":pockets=[[w-.248,d+.614],[w-.867,d+2.182],[-w-.28,d+1.246],[-w+.747,d+5.038]]
        "Barley":pockets=[[w-1.529,d+.827],[-w+.046,d+.718],[w+2.488,d-1.321],[.988,-d-.772]]
        "Wagon":pockets=[[-w-.285,d+.398],[w+.267,d-1.314]]
        "Bee":pockets=[[-w-.448,d+.509],[w+.071,d+.658]]
        "Milk":pockets=[[-w+.196,d+.492],[w+.39,-d+.696]]
        "Hops":pockets=[[w-.381,d+.38],[-w-.313,d+.177]]
        "Rye":pockets=[[-w+.162,d+.919],[w+.152,-.719]]
        "LowerChalk":pockets=[[w-.658,d+.417],[-w-.31,d-.699]]
        "Pear":pockets=[[w+.266,d-.75],[-w-.173,d+.438]]
        "Birch":pockets=[[-w-.152,d+.359],[w+.943,d-.971]]
    for row:Array in pockets:
        var at:=Vector2(row[0],row[1])
        _outside("thorn",at,rand(.758,1.051) if big else rand(.543,.776))
        for j in 28:
            var q:=at+Vector2.from_angle(rand(0.,TAU))*rand(.021,1.747)
            if j%5==0:_outside("fern",q,rand(.756,1.246))
            elif j%2==1:_outside("nettles",q,rand(1.83,3.723))
            else:_outside("grass",q,rand(1.069,2.458))
        drift.pieces(Vector3(at.x,0.,at.y),1.163,46,true)
