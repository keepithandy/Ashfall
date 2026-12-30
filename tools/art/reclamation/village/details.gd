extends RefCounted
## Choose from the same C07 fittings and small objects as S04, C05 and N04.
## No static copies of the moving drawer fronts or their random contents.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Fittings = preload("res://tools/art/reclamation/fittings.gd")
const Life = preload("res://scripts/levels/c07/still_life.gd")
const Traces = preload("res://tools/art/reclamation/traces.gd")
const Debris = preload("res://tools/art/reclamation/debris.gd")
var k: Kit
var fit: Fittings
var walls: Array[CollisionShape3D] = []
var story: Dictionary

func _init(kit: Kit,furnishings: Fittings) -> void:
    k = kit
    fit = furnishings

func build() -> void:
    k.rng.seed = hash("belongings-"+str(k.plan.id))
    for part: CollisionShape3D in k.root.get_node("Structure").get_children():
        if part.name.begins_with("Wall"):
            walls.append(part)
    var closest := INF
    for f: Dictionary in k.fixtures:
        if f.kind==k.plan.item and absf(f.pose.origin.y)<.014:
            var p: Vector3 = f.pose.origin
            var d := Vector2(p.x,p.z).distance_to(k.plan.story)
            if d<closest:
                closest = d
                story = f
    if closest>.12:
        push_error(k.plot+" missing story surface")
        return
    for f: Dictionary in k.fixtures:
        _dress(f)
    for layer: Dictionary in k.plan.layers:
        _rooms(layer)
    k.hand_off("HouseholdDetails",40)
    _fall()

func _dress(f: Dictionary) -> void:
    var pose: Transform3D = f.pose
    var w: float = f.width
    var depth: float = f.depth
    var top := pose.translated_local(Vector3(0,f.height+.002,0))
    var tilt := k.pick(-.15,.23)
    var angle := (pose.basis*Basis(Vector3.UP,tilt)).get_euler()
    var plot_variant := k.plot.hash()
    if f.model=="bookshelf":
        _shelves(f)
    if is_same(f,story):
        _belongings(top,angle,w,depth)
        return
    match f.kind:
        "worktop":
            var back := _wall_mount(pose,depth,.89,minf(.925,w-.035),.785)
            if back.is_finite():
                fit.stock.detail("kitchen_tiles",back-Vector3.UP*.026,pose.basis.get_euler(),Vector3(minf(.936,w-.043)/.968,.91,1))
            fit.stock.detail("plates",top*Vector3(-w*.248,0,-.049),angle,Vector3.ONE*minf(1.,w*1.71))
            if w>.68:
                if plot_variant%3==1:
                    Life._milk_can(k,top*Vector3(.181,0,.041))
                else:
                    fit.stock.detail("folded_towel",top*Vector3(w*.256,0,.112),angle)
        "cooker":
            if plot_variant%4==2:
                Life._mug(k,top*Vector3(-.124,0,.093),pose.basis.x,"enamel",.917)
        "dining":
            var dishes := Traces.new(k)
            var n := 1+plot_variant%3
            var place := minf(.23,depth*.22)
            for i in n:
                var x := (.238 if i%2 else -.236)*w
                var z := (place if i>0 else -place)
                var pt := top*Vector3(x,0,z)
                dishes._dish(pt,.88,"navy" if i==1 else "teal")
                Life._spoon(k,pt+pose.basis.x*.134,pose.basis.z)
            Life._mug(k,top*Vector3(.19*w,0,-place),pose.basis.x,"cream",.942)
            if k.plan.rank>=3:
                var at := top*Vector3(-.039,.004,.014)
                for i in 4:
                    var p := at+pose.basis*Vector3(.038*i,.006,.057*sin(2.34*i))
                    k.box("porcelain",p,Vector3(.042,.007,.019),Vector3(0,i*.514,0))
        "night":
            if k.rng.randf()>.51:
                fit.stock.detail("book",top.origin,angle,Vector3(.91,1,.824))
            else:
                Life._mug(k,top.origin,pose.basis.x,"enamel",.95)
        "chest","change","sideboard","cupboard":
            if f.model!="bookshelf" and w>.45:
                fit.stock.detail("folded_towel",top.origin,angle,Vector3(.837,1.,minf(1.,depth/.35)))
                if w>.89:
                    fit.stock.detail("sliding_case",top*Vector3(-w*.323,0,.087),angle,Vector3.ONE*.81)
        "desk","bench":
            fit.stock.detail("book",top*Vector3(-w*.19,0,0),angle)
            fit.stock.detail("sliding_case",top*Vector3(w*.168,0,.05),pose.basis.get_euler())
        "low":
            fit.stock.detail("book",top*Vector3(-.116,0,.024),angle)
            Life._mug(k,top*Vector3(.164,0,-.094),pose.basis.x,"teal",1.04)
        "coat":
            var back := _wall_mount(pose,depth,1.58,.78,.341)
            if back.is_finite():
                fit.stock.detail("coat_rail",back,pose.basis.get_euler(),Vector3(minf(1.,w/.8),1.,1.))
            fit.stock.detail("folded_towel",top*Vector3(-w*.19,0,0),angle,Vector3.ONE*.863)
        "basin":
            var soap := top*Vector3(w*.34,.012,.05)
            k.round_box("cream",soap,Vector3(.079,.025,.045),.009,angle)
        "bin":
            for i in 6:
                var pos := top*Vector3(k.pick(-w*.3,w*.3),-.105,k.pick(-depth*.25,depth*.25))
                k.ellipsoid("bone" if i%2==0 else "mortar",pos,Vector3(.052,.046,.079),Vector3(0,i,0),7)

func _belongings(top: Transform3D,angle: Vector3,w: float,depth: float) -> void:
    var p := top.origin
    match k.plot:
        "C03","N05","S01","S05","W02","W04":
            fit.stock.detail("folded_towel",p,angle)
            if w>1.1:
                fit.stock.detail("sliding_case",top*Vector3(-w*.31,0,.09),angle)
        "C01":
            var debris := Debris.new(k)
            for j in 2:
                debris._brick(top*Vector3(.25*j-.13,.042,0),.188,.106,.083,angle.y+.066*j,"spall")
        "C02","S03","E01","E02":
            fit.stock.detail("sliding_case",p,angle)
            for j in 3:
                var at := top*Vector3(-.312,.04,-.061+.072*j)
                k.cylinder("tin",at,.032,.077,Vector3.ZERO,9)
                k.cylinder("rust",at+Vector3.UP*.039,.034,.008,Vector3.ZERO,9)
        "C06","N01","W03","E04":
            Traces.new(k)._dish(p,1.06,"teal")
            Life._mug(k,top*Vector3(-.246,0,0),top.basis.x,"enamel",.94)
        "W01","N07":
            Life._milk_can(k,p)
        "C08":
            fit.stock.detail("coat_rail",top*Vector3(0,1.26,-depth*.51),top.basis.get_euler())
            fit.stock.detail("folded_towel",p,angle,Vector3.ONE*.86)
        "N02":
            pass
        _:
            for i in (3 if k.plot in ["N03","C04","E05"] else 1):
                var turn := (top.basis*Basis(Vector3.UP,.125*i)).get_euler()
                fit.stock.detail("book",p+Vector3.UP*.027*i,turn,Vector3(.9,1.,minf(1.,depth/.357)))
            if w>1.0:
                fit.stock.detail("sliding_case",top*Vector3(-w*.285,0,0),angle,Vector3.ONE*.773)

func _shelves(f: Dictionary) -> void:
    var pose: Transform3D = f.pose
    for j in 3:
        var y: float = [.531,.814,1.168][j]*f.height/1.52
        if f.room in ["preserves","roots","dry","work","kitchen"]:
            for i in 3:
                if k.rng.randf()<.36:
                    continue
                var at := pose*Vector3((i-1)*f.width*.237,y,0)
                var scale: float = minf(1.,f.height/1.52)
                k.cylinder("tin" if j%2 else "teal",at+Vector3.UP*.079*scale,.059,.158*scale,Vector3.ZERO,10)
                k.cylinder("rust",at+Vector3.UP*.158*scale,.063,.012,Vector3.ZERO,10)
            continue
        var start: float = k.pick(-.337,-.058)*f.width
        var count := clampi(floori(f.width*6.0),3,7)
        for i in count:
            var scale := minf(f.height/1.52,k.pick(.62,.843))
            var rot := pose.basis*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,.204 if i==0 else .018)
            var p := pose*Vector3(start+.054*i,y+.135*scale,.012)
            fit.stock.detail("book",p,rot.get_euler(),Vector3(.87*scale,.99+.162*(i%3),scale))

func _on_wall(p: Vector3) -> bool:
    for wall in walls:
        var q := (wall.transform.affine_inverse()*p).abs()
        var half := (wall.shape as BoxShape3D).size*.5+Vector3.ONE*.002
        if q.x<=half.x and q.y<=half.y and q.z<=half.z:
            return true
    return false

func _wall_mount(pose: Transform3D,depth: float,y: float,w: float,h: float) -> Vector3:
    for i in 10:
        var p := pose*Vector3(0,y,-depth*.5-.008-i*.013)
        if not _on_wall(p):
            continue
        for j in 5:
            var q := p+pose.basis.x*((j*.25-.5)*w)
            if not _on_wall(q) or not _on_wall(q+Vector3.UP*h):
                return Vector3.INF
        return p+pose.basis.z*.014
    return Vector3.INF

func _rooms(layer: Dictionary) -> void:
    for r: Array in layer.rooms:
        var area := Rect2(r[1]*.01,r[2]*.01,r[3]*.01,r[4]*.01)
        var center := area.get_center()
        if r[0] in ["entry","landing","day","den","bed1","bed2"] and layer.y>=0.:
            var tilt := PI*.5 if area.size.y>area.size.x else 0.
            var len_run := clampf(area.size[area.size.max_axis_index()]*.371,.636,1.21)
            if k.plan.rank<4 or r[0]=="entry":
                fit.stock.detail("rag_runner",Vector3(center.x,layer.y+.004,center.y),Vector3(0,tilt+k.pick(-.041,.041),0),Vector3(len_run,1,.836))
        if r[0] not in ["day","den","bed1","bed2","bed3","kitchen","landing","work"]:
            continue
        var kind := "wall_clock" if r[0] in ["kitchen","landing","work"] else "valley_print"
        var width := .401 if kind=="wall_clock" else .801
        var drop := .236 if kind=="wall_clock" else .314
        if r[0].begins_with("bed") and k.rng.randf()<.57:
            kind = "wall_hanging"
            width = 1.66
            drop = .473
        var start := k.rng.randi_range(0,3)
        var done := false
        for n in 4:
            if done:
                break
            var axes := Basis(Vector3.UP,((start+n)%4)*PI*.5)
            var right := axes.x
            var out := axes.z
            var span := Vector3(area.size.x,0,area.size.y)
            var w := span.dot(right.abs())
            for frac: float in [0.,-.218,.218,-.377,.377]:
                if absf(frac)*w+width*.5>w*.5-.053:
                    continue
                var y: float = layer.y+(1.793 if kind=="wall_clock" else 1.58)
                var p := Vector3(center.x,y,center.y)-out*(span.dot(out.abs())*.5)+right*(frac*w)
                var supported := true
                for j in 6:
                    var at := p+right*((j*.2-.5)*width)-out*.039
                    if not _on_wall(at+Vector3.UP*drop) or not _on_wall(at-Vector3.UP*drop):
                        supported = false
                        break
                if not supported or _hidden(p,right,width,layer):
                    continue
                var rot := axes*Basis(Vector3.BACK,k.pick(-.087,.048))
                var scale := .739 if kind=="wall_hanging" else 1.
                fit.stock.detail(kind,p+out*.008,rot.get_euler(),Vector3.ONE*scale)
                done = true
                break

func _hidden(p: Vector3,right: Vector3,width: float,layer: Dictionary) -> bool:
    for f: Dictionary in k.fixtures:
        if f.pose.origin.y+f.height<p.y-.46 or f.pose.origin.y>p.y+.31:
            continue
        for i in 4:
            var local: Vector3 = f.pose.affine_inverse()*(p+right*width*(i/3.-.5))
            if absf(local.x)<f.width*.5+.207 and absf(local.z)<f.depth*.5+.207:
                return true
    for d: Array in layer.doors:
        var area := Rect2(d[3]*.01,d[4]*.01,d[5]*.01,d[6]*.01)
        if area.grow(.26+width*.5).has_point(Vector2(p.x,p.z)):
            return true
    return false

func _fall() -> void:
    var debris := Debris.new(k)
    k.rng.seed = hash("tile-fall-"+k.plot)
    for p: Vector3 in k.plan.rubble:
        if k.clear_route(Vector2(p.x,p.y),p.z+.688):
            debris._heap(k.at(p.x,p.y),p.z*1.87,p.z*1.36,24)
    if k.plan.rank>=2:
        var sign_x := 1. if k.plan.window.x>k.width*.5 else -1.
        var edge := k.width+.55 if sign_x>0 else -.55
        var count: int = k.plan.rank
        for j in count:
            var a := Vector2(edge+sign_x*k.pick(-.11,.24),k.depth+.54-j*.651)
            if k.clear_route(a,1.22):
                debris._heap(k.at(a.x,a.y),k.pick(.29,.55),k.pick(.17,.492),31)
        if k.plan.rank>=3:
            var x: float = k.plan.window.x
            var y: float = k.plan.damage_y
            var z := k.depth
            for j in 5:
                var p := Vector2(x+k.pick(-1.29,.96),z+k.pick(.45,1.18))
                if k.clear_route(p,1.24):
                    debris._board(k.at(p.x,p.y,.037),k.at(p.x+.27*sign_x,p.y-.49,.372),.117,"frame" if j%2 else "oak")
            for i in 33:
                var q := Vector2(x+k.pick(-.915,.862),z-k.pick(.028,1.137))
                if k.clear_route(q,.67):
                    debris._brick(Vector3(q.x,y+.037,q.y),k.pick(.111,.208),.098,.067,k.pick(-PI,PI),"spall" if i%2 else "mortar")
    k.hand_off("Collapse",61)
    var original: PackedVector2Array = k.plan.exposure
    if k.plan.layers.size()>1:
        k.plan.exposure = PackedVector2Array()
    debris._detritus()
    k.plan.exposure = original
    k.hand_off("Splinters",27)
    debris._dry_leaves()
