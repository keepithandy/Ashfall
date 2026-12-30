extends RefCounted
## Fractured masonry, snapped rafters and floor deposits. Small chips are
## cosmetic; block off only the deep heaps. Keep traffic and door stances free.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Leaves = preload("res://tools/art/reclamation/leaves.gd")
var k: Kit
var litter: Leaves
var bits: Array[Transform3D] = []

func _init(kit: Kit) -> void:
    k = kit
    litter = Leaves.new(k)

func build() -> void:
    k.rng.seed = hash("fall-"+k.plot)
    for p: Vector3 in k.plan.rubble:
        _heap(k.at(p.x,p.y),p.z*1.86,p.z*1.315,22)
    match k.plot:
        "S04":
            _heap(k.at(7.362,9.628),.699,.512,73)
            _heap(k.at(8.488,8.648),.438,.321,31)
            _heap(Vector3(7.606,.006,7.788),.376,.477,36)
            _heap(Vector3(6.997,.006,8.761),.281,.227,16)
            _board(Vector3(7.516,.062,7.172),Vector3(7.727,.689,8.202),.157)
            _board(k.at(7.676,10.47,.037),k.at(7.132,9.433,.526),.122)
            _board(k.at(5.452,9.772,.071),k.at(6.706,9.459,.325),.156)
            _broken_sill()
        "C05":
            _heap(k.at(5.857,8.684),.567,.297,63)
            _heap(k.at(6.781,8.756),.513,.418,56)
            _heap(k.at(7.461,8.186),.454,.377,39)
            _heap(Vector3(4.197,.009,7.989),.271,.185,17)
            _board(k.at(4.489,9.953,.055),k.at(5.967,8.514,.483),.152)
            _board(k.at(5.047,9.776,.061),k.at(6.408,8.539,.38),.093)
            _board(k.at(5.854,8.611,.353),k.at(7.281,9.193,.124),.157)
            _board(k.at(4.394,9.76,.077),k.at(4.838,10.141,.066),.112)
            _board(Vector3(4.618,.037,7.718),Vector3(4.799,.141,8.264),.189,"frame")
            _board(Vector3(4.428,.042,7.765),Vector3(4.604,.136,8.221),.167,"blue")
            _brick(Vector3(5.749,.051,6.909),.241,.105,.076,.33,"spall")
        "N04":
            _heap(k.at(7.309,9.294),.584,.432,56)
            _heap(k.at(3.367,9.248),.488,.308,47)
            _heap(Vector3(4.334,.004,8.112),.256,.133,12)
            _heap(Vector3(7.12,.004,5.857),.362,.266,18)
            _board(k.at(5.862,10.929,.192),k.at(7.537,10.831,.05),.109)
    for corners: Vector2 in [Vector2(-.519,-.51),Vector2(k.width+.474,-.504),Vector2(k.width+.544,k.depth*.416)]:
        _heap(k.at(corners.x,corners.y),k.pick(.368,.572),k.pick(.11,.334),24)
    k.wash()
    k.hand_off("Collapse",59)
    _detritus()
    k.hand_off("Splinters",27)
    _dry_leaves()

func _heap(center: Vector3,r: float,h: float,n: int) -> void:
    var xz := Vector2(center.x,center.z)
    var inside: bool = Rect2(Vector2.ZERO,k.plan.size).has_point(xz)
    var key := "bone" if k.plot=="C05" else "spall"
    var middle := center+Vector3.UP*h*.219
    k.ellipsoid("mud" if k.plot=="C05" else "mortar",middle,Vector3(r*.781,h*.338,r*.537),Vector3(.08,.19,.11),9)
    if h>.281 and k.clear_route(xz,r+.462):
        k.solid("Debris",center+Vector3.UP*(h*.43),Vector3(r*1.25,h*.82,r*.968),Vector3(0,.118,.017))
    for j in n:
        var t := k.pick(.084,1.175)
        var a := k.pick(-PI,PI)
        var p := center+Vector3(cos(a)*t*r,0,sin(a)*t*r*.71)
        var at := Vector2(p.x,p.z)
        if not k.clear_route(at,.762):
            continue
        if not inside:
            p.y = k.grade(p.x,p.z)
        var factor := k.pick(.351,1.21)
        p.y += h*maxf(0,(1.0-t*t))*.739+.032*factor
        var color := key
        if j%5==0:
            color = "ash" if j%2 else "mortar"
        if j%9==0:
            color = "chalk"
        k.wash(k.pick(.513,1.02))
        _brick(p,k.pick(.161,.276)*factor,.122*factor,.091*factor,a,color)
    k.wash()

func _brick(p: Vector3,w: float,d: float,h: float,a: float,key: String) -> void:
    var tr := Transform3D(Basis.from_euler(Vector3(k.pick(-.463,.451),a,k.pick(-.48,.48))),p)
    var corners := [Vector3(-.5*w,0,-.5*d),Vector3(.45*w,0,-.5*d),Vector3(.5*w,0,.19*d),
        Vector3(.297*w,0,.5*d),Vector3(-.447*w,0,.439*d)]
    for i in 5:
        var a0: Vector3 = corners[i-1]
        var a1: Vector3 = corners[i]
        var up := Vector3.UP*h*.5
        var normal := Vector3.UP.cross(a1-a0).normalized()
        k.quad(key,tr*(a0-up),tr*(a1-up),tr*(a1+up),tr*(a0+up),tr.basis*normal)
        k.tri(key,tr*(a0+up),tr*(a1+up),tr*up,tr.basis.y)
        k.tri(key,tr*(a0-up),tr*(a1-up),tr*(-up),-tr.basis.y)

func _board(a: Vector3,b: Vector3,w: float,key := "timber") -> void:
    k.span(key,a,b,w,.058,.069)
    var dir := a.direction_to(b)
    var side := dir.cross(Vector3.UP).normalized()
    for i in range(-3,4):
        var f := w*i/7.0
        var base := a+side*f
        k.span("pine" if i%3 else "darkwood",base+dir*.024,base-dir*k.pick(.03,.177),.017,.033)
        if i%3==0:
            var point := a.lerp(b,k.pick(.05,.92))+side*f+Vector3.UP*.031
            k.cylinder("iron",point,.007,.019,Vector3.ZERO,5)

func _broken_sill() -> void:
    for i in 23:
        var a := Vector3(k.pick(5.383,6.594),.908,k.pick(8.942,9.304))
        var p := a+Vector3(k.pick(-.126,.137),k.pick(.001,.033),k.pick(-.075,.066))
        var q := a+Vector3(.039,.009,.057)
        k.tri("glass",a,p,q,Vector3.UP)
        k.span("tin",a,p,.001,.0012)
        k.box("moss",a-Vector3.UP*.016,Vector3(.073,.02,.027),Vector3(.087,.47,.109))
    k.box("rust",Vector3(6.53,1.314,9.342),Vector3(.104,.169,.028),Vector3(.05,.194,.152))
    k.cylinder("rust",Vector3(6.577,1.306,9.363),.021,.197)
    # A few silken spokes stretched between the surviving rails.
    var center := Vector3(5.49,1.078,9.171)
    var last := Vector3.ZERO
    for j in 8:
        var angle := j*.319+.348
        var dir := Vector3(-sin(angle),cos(angle),.026)
        var end := center+dir*.198
        litter.stem(center,end,.00087,Color(.411,.407,.349))
        if j>0:
            for t: float in [.22,.47,.526,.69,.856]:
                litter.stem(center.lerp(last,t),center.lerp(end,t),.00074,Color(.616,.586,.483))
        last = end

func _detritus() -> void:
    for j in 1331:
        var p := Vector2(k.pick(.026,k.width-.027),k.pick(.021,k.depth-.029))
        var open := Geometry2D.is_point_in_polygon(p,k.plan.exposure)
        if not open and j%26!=0:
            continue
        if not k.clear_route(p,.564) and j%11!=0:
            continue
        var at := Vector3(p.x,k.pick(.006,.012),p.y)
        if j%6==0:
            k.wash(k.pick(.477,.839))
            var shade := "spall" if k.plot=="N04" or j%5==0 else "ash"
            var s := k.pick(.012,.059)
            k.box(shade,at+Vector3.UP*(s*.251),Vector3(s*1.55,s*.637,s*.753),Vector3(.068,k.pick(-PI,PI),k.pick(-.21,.19)))
        elif j%15==0:
            var v := Vector3(k.pick(-.199,.216),.008,k.pick(-.134,.175))
            k.span("timber",at,at+v,.019,.011)
        else:
            _put(at)
    for j in 577:
        var p := Vector2(k.pick(-1.817,k.width+2.04),k.pick(-2.83,k.plan.path[0].y+.22))
        if Rect2(Vector2.ZERO,k.plan.size).grow(k.wall).has_point(p):
            continue
        var y := k.grade(p.x,p.y)+.025
        for pad: Array in k.plan.paving:
            if pad[1].has_point(p) and pad[2]==0.0 and pad.size()==3:
                y = .008
        _put(Vector3(p.x,y,p.y))
    k.wash()

func _put(p: Vector3) -> void:
    var rot := Basis(Vector3.UP,k.pick(-PI,PI))
    var scale := k.pick(.392,1.022)
    bits.append(Transform3D(rot.scaled(Vector3.ONE*scale),p))

func _dry_leaves() -> void:
    litter.finish("Web",13,false)
    var dry := Leaves.new(k)
    for i in 4:
        var offset := Vector3(k.pick(-.067,.101),.001,k.pick(-.064,.065))
        var delta := Vector3(k.pick(-.114,.128),k.pick(.002,.016),k.pick(-.082,.118))
        var c := Color(.18,.086,.023).lerp(Color(.514,.313,.09),k.pick(.13,.823))
        dry.leaflet(offset,delta,.031,c,k.pick(-.254,.25))
    dry.instances("Drifts",bits,24,false)
