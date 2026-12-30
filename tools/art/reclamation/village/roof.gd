extends RefCounted
## Project the surveyed breach onto every roof pitch. All clipped pieces,
## sloping seams and bullet surfaces use the same eaves and ridge.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Parts = preload("res://tools/art/reclamation/roofs.gd")
var k: Kit
var parts: Parts
var eave := 0.
var ridge := 0.
var high := 0.
var lip := 0.
var half := 0.
var hip := false
var attic := false
var breach := PackedVector2Array()
var contact := PackedVector3Array()

func _init(kit: Kit) -> void:
    k = kit
    parts = Parts.new(k)
    attic = k.plot=="W04"
    hip = k.plan.material[2] in ["Hip roof","Gabled hood"]
    lip = k.wall+.275
    half = k.width*.5
    high = k.plan.damage_y
    eave = high+(1.7-lip if attic else 2.767)
    ridge = high+1.7+half if attic else eave+(half+lip)*(.51 if hip else .594)
    for p: Vector2 in k.plan.exposure:
        var q := p
        if p.x<=-k.wall+.01:
            q.x = -lip-.45
        if p.x>=k.width+k.wall-.01:
            q.x = k.width+lip+.45
        if p.y<=-k.wall+.01:
            q.y = -lip-.45
        if p.y>=k.depth+k.wall-.01:
            q.y = k.depth+lip+.45
        breach.append(q)

func build() -> void:
    k.rng.seed = hash("roof-"+k.plot)
    var l := Vector2(-lip,-lip)
    var r := Vector2(k.width+lip,-lip)
    var a := Vector2(-lip,k.depth+lip)
    var b := Vector2(k.width+lip,k.depth+lip)
    var near := Vector2(half,k.depth-(half if hip else -lip))
    var far := Vector2(half,half if hip else -lip)
    _slope([l,far,near,a],Vector2.RIGHT)
    _slope([far,r,b,near],Vector2.LEFT)
    if hip:
        _slope([l,r,far],Vector2.DOWN)
        _slope([a,near,b],Vector2.UP)
        for end: Vector2 in [l,r,a,b]:
            _strip(end,near if end.y>0 else far,"tin",.108,.087,.009)
    else:
        _gable(k.depth+k.wall+.016,true)
        _gable(-k.wall-.016,false)
    _strip(far,near,"tin",.166,.087,.018)
    for pair: Array in [[l,a],[r,b],[l,r],[a,b]]:
        var sloped: bool = not hip and pair[0].x!=pair[1].x
        if sloped:
            var top := Vector2(half,pair[0].y)
            _strip(pair[0],top,"frame",.158,.159,-.063)
            _strip(top,pair[1],"frame",.158,.159,-.063)
        else:
            _strip(pair[0],pair[1],"timber",.142,.167,-.072)
            if not k.far:
                _strip(pair[0],pair[1],"sky",.153,.067,-.046)
    _breaks()
    _hood()
    if k.plan.rank<4:
        var chimney := Vector2(half+(-.91 if k.plot.hash()%2 else .91),k.depth*.316)
        var y := _rise(chimney)
        parts._chimney(Vector3(chimney.x,0,chimney.y),y-.31,y+.826)
    if k.far:
        return
    _ceiling()
    _drainage()
    _light_fittings()
    k.hand_off("Roof",110)
    var body := StaticBody3D.new()
    body.name = "RoofContact"
    body.collision_layer = 1
    body.collision_mask = 0
    var shape := ConcavePolygonShape3D.new()
    shape.backface_collision = true
    shape.set_faces(contact)
    var hit := CollisionShape3D.new()
    hit.name = "Cover"
    hit.shape = shape
    body.add_child(hit)
    k.root.add_child(body)

func _rise(p: Vector2) -> float:
    var run := minf(p.x,k.width-p.x)+lip
    if hip:
        run = minf(run,minf(p.y,k.depth-p.y)+lip)
    return eave+run*(ridge-eave)/(half+lip)

func _up(p: Vector2,dy := 0.) -> Vector3:
    return Vector3(p.x,_rise(p)+dy,p.y)

func _cut(face: PackedVector2Array) -> Array:
    if breach.is_empty():
        return [face]
    return Geometry2D.clip_polygons(face,breach)

func _lines(a: Vector2,b: Vector2) -> Array:
    var line := PackedVector2Array([a,b])
    if breach.is_empty():
        return [line]
    return Geometry2D.clip_polyline_with_polygon(line,breach)

func _strip(a: Vector2,b: Vector2,key: String,width: float,height: float,offset: float) -> void:
    for pair: PackedVector2Array in _lines(a,b):
        k.span(key,_up(pair[0],offset),_up(pair[-1],offset),width,height)

func _sheet(key: String,a: Vector3,b: Vector3,c: Vector3,norm: Vector3) -> void:
    k.tri(key,a,b,c,norm)
    if k.far:
        return
    var drop := Vector3.UP*.038
    k.tri("felt" if key=="roof" else "ceiling",a-drop,b-drop,c-drop,-norm)
    contact.append_array(PackedVector3Array([a,b,c]))

func _slope(vertices: Array,axis: Vector2) -> void:
    var shape := PackedVector2Array(vertices)
    var n := Vector3(-axis.x*(ridge-eave),half+lip,-axis.y*(ridge-eave)).normalized()
    var x_axis := absf(axis.x)>.5
    var start := -lip
    var end := (k.depth if x_axis else k.width)+lip
    for kept: PackedVector2Array in _cut(shape):
        var tris := Geometry2D.triangulate_polygon(kept)
        for j in range(0,tris.size(),3):
            _sheet("roof",_up(kept[tris[j]]),_up(kept[tris[j+1]]),_up(kept[tris[j+2]]),n)
        if k.far:
            continue
        for i in kept.size():
            var u := kept[i-1]
            var v := kept[i]
            k.span("darkwood",_up(u,-.062),_up(v,-.062),.074,.093)
        # Roll seams run straight down each surviving pitch. Back the
        # opening with purlins so the underside has depth in silhouette.
        for j in ceili((end-start)/.229):
            var q := start+j*.229+.063
            var a := Vector2(-lip-1,q) if x_axis else Vector2(q,-lip-1)
            var b := Vector2(k.width+lip+1,q) if x_axis else Vector2(q,k.depth+lip+1)
            for line: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a,b]),kept):
                var l := line[0]
                var r := line[-1]
                if l.distance_to(r)<.051:
                    continue
                k.wash(.88 if j%4 else .78)
                k.span("roof" if j%4 else "tin",_up(l,.011),_up(r,.011),.027,.022)
                if j%4==0:
                    k.span("plank",_up(l,-.096),_up(r,-.096),.078,.137)
        k.wash()

func _ceiling() -> void:
    var shape := PackedVector2Array([Vector2.ZERO,Vector2(k.width,0),k.plan.size,Vector2(0,k.depth)])
    var y := high+2.67
    if attic:
        shape = PackedVector2Array([Vector2(.975,0),Vector2(k.width-.975,0),
            Vector2(k.width-.975,k.depth),Vector2(.975,k.depth)])
    for kept: PackedVector2Array in _cut(shape):
        var triangles := Geometry2D.triangulate_polygon(kept)
        for j in range(0,triangles.size(),3):
            var a := kept[triangles[j]]
            var b := kept[triangles[j+1]]
            var c := kept[triangles[j+2]]
            _sheet("plank",Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),Vector3(c.x,y,c.y),Vector3.UP)
        for i in kept.size():
            var a := kept[i-1]
            var b := kept[i]
            k.span("timber",Vector3(a.x,y-.013,a.y),Vector3(b.x,y-.013,b.y),.053,.047)
    if k.plan.rank in [2,3]:
        var q: Vector2 = k.plan.exposure[1]
        var u: Vector2 = k.plan.exposure[2]
        for j in 11:
            var a := q.lerp(u,j*.1)
            k.span("timber",Vector3(a.x,y-.025,a.y-.092),Vector3(a.x+.009,y-k.pick(.02,.114),a.y+k.pick(.089,.418)),.054,.023)

func _gable(z: float,front: bool) -> void:
    var sign_z := 1.0 if front else -1.0
    var n := ceili((k.width+2*k.wall)/.164)
    var pitch := (k.width+2*k.wall)/n
    for j in n:
        var x := -k.wall+(j+.5)*pitch
        var p := Vector2(x,z)
        var y := high+2.686
        if attic and absf(x-half)>half-.98:
            y = high+1.674
        var top := _rise(p)-.012
        if Geometry2D.is_point_in_polygon(p,breach):
            if k.plan.rank>=3 or k.plot=="W02":
                continue
            top -= k.pick(.035,.29)
        if top-y<.039:
            continue
        var foot := Vector3(x,y,z)
        var head := Vector3(x,top,z)
        k.wash(k.pick(.72,1.))
        k.box("attic" if j%19!=0 else "timber",(foot+head)*.5,Vector3(pitch-.004,top-y,.062))
        if not k.far:
            var off := Vector3(-pitch*.5,0,sign_z*.043)
            k.span("frame",foot+off,head+off,.021,.028)
            var d := Vector3(pitch*.5,0,0)
            contact.append_array(PackedVector3Array([foot-d,foot+d,head+d,foot-d,head+d,head-d]))
    k.wash()
    if k.plan.rank<4 and not Geometry2D.is_point_in_polygon(Vector2(half,z),breach):
        var y := high+(3.8 if attic else 3.33)
        parts._louver(Transform3D(Basis(Vector3.UP,0. if front else PI),Vector3(half,y,z+sign_z*.067)),.612,.483)

func _breaks() -> void:
    if k.plan.rank<=1:
        return
    var x: float = k.plan.window.x
    if attic:
        x = 6.26
    var sign_x := 1.0 if x>half else -1.0
    var edge := k.depth+k.wall
    if k.plan.rank==4:
        # Surviving ties, broken ridge, and a handful of whole trusses.
        # The surviving eave follows the same outline from the far road.
        var n := 3 if k.plot=="E01" else 2
        for i in n:
            var z := .62+i*(k.depth-1.9)/n
            var a := Vector3(-.09,2.655,z)
            var b := Vector3(k.width+.09,2.655,z)
            var apex := _up(Vector2(half,z),-.13)
            k.span("darkwood",a,b,.153,.168)
            k.span("timber",a,apex,.133,.14)
            if i%2:
                parts._snap(apex,apex.lerp(b,.59),.147)
            else:
                k.span("timber",b,apex,.13,.14)
                k.span("timber",a.lerp(b,.49),apex,.117,.09)
                k.span("oak",a.lerp(b,.24),apex.lerp(b,.5),.094,.109)
            if i==0:
                k.span("darkwood",apex,apex+Vector3.BACK*(k.depth*.48),.147,.145)
        return
    var y := high+2.72
    if hip:
        var crest := _up(Vector2(half,k.depth-half),-.15)
        var end := Vector3(x+sign_x*.34,y,edge)
        parts._snap(crest,crest.lerp(end,.84),.13)
        k.span("timber",Vector3(x-sign_x*.99,y,edge-.09),Vector3(x+sign_x*.87,y-.052,edge-.04),.104,.12)
    else:
        for i in 2:
            var z := edge-.331-i*.96
            var top := _up(Vector2(half,z),-.115)
            var point := _up(Vector2(x+sign_x*.35,z),-.129-i*.096)
            parts._snap(top,point,.155)
    if k.far:
        return
    if k.plot in ["N06","S01","W01","C06","N08"]:
        # A narrow sheet caught on the surviving rafter, folded along
        # the standing seams. Keep its loose end outside the walk line.
        for j in 13:
            var u := j*.078-.468
            var mid := Vector3(x+u,y-.061+absf(u)*.42,edge+.056)
            var tip := Vector3(x+u*1.11+.17,y-.77+sin(j*.48)*.13,edge+.38+absf(u)*.35)
            var top := mid+Vector3(sign_x*.12,.619,-.714)
            k.span("tin" if j%4==3 else "roof",top,mid,.086,.044,.211)
            k.span("roof" if j%4 else "tin",mid,tip,.086,.041,-.048)
    if k.plot=="N02":
        for i in 5:
            var p := Vector3(.39+i*.375,2.59,edge+.14)
            parts._snap(p+Vector3(-.11,.69,-1.43),p,.103)
            k.span("shadow",p+Vector3(-.11,.63,-1.43),p-Vector3.UP*.035,.112,.061)

func _hood() -> void:
    var front: Array = k.plan.doors[0]
    var x: float = .01*(front[3]+front[5]*.5)
    var z := k.depth+k.wall
    var gable: bool = k.plan.material[2]=="Gabled hood"
    var over := 1.29 if gable else .79
    if gable:
        for side: float in [-1.,1.]:
            var a := Vector3(x,2.868,z-.052)
            var b := Vector3(x+side*1.22,2.315,z-.052)
            var c := b+Vector3.BACK*over
            var d := a+Vector3.BACK*over
            var normal := Vector3(side*.553,1.22,0)
            _sheet("roof",a,b,c,normal)
            _sheet("roof",a,c,d,normal)
            k.span("frame",c,d,.123,.11)
            k.span("timber",b,c,.104,.141)
            if not k.far:
                for j in 6:
                    var pt := Vector3.BACK*j*.218
                    k.span("tin",a+pt,b+pt,.037,.035)
        k.span("blue",Vector3(x-1.234,2.331,z+over-.05),Vector3(x+1.234,2.331,z+over-.05),.094,.143)
        k.span("sky",Vector3(x,2.312,z+over-.047),Vector3(x,2.823,z+over-.047),.069,.064)
    else:
        var rot := Vector3(.228,0,0)
        k.box("roof",Vector3(x,2.493,z+over*.47),Vector3(2.36,.081,over+.06),rot)
        k.box("frame",Vector3(x,2.362,z+over-.018),Vector3(2.4,.117,.081))
        if not k.far:
            k.solid("DoorCanopy",Vector3(x,2.493,z+over*.47),Vector3(2.36,.081,over+.06),rot)
            for j in 12:
                k.box("tin",Vector3(x-1.1+j*.2,2.537,z+over*.47),Vector3(.037,.024,over+.06),rot)
    for side: float in [-1,1]:
        var at := Vector3(x+side*1.036,2.295,z+.057)
        k.span("frame",at,at+Vector3.BACK*(over-.09),.098,.121)
        k.span("timber",at-Vector3.UP*.53,at+Vector3.BACK*(over-.18),.074,.083)
        k.box("blue",at-Vector3.UP*.241,Vector3(.081,.723,.118))

func _drainage() -> void:
    if k.plan.rank<4:
        var side := -lip if k.plan.window.x>half else k.width+lip
        var front := Vector3(side,eave,k.depth+lip)
        parts._gutter(Vector3(side,eave,-lip),front)
        var pipe := Vector3(side+(.17 if side<0 else -.17),0,.092)
        parts._pipe(pipe,eave-.13)
        if hip:
            parts._gutter(Vector3(-lip,eave,-lip),Vector3(k.width+lip,eave,-lip))
            for pair: PackedVector2Array in _lines(Vector2(-lip,k.depth+lip),Vector2(k.width+lip,k.depth+lip)):
                var a := _up(pair[0])
                var b := _up(pair[-1])
                if k.plot=="N01":
                    var pull := a.lerp(b,.312)
                    parts._gutter(a,pull-Vector3.UP*.354)
                    parts._gutter(pull,b)
                else:
                    parts._gutter(a,b)
    if k.plot in ["N07","C03","S01","C04","E05"]:
        var x := k.width-.093 if k.plan.window.x>half else .08
        var at := Vector3(x,0,k.depth+k.wall+.115)
        var break_y := k.pick(1.01,1.75)
        k.rod("tin",at+Vector3.UP*(eave-.09),at+Vector3.UP*break_y,.052,9)
        k.rod("rust",at+Vector3.UP*(break_y+.076),at+Vector3.UP*(break_y-.12)+Vector3.BACK*.18,.05,9)
        k.rod("tin",at+Vector3.UP*(k.grade(at.x,at.z)+.06),at+Vector3.UP*(break_y-.343)+Vector3.BACK*.175,.054,9)

func _light_fittings() -> void:
    for floor_plan: Dictionary in k.plan.layers:
        for r: Array in floor_plan.rooms:
            if r[0] in ["stair","bay","lobby","hall","landing","entry"] or minf(r[3],r[4])<159:
                continue
            var p := Vector2(r[1]+r[3]*.5,r[2]+r[4]*.5)*.01
            if floor_plan.y==high and Geometry2D.is_point_in_polygon(p,breach):
                continue
            parts._pendant(Vector3(p.x,floor_plan.y,p.y))
