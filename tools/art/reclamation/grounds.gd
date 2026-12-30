extends RefCounted
## AF06 site sheets. All changes of level are confined to these private lots.
## The upper surfaces of the door landings coincide with the room floors.
const Kit = preload("res://tools/art/reclamation/kit.gd")
var k: Kit

func _init(kit: Kit) -> void:
    k = kit

func build() -> void:
    k.rng.seed = hash("steps-" + k.plot)
    for item: Array in k.plan.paving:
        if item.size()>3:
            _flight(item)
        else:
            _slab(item)
    var gate: Vector2 = k.plan.path.front()
    var exit: Vector2 = k.plan.path.back()
    _taper("Lane",gate,_level(k.plan.paving[1][2]),k.plan.street_run)
    _taper("WorkYard",exit,_level(k.plan.paving.back()[2]),-.66)
    if k.far:
        return
    _drain()
    k.hand_off("Footings",85)
    k.rng.seed = hash("fence-"+k.plot)
    for boundary: Array in k.plan.fence:
        _pales(boundary[0],boundary[1])
    k.hand_off("Boundary",82)

# A thin bed below the flags clears a few cm of crossfall on the low pads.
func _level(y: float) -> float:
    if y>=0.0:
        return y
    if k.plot=="S04":
        return y+.052
    if k.plot=="C05":
        return y+.037
    return y+(.045 if y>-.33 else .018)

func _slab(item: Array) -> void:
    var rect: Rect2 = item[1]
    var level := _level(item[2])
    _flags(rect,level)
    if k.far:
        return
    # Retract high-side contact by 75mm and the foot by 100mm. No thin
    # vertical lip is left between the sloping support and a landing.
    var support := rect
    for step: Array in k.plan.paving:
        if step.size()<4:
            continue
        var tread: Rect2 = step[1]
        if not rect.intersects(tread.grow(.103)):
            continue
        if rect.end.x<=tread.position.x+.001:
            support.size.x = minf(support.size.x,tread.position.x-.075-support.position.x)
        elif rect.position.x>=tread.end.x-.001:
            var cut := maxf(0,tread.end.x+.1-support.position.x)
            support.position.x += cut
            support.size.x -= cut
    if support.size.x<=.001:
        return
    var mid := support.get_center()
    k.solid(item[0].to_pascal_case(),Vector3(mid.x,(level-.74)*.5,mid.y),Vector3(support.size.x,.74+level,support.size.y))

func _flags(rect: Rect2,y: float) -> void:
    var c := rect.get_center()
    var base := (y-.806)*.5
    k.box("ash",Vector3(c.x,base,c.y),Vector3(rect.size.x,.806+y-.056,rect.size.y))
    var m := maxi(1,roundi(rect.size.x/.482))
    var n := maxi(1,roundi(rect.size.y/.452))
    var dx := rect.size.x/m
    var dz := rect.size.y/n
    for i in m:
        for j in n:
            var p := Vector3(rect.position.x+(i+.5)*dx,y-.032,rect.position.y+(j+.5)*dz)
            k.wash(k.pick(.748,.924))
            k.box("stone",p,Vector3(dx-.007,.064,dz-.009))
            if not k.far and dx>.13 and k.pick(0,1)<.46:
                var line := p+Vector3(-dx*.5,.034,k.pick(-.23,.21)*dz)
                var long := k.pick(.058,.279)
                k.box("moss",line,Vector3(.018,.008,long))
                for tuft in 9:
                    var root := line+Vector3(0,0,long*k.pick(-.51,.52))
                    var leaf := root+Vector3(k.pick(-.025,.025),k.pick(.016,.082),k.pick(-.051,.047))
                    var side := Vector3(.006,0,.005*sin(tuft))
                    var key := "reed" if tuft%3==0 else "moss"
                    k.tri(key,root-side,leaf,root+side,Vector3.UP)
                    k.tri(key,root-side,leaf,root+side,Vector3.DOWN)
            if dx>.13 and not k.far and k.pick(0,1)<.46:
                var a := p + Vector3(dx*k.pick(-.32,.32),.0323,-dz*.5)
                var b := p + Vector3(dx*k.pick(-.14,.14),.0326,dz*k.pick(-.01,.22))
                k.tri("shadow",a,b,a+Vector3(.009,0,0),Vector3.UP)
                k.tri("shadow",b,b+Vector3(.009,0,0),p+Vector3(dx*.5,.0327,dz*.34),Vector3.UP)
    k.wash()

func _flight(step: Array) -> void:
    var rect: Rect2 = step[1]
    var high := maxf(_level(step[2]),_level(step[6]))
    var low := minf(_level(step[2]),_level(step[6]))
    var count: int = step[3]
    var run := rect.size.x/(count-1)
    for j in count-1:
        _flags(Rect2(rect.position.x+j*run,rect.position.y,run,rect.size.y),lerpf(high,low,float(j+1)/count))
    var z := rect.get_center().y
    var a := Vector3(rect.position.x-.075,high,z)
    var b := Vector3(rect.end.x+.1,low,z)
    if not k.far:
        _slope(step[0].to_pascal_case(),a,b)

func _slope(label: String,a: Vector3,b: Vector3) -> void:
    var run := b-a
    var depth := .096
    var rot := Vector3.ZERO
    var size := Vector3(1.32,depth,1.32)
    if absf(run.z)<.001:
        size.x = run.length()
        rot.z = atan(run.y/run.x)
    else:
        size.z = run.length()
        rot.x = atan(-run.y/run.z)
    var center := (a+b)*.5 - Basis.from_euler(rot).y*(depth*.5)
    k.solid(label,center,size,rot)

func _taper(label: String,p: Vector2,y: float,run: float) -> void:
    var point := p+Vector2.DOWN*run
    var grade := k.grade(point.x,point.y)
    var a := Vector3(p.x,y,p.y)
    var b := Vector3(point.x,grade-.004,point.y)
    if not k.far and grade<y-.015:
        _slope(label,a+Vector3(0,-.001,-signf(run)*.018),b)
    if run>0:
        b.y += .061
    var side := Vector3.RIGHT*.66
    k.quad("soil",a-side,a+side,b+side,b-side,Vector3.UP)
    for s in [1,-1]:
        k.quad("soil",a+side*s,b+side*s,b+Vector3.RIGHT*.83*s-Vector3.UP*.093,a+Vector3.RIGHT*.812*s-Vector3.UP*(y-k.grade(p.x+.81*s,p.y)+.04),Vector3.UP)
    k.pads.append(Rect2(p.x-.66,minf(p.y,point.y),1.32,absf(run)))

func _drain() -> void:
    var a: Vector2 = k.plan.drain[0]
    var b: Vector2 = k.plan.drain[1]
    for j in 16:
        var p := a.lerp(b,j/16.0)
        var q := a.lerp(b,(j+1)/16.0)
        var start := k.at(p.x,p.y,.018)
        var end := k.at(q.x,q.y,.018)
        k.span("mud",start,end,.269,.026)
        for f in [-1,1]:
            var at := start.lerp(end,k.pick(.1,.91))+Vector3(.147*f,.01,0)
            k.box("ash",at,Vector3(k.pick(.062,.115),k.pick(.042,.103),k.pick(.11,.263)),Vector3(.04,k.pick(-.25,.22),.12*f))

func _pales(a: Vector2,b: Vector2) -> void:
    var length := a.distance_to(b)
    var runs := ceili(length/2.12)
    var dir := a.direction_to(b)
    var side := Vector3(dir.x,0,dir.y)
    var outward := Vector3(-dir.y,0,dir.x)
    var yaw := -atan2(dir.y,dir.x)
    var zrot := Basis(Vector3.UP,yaw)
    var last := Vector3.ZERO
    for j in runs+1:
        var p := a.lerp(b,float(j)/runs)
        var base := k.at(p.x,p.y,-.038)
        var h := k.pick(.968,1.324)
        var leaning := k.pick(-.091,.097)
        if j==0 and dir.y==0:
            leaning = .15
        var top := base+Vector3.UP*h+side*leaning
        k.span("darkwood",base,top,.117,.135,.046)
        k.solid("Stake",(base+top)*.5,Vector3(.136,h,.128),(zrot*Basis(Vector3.BACK,-leaning)).get_euler())
        if j==0:
            last = base
            continue
        var broken := (j==3 and runs>4) or (j==2 and runs==2 and a.y<0 and dir.x<0)
        if broken:
            var cross := last.lerp(base,.64)+Vector3.UP*.077
            k.span("oak",last+Vector3.UP*.688,cross,.059,.097)
            k.span("timber",last+Vector3.UP*.197,cross,.062,.084)
            k.solid("BrokenRail",last.lerp(cross,.49)+Vector3.UP*.231,Vector3(last.distance_to(cross),.137,.083),(zrot*Basis(Vector3.BACK,-.44)).get_euler())
            last = base
            continue
        var tilt := k.pick(-.13,.118)
        for y: float in [.254,.731]:
            k.span("timber",last+Vector3.UP*y,base+Vector3.UP*(y+tilt),.056,.085)
        k.solid("Rail",(last+base)*.5+Vector3.UP*.497,Vector3(length/runs,.952,.142),Vector3(0,yaw,0))
        var count := roundi(length/(runs*.177))
        for i in range(1,count):
            if k.pick(0,1)<.14:
                continue
            var ankle := last.lerp(base,float(i)/count)+outward*.049
            var slope := k.pick(-.109,.13)+tilt
            var ht := k.pick(.839,1.129)
            if k.pick(0,1)<.119:
                ht = k.pick(.35,.67)
            var head := ankle+Vector3.UP*ht+side*slope
            var color := "oak" if i%4==0 else "timber"
            k.wash(k.pick(.39,.96))
            var width := k.pick(.089,.137)
            var roll := k.pick(-.098,.101)
            var basis := zrot*Basis.from_euler(Vector3(roll,k.pick(-.1,.1),-slope/ht))
            var pos := (ankle+head)*.5
            k.box(color,pos,Vector3(width,ht,.031),basis.get_euler())
            var u := pos+basis.y*ht*.5
            k.tri(color,u-basis.x*width*.5,u+basis.x*width*.5,u+basis.y*k.pick(.005,.094),basis.z)
            if i%3==1:
                k.span("paint",pos+basis.z*.017,pos+basis.z*.018+basis.y*(ht*.5),.008,.009)
        last = base
    k.wash()
