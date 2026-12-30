extends RefCounted
## Plan cuts are shared by the dressed surfaces, collision and the loose joinery.
## Each entry in the skyline stops at [end of run, surviving height] in metres.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Joinery = preload("res://tools/art/reclamation/joinery.gd")
const COURSE := .084
var k: Kit
var level_y := 0.0

func _init(kit: Kit) -> void:
    k = kit

func build() -> void:
    var t := k.wall
    var w := k.width
    var d := k.depth
    _platform()
    var street: Array
    var right: Array
    var rear: Array
    var left: Array
    match k.plot:
        "S04":
            street = [[4.43,2.73],[4.71,2.68],[5.01,2.58],[5.23,2.5],[6.74,2.34],[7.04,2.26],[7.39,2.42],[7.82,2.49],[9,2.54]]
            right = [[5.06,2.73],[5.32,2.61],[6.03,2.51],[6.36,2.31],[7.1,2.18],[7.88,2.31],[9,2.47]]
            _run("Z",4.26,0,d,["D06","D08"])
            _run("X",7.31,0,4.2,["D03"])
            _run("X",2.46,0,4.2,["D04"])
            _run("X",3.64,4.32,w,["D07"])
            _run("X",5.81,4.32,w,[],[[5.7,2.64],[6.5,2.42],[8,2.54]])
            _run("Z",5.8,3.7,5.75,["D05"])
        "C05":
            street = [[2.37,2.68],[3.13,2.6],[3.53,2.47],[3.83,2.34],[3.98,1.76],[4.13,.72],[4.35,.42],[4.78,.22],[5.8,.115],[6.5,.2],[8,.32]]
            right = [[1.92,2.45],[2.83,2.29],[3.48,2.4],[4.87,2.33],[5.42,2.18],[6.5,2.06],[6.84,1.87],[7.24,1.46],[7.63,.77],[8.5,.36]]
            rear = [[1.07,2.38],[2.91,2.42],[3.46,2.6],[4.43,2.67],[4.94,2.54],[5.45,2.37],[8,2.4]]
            left = [[2.11,2.51],[2.49,2.03],[3.21,1.74],[3.9,1.42],[4.3,1.85],[4.75,2.21],[5.28,2.5],[9,2.68]]
            _run("Z",2.92,0,2.8,[],[[1.5,2.54],[3,2.43]])
            _run("Z",4.59,0,2.92,[],[[1.5,2.52],[1.94,2.33],[3,2.25]])
            _run("X",2.86,0,4.53,["D04","D07"],[[2.93,2.38],[5,2.27]])
            _run("X",5.44,0,w,["D03","D06"],[[2.34,2.67],[3.32,2.43],[5.23,2.29],[5.64,2.18],[6.24,1.91],[8,2.02]])
            _run("Z",2.19,5.5,d,["D05"])
            _run("Z",3.85,5.5,d,[],[[6.2,2.28],[6.51,2.01],[7.12,1.85],[7.45,1.98],[8.2,2.31]])
        "N04":
            street = [[.1,2.35],[2.19,2.42],[2.53,2.26],[2.79,2.12],[3.14,1.95],[3.42,1.61],[3.86,1.27],[4.96,.89],[5.21,1.11],[5.59,1.21],[5.8,1.01],[6.94,.89],[7.23,1.17],[8,1.34]]
            right = [[.54,2.23],[1.83,2.34],[2.44,2.1],[2.93,1.84],[3.56,1.95],[4.36,1.56],[4.82,1.37],[5.31,1.21],[6.29,.95],[6.85,.69],[7.53,.89],[9,1.17]]
            rear = [[.68,2.15],[1.12,2.26],[3.36,2.39],[3.81,2.31],[5.87,2.51],[6.22,2.4],[8,2.28]]
            left = [[.55,2.21],[2.34,2.38],[2.68,2.14],[3.3,1.96],[3.94,2.18],[5.39,2.41],[6.15,2.21],[6.67,2.32],[7.95,2.45],[9,2.32]]
            _run("Z",3.39,0,d,["D06"],[[1.74,2.39],[3.32,2.31],[4.97,2.25],[5.54,2.11],[6.03,1.94],[6.48,1.54],[6.89,1.31],[7.8,1.53],[9,1.62]])
            _run("X",3.25,3.45,w,["D05"],[[4.94,2.34],[5.61,2.06],[6.01,1.84],[7.58,1.71]])
            _run("X",3.36,0,3.33,["D03"],[[.78,2.34],[1.54,2.43],[3.4,2.31]])
            _run("X",6.08,0,1.93,["D04"],[[2,2.27]])
            _run("Z",1.87,3.42,6.02,[],[[4.13,2.34],[5.47,2.17],[6.05,2.26]])
    _run("S",d,-t,w+t,["D01"],street)
    _run("N",0,-t,w+t,["D02"],rear)
    _run("W",0,0,d,[],left)
    _run("E",w,0,d,[],right)
    if not k.far:
        k.hand_off("Shell",110)
        _finishes()
        k.hand_off("Floorboards",65)
        Joinery.new(k).build()

func _platform() -> void:
    var w := k.width+2*k.wall
    var d := k.depth+2*k.wall
    var x := k.width*.5
    var z := k.depth*.5
    k.solid_box("Plinth","ash",Vector3(x,-.456,z),Vector3(w+.035,.89,d+.035))
    k.solid_box("Deck","darkwood",Vector3(x,-.009,z),Vector3(w,.018,d))
    k.box("concrete",Vector3(x,-.106,z),Vector3(w+.052,.132,d+.052))
    if k.far:
        return
    for item: Array in k.plan.doors:
        var p := Vector3(item[3]*.01+item[5]*.005,-.011,item[4]*.01+item[6]*.005)
        k.box("stone" if item[1]=="pair" else "oak",p,Vector3(item[5]*.01,.028,item[6]*.01))

func _finishes() -> void:
    for r: Array in k.plan.rooms:
        if r[0]=="stair":
            continue
        var tile: bool = r[0] in ["wash","kitchen"] or level_y<0.0
        var area := Rect2(.01*r[1],.01*r[2],.01*r[3],.01*r[4])
        var count := ceili(area.size.x/(.262 if tile else .161))
        var step := area.size.x/count
        var rows := ceili(area.size.y/.26) if tile else 2
        for i in count:
            var z := area.position.y
            for j in rows:
                var x := area.position.x+(i+.5)*step
                var end := area.end.y if j==rows-1 else z+area.size.y/rows*(1.0 if tile else k.pick(.56,1.44))
                var at := Vector3(x,level_y-.003,(end+z)*.5)
                var key := "tile" if tile else "parquet"
                var p := Vector2(at.x,at.z)
                var exposed := Geometry2D.is_point_in_polygon(p,k.plan.exposure)
                var width := step-(.005 if exposed else .002)
                k.wash(k.pick(.59 if exposed else .82,1.0))
                if exposed and not tile and k.clear_route(p,.9) and k.rng.randf()<.17:
                    key = "timber"
                    width -= .015
                k.box(key,at,Vector3(width,.013,end-z-.003))
                z = end
    k.wash()

func _run(side: String, axis: float, start: float, end: float, codes: Array, steps: Array = []) -> void:
    var crosswise := side in ["X","N","S"]
    var outer := side not in ["X","Z"]
    var t := k.wall if outer else .12
    var face := 1.0 if side in ["S","E","X","Z"] else -1.0
    var offset := axis+face*t*.5 if outer else axis
    var cuts := []
    for door: Array in k.plan.doors:
        if door[0] in codes:
            var x: float = .01*door[3 if crosswise else 4]
            var width: float = .01*door[5 if crosswise else 6]
            cuts.append([x,x+width,0.0,2.1])
    for win: Array in k.plan.windows:
        if side==win[1] and Joinery.retained(k.plot,win[0]):
            var c: float = win[2]*.01
            var half: float = win[3]*.005
            cuts.append([c-half,c+half,win[4]*.01,(win[4]+win[5])*.01])
    var breaks := [start,end]
    for a: Array in cuts:
        breaks.append_array([a[0],a[1]])
    for part: Array in steps:
        if part[0]>start and part[0]<end:
            breaks.append(part[0])
    breaks.sort()
    for i in range(1,breaks.size()):
        var a: float = breaks[i-1]
        var b: float = breaks[i]
        if b-a<.001:
            continue
        var mid := (b+a)*.5
        var top := 2.73 if outer else 2.64
        for step: Array in steps:
            if mid<step[0]:
                top = step[1]
                break
        var pieces := [[0.0,top]]
        for cut: Array in cuts:
            if mid>cut[0] and mid<cut[1]:
                pieces = [[0.0,cut[2]],[cut[3],top]]
                break
        for interval: Array in pieces:
            var low: float = interval[0]
            var high: float = minf(interval[1],top)
            if high-low<.001:
                continue
            var at := Vector3(mid,(high+low)*.5,offset) if crosswise else Vector3(offset,(high+low)*.5,mid)
            at.y += level_y
            var rot := Vector3.ZERO if crosswise else Vector3(0,-PI*.5,0)
            var tr := Transform3D(Basis.from_euler(rot),at)
            var extent := Vector3(b-a,high-low,t)
            var key := "brick" if outer else "plaster"
            if (k.plot=="C05" or k.plan.get("rendered",false)) and outer:
                key = "lime"
            k.solid_box("Wall"+side,key,at,extent,rot)
            if k.far:
                continue
            # The wall's +Z here is the long facade normal for X runs, -X for Z runs.
            var normal := face if crosswise else -face
            var inside := -normal*(t*.5+.002)
            if outer and high>.38:
                k.box("plaster",tr*Vector3(0,0,inside),Vector3(b-a,high-low,.006),rot)
            if low==0.0 and high>.25:
                for f in [-1,1]:
                    if outer and f==normal:
                        continue
                    k.box("darkwood",tr*Vector3(0,.047+level_y-at.y,f*(t*.5+.011)),Vector3(b-a,.094,.024),rot)
            if outer:
                _decay(tr,extent,normal,side)
            if not steps.is_empty() and high==top and (not k.plan.has("layers") or top<2.7):
                _teeth(tr,extent,outer,side)
            k.wash()

func _teeth(tr: Transform3D, size: Vector3, outer: bool, side: String) -> void:
    if k.plot=="S04" and tr.origin.y+size.y*.5>2.69:
        return
    var n := maxi(1,roundi(size.x/.239))
    var step := size.x/n
    if step<.046:
        return
    for i in n:
        var x := -size.x*.5+step*(i+.5)
        var key := "spall" if outer and k.plot!="C05" else "bone"
        if k.rng.randf()<.32:
            key = "mortar"
        k.wash(k.pick(.55,1.0))
        var h := k.pick(.045,.084)
        var center := Vector3(x,size.y*.5+h*.343,0)
        var ang := tr.basis * Basis.from_euler(Vector3(k.pick(-.057,.057),k.pick(-.045,.045),k.pick(-.08,.08)))
        k.box(key,tr*center,Vector3(step-.009,h,size.z+k.pick(-.008,.014)),ang.get_euler())
        if outer and k.plot!="S04" and sin(x*29.05+tr.origin.y*1.45)>.028:
            var clump := tr*(center+Vector3(step*.094,h*.411,.027))
            k.ellipsoid("moss",clump,Vector3(step*.521,.029,size.z*.339),ang.get_euler(),6)
            for j in 7:
                var tuft := clump+tr.basis*Vector3(step*.357*sin(j*2.4),.012,.061*cos(j*1.79))
                var tip := tuft+Vector3(.029*sin(j*3.436),.048+.024*cos(j*1.267),.037*sin(j*2.32))
                var normal := Vector3.RIGHT*.007
                k.tri("moss",tuft-normal,tuft+normal,tip,Vector3.BACK)
                k.tri("reed",tuft-normal,tuft+normal,tip,Vector3.FORWARD)
        if outer and k.rng.randf()<.31 and not (side=="S" and k.plot=="N04"):
            k.box(key,tr*(center+Vector3(.023,h*.81,.006)),Vector3(step*.76,h*.79,size.z*.7),ang.get_euler())
    k.wash()

func _decay(tr: Transform3D, s: Vector3, f: float, side: String) -> void:
    var bottom := tr.origin.y-s.y*.5
    var top := tr.origin.y+s.y*.5
    var rot := tr.basis.get_euler()
    var z := s.z*.5
    var left := tr.origin.x-s.x*.5
    if k.plot=="S04":
        if bottom<.01 and top>.24:
            for y: float in [.108,.212]:
                k.box("bone",tr*Vector3(0,y-tr.origin.y,f*(z+.004)),Vector3(s.x,.066,.013),rot)
        if side in ["S","N"]:
            for row in range(ceili(bottom/COURSE),floori(top/COURSE)):
                var l := .105 if row%4<2 else .322
                for x: float in [-k.wall+l*.5,k.width+k.wall-l*.5]:
                    if x>=left and x<=left+s.x:
                        k.wash(k.pick(.68,1.0))
                        k.box("chalk",tr*Vector3(x-tr.origin.x,(row+.5)*COURSE-tr.origin.y,f*(z+.011)),Vector3(l,COURSE-.008,.034),rot)
    if k.plot=="C05":
        # Scalloped patches of exposed old running bond under broken lime render.
        for row in range(ceili(bottom/.094),floori(top/.094)):
            var y := (row+.5)*.094
            var offset := .123*(row%2)
            var from := tr.origin.dot(tr.basis.x)-s.x*.5
            for j in range(floori(from/.246)-1,ceili((from+s.x)/.246)+1):
                var a := maxf(from,j*.246+offset)
                var b := minf(from+s.x,(j+1)*.246+offset)
                if b-a<.055:
                    continue
                var x := (a+b)*.5
                var loss := sin(x*3.0+y*1.9)+.83*sin(x*2.1-y*2.8)+k.pick(-.27,.27)
                if side=="S" and x>2.0:
                    loss = 1.56+(x-2.38)-y*.79+.172*cos(y*8.07+x*3.66)+k.pick(-.26,.26)
                if loss<1.75 and y>k.pick(.05,.31) and y<top-k.pick(.02,.17):
                    continue
                var p := Vector3(x-from-s.x*.5,y-tr.origin.y,f*(z+.004))
                k.wash(k.pick(.712,1.046))
                k.box("mortar",tr*p,Vector3(b-a,.094,.014),rot)
                k.box("bone",tr*(p+Vector3(0,0,f*.014)),Vector3(b-a-.012,.083,.03),rot)
    # Thin tapered water tracks start near the cap. Shorter lichen patches
    # and damp follow grade. All are drawn inside the actual wall segment.
    if s.x<.08 or s.y<.17:
        return
    for i in ceili(s.x*4.2):
        var x := k.pick(-.5,.5)*s.x*.85
        var h := k.pick(.017,minf(.27,s.y*.59))
        var u := minf(k.pick(.003,.022),s.x*.025)
        var y := s.y*.499
        var v := -h
        var key := "stain"
        if i%2==0 and bottom<.05:
            y = -s.y*.499
            v = h
            key = "moss"
        var a := tr*Vector3(x,y,f*(z+.0033))
        var b := a + tr.basis.x*u
        var c := a + Vector3.UP*v
        k.wash(k.pick(.64,.91))
        k.tri(key,a,b,c,tr.basis.z*f)
        k.tri(key,b,b+tr.basis.x*u*.58,a.lerp(c,.48)+tr.basis.x*u*.63,tr.basis.z*f)
    if k.plot=="C05" and s.y>.72 and s.x>.32:
        var p := tr*Vector3(k.pick(-.24,.24)*s.x,.45*s.y,f*(z+.005))
        var dir := 1.0
        for i in 9:
            var q := p + Vector3.DOWN*s.y*k.pick(.032,.087) + tr.basis.x*(dir*k.pick(.02,.11)*minf(s.x,.72))
            k.span("stain",p,q,.003,k.pick(.003,.012))
            p = q
            dir *= -1
    k.wash()
