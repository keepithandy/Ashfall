extends RefCounted
## Build both handed approaches from their measured turn, flight and
## landing rectangles. Treads are visible above continuous walk surfaces.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Grounds = preload("res://tools/art/reclamation/grounds.gd")
var k: Kit
var grounds: Grounds
const FOOT := .134
const HEAD := .087

func _init(kit: Kit) -> void:
    k = kit
    grounds = Grounds.new(kit)

func build() -> void:
    k.rng.seed = hash("stairs-"+k.plot)
    for item: Array in k.plan.paving:
        if item.size()>3:
            _flight(item)
        else:
            _landing(item)
    _apron(k.plan.paving[1],1.0)
    _apron(k.plan.paving.back(),-1.0)
    if k.plot=="S05":
        _edge(Vector3(.06,0,-2.45),Vector3(2.25,0,-2.45))
        _edge(Vector3(2.35,0,-2.46),Vector3(4.36,-1.30,-2.46))
        _edge(Vector3(5.76,-1.30,-1.23),Vector3(5.76,-1.30,-3.93))
        _edge(Vector3(4.38,-1.30,-2.57),Vector3(2.35,-2.60,-2.57))
    if k.plot=="E03":
        _edge(Vector3(-1.78,0,12.68),Vector3(-1.78,0,9.29))
        _edge(Vector3(-.45,0,11.21),Vector3(2.81,0,11.21))
        _edge(Vector3(2.72,-1.73,12.69),Vector3(-.42,0,12.69))
    if k.plot=="E04":
        _edge(Vector3(3.32,0,-2.427),Vector3(5.47,-1.4,-2.427))
    grounds._drain()
    k.hand_off("Footings",85)
    k.rng.seed = hash("fence-"+k.plot)
    for boundary: PackedVector2Array in k.plan.fence:
        grounds._pales(boundary[0],boundary[1])
    k.hand_off("Boundary",82)

func _landing(item: Array) -> void:
    var r: Rect2 = item[1]
    var y: float = item[2]
    _flags(r,y)
    var support := r
    for flight: Array in k.plan.paving:
        if flight.size()<4:
            continue
        var a: Vector2 = flight[4]
        var b: Vector2 = flight[5]
        var axis := int(absf(b.y-a.y)>.01)
        var other := 1-axis
        var bounds: Rect2 = flight[1]
        if r.end[other]<=bounds.position[other]+.004 or r.position[other]>=bounds.end[other]-.004:
            continue
        var begin := a[axis]<b[axis]
        var low_first: bool = (flight[2]<flight[6])==begin
        var extra := FOOT if low_first else HEAD
        var cut := bounds.position[axis]-extra
        if r.end[axis]<=bounds.position[axis]+.002 and r.end[axis]>cut:
            support.size[axis] = cut-support.position[axis]
        cut = bounds.end[axis]+(HEAD if low_first else FOOT)
        if r.position[axis]>=bounds.end[axis]-.002 and r.position[axis]<cut:
            support.size[axis] = support.end[axis]-cut
            support.position[axis] = cut
    if not support.has_area():
        return
    var p := support.get_center()
    var thick := _depth(r,y)
    k.solid(item[0].to_pascal_case(),Vector3(p.x,y-thick*.5,p.y),Vector3(support.size.x,thick,support.size.y))

func _depth(r: Rect2,y: float) -> float:
    var low := y-.19
    for i in 4:
        var p := r.get_support(Vector2(1 if i%2 else -1,1 if i>=2 else -1))
        low = minf(low,k.grade(p.x,p.y)-.069)
    return y-low

func _flags(r: Rect2,y: float) -> void:
    var q := r.get_center()
    var thickness := _depth(r,y)
    var tall := thickness>.97
    k.box("ash",Vector3(q.x,y-thickness*.5-.028,q.y),Vector3(r.size.x,thickness-.056,r.size.y))
    if tall:
        for i in floori((thickness-.13)/.33):
            k.box("mortar",Vector3(q.x,y-.253-i*.33,q.y),Vector3(r.size.x+.013,.024,r.size.y+.013))
        k.box("stone",Vector3(q.x,y-.108,q.y),Vector3(r.size.x+.061,.11,r.size.y+.061))
    var cols := ceili(r.size.x/.714)
    var rows := ceili(r.size.y/.625)
    var w := r.size.x/cols
    var d := r.size.y/rows
    for j in rows:
        for i in cols:
            var p := Vector3(r.position.x+w*(i+.5),y-.028,r.position.y+d*(j+.5))
            k.wash(k.pick(.72,1.0))
            k.box("stone",p,Vector3(maxf(.004,w-.007),.056,maxf(.004,d-.006)))
    k.wash()

func _flight(item: Array) -> void:
    var a: Vector2 = item[4]
    var b: Vector2 = item[5]
    var run := a.direction_to(b)
    var side := Vector2(run.y,-run.x)
    var rect: Rect2 = item[1]
    var count: int = item[3]
    var y1: float = item[2]
    var y2: float = item[6]
    var low := y1<y2
    var p := a-run*(FOOT if low else HEAD)
    var q := b+run*(HEAD if low else FOOT)
    grounds._slope(item[0].to_pascal_case(),Vector3(p.x,y1,p.y),Vector3(q.x,y2,q.y))
    if count==0:
        var first := Vector3(a.x,y1,a.y)
        var last := Vector3(b.x,y2,b.y)
        k.span("stone",first-Vector3.UP*.052,last-Vector3.UP*.052,1.32,.104)
        k.span("ash",first-Vector3.UP*.253,last-Vector3.UP*.253,1.29,.342)
        return
    var tread := rect.size*run.abs()/(count-1.)
    for i in count-1:
        var center := a.lerp(b,(i+.5)/(count-1.))
        var height := lerpf(y1,y2,float(i+1)/count)
        var shape := tread+side.abs()*1.32
        _flags(Rect2(center-shape*.5,shape),height)
        var nose := center+tread*run*(-.5 if low else .5)
        var size := side.abs()*1.333+run.abs()*.045
        k.box("concrete",Vector3(nose.x,height-.024,nose.y),Vector3(size.x,.048,size.y))

func _apron(item: Array,dir: float) -> void:
    var r: Rect2 = item[1]
    var x: float = k.plan.path.front().x if dir>0 else k.plan.path.back().x
    var z := r.end.y if dir>0 else r.position.y
    var end := z+dir*(1.24 if dir>0 else .78)
    var h: float = item[2]
    var tail := k.grade(x,end)-.04
    var a := Vector3(x,h,z)
    var b := Vector3(x,tail,end)
    grounds._slope("Apron",a,b)
    k.span("soil",a-Vector3.UP*.047,b-Vector3.UP*.047,1.34,.094)
    for s in [-1,1]:
        var off := Vector3(s*.659,0,0)
        var run := Vector3(s*.881,0,0)
        k.quad("soil",a+off,b+off,k.at(x+run.x,end,-.078),k.at(x+run.x,z,-.088),Vector3.UP)
    k.pads.append(Rect2(x-.66,minf(end,z),1.32,absf(end-z)))

func _edge(a: Vector3,b: Vector3) -> void:
    var segments := ceili(a.distance_to(b)/1.25)
    for i in segments+1:
        var p := a.lerp(b,float(i)/segments)
        k.box("frame",p+Vector3.UP*.44,Vector3(.085,.91,.085))
    for h: float in [.43,.89]:
        k.span("oak",a+Vector3.UP*h,b+Vector3.UP*h,.096,.072)
    var v := b-a
    var rot := Vector3.ZERO
    if absf(v.z)<.15:
        rot.z = atan(v.y/v.x)
    else:
        rot.y = PI*.5
    k.solid("RailBalustrade",(a+b)*.5+Vector3.UP*.46,Vector3(v.length(),.88,.094),rot)
