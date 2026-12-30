extends RefCounted
## Measured trunks root in floor joints. Build taper, branch collars, old
## scars, twig fans and independent crown sprays with a fixed plot seed.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Leaves = preload("res://tools/art/reclamation/leaves.gd")
var k: Kit
var horizon: Kit
var clusters: Array[Transform3D] = []
var orchard: Array[Transform3D] = []
var under: Array[Transform3D] = []
var twigs: Leaves
var scars: Leaves

func _init(kit: Kit, distant: Kit) -> void:
    k = kit
    horizon = distant
    twigs = Leaves.new(k)
    scars = Leaves.new(k)
    var still := StandardMaterial3D.new()
    still.vertex_color_use_as_albedo = true
    still.cull_mode = BaseMaterial3D.CULL_DISABLED
    still.roughness = .95
    scars.builder.set_material(still)

func build() -> void:
    var heights := [7.87,6.782,5.736,6.398]
    var bends := [Vector3(-.16,0,.074),Vector3(.49,0,-.17),Vector3(-.79,0,.31),Vector3(.91,0,.21)]
    for i in k.plan.trunks.size():
        var p: Vector3 = k.plan.trunks[i]
        var birch := k.plot=="C05"
        _tree(Vector3(p.x,.005,p.y),p.z,heights[i],Vector3(.69,0,-.199) if birch else bends[i],"birch" if birch else "aspen",i)
    if k.plot=="S04":
        _tree(k.at(-1.17,10.774),.166,5.276,Vector3(.561,0,-.181),"bark",4)
    # Off-centre regrowth beyond the back corners frames the roof break.
    _tree(k.at(k.width+1.055,-1.333),.122,5.65,Vector3(.308,0,.36),"bark",5)
    _tree(k.at(-1.236,1.29),.108,4.408,Vector3(-.21,0,.334),"bark",6)
    k.rng.seed = hash("undergrowth-"+k.plot)
    for row: Vector3 in k.plan.growth:
        var p := Vector2(row.x,row.y)
        if (row.x>k.width+.44 or row.y<0 or row.x<-.3) and k.rng.randf()<.38 and k.clear_route(p,1.19):
            _shrub(k.at(row.x,row.y),k.pick(.61,1.73))
    if k.plot=="N04":
        _shrub(k.at(7.846,9.071),1.53)
        _shrub(Vector3(5.133,.01,8.136),.464)
    k.wash()
    k.hand_off("Trunks",122)
    twigs.finish("Twigs",62,true)
    scars.finish("BarkScars",42,false)
    if not clusters.is_empty():
        _foliage("Grove",clusters,0)
    _foliage("Pear",orchard,1)
    _foliage("Scrub",under,2)

# Low limbs on the garden side spread along the masonry. Keep the old
# canopy and seed sequence above the eaves and in the field groves.
func _wall_clear(point: Vector3,index: int) -> Vector3:
    if index<4 or index>6 or k.plot not in ["S04","C05","N04"]:
        return point
    var weight := 1.0-smoothstep(3.41,4.47,point.y)
    if index==5 and point.z>-.82:
        point.x = lerpf(point.x,maxf(k.width+.724,point.x),weight)
    elif index==6 or (index==4 and point.z<k.depth+.84):
        point.x = lerpf(point.x,minf(-.729,point.x),weight)
    return point

func _tree(root: Vector3, radius: float, height: float, bend: Vector3, stock: String, index: int) -> void:
    k.rng.seed = hash(k.plot+"-stem-"+str(index))
    var fruit := stock=="bark"
    var step := height/14.0
    var last := root-Vector3.UP*.058
    var last_r := radius*1.524
    var twist := k.pick(-PI,PI)
    var trunk := PackedVector3Array()
    var widths := PackedFloat32Array()
    for j in 15:
        var t := j/14.0
        var wave := Vector3(sin(t*6.62+twist),0,cos(t*8.1+twist))*.097
        var irregularity := Vector3(k.pick(-.044,.044),0,k.pick(-.05,.05))
        var point := root + Vector3.UP*step*j + bend*(t*(t*.38+.62))+(wave+irregularity)*clampf(t*4,0,1)
        var r := radius*pow(1.027-t,.82)
        if j==0:
            r *= 1.39
        if j==1:
            r *= 1.18
        if j==14:
            r = .009
        k.wash(k.pick(.789,1.01))
        _bole(stock,last,point,last_r,r)
        if j<6:
            k.solid(("Orchard" if fruit else "RoomTree")+str(index)+"Segment"+str(j),
                (point+last)*.5,Vector3(r*1.82,(point-last).length()+.037,r*1.82),_upright(point-last))
        if not fruit and j>0 and j<9:
            _lenticels(last,point,last_r,r,stock)
        last = point
        last_r = r
        trunk.append(point)
        widths.append(r)
    horizon.branch(stock,trunk[0],trunk[5],radius*1.14,widths[5],6)
    horizon.branch(stock,trunk[5],trunk[14],widths[5],.035,5)
    k.wash()
    for j in 9:
        var angle := twist+j*2.39996
        var extent := k.pick(.42,.893)
        var dir := Vector3(cos(angle),0,sin(angle))
        var a := root+Vector3.UP*radius*k.pick(1.68,3.02)
        var b := root+dir*radius*1.779+Vector3.UP*.081
        var c := root+dir*extent
        if fruit:
            c.y = k.grade(c.x,c.z)
        var d := c.lerp(b,.45)+Vector3(k.pick(-.093,.106),-.012,k.pick(-.061,.059))
        k.branch("bark",a,b,radius*.828,radius*.442)
        k.branch("bark",b,d,radius*.427,radius*.231)
        k.branch("bark",d,c,radius*.229,.007,6)
    var n := 17 if fruit else (25 if stock=="birch" else 16)
    for j in n:
        var t := float(j)/n
        var tick := lerpf(3.35 if fruit else 2.934,13.75,t)
        var i := floori(tick)
        var base := trunk[i].lerp(trunk[i+1],tick-i)
        var angle := twist+j*2.398+k.pick(-.233,.244)
        var dir := Vector3(cos(angle),0,sin(angle))
        var cross := dir.cross(Vector3.UP)
        var span := (2.116 if stock=="birch" else (1.974 if fruit else 1.536))
        var length := span*k.pick(.664,1.05)*sqrt(1.16-t)
        var r := maxf(.011,widths[i]*k.pick(.278,.514))
        if j<2 and not fruit:
            length *= .473
        var climb := k.pick(.57,1.547) if not fruit else k.pick(.28,1.27)
        var a := base+dir*length*.426+Vector3.UP*climb*.412
        var b := base+dir*length*.791+Vector3.UP*climb*.884+cross*k.pick(-.251,.267)
        var c := base+dir*length+Vector3.UP*climb+cross*k.pick(-.369,.369)
        if fruit:
            a = _wall_clear(a,index)
            b = _wall_clear(b,index)
            c = _wall_clear(c,index)
        horizon.branch(stock,base,b,r,.014,4)
        k.branch(stock,base,a,r,r*.722,6)
        k.branch("bark",a,b,r*.738,r*.398,6)
        k.branch("bark",b,c,r*.418,.007,5)
        if not fruit and i<8:
            k.branch("iron",base,a.lerp(base,.69),r*1.14,r*.792,6)
        for m in 6:
            var foot := a.lerp(b,k.pick(.0,.867)) if m<3 else b.lerp(c,k.pick(.0,.951))
            var vec := dir*k.pick(.106,.572)+cross*(1 if m%2 else -1)*k.pick(.134,.538)
            vec.y = k.pick(-.31,.349) if stock=="birch" else k.pick(.016,.557)
            var end := _wall_clear(foot+vec,index) if fruit else foot+vec
            twigs.stem(foot,end,.008,Color(.127,.087,.042))
            var scale := k.pick(.68,1.216) if stock=="aspen" else k.pick(.791,1.33)
            _spray(end,scale,fruit)
            if m%3==1:
                var fan := foot.lerp(end,.593)+cross*k.pick(-.331,.326)+Vector3.UP*k.pick(.122,.397)
                if fruit:
                    fan = _wall_clear(fan,index)
                twigs.stem(foot.lerp(end,.39),fan,.005,Color(.159,.105,.056))
                _spray(fan,scale*.892,fruit)
            if index==4 and m==3 and i<9:
                var hang := end-Vector3.UP*.154
                k.rod("timber",end,hang,.004,5)
                k.ellipsoid("ochre",hang,Vector3(.042,.065,.041),Vector3(.12,0,.18),7)
                k.ellipsoid("reed",hang+Vector3.UP*.051,Vector3(.026,.036,.026),Vector3(.12,0,.18),6)
    _spray(trunk[14],1.165,fruit)

func _upright(v: Vector3) -> Vector3:
    var y := v.normalized()
    var x := y.cross(Vector3.BACK).normalized()
    return Basis(x,y,x.cross(y)).get_euler()

# All sections share horizontal rings. The scars sit on the actual bark
# facets so wind in the canopy cannot detach them from the trunk.
const FACETS := 12

func _bark_dir(i: int) -> Vector3:
    return Vector3(cos(TAU*i/FACETS),0,sin(TAU*i/FACETS))

func _bole(key: String,a: Vector3,b: Vector3,ra: float,rb: float) -> void:
    for i in FACETS:
        var u := _bark_dir(i)
        var v := _bark_dir(i+1)
        var normal := (b+u*rb-a-u*ra).cross(v-u).normalized()
        k.quad(key,a+u*ra,b+u*rb,b+v*rb,a+v*ra,normal)

func _lenticels(a: Vector3, b: Vector3, ra: float, rb: float, key: String) -> void:
    var n := 28 if key=="birch" else 12
    for j in n:
        var t := k.pick(.051,.944)
        var i := floori(k.pick(0,FACETS))
        var u := _bark_dir(i)
        var v := _bark_dir(i+1)
        var center := u.lerp(v,.5+.175*sin(j*2.13))
        var r := lerpf(ra,rb,t)
        var along := (b+center*rb-a-center*ra).normalized()
        var p := a.lerp(b,t)+center*r+center.normalized()*.0016
        var w := (v-u)*r*k.pick(.095,.374)
        var h := k.pick(.003,.011) if j%5 else k.pick(.014,.025)
        var col := Color(.041,.034,.026) if j%3 else Color(.178,.153,.112)
        var q := p-w-along*h*.21
        var l := p+w*.89
        var y := p+along*h
        scars.face(q,y,l,col,col,col)
        scars.face(q,l,p-along*h*.565,col,col,col)
        if j%4==1:
            var pale := Color(.638,.598,.469)
            scars.face(q,y,p+along*h*1.374,pale,pale,pale)

func _spray(point: Vector3, scale: float, fruit: bool) -> void:
    var basis := Basis.from_euler(Vector3(k.pick(-.361,.42),k.pick(-PI,PI),k.pick(-.414,.287)))
    var t := Transform3D(basis.scaled(Vector3.ONE*scale),point)
    # Faceted sprays follow the exact outer branch tips beyond 112 metres.
    # Their asymmetric outline keeps the sky visible between limbs.
    var top := t*Vector3(.064,.332,-.021)
    var bottom := t*Vector3(-.046,-.311,.069)
    var first := t*Vector3(-.346,0,-.261)
    var last := first
    var value := .826+.22*sin(point.x*14.2+point.y*5.5)
    for q: Vector3 in [t*Vector3(.081,.066,-.354),t*Vector3(.382,.07,.132),t*Vector3(-.059,-.013,.423),first]:
        horizon.wash(value*1.13)
        horizon.tri("field",last,q,top,(q+last+top)/3-point)
        horizon.wash(value*.872)
        horizon.tri("field",last,q,bottom,(last+q+bottom)/3-point)
        last = q
    horizon.wash()
    if fruit:
        orchard.append(t)
    else:
        clusters.append(t)

# Preserve each plant's spot. Train the short shoots along the nearest
# exterior face so their leaf fans do not appear inside a sound wall.
func _garden_tip(at: Vector3,p: Vector3) -> Vector3:
    if at.x>k.width:
        p.x = maxf(p.x,k.width+.38)
    elif at.x<0:
        p.x = minf(p.x,-.38)
    if at.z<0:
        p.z = minf(p.z,-.38)
    return p

func _shrub(at: Vector3,h: float) -> void:
    for i in 8:
        var a := i*2.39996
        var p := at+Vector3(cos(a)*.47,k.pick(.335,.714),sin(a)*.47)*h
        var q := p+Vector3(cos(a)*.115,k.pick(.125,.351),sin(a)*.115)*h
        p = _garden_tip(at,p)
        q = _garden_tip(at,q)
        k.branch("bark",at,p,.019,.008,5)
        twigs.stem(p,q,.008,Color(.109,.092,.054))
        for point: Vector3 in [p,q,p.lerp(at,.39)]:
            var rot := Basis(Vector3.UP,k.pick(-PI,PI))
            var scale := clampf(h*.92,.64,1.241)
            if at.x<0 or at.x>k.width or at.z<0:
                var clear := maxf(-point.z,maxf(-point.x,point.x-k.width))
                scale = minf(scale,maxf(.26,(clear-.053)*1.44))
            under.append(Transform3D(rot.scaled(Vector3.ONE*scale),point))

func _foliage(label: String, bank: Array[Transform3D], kind: int) -> void:
    var dark := [Color(.103,.153,.037),Color(.086,.139,.039),Color(.061,.108,.041)][kind] as Color
    var sun := [Color(.42,.466,.129),Color(.301,.352,.078),Color(.214,.302,.082)][kind] as Color
    if k.plot=="N04":
        dark = dark.lerp(Color(.039,.073,.033),.44)
        sun = sun.lerp(Color(.265,.403,.104),.39)
    var close := Leaves.new(k)
    var distant := Leaves.new(k)
    for j in 6:
        var angle := j*2.3999
        var v := Vector3(cos(angle),0,sin(angle))
        var wide := v.cross(Vector3.UP)
        var rad := k.pick(.229,.427)
        var end := v*rad+Vector3.UP*k.pick(-.169,.276)
        close.stem(Vector3.ZERO,end,.0035,Color(.119,.106,.048))
        for i in 7:
            var p := end*((i+1)/7.0)
            var side := 1 if i%2 else -1
            var delta := v*k.pick(.044,.126)+wide*(side*k.pick(.044,.13))
            delta.y = k.pick(-.142,.059)
            var color := dark.lerp(sun,clampf(.33+p.y*1.46+k.pick(-.244,.471),0,1))
            close.leaflet(p,delta,k.pick(.048,.079),color,k.pick(-1.385,1.484))
        var base := end*.545
        var hue := dark.lerp(sun,clampf(.406+base.y*2.1,0,1))
        distant.leaflet(base-wide*.09,end*.582+wide*.165-Vector3.UP*.144,.166,hue,k.pick(-1.03,.964))
        distant.leaflet(base+wide*.065,end*.468-wide*.169+Vector3.UP*.206,.192,hue,k.pick(-.942,1.02))
    close.instances(label+"Leaves",bank,37,kind!=2)
    distant.instances(label+"Crown",bank,132,kind!=2,37)
