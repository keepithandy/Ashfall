extends RefCounted
## Assemble each surveyed floor from its clear room rectangles. Shared
## boundaries stay open and the measured door voids cut the partitions.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Masonry = preload("res://tools/art/reclamation/masonry.gd")
const Joinery = preload("res://tools/art/reclamation/joinery.gd")
const Stairs = preload("res://tools/art/reclamation/village/stairs.gd")
const SKYLINES := {
    "N02":[[.33,1.68],[.59,1.87],[.89,2.12],[1.38,2.34],[2.09,2.43],[2.41,2.34],[2.86,2.46],[3.21,2.53],[3.54,2.65]],
    "N06":[[4.35,2.73],[4.77,2.57],[5.07,2.43],[6.42,2.32],[6.78,1.96],[7.2,1.78],[7.46,1.63],[9.,1.47]],
    "N08":[[3.92,2.73],[4.34,2.38],[4.68,1.89],[4.94,1.38],[5.42,1.1],[5.94,.93],[6.45,1.16],[7.02,1.08],[8.2,.74]],
    "C06":[[4.27,2.73],[4.86,2.59],[5.36,2.38],[5.79,2.13],[6.07,1.84],[6.61,1.72],[8.,1.46]],
    "S02":[[.28,1.48],[.63,1.65],[.97,1.97],[1.33,2.26],[1.89,2.41],[2.17,2.34],[2.56,2.37],[2.94,2.46],[3.17,2.58]],
    "S05":[[4.65,2.73],[4.98,2.59],[5.42,2.46],[6.52,2.38],[6.86,2.18],[7.26,2.07],[7.53,1.75],[9.,1.57]],
    "W01":[[.29,1.49],[.71,1.76],[1.23,1.99],[1.58,2.21],[2.18,2.36],[2.65,2.47],[3.03,2.32],[3.41,2.53],[3.65,2.68]],
    "W03":[[2.22,2.66],[2.54,2.27],[2.82,1.92],[3.16,1.31],[3.58,.96],[3.98,.62],[4.42,.35],[4.87,.22],[5.79,.146],[6.41,.28],[6.82,.43],[8.,.52]],
    "E01":[[.24,.8],[.69,.62],[1.14,.27],[1.93,.38],[2.41,.63],[2.74,.98],[3.06,1.56],[3.29,2.34],[4.59,2.42],[4.92,2.21],[5.23,2.49]],
    "E02":[[.21,1.03],[.69,1.27],[.94,1.68],[1.41,1.92],[1.66,2.21],[2.12,2.34],[2.56,2.43],[3.04,2.4],[3.41,2.51],[3.75,2.62]],
    "E04":[[2.26,2.7],[2.57,2.46],[3.13,2.14],[3.39,2.33],[4.58,2.41],[4.82,1.86],[5.15,1.47],[5.48,1.23],[6.26,.89],[6.58,1.07],[7.5,.8]]
}
const LOST := {"N08":"W01","W03":"W01","E01":"W05","E04":"W02"}
var k: Kit
var mason: Masonry
var original: Dictionary

func _init(kit: Kit) -> void:
    k = kit
    original = k.plan
    mason = Masonry.new(k)

func build() -> void:
    var joinery := Joinery.new(k)
    var contexts := []
    for layer: Dictionary in original.layers:
        var view := original.duplicate()
        view.merge(layer,true)
        view.windows = layer.windows_all.filter(func(w):return w[0]!=LOST.get(k.plot,""))
        if layer.id!=original.exposure_level:
            view.exposure = PackedVector2Array()
        contexts.append(view)
        k.plan = view
        mason.level_y = layer.y
        _slab(view)
        _outside(view)
        if not k.far:
            _partitions(view)
    if not k.far:
        if k.plot in ["W04","C04"]:
            Stairs.new(k).build(3.26 if k.plot=="W04" else 4.88,0)
            if k.plot=="W04":
                Stairs.new(k).build(3.26,-2.8)
        _finish_damage()
        k.hand_off("Shell",110)
        for view: Dictionary in contexts:
            k.plan = view
            mason.level_y = view.y
            mason._finishes()
            for d: Array in view.doors:
                var p := Vector3((d[3]+d[5]*.5)*.01,view.y-.009,(d[4]+d[6]*.5)*.01)
                k.box("stone" if d[1]=="pair" else "oak",p,Vector3(d[5]*.01,.028,d[6]*.01))
        k.hand_off("Floorboards",65)
        for view: Dictionary in contexts:
            k.plan = view
            joinery.level_y = view.y
            for w: Array in view.windows:
                joinery._window(w)
            for d: Array in view.doors:
                joinery._doorway(d)
        k.hand_off("Casements",81)
    k.plan = original

func _outside(view: Dictionary) -> void:
    var bounds: Rect2 = view.outer
    var t := k.wall
    var start := bounds.position.x-t
    var end := bounds.end.x+t
    var lower: bool = view.y<0
    var street: Array = SKYLINES.get(k.plot,[]) if view.y==0 else []
    var front: Array = ["D01"] if view.y==0 else []
    var yard: Array = ["D02"] if view.y==0 else []
    if lower:
        for sign_z: float in [bounds.position.y-t*.5,bounds.end.y+t*.5]:
            k.solid_box("WallCellar","brick",Vector3((start+end)*.5,view.y+1.36,sign_z),Vector3(end-start,2.72,t))
        for sign_x: float in [start+t*.5,end-t*.5]:
            k.solid_box("WallCellar","brick",Vector3(sign_x,view.y+1.36,bounds.get_center().y),Vector3(t,2.72,bounds.size.y))
        return
    var left: Array = []
    var right: Array = []
    if view.id=="W04U":
        # Timber knee walls under the occupied, steep pitched attic.
        left = [[20.,1.70]]
        right = left
        street = [[.98,1.7],[1.2,2.56],[5.84,2.73],[6.27,2.58],[7.32,2.36],[7.66,2.03],[8.24,1.62],[10.,1.33]]
    elif k.plot in ["N02","S02","W01","E01","E02"]:
        left = [[k.depth-3.1,2.73],[k.depth-2.21,2.58],[k.depth-1.35,2.32],[k.depth-.89,2.1],
            [k.depth-.4,1.78],[k.depth+.2,street[0][1]]]
    elif k.plot in ["N06","N08","C06","S05","W03","E04"]:
        right = [[k.depth-2.26,2.73],[k.depth-1.85,2.47],[k.depth-1.41,2.17],
            [k.depth-.82,1.86],[k.depth-.53,1.44],[k.depth+.2,street[-1][1]]]
    mason._run("S",k.depth,start,end,front,street)
    mason._run("N",0,start,end,yard,[[.98,1.7],[7.66,2.73],[10.,1.7]] if view.id=="W04U" else [])
    mason._run("W",0,0,k.depth,[],left)
    mason._run("E",k.width,0,k.depth,[],right)
    if not k.far and view.y==0 and original.material[0] in ["Buff brick","Two-tone brick","Red brick"]:
        var rows := 17 if street.is_empty() else 9
        for side in [0,1]:
            var x := start if side==0 else end
            for i in rows:
                var b := .31 if i%2 else .161
                var pos := Vector3(x+b*(.5-side),.082+i*.158,k.depth+t+.008)
                k.wash(k.pick(.63,1))
                k.box("bone" if k.plot!="W01" else "spall",pos,Vector3(b,.142,.021))
                k.box("bone",Vector3(x+.011*(2*side-1),pos.y,k.depth+t*.5),Vector3(.026,.142,t))
        k.wash()

func _slab(view: Dictionary) -> void:
    var pad: Rect2 = view.outer.grow(k.wall)
    var y: float = view.y
    if y==0 and k.plot!="W04":
        var penetration := .61
        for point in [pad.position,pad.end,Vector2(pad.end.x,pad.position.y),Vector2(pad.position.x,pad.end.y)]:
            penetration = maxf(penetration,.25-k.grade(point.x,point.y))
        var mid := pad.get_center()
        k.solid_box("Plinth","ash",Vector3(mid.x,-penetration*.5-.08,mid.y),Vector3(pad.size.x+.036,penetration-.158,pad.size.y+.036))
        k.box("concrete",Vector3(mid.x,-.122,mid.y),Vector3(pad.size.x+.067,.112,pad.size.y+.067))
    if y>0 or view.id=="W04M":
        var x := 4.88 if k.plot=="C04" else 3.26
        _segment(pad.position.x,pad.position.y,x,pad.end.y,y)
        _segment(x+2.12,pad.position.y,pad.end.x,pad.end.y,y)
        _segment(x,pad.position.y,x+2.12,0,y)
        _segment(x,3.09,x+2.12,pad.end.y,y)
        if view.id=="W04M":
            for interval in [[pad.position.x,.47],[8.17,pad.end.x]]:
                _base(interval[0],-.38,interval[1],5.02)
            _base(pad.position.x,5.02,pad.end.x,pad.end.y)
    else:
        _segment(pad.position.x,pad.position.y,pad.end.x,pad.end.y,y)

func _base(x: float,z: float,x2: float,z2: float) -> void:
    k.solid_box("Plinth","ash",Vector3((x+x2)*.5,-.473,(z+z2)*.5),Vector3(x2-x,.638,z2-z))

func _segment(x: float,z: float,x2: float,z2: float,y: float) -> void:
    if x2<=x or z2<=z:
        return
    var mid := Vector3((x+x2)*.5,y-.08,(z+z2)*.5)
    k.solid_box("Deck","darkwood",mid,Vector3(x2-x,.16,z2-z))
    if not k.far and (y>0 or k.plot=="W04"):
        k.box("ceiling",mid-Vector3.UP*.081,Vector3(x2-x,.006,z2-z))

# Greedily combine the orthogonal wall cells. The open living areas have
# coincident edges, so no extra walls or automatic passage cuts are needed.
func _partitions(view: Dictionary) -> void:
    var voids: Array[Rect2] = []
    var attic: bool = view.id=="W04U"
    var limits: Array[Rect2] = []
    var xlist := {}
    var zlist := {}
    var outer: Rect2 = view.outer
    for room: Array in view.rooms:
        var r := Rect2(room[1],room[2],room[3],room[4])
        voids.append(r)
        if attic:
            limits.append(r.grow(12.).intersection(Rect2(Vector2.ZERO,outer.size*100.)))
    for door: Array in view.doors:
        if door[1]=="pair":
            continue
        var r := Rect2(door[3],door[4],door[5],door[6])
        voids.append(r)
        _wall(r,view.y+2.1,.545)
    for r: Rect2 in voids+limits:
        xlist[roundi(r.position.x)] = true
        xlist[roundi(r.end.x)] = true
        zlist[roundi(r.position.y)] = true
        zlist[roundi(r.end.y)] = true
    var xs := xlist.keys()
    var zs := zlist.keys()
    xs.sort()
    zs.sort()
    var cells := {}
    for j in zs.size()-1:
        for i in xs.size()-1:
            var center := Vector2(xs[i]+xs[i+1],zs[j]+zs[j+1])*.5
            if (not attic or _inside(limits,center)) and not _inside(voids,center):
                cells[Vector2i(i,j)] = true
    for j in zs.size()-1:
        for i in xs.size()-1:
            if not cells.has(Vector2i(i,j)):
                continue
            var end := i+1
            while cells.has(Vector2i(end,j)):
                end+=1
            var bottom := j
            while true:
                var whole := true
                for c in range(i,end):
                    if not cells.has(Vector2i(c,bottom)):
                        whole = false
                        break
                if not whole:
                    break
                for c in range(i,end):
                    cells.erase(Vector2i(c,bottom))
                bottom+=1
            _wall(Rect2(xs[i],zs[j],xs[end]-xs[i],zs[bottom]-zs[j]),view.y,2.645)

func _inside(rects: Array[Rect2],p: Vector2) -> bool:
    for r in rects:
        if r.has_point(p):
            return true
    return false

func _wall(r: Rect2,y: float,h: float) -> void:
    var center := r.get_center()*.01
    var mid := Vector3(center.x,y+h*.5,center.y)
    var size := Vector3(r.size.x*.01,h,r.size.y*.01)
    k.solid_box("WallInside","plaster",mid,size)
    if h>1.0:
        k.box("darkwood",Vector3(mid.x,y+.045,mid.z),Vector3(size.x+.032,.093,size.z+.032))

func _finish_damage() -> void:
    if k.plot=="N08":
        k.span("frame",Vector3(4.27,2.47,k.depth+.32),Vector3(5.92,.94,k.depth+.31),.114,.083)
    if k.plot in ["C01","E02","N07","C08"]:
        var x: float = original.window.x
        var z := k.depth+k.wall+.016
        var v := Vector3(x-.22,2.685,z)
        for i in 6:
            var w := v+Vector3(k.pick(-.071,.112),-.07,0)
            k.span("darkwood",v,w,.013,.017)
            v = w
        if k.plot=="C01":
            for i in 4:
                k.box("spall",Vector3(x+(i-1.5)*.22,.784,z),Vector3(.213,.084,.027))
        if k.plot=="C08":
            k.box("stain",Vector3(3.56,1.51,z-.011),Vector3(.42,.35,.012))
