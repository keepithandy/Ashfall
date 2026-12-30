extends RefCounted
## Train the N04 ivy and S04 hop along the surviving courses. A tendril
## crosses a reveal only where the casement was broken or removed.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Shell = preload("res://tools/art/reclamation/village/shell.gd")
const Climbers = preload("res://tools/art/reclamation/climbers.gd")
var k: Kit
var vines: Climbers
var z := 0.
var door_x := 0.
var x := 0.
var side := 1.
var head := 2.26
var sill := .89
var width := 1.36
var rank := 0

func _init(kit: Kit) -> void:
    k = kit
    vines = Climbers.new(k)
    var door: Array = k.plan.doors[0]
    door_x = (door[3]+door[5]*.5)*.01
    x = k.plan.window.x
    side = signf(x-door_x)
    z = k.depth+k.wall+.093
    rank = int(k.plan.rank)
    for window: Array in k.plan.windows:
        if window[0]==k.plan.opening:
            head = (window[4]+window[5])*.01
            sill = window[4]*.01
            width = window[3]*.01

func build() -> void:
    k.rng.seed = hash("wall-garden-"+str(k.plan.id))
    vines.hop = "hop" in k.plan.yard
    if rank==4 or k.plot=="N08":
        _broken_run()
    else:
        _casement()
    vines.hop = false
    _corner(side,false)
    _corner(-side,true)
    if rank>=3:
        _porch()
    _wrap_stems()
    k.rng.seed = hash("runners-"+k.plot)
    _runners()
    _rails()
    if k.plot=="S05":
        _foundation()
    k.hand_off("Climbers",54)
    vines.green.finish("GroundIvy",66)
    vines.cones.finish("HopCones",29)

func _cap(u: float) -> float:
    var steps: Array = Shell.SKYLINES.get(k.plot,[])
    for stop: Array in steps:
        if u<stop[0]:
            return stop[1]
    return 2.73

func _casement() -> void:
    var a := clampf(x+side*(width*.5+.078),-.082,k.width+.079)
    var b := x-side*width*.43
    var peak := minf(_cap(a)-.017,head+k.pick(.17,.448))
    var stem := Vector3(a,sill*.784,z+.123)
    var start := k.at(k.plan.root.x,k.plan.root.y)
    var rise := [start,Vector3((a+start.x)*.5,.229,z+.104),stem,
        Vector3(a+side*.121,1.308,z+.123),Vector3(a-side*.125,1.926,z+.19),Vector3(a,peak,z+.071)]
    if rank==3:
        for i in range(3,6):
            var p: Vector3 = rise[i]
            p.y = minf(p.y,_cap(p.x)+.056)
            rise[i] = p
    var u := b
    if absf(b-door_x)<1.319:
        u = door_x+side*1.319
    rise.append(Vector3(a-side*.47,minf(head+.205,_cap(a-side*.47)+.041),z+.063))
    if k.plot not in ["N01","N05"]:
        rise.append(Vector3(u,minf(head+.115,_cap(u)+.045),z+.084))
    vines._trail(rise,.018,1.13 if rank>1 else .882)
    var across := [stem,Vector3(a-side*.103,sill+.078,z+.147),Vector3(x,sill+.045,z+.102),
        Vector3(x-side*width*.21,sill+.174,z+.029),Vector3(b,sill-.046,z+.078)]
    vines._trail(across,.013,.973)
    if rank>=2:
        vines._trail([rise[3],Vector3(a+side*.179,1.804,z+.073),
            Vector3(a+side*.423,minf(2.216,_cap(a+side*.423)),z+.117),rise[5]],.011,.889)
        for n in 3:
            var point := (rise[5] as Vector3).lerp(rise[6],n*.31)
            var drop := k.pick(.241,.739)
            vines._trail([point,point+Vector3(-.084,-drop*.471,.198),point+Vector3(.051,-drop,.181)],.008,.719)
    if vines.hop:
        vines._bunch(across[2]+Vector3(0,0,.136))
        vines._bunch(rise[4]+Vector3(.019,0,.095))
        vines._curl(rise[2],Vector3(-side*.34,.167,.118))
    if k.plot in ["N03","N05","C01","C02","S03","W02","W04","N06","C06","E02"]:
        var u2 := x+width*.229
        var inside := Vector3(u2,sill+.081,k.depth-.079)
        vines._trail([across[2],Vector3(u2,sill+.156,z-.148),inside,
            inside+Vector3(-.18,-.291,-.138),inside+Vector3(-.12,-.635,-.156)],.011,.904)
    if k.plot in ["W04","C04"]:
        var at := rise[5] as Vector3
        var stop := 4.97 if k.plot=="W04" else 3.491
        vines._trail([at,Vector3(a+.194,2.806,z+.107),Vector3(a-.37,3.25,z+.107),
            Vector3(a-.54,stop,z+.102),Vector3(a-.973,stop-.122,z+.037)],.014,1.038)
    if k.plot=="N07":
        var fan := Vector3(4.965,.687,z+.047)
        vines._trail([k.at(5.66,z+.208),fan,Vector3(4.786,1.123,z+.061),
            Vector3(4.887,1.747,z+.087),Vector3(4.514,2.28,z+.143),
            Vector3(4.541,2.619,z+.215),Vector3(5.723,2.588,z+.237)],.016,1.147)
        vines._trail([fan,Vector3(5.487,.391,z+.117),across[3]],.012,.952)
    if rank==3:
        var start_x := clampf(a+side*.127,0,k.width)
        var end_x := k.width+.076 if side>0 else -.076
        _coping(start_x,end_x)

func _coping(a: float,b: float) -> void:
    var path := []
    var steps := maxi(3,ceili(absf(a-b)/.26))
    for i in steps+1:
        var u := lerpf(a,b,float(i)/steps)
        var point := Vector3(u,_cap(u)+k.pick(-.024,.102),z+k.pick(-.157,.094))
        if not path.is_empty() and absf(point.y-path[-1].y)>.209:
            path.append(Vector3(u,path[-1].y,z+.115))
        path.append(point)
        if i%4==1:
            var fall := minf(point.y+.093,k.pick(.338,.966))
            vines._trail([point,Vector3(u-.034,point.y-.079,z+.145),Vector3(u+.106,point.y-fall,z+.133)],.008,.814)
    vines._trail(path,.014,1.059)

func _broken_run() -> void:
    var start_x := door_x+side*1.26
    var end_x := k.width+.171 if side>0 else -.163
    var root := Vector3(start_x,.613,z+.148)
    var point := Vector3(start_x,_cap(start_x)+.057,z-.021)
    vines._trail([k.at(start_x+side*.259,z+.299),root,Vector3(start_x+side*.178,1.139,z+.104),
        Vector3(start_x-.067,1.813,z+.165),point],.026,1.229)
    _coping(start_x,end_x)
    for j in 4:
        var u := lerpf(start_x,end_x,(j+.521)/4.)
        var h := _cap(u)
        var turn := Vector3(u,h+.135,z-.115)
        vines._trail([k.at(u,z+.319),Vector3(u+side*.106,h*.61,z+.115),turn,
            Vector3(u-.07,h+.152,k.depth-.131),Vector3(u-.192,maxf(.071,h-.499),k.depth-.143)],.013,1.106)
    # Follow a sheltered jamb along the room face, clear of the aisle.
    var inner := Vector3(end_x-side*.431,.021,k.depth-.14)
    vines._trail([inner,inner+Vector3(.048,.49,-.386),inner+Vector3(.183,.626,-.714),
        inner+Vector3(.109,1.04,-1.012)],.01,.872)

func _corner(sign_x: float,back: bool) -> void:
    var sx := k.width+k.wall+.116 if sign_x>0 else -k.wall-.116
    var sz := -k.wall-.137 if back else z
    var local_sign := -1. if back else 1.
    var edge := k.width if sign_x>0 else 0.
    var cap := 2.63 if back else _cap(edge)
    var level := clampf(cap-.109,.36,2.58)
    var p := k.at(sx+sign_x*.263,sz-local_sign*1.758)
    var line := [p,Vector3(sx,level*.257,p.z+.237),Vector3(sx+sign_x*.099,level*.627,sz-local_sign*.98),
        Vector3(sx,level,sz-local_sign*.478),Vector3(sx-sign_x*.021,level+.071,sz)]
    if back or absf(door_x-edge)>1.657:
        line.append(Vector3(edge-sign_x*.36,level-.148,sz))
        line.append(Vector3(edge-sign_x*.674,level-.456,sz+local_sign*.055))
    vines._trail(line,.018,1.134)
    var path := [line[2]]
    var count := 5+rank
    for j in count:
        var run := 1.38+j*.43
        var h := minf(2.553,level*.74+.483*sin(j*.916)+.113*j)
        if not back and rank>=3:
            h = minf(2.16,.76+run*.349)+.095*sin(j)
        path.append(Vector3(sx+sign_x*k.pick(-.024,.089),h,sz-local_sign*run))
    vines._trail(path,.014,1.012)
    var end: Vector3 = path[-1]
    vines._trail([k.at(sx+sign_x*.121,end.z-.37),Vector3(sx,end.y*.5,end.z+.16),end],.012,.976)
    if back:
        var exit: Array = k.plan.doors[1]
        var span: float = (exit[3]+exit[5]*.5)*.01
        var reach := minf(3.44,absf(span-edge)-1.18)
        if reach>.981:
            var top := Vector3(edge-sign_x*reach,2.43,sz)
            vines._trail([line[4],Vector3(edge-sign_x*reach*.45,2.66,sz),top,top+Vector3(.121,-.64,-.187)],.014,1.123)

func _porch() -> void:
    if k.plan.material[2]=="Gabled hood":
        var corner := Vector3(door_x+side*1.162,2.376,z+.058)
        var tip := corner+Vector3.BACK*1.124
        var apex := Vector3(door_x,2.912,tip.z)
        vines._trail([corner,tip,tip.lerp(apex,.62),apex,
            apex+Vector3(-side*.742,-.308,.034)],.012,.921)
        vines._trail([tip,tip+Vector3(.046,-.22,.152),tip+Vector3(side*.148,-.591,.153)],.009,.787)
        return
    var end := Vector3(door_x-side*1.064,2.423,z+.116)
    var start := Vector3(door_x+side*1.11,2.539,z+.045)
    var edge := start+Vector3(0,.077,.512)
    vines._trail([start,edge,Vector3(door_x,2.536,z+.699),end+Vector3(0,.084,.539),end],.011,.829)
    vines._trail([edge,edge+Vector3(.067,-.131,.068),edge+Vector3(side*.141,-.58,.019)],.009,.811)

func _wrap_stems() -> void:
    for tree: Transform3D in k.root.get_node("Garden").roots:
        var p := tree.origin
        if not Rect2(Vector2.ZERO,k.plan.size).has_point(Vector2(p.x,p.z)):
            continue
        var path := []
        for i in 7:
            path.append(p+Vector3(.103*sin(i*1.434),i*.203,.106*cos(i*1.434)))
        vines._trail(path,.008,.662)


# Each secondary root has a wall pier to climb. The first value marks
# that pier, the second the surviving end of its run along the fascia.
const RUNS := {
    "N01":[3.61,5.59], "N02":[7.67,5.87], "N03":[6.743,4.67],
    "N05":[2.59,4.88], "N06":[.093,1.637], "N07":[.36,2.17],
    "N08":[3.271,1.23], "C01":[2.82,4.23], "C02":[3.393,2.19],
    "C03":[3.487,1.78], "C04":[.252,2.225], "C06":[2.412,3.872],
    "C08":[4.209,2.239], "S01":[4.776,2.95], "S02":[7.623,5.65],
    "S03":[3.078,4.145], "S05":[.037,1.81], "W01":[6.137,8.26],
    "W02":[4.268,5.926], "W04":[.14,2.57], "E02":[3.933,5.887],
    "E03":[.126,2.437], "E05":[7.675,5.72]
}

func _runners() -> void:
    if not RUNS.has(k.plot):
        return
    var pier: float = RUNS[k.plot][0]
    var run: float = RUNS[k.plot][1]-pier
    var dir := signf(run)
    var top := 2.647
    var base := k.at(pier-dir*.247,z+.376)
    if k.plot=="E03":
        base = k.at(-.886,z-.058)
    if k.plot=="C04":
        top = 5.448
    if k.plot=="W04":
        top = 4.479
    var mid := Vector3(pier,1.219,z+.058)
    var climb := [base,Vector3(pier-dir*.095,.276,z+.092),mid,
        Vector3(pier+dir*.15,1.762,z+.066),Vector3(pier-dir*.134,2.18,z+.063)]
    if top>3.:
        climb.append(Vector3(pier+dir*.029,2.927,z+.154))
        climb.append(Vector3(pier-dir*.209,3.721,z+.051))
    var tip := Vector3(pier+dir*.034,top,z+.116)
    climb.append(tip)
    vines._trail(climb,.023,k.pick(1.075,1.331))
    var branch := [climb[1],Vector3(pier+dir*.52,.537,z+.037),Vector3(pier+dir*.76,.826,z+.066)]
    if absf(pier+dir*.76-door_x)>1.271:
        vines._trail(branch,.014,.976)
    var gable: bool = k.plan.material[2]=="Street gable"
    var lip := .061 if gable else .238
    var trail := [tip]
    var n := ceili(absf(run)/.225)
    var drops := k.rng.randi_range(2,5)
    var focus := k.pick(.29,.705)
    for i in n+1:
        var u := float(i)/n
        var y := top+.093*cos(u*TAU)+k.pick(-.037,.044)
        var p := Vector3(pier+run*u,y,z+lip+k.pick(-.046,.027))
        trail.append(p)
        if i==n or i==0:
            continue
        if absf(u-focus)<.126 or i%drops==1:
            var amount := k.pick(.327,.664)+.487*maxf(0.,1.-absf(u-focus)*4.)
            if absf(p.x-door_x)<1.16:
                amount = minf(.236,amount)
            var last := p+Vector3(k.pick(-.24,.199),-amount,.144)
            vines._trail([p,p.lerp(last,.331)+Vector3(-.043,.026,.037),last],.008,k.pick(.681,.908))
    vines._trail(trail,.016,1.243)
    if gable:
        var g := trail[n>>1] as Vector3
        var tint := .241 if k.plot in ["E02","N08"] else .429
        var end_x := lerpf(g.x,k.width*.5,tint)
        var y := 2.66+minf(end_x+.1,k.width+.1-end_x)*k.pick(.279,.539)
        var rise := Vector3(end_x,y,z+.041)
        var fork := g.lerp(rise,.64)+Vector3(-dir*.236,.119,0.)
        vines._trail([g,fork,rise,rise+Vector3(-dir*.266,-.062,.034)],.012,1.047)
        vines._trail([fork,fork+Vector3(-dir*.412,-.177,.038),tip],.009,.877)
    elif k.plot=="C04":
        vines._trail([climb[5],Vector3(1.352,2.907,z+.136),
            Vector3(1.437,3.792,z+.093),Vector3(2.356,3.72,z+.163)],.013,1.141)
    # Narrow, secondary stems form a thicker seam, with a bare gap
    # between the main leader and several of its runners.
    vines._trail([mid,Vector3(pier-dir*.318,1.719,z+.19),
        Vector3(pier-dir*.34,1.961,z+.09),climb[4]],.012,.978)

func _rails() -> void:
    var featured := 0 if side<0 else 3
    if k.plot.hash()%3==0:
        featured = 3-featured
    for section: int in [featured,1 if featured==3 else 4,5 if side>0 else 2]:
        var edge: PackedVector2Array = k.plan.fence[section]
        var a := edge[0]
        var b := edge[1]
        var dir := a.direction_to(b)
        var dist := a.distance_to(b)
        var runs := ceili(dist/2.12)
        var offset := 0 if runs<=4 else k.rng.randi_range(3,runs-2)
        var step := dist/runs
        var length := step*k.pick(.644,.938)
        var start := step*offset+step-length
        # The short return behind the house can end in a fallen rail.
        var end := step*(offset+1)
        if section in [0,3] and runs>=2:
            end += step*k.pick(.06,.682)
        var path := []
        var span := ceili((end-start)/.192)
        for i in span+1:
            var v := lerpf(start,end,float(i)/span)
            var p := a+dir*v
            var up := .663+.067*sin(v*3.89)
            var loc := k.at(p.x,p.y,up)
            if i==0:
                path.append(loc-Vector3.UP*.75)
                path.append(loc-Vector3.UP*.38+Vector3(-dir.y*.123,0,dir.x*.123))
            path.append(loc)
            if i%4==2:
                var out := Vector3(-dir.y,0,dir.x)*k.pick(.102,.188)
                vines._trail([loc,loc+out,loc+out*1.152-Vector3.UP*k.pick(.233,.565)],.008,.784)
        vines._trail(path,.012,k.pick(.818,1.119))

func _foundation() -> void:
    # At the foot of the S05 return stair, the landing is 2.6 m up.
    var a := k.at(6.48,-.67)
    var shoulder := Vector3(6.43,.629,-.427)
    var top := Vector3(7.285,2.613,-.543)
    vines._trail([a,Vector3(6.252,-1.387,-.442),Vector3(6.84,-.52,-.461),
        shoulder,Vector3(6.714,1.482,-.438),top,Vector3(5.18,2.665,-.558),
        Vector3(4.123,2.557,-.546),Vector3(3.905,1.613,-.487)],.026,1.277)
    vines._trail([shoulder,Vector3(5.021,.933,-.414),Vector3(4.803,1.934,-.468),
        Vector3(5.136,2.629,-.49)],.018,1.07)
    vines._trail([a,Vector3(5.998,-1.74,-1.913),Vector3(5.914,-1.323,-3.646),
        Vector3(5.81,-1.322,-4.071),Vector3(4.41,-1.258,-4.042),
        Vector3(3.35,-1.913,-4.123),Vector3(3.098,-2.58,-4.067)],.021,1.18)
    for i in 5:
        var p := Vector3(5.817-.293*i,-1.329,-4.081)
        vines._trail([p,p+Vector3(.029,-.317,-.155),p+Vector3(-.108,k.pick(-1.26,-.5),-.063)],.01,.976)
