extends RefCounted
## Cut a proper light through the wall, frame the reveal and keep a few
## shards in the rebate. The front sills of N04 have lost both casements.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Windows = preload("res://scripts/levels/c07/windows.gd")
var k: Kit
var level_y := 0.0

func _init(kit: Kit) -> void:
    k = kit

static func retained(plot: String, code: String) -> bool:
    return not ((plot=="C05" and code=="W01") or (plot=="N04" and code in ["W02","W03"]))

func build() -> void:
    for w: Array in k.plan.windows:
        if retained(k.plot,w[0]):
            _window(w)
        elif k.plot=="N04":
            var x: float = w[2]*.01
            k.box("stone",Vector3(x,.973,k.depth+k.wall*.56),Vector3(1.085,.08,k.wall+.11),Vector3(.044,.01,0))
            for j in [1,-1]:
                k.box("darkwood",Vector3(x+j*.46,1.026,k.depth+.24),Vector3(.077,.09,.094),Vector3(.1,.13,j*.077))
    for d: Array in k.plan.doors:
        _doorway(d)
    k.hand_off("Casements",81)

func _window(w: Array) -> void:
    var center: float = w[2]*.01
    var width: float = w[3]*.01
    var sill: float = w[4]*.01
    var h: float = w[5]*.01
    var yaw: float = {"N":PI,"S":0.0,"W":-PI*.5,"E":PI*.5}[w[1]]
    var anchor: Vector3 = {"N":Vector3(center,sill,0),"S":Vector3(center,sill,k.depth),
            "W":Vector3(0,sill,center),"E":Vector3(k.width,sill,center)}[w[1]]
    anchor.y += level_y
    var plane := Transform3D(Basis(Vector3.UP,yaw),anchor)
    var face := plane.translated_local(Vector3(0,0,k.wall-.077))
    var rot := face.basis.get_euler()
    var half := width*.5
    var bar := h*Windows.Casement.CROSSBAR
    var feature: bool = w[0]==k.plan.get("opening","") or (k.plot in ["W04","C04"] and w[0]=="UW03")
    var broken: bool = (k.plot=="S04" and w[0]=="W02") or (feature and k.plot in ["C02","N03","N05","E03"])
    var missing: bool = feature and (k.plot in ["W02","C01","S03","E01"] or w[0]=="UW03")
    var wet: bool = w[6]=="wash"
    var rim := Windows.Casement.rim_width(width)
    var paint := "frame" if not broken and not missing else "timber"
    var sill_pt := plane*Vector3(0,-.023,k.wall*.55)
    k.box("stone",sill_pt,Vector3(width+.142,.058,k.wall+.119),rot)
    k.box("timber",plane*Vector3(0,h+.042,k.wall*.6),Vector3(width+.22,.098,k.wall+.12),rot)
    _edge(face,Vector3(0,h+.066,.118),width+.245,paint)
    _edge(face,Vector3(0,-.016,.138),width+.153,"sky")
    for side: float in [-1,1]:
        var edge := side*(half-rim*.5)
        k.box(paint,face*Vector3(edge,h*.5,0),Vector3(rim,h,.089),rot)
        k.box("blue",face*Vector3(side*(half+.028),h*.5,.094),Vector3(.083,h+.07,.044),rot)
        k.box("sky",face*Vector3(side*(half+.054),h*.5,.121),Vector3(.017,h,.016),rot)
        _chips(face,edge,h,.046,rim)
    for y: float in [rim*.5,h-rim*.5]:
        k.box("frame",face*Vector3(0,y,0),Vector3(width,rim,.086),rot)
    if missing:
        k.box("rust",face*Vector3(-half+.054,h*.71,.071),Vector3(.107,.078,.032),rot)
        if k.plot in ["C01","E01"]:
            k.box("frame",face*Vector3(0,h*.5,0),Vector3(rim,h,.073),rot)
            k.solid("Mullion"+w[0],face*Vector3(0,h*.5,0),Vector3(rim,h,.073),rot)
        return
    if broken:
        k.box("timber",face*Vector3(-.055,h*.5,0),Vector3(.055,h,.056),rot)
        k.box("frame",face*Vector3(-half*.5,bar,0),Vector3(half,.049,.06),rot)
        var loose := face*Transform3D(Basis.from_euler(Vector3(.06,-.25,.155)),Vector3(.314,h*.53,.235))
        for sign_x: float in [-1,1]:
            k.box("timber",loose*Vector3(sign_x*(half*.5-.046),0,0),Vector3(.058,h-.055,.077),loose.basis.get_euler())
            k.box("blue",loose*Vector3(sign_x*(half*.5-.057),0,.038),Vector3(.03,h-.078,.011),loose.basis.get_euler())
        for y: float in [-h*.45,h*.45,h*.13]:
            k.box("frame",loose*Vector3(0,y,0),Vector3(half-.072,.057,.068),loose.basis.get_euler())
        k.span("iron",face*Vector3(half,h*.88,.068),loose*Vector3(.253,.47,.017),.043,.034)
        _shards(face,-half+rim,-.083,rim,bar-.02)
        k.solid("Loose"+w[0],loose.origin,Vector3(half-.05,h-.05,.072),loose.basis.get_euler())
        k.solid("Mullion"+w[0],face*Vector3(-.055,h*.5,0),Vector3(.055,h,.056),rot)
        return
    k.box("frame",face*Vector3(0,h*.5,0),Vector3(rim*1.16,h,.073),rot)
    k.box("frame",face*Vector3(0,bar,0),Vector3(width,rim*.9,.064),rot)
    for x: float in [-half*.5,half*.5]:
        for j in 2:
            var lo := rim if j==0 else bar+rim*.45
            var hi := bar-rim*.45 if j==0 else h-rim
            var a := x-half*.5+rim*.69
            var b := x+half*.5-rim*.69
            var whole: bool = wet or (k.plot=="S04" and w[0]!="W03" and k.pick(0,1)>.4) or (x<0 and j==1)
            if k.plan.has("rank"):
                whole = wet or k.pick(0,1)>[0.,0.,.081,.286,.61][int(k.plan.rank)]
                if feature:
                    whole = (x<0 or j==0) if k.plot in ["N01","C04"] else (x<0 and j==0)
            if whole:
                k.box("frost" if wet else "glass",face*Vector3(x,(lo+hi)*.5,0),Vector3(b-a,hi-lo,.008),rot)
            else:
                _shards(face,a,b,lo,hi)
            for y: float in [lo,hi]:
                k.box("sky",face*Vector3(x,y,.029),Vector3(b-a,.019,.018),rot)
    k.solid("Window"+w[0],face*Vector3(0,h*.5,0),Vector3(width,h,.096),rot)
    k.cases.append({"id":w[0],"zone":"wash" if wet else "entry"})

func _shards(plane: Transform3D,a: float,b: float,lo: float,hi: float) -> void:
    var normal := plane.basis.z
    for i in 3:
        var x := lerpf(a,b,i/3.0)
        var m := (b-a)*.333
        var y := k.pick(.018,.22)*(hi-lo)
        k.tri("glass",plane*Vector3(x,lo,0),plane*Vector3(x+m,lo,0),plane*Vector3(x+.37*m,lo+y,0),normal)
        k.span("tin",plane*Vector3(x,lo,0),plane*Vector3(x+.37*m,lo+y,0),.002,.003)
    k.tri("glass",plane*Vector3(b,hi,0),plane*Vector3(b,hi-(hi-lo)*.27,0),plane*Vector3(b-(b-a)*.32,hi,0),normal)

func _edge(t: Transform3D, p: Vector3, w: float, key: String) -> void:
    k.box(key,t*p,Vector3(w,.054,.089),t.basis.get_euler())
    k.box("timber",t*(p+Vector3(0,.036,.019)),Vector3(w+.04,.021,.12),t.basis.get_euler())

func _chips(t: Transform3D, x: float, h: float, z: float, rim: float) -> void:
    for j in int(h*9):
        var p := t*Vector3(x+k.pick(-.38,.22)*rim,k.pick(.01,h-.086),z+k.pick(.0001,.001))
        var q := p+t.basis.y*k.pick(.022,.137)
        k.tri("paint" if j%3 else "darkwood",p,q,p+t.basis.x*rim*k.pick(.06,.28),t.basis.z)

func _doorway(d: Array) -> void:
    var pair: bool = d[1]=="pair"
    var across: bool = d[2] in ["N","S"]
    var p := Vector3(.01*d[3],level_y,.01*d[4])
    var run: float = .01*d[5 if across else 6]
    var deep: float = .01*d[6 if across else 5]
    var middle := p+Vector3(d[5]*.005,0,d[6]*.005)
    var axes := Basis(Vector3.UP,0.0 if across else -PI*.5)
    var tr := Transform3D(axes,middle)
    var key := "frame" if pair else "timber"
    for face: float in [-1,1]:
        var z := face*(deep*.5+.022)
        for side: float in [-1,1]:
            var x := side*(run*.5+.04)
            k.box(key,tr*Vector3(x,1.067,z),Vector3(.079,2.135,.04),axes.get_euler())
            k.box("darkwood",tr*Vector3(x+side*.044,1.067,z),Vector3(.014,2.136,.047),axes.get_euler())
            if pair:
                _chips(tr,x,2.1,z+face*.022,.076)
        k.box("darkwood",tr*Vector3(0,2.149,z),Vector3(run+.197,.098,.057),axes.get_euler())
        k.box(key,tr*Vector3(0,2.137,z+face*.03),Vector3(run+.178,.069,.018),axes.get_euler())
        if pair:
            _edge(tr,Vector3(0,2.208,face*(deep*.5+.061)),run+.298,"timber")
    if d[1]=="open":
        return
    var span := run*.5 if pair else run
    var back := 1.0 if d[2] in ["E","N"] else -1.0
    # A reversed single leaf pivots from the high-coordinate jamb.
    if not pair and d.size()>7 and d[7]=="b":
        tr.basis *= Basis(Vector3.UP,PI)
        back = -back
    var models := []
    for i in (2 if pair else 1):
        models.append(_leaf_model(d[0],span,1.0 if i==0 else -1.0,back,pair))
    k.leaf_bank.append({"code":d[0],"pose":tr.translated_local(Vector3(0,0,-back*deep*.5)),
        "back":back,"span":span,"models":models})

# Only transforms and the leaf controller are live. All timber, latches,
# broken lights and the one-surface shadow proxy go into the packed scene.
func _leaf_model(code: String, span: float, along: float, back: float, pair: bool) -> Array:
    var transient := Node3D.new()
    var mesh := preload("res://scripts/levels/c07/kit.gd").new(transient,[],k._materials)
    var width := span-.008
    var key := "blue" if pair else "oak"
    var field := "frame" if pair else "walnut"
    var half := width*.5
    var side := half-.06
    var light := pair and code=="D01"
    for x: float in [-side,side]:
        mesh.box(key,Vector3(x,0,0),Vector3(.12,2.083,.06))
    var inner := width-.24
    for y: float in [-.947,-.051,.981]:
        mesh.box(key,Vector3(0,y,0),Vector3(inner,.189 if y<-.9 else .12,.059))
    for i in 6:
        var x := inner*((i+.5)/6.0-.5)
        mesh.box(field,Vector3(x,-.482,0),Vector3(inner/6.0-.002,.746,.033))
    for f: float in [1,-1]:
        for y: float in [-.838,-.126,.023,.905]:
            mesh.box("sky" if pair else "pine",Vector3(0,y,f*.024),Vector3(inner,.03,.012))
        for x: float in [-inner*.5+.013,inner*.5-.013]:
            mesh.box(key,Vector3(x,-.48,f*.025),Vector3(.025,.72,.012))
        for j in (75 if pair else 13):
            var on_stile := j%3==0
            var x := (side if j%2 else -side)+k.pick(-.052,.036) if on_stile else k.pick(-inner*.46,inner*.46)
            var y := k.pick(-1.04,.81) if on_stile else k.pick(-.849,-.254)
            var pos := Vector3(x,y,f*(.0304 if on_stile else .017))
            var worn := "timber" if j%2 else "paint"
            mesh.tri(worn,pos,pos+Vector3(k.pick(.002,.014),0,0),pos+Vector3(.002,k.pick(.02,.138),0),Vector3.BACK*f)
    if light:
        mesh.box(key,Vector3(0,.459,0),Vector3(.046,.901,.046))
        mesh.box(key,Vector3(0,.652,0),Vector3(inner,.048,.046))
        mesh.box("glass",Vector3(-along*inner*.25,.79,0),Vector3(inner*.46,.234,.006))
        for i in 2:
            var p := Vector3(-inner*.5+i*inner*.5,.017,0)
            mesh.tri("glass",p,p+Vector3(.15,.084,0),p+Vector3(.22,0,0),Vector3.BACK)
    else:
        mesh.box(field,Vector3(0,.465,0),Vector3(inner,.91,.035))
        mesh.box(key,Vector3(0,.465,0),Vector3(.042,.91,.057))
        for i in [-1,1]:
            mesh.box(key,Vector3(i*inner*.251,.471,0),Vector3(inner*.39,.788,.046))
    Doors._hardware(mesh,code,span,along,back)
    mesh.finish("Leaf")
    var parts := []
    for part: MeshInstance3D in transient.get_children():
        parts.append([String(part.name),part.mesh,part.cast_shadow])
    transient.free()
    return parts
