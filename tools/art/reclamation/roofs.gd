extends RefCounted
## Build the remaining sheeting around the break and model exposed framing
## on both sides. +Z faces the street in all three plans.
const Kit = preload("res://tools/art/reclamation/kit.gd")
var k: Kit
var roof_faces := PackedVector3Array()

func _init(kit: Kit) -> void:
    k = kit

func build() -> void:
    k.rng.seed = hash("timber-" + k.plot)
    match k.plot:
        "S04":
            _hip()
        "C05":
            _blue_gable()
        "N04":
            _vent_in_weeds()
    if not k.far:
        _ceiling()
        k.hand_off("Roof",110)
        # A single static, two-sided surface. Keep the holes actually open.
        var body := StaticBody3D.new()
        body.name = "RoofContact"
        body.collision_layer = 1
        body.collision_mask = 0
        var shape := ConcavePolygonShape3D.new()
        shape.backface_collision = true
        shape.set_faces(roof_faces)
        var hit := CollisionShape3D.new()
        hit.name = "Cover"
        hit.shape = shape
        body.add_child(hit)
        k.root.add_child(body)

func _ceiling() -> void:
    var w := k.width
    var d := k.depth
    var underside := 2.454 if k.plot=="N04" else 2.637
    var border := PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,d),Vector2(0,d)])
    var cuts := Geometry2D.clip_polygons(border,PackedVector2Array(k.plan.exposure))
    for piece: PackedVector2Array in cuts:
        var tri := Geometry2D.triangulate_polygon(piece)
        for j in range(0,tri.size(),3):
            var points := PackedVector3Array()
            for n in 3:
                var p := piece[tri[j+n]]
                points.append(Vector3(p.x,underside,p.y))
            roof_faces.append_array(points)
            k.tri("ceiling",points[0],points[1],points[2],Vector3.DOWN)
            k.tri("felt",points[0]+Vector3.UP*.038,points[1]+Vector3.UP*.038,points[2]+Vector3.UP*.038,Vector3.UP)
        for i in piece.size():
            var a := piece[i-1]
            var b := piece[i]
            k.span("timber",Vector3(a.x,underside+.017,a.y),Vector3(b.x,underside+.017,b.y),.05,.048)
    if k.plot=="S04":
        # End the plaster at the opening, leave ragged laths above the bed.
        for j in 25:
            var a := Vector3(4.19,2.633,6.01+j*.12)
            var length := k.pick(.54,1.13)
            if j<5:
                length += .69
            k.span("timber",a,a+Vector3(length,k.pick(-.12,0),0),.071,.029)
        for p: Vector3 in [Vector3(1.86,0,3.29),Vector3(3.17,0,6.57),Vector3(6.03,0,2.25),Vector3(5.25,0,4.67)]:
            _pendant(p)
    if k.plot=="C05":
        _pendant(Vector3(.99,0,6.43))

func _pendant(p: Vector3) -> void:
    k.cylinder("porcelain",p+Vector3.UP*2.62,.068,.037)
    k.cylinder("iron",p+Vector3.UP*2.495,.006,.23)
    k.cylinder("rust",p+Vector3.UP*2.36,.03,.069)
    k.ellipsoid("enamel",p+Vector3.UP*2.33,Vector3(.157,.052,.157))
    k.ellipsoid("frost",p+Vector3.UP*2.265,Vector3(.049,.058,.049))

func _hip() -> void:
    var e := 2.773
    var peak := 5.01
    var rise := peak-e
    var a := Vector3(-.58,e,9.5)
    var b := Vector3(8.4,e,9.5)
    var c := Vector3(8.4,e,-.58)
    var d := Vector3(-.58,e,-.58)
    var l := Vector3(2.85,peak,4.46)
    var r := Vector3(4.97,peak,4.46)
    _fall(a,Vector3.RIGHT,Vector3.FORWARD,8.98,5.04,3.43,rise,5.03)
    _fall(d,Vector3.RIGHT,Vector3.BACK,8.98,5.04,3.43,rise)
    _fall(d,Vector3.BACK,Vector3.RIGHT,10.08,3.43,5.04,rise)
    _fall(c,Vector3.BACK,Vector3.LEFT,10.08,3.43,5.04,rise,5.65)
    for ends: Array in [[a,l],[d,l],[c,r],[l,r]]:
        k.rod("tin",ends[0],ends[1],.073,7)
    for ends: Array in [[d,a],[d,c],[c,c+Vector3.BACK*5.83],[a,a+Vector3.RIGHT*5.05]]:
        var p: Vector3 = ends[0]-Vector3.UP*.071
        var q: Vector3 = ends[1]-Vector3.UP*.071
        k.span("timber",p,q,.108,.158)
        if not k.far:
            k.span("blue",p+Vector3.UP*.025,q+Vector3.UP*.025,.118,.063)
    # A hip rafter remains; the lower truss member broke and fell into W02.
    var heel := b-Vector3(.25,.22,.24)
    var ridge := r-Vector3.UP*.12
    k.span("darkwood",ridge,heel,.188,.173)
    k.span("timber",ridge+Vector3.UP*.091,heel+Vector3.UP*.093,.14,.04)
    k.span("plank",Vector3(4.25,2.81,6.07),Vector3(7.97,2.53,6.07),.147,.182)
    k.span("timber",Vector3(4.65,3.94,6.51),Vector3(6.43,3.92,6.51),.12,.13)
    k.span("darkwood",Vector3(4.45,3.04,7.56),Vector3(6.23,3.92,6.46),.084,.118)
    k.span("timber",Vector3(7.99,2.54,6.01),Vector3(8.06,2.31,9.27),.13,.138)
    k.span("darkwood",Vector3(5.1,2.45,9.11),Vector3(6.87,2.37,9.11),.105,.083)
    k.span("plank",Vector3(7.48,2.94,8.47),Vector3(7.01,2.05,9.41),.168,.088,.27)
    if k.far:
        return
    for j in 6:
        var t := .13+j*.132
        var point := ridge.lerp(heel,t)
        var start := Vector3(4.25,5.0-2.237*t,4.46+5.04*t)
        k.span("timber",start,point+Vector3.RIGHT*k.pick(.08,.35),.069,.055,k.pick(-.22,.17))
    for spec: Array in [[Vector3(4.89,4.88,4.5),Vector3(4.91,3.29,8.14)],
            [Vector3(7.51,3.06,8.34),Vector3(7.19,2.49,9.05)],
            [Vector3(4.34,2.68,9.23),Vector3(4.88,2.53,9.52)]]:
        _snap(spec[0],spec[1],.12)
    for i in 8:
        var start := Vector3(4.31+i*.073,3.22,8.49+k.pick(-.07,.05))
        var end := Vector3(4.53+i*.072,2.48+k.pick(-.10,.11),9.65)
        k.span("roof" if i%2 else "tin",start,end,.078,.041,.45*(i%2*2-1))
    _gutter(a,a+Vector3.RIGHT*5.03)
    _gutter(d,c)
    _pipe(Vector3(-.446,0,.115))
    _pipe(Vector3(.062,0,9.367))
    _chimney(Vector3(2.93,0,.92),3.1,4.77)

# Following the eave and the actual fall keeps the surviving corrugations
# continuous and lets the last torn sheet die out against each hip.
func _fall(o: Vector3, u: Vector3, v: Vector3, width: float, run: float, trim: float, rise: float, break_at := INF) -> void:
    var normal := (Vector3.UP-v*rise/run).normalized()
    var slope := v*run+Vector3.UP*rise
    if not k.far:
        # Use the same hip and the same missing quadrant, without a collider
        # for each corrugation. Split exactly at the changes of slope.
        var edge := minf(width,break_at)
        var cuts := [0.0,minf(trim,edge),minf(width-trim,edge),edge]
        for j in range(1,cuts.size()):
            var begin: float = cuts[j-1]
            var end: float = cuts[j]
            if end-begin<.001:
                continue
            var a := o+u*begin
            var b := o+u*end
            var c := b+slope*minf(1.0,minf(end,width-end)/trim)
            var d := a+slope*minf(1.0,minf(begin,width-begin)/trim)
            if b.distance_squared_to(c)>.0001:
                roof_faces.append_array([a,b,c])
            if a.distance_squared_to(d)>.0001:
                roof_faces.append_array([a,c,d])
    var ridges := roundi(width/.144)
    var density := 1 if k.far else 6
    var steps := ridges*density
    var strip := width/steps
    var torn := PackedFloat32Array()
    for j in range(6):
        torn.append(break_at+k.pick(-.14,.21))
    for i in steps:
        var a := i*strip
        if a>=break_at+.25:
            break
        var b := (i+1)*strip
        var ha := minf(1.0,minf(a,width-a)/trim)
        var hb := minf(1.0,minf(b,width-b)/trim)
        var fa := 0.0 if k.far else sin(i*TAU/density)*.021
        var fb := 0.0 if k.far else sin((i+1)*TAU/density)*.021
        var across := u*strip+normal*(fb-fa)
        var face := across.cross(slope).normalized()
        if face.dot(normal)<0:
            face = -face
        for row in (1 if k.far else 5):
            if a>torn[row]:
                continue
            var lo := row*.2
            if lo>=maxf(ha,hb):
                continue
            var hi := 1.0 if k.far else lo+.204
            var low := minf(lo,ha)
            var low2 := minf(lo,hb)
            var at := o+u*a+normal*(fa+row*.006)
            var other := o+u*b+normal*(fb+row*.006)
            var x := at+slope*low
            var y := other+slope*low2
            var p := other+slope*minf(hb,hi)
            var q := at+slope*minf(ha,hi)
            k.wash(.922+.048*cos(floorf(a/.87)*72+row*27))
            k.quad("roof",x,y,p,q,face)
            if not k.far:
                k.quad("ash",x,y,p,q,-face)
                k.quad("tin",x,y,y-normal*.018,x-normal*.018,-slope.normalized())
    k.wash()
    if k.far:
        return
    for i in range(1,ceili(width/.498)):
        var at := i*.498
        if at>break_at+.08:
            break
        var top := minf(1.0,minf(at,width-at)/trim)
        var foot := o+u*at-Vector3.UP*.101
        k.span("timber",foot,foot+slope*top,.073,.127)
    for i in 9:
        var t := .06+i*.11
        var start := o+slope*t-Vector3.UP*.048
        var end := minf(width-trim*t,break_at+k.pick(.05,.26))
        if end>trim*t:
            k.span("plank",start+u*trim*t,start+u*end,.068,.044)

func _blue_gable() -> void:
    var peak := Vector3(3.5,4.31,8.275)
    var corner := Vector3(-.51,2.658,8.328)
    var end := Vector3(3.92,2.53,8.295)
    var rear := Vector3(2.07,2.66,5.336)
    k.span("darkwood",corner,end,.14,.155)
    k.span("timber",Vector3(-.136,2.716,8.47),Vector3(-.136,2.71,5.1),.15,.176)
    k.span("timber",Vector3(-.136,2.71,5.1),rear,.132,.148)
    k.span("oak",Vector3(2.05,2.71,8.275),rear,.13,.15)
    k.span("timber",Vector3(2.05,2.68,8.23),Vector3(3.18,3.95,8.2),.106,.086)
    k.span("darkwood",Vector3(3.48,2.59,8.21),peak,.113,.147)
    k.span("timber",peak,Vector3(3.41,3.86,6.23),.108,.157)
    k.span("darkwood",Vector3(3.41,3.86,6.23),rear,.122,.138)
    _snap(corner,corner.lerp(peak,.628),.129)
    _snap(corner+Vector3.FORWARD*1.18,Vector3(2.49,3.96,7.22),.099)
    _snap(corner+Vector3.FORWARD*2.42,Vector3(1.69,3.4,5.92),.123)
    k.span("oak",Vector3(.51,2.64,8.32),Vector3(1.39,3.46,8.32),.091,.109)
    for i in 16:
        var x := 1.746+i*.135
        var y := 4.29-(3.49-x)*.84 if x<3.5 else 3.23-(x-3.5)*1.73
        y += k.pick(-.083,.089)
        var h := maxf(y-2.57,.13)
        k.wash(k.pick(.53,1))
        var stock := "paint" if i%4 else "timber"
        k.box(stock,Vector3(x,2.57+h*.5,8.381),Vector3(.131,h,.048),Vector3(.014,0,.022))
        if not k.far:
            k.span("plank",Vector3(x,2.59,8.418),Vector3(x-.03,y,8.418),.025,.019)
    k.wash()
    _louver(Transform3D(Basis.IDENTITY,Vector3(2.88,3.24,8.477)),.545,.506)
    if k.far:
        return
    for i in 6:
        var a := Vector3(-.34+i*.251,2.793+i*.094,8.396)
        k.span("timber",a,a+Vector3(k.pick(-.13,.11),k.pick(-.06,.014),-k.pick(1.54,3.29)),.119,.034)
    for j in 6:
        _snap(Vector3(-.081,2.73,6.03+j*.39),Vector3(2.15+k.pick(-.16,.29),2.71,6.03+j*.39),.083)
    var p := Vector3(3.89,2.45,7.2)
    k.span("timber",p,Vector3(5.9,2.26,5.57),.13,.089,.18)
    _snap(Vector3(6.94,2.14,5.5),Vector3(5.38,2.12,6.35),.099)
    _pipe(Vector3(-.334,0,6.156),2.44)
    _gutter(Vector3(-.43,2.713,8.53),Vector3(1.87,2.69,8.53))

func _vent_in_weeds() -> void:
    var foot := k.at(5.33,10.614,.033)
    var tr := Transform3D(Basis.from_euler(Vector3(-.46,-.166,-.064)),foot)
    var a := tr*Vector3(-1.77,0,0)
    var b := tr*Vector3(1.78,0,0)
    var c := tr*Vector3(0,1.04,0)
    k.span("timber",a,b,.114,.143)
    k.span("oak",a,c,.109,.111)
    k.span("darkwood",c,b,.135,.112)
    for j in range(-10,11):
        var i := j*.126
        var h := .97-absf(i)*.554
        if j>6:
            h *= k.pick(.1,.7)
        k.wash(k.pick(.58,1))
        k.box("attic",tr*Vector3(i,h*.5,-.03),Vector3(.12,h,.06),tr.basis.get_euler())
    k.wash()
    _louver(tr.translated_local(Vector3(-.01,.469,.062)),.476,.376)
    var offset := Vector3(.021,.12,.21)
    var p := tr*Vector3(.74,.736,.31)
    k.span("timber",tr*Vector3(-.38,.056,.342),p,.092,.13,.28)
    k.span("timber",p,tr*Vector3(1.419,.05,.323),.12,.136,.181)
    k.span("plank",a+offset,b+offset,.084,.094,.292)
    k.span("timber",Vector3(-.15,2.416,8.65),Vector3(2.34,2.431,8.65),.09,.141)
    k.span("moss",Vector3(-.18,2.44,8.579),Vector3(1.71,2.448,8.579),.227,.055)
    k.span("darkwood",Vector3(1,2.294,-.291),Vector3(3.429,2.294,-.291),.123,.104)
    if k.far:
        return
    k.solid("FallenVent",tr*Vector3(0,.42,0),Vector3(1.01,.85,.19),tr.basis.get_euler())
    k.solid("FallenChord",tr*Vector3(0,.128,.064),Vector3(3.45,.25,.33),tr.basis.get_euler())
    for sign_x: float in [-1,1]:
        var edge := tr*Vector3(.85*sign_x,.451,.077)
        k.solid("Truss",edge,Vector3(1.79,.162,.18),(tr.basis*Basis(Vector3.BACK,-sign_x*.513)).get_euler())
    for j in 9:
        var x := j*.165-.21
        var to_z := k.pick(7.33,8.11)
        k.span("timber",Vector3(x,2.42,8.67),Vector3(x,2.56,to_z),.148,.057)
    k.span("darkwood",Vector3(1.27,2.472,8.63),Vector3(1.34,2.38,6.101),.12,.13)
    k.span("plank",Vector3(-.22,2.461,7.72),Vector3(1.4,2.418,7.72),.091,.089)
    _snap(Vector3(.94,2.277,-.207),Vector3(1.45,2.65,.383),.147)

func _louver(tr: Transform3D, w: float,h: float) -> void:
    var rot := tr.basis.get_euler()
    k.box("shadow",tr.origin,Vector3(w,h,.043),rot)
    for end in [-1,1]:
        k.box("timber",tr*Vector3(w*.5*end,0,.016),Vector3(.052,h+.082,.092),rot)
        k.box("sky",tr*Vector3(0,h*.5*end,.016),Vector3(w,.046,.092),rot)
    for i in 5:
        var at := tr*Vector3(0,(i-2)*(h-.045)/5.0,.05)
        k.box("paint",at,Vector3(w-.047,.043,.08),(tr.basis*Basis(Vector3.RIGHT,.432)).get_euler())

func _snap(a: Vector3,b: Vector3,s: float) -> void:
    k.span("timber",a,b,s,s*.878)
    if k.far:
        return
    var d := (b-a).normalized()
    var normal := d.cross(Vector3.UP).normalized()
    for j in 5:
        var v := normal*(j-2)*s*.177+Vector3.UP*s*k.pick(-.34,.29)
        k.span("pine" if j%2 else "darkwood",b+v-d*.045,b+v+d*k.pick(.016,.18),s*.171,s*k.pick(.15,.45))

func _pipe(p: Vector3, h := 2.58) -> void:
    var bottom := k.grade(p.x,p.z)+.09
    k.rod("tin",p+Vector3.UP*bottom,p+Vector3.UP*h,.048,9)
    k.rod("rust",p+Vector3.UP*(bottom+.23),p+Vector3.UP*bottom+Vector3(-.146,0,.03),.054,9)
    for y: float in [.26,1.357,2.182]:
        k.cylinder("rust",p+Vector3.UP*y,.057,.043)

func _gutter(a: Vector3,b: Vector3) -> void:
    k.span("tin",a-Vector3.UP*.127,b-Vector3.UP*.129,.127,.067)
    for j in ceili(a.distance_to(b)/.918):
        k.box("rust",a.lerp(b,j*.918/a.distance_to(b))-Vector3.UP*.13,Vector3(.029,.093,.143))

func _chimney(p: Vector3, low: float, high: float) -> void:
    k.box("brick",p+Vector3.UP*(low+high)*.5,Vector3(.491,high-low,.413))
    k.box("spall",p+Vector3.UP*high,Vector3(.56,.111,.493))
    k.box("shadow",p+Vector3.UP*(high+.057),Vector3(.319,.02,.239))
    k.box("moss",p+Vector3.UP*(high-.227),Vector3(.544,.062,.466))
