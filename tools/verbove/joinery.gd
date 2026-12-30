extends "res://scripts/levels/c07/kit.gd"
## Geometry and weathering library shared by the public buildings, bridges,
## outbuildings and street furniture. Local +Z faces the street.
const Land = preload("res://scripts/verbove/land.gd")
const Plan = Land.Plan
const MAT: Dictionary = {
    "oak":["architecture/timber","b8a084"],"walnut":["architecture/timber","85654e"],
    "washed":["shared/wood","e8dab4"],"teal":["shared/wood","598687"],
    "trim":["shared/wood","bbc8b1"],"blue":["shared/wood","436d78"],
    "board":["public/clapboard","7b9b99"],"weather":["public/clapboard","b09a78"],
    "crimson":["shared/wood","924031"],"wood":["shared/wood","9c8567"],
    "copper":["shared/iron","546960"],"oil":["shared/iron","394342"],
    "roof":["public/profiled_steel","555e5a"],"zinc":["public/profiled_steel","a09276"],
    "brass":["shared/iron","ab864c"],"steel":["shared/iron","9caaac"],
    "brick":["public/brick","e4c9a8"],"lime":["architecture/skim_plaster","d3cbb3"],
    "coat":["architecture/skim_plaster","c3bfa9"],"ceiling":["architecture/skim_plaster","bcb5a3"],
    "tile":["architecture/skim_plaster","75a2a3"],"jade":["architecture/skim_plaster","446963"],
    "ochre":["architecture/skim_plaster","ca974e"],"red":["architecture/skim_plaster","a04a38"],
    "grit":["shared/concrete","939184"],"ash":["shared/concrete","c5c6b7"],
    "block":["public/block","aeafa1"],"facing":["public/concrete_brick","dedccd"],
    "rust":["shared/rust","9f694b"],"tar":["production/asphalt","848880"]}
var land:=Land.new()
var rng:=RandomNumberGenerator.new()
var pigment:=Color.WHITE
var distance:=380.
var is_inside:=false
var bank: Node3D
var floor_offset:=0.
var weathered:=true
var patina:=preload("res://tools/verbove/patina.gd").new()

static func palette() -> Dictionary:
    var library:={}
    for name: String in MAT:
        var item: Array=MAT[name]
        var m:=load("res://assets/materials/"+item[0]+".tres").duplicate() as StandardMaterial3D
        m.albedo_color=Color(item[1])
        m.ao_on_uv2=false
        m.vertex_color_use_as_albedo=true
        m.vertex_color_is_srgb=true
        m.cull_mode=BaseMaterial3D.CULL_DISABLED
        m.roughness=maxf(.53,m.roughness)
        if name=="brass": m.metallic=.297
        if name in ["brass","copper"]:
            m.roughness=.86
            m.metallic_specular=.194
        library[name]=m
    for pair: Array in [["shadow","ffffff"],["glass","a2bcc151"],["bottle","415842"],
        ["enamel","e8dec6"],["black","191f20"],["wax","d4ae69"],["ivy","495733"],
        ["vine","747943"],["mat","60382f"],["ink","284048"]]:
        var m:=StandardMaterial3D.new()
        m.albedo_color=Color(pair[1])
        m.cull_mode=BaseMaterial3D.CULL_DISABLED
        m.vertex_color_use_as_albedo=pair[0]!="shadow"
        m.vertex_color_is_srgb=true
        m.roughness=.92
        if pair[0]=="glass":
            m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
            m.roughness=.17
            m.metallic=.26
        if pair[0]=="bottle":
            m.roughness=.32
        library[pair[0]]=m
    return library

func _init(parent: Node3D,library: Dictionary) -> void:
    super(parent,[],library)
    if library.has("_weathered"):
        patina.cache=library["_weathered"]
    else:
        library["_weathered"]=patina.cache
    rng.seed=hash(str(parent.name)+"/1979")
    floor_offset=parent.position.y

func rand(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func wash(lo:=1.,hi:=1.) -> void:
    var gain:=rand(lo,hi)
    pigment=Color(gain,gain,gain)

func _vertex(batch: SurfaceTool,p: Vector3,n: Vector3,frame: Basis,chart: MAP.Chart=null) -> void:
    var factor:=1.
    if weathered:
        factor=.815+.185*smoothstep(.01,1.28,p.y)
        factor*=.955+.045*sin(p.x*.81+p.z*.91+p.y*.34)
    if is_inside: factor*=.8
    batch.set_color(Color(pigment.r*factor,pigment.g*factor,pigment.b*factor))
    super(batch,p,n,frame,chart)

func _attach(mesh: ArrayMesh,transparent: bool,label: String) -> void:
    if mesh.get_surface_count()==0: return
    var first:=root.get_child_count()
    if not transparent and weathered: patina.apply(mesh,root)
    super(mesh,transparent,label)
    for i in range(first,root.get_child_count()):
        var item:=root.get_child(i) as MeshInstance3D
        if not item: continue
        item.visibility_range_end=distance if not transparent else minf(distance,110.)
        item.visibility_range_end_margin=minf(10.,distance*.12)
        if item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            item.visibility_range_end=minf(139.,distance)

func batch(label: String,reach:=380.) -> void:
    distance=reach
    finish(label)
    wash()

func grade(x: float,z: float) -> float:
    var pos:=root.transform*Vector3(x,0,z)
    return land.ground(pos.x,pos.z)-root.position.y

func block(key: String,center: Vector3,size: Vector3,rotation:=Vector3.ZERO) -> void:
    box(key,center,size,rotation)
    solid(key.to_pascal_case(),center,size,rotation)

func beam(key: String,a: Vector3,b: Vector3,w: float,d: float) -> void:
    var dir:=(b-a).normalized()
    if dir.is_zero_approx(): return
    var ref:=Vector3.UP if absf(dir.y)<.999 else Vector3.RIGHT
    box(key,(a+b)*.5,Vector3(w,d,a.distance_to(b)),Basis.looking_at(dir,ref).get_euler())

func text3(words: String,pos: Vector3,height: float,tint: String="e1d6ad",yaw:=0.,limit:=68.) -> Label3D:
    var l:=Label3D.new()
    l.name="Lettering"
    l.text=words
    l.position=pos
    l.rotation.y=yaw
    l.font_size=96
    l.pixel_size=height/70.
    l.outline_size=0
    l.modulate=Color(tint).lerp(Color("948c73"),.18)
    l.shaded=true
    l.double_sided=false
    l.visibility_range_end=limit
    l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    root.add_child(l,true)
    return l

func interior(width: float,depth: float,opening: float,material: String,entry:=0.) -> void:
    root.set_meta("interior_size",Vector2(width,depth))
    root.set_meta("entry_opening",opening)
    root.set_meta("entry_local",Vector3(entry,0,depth*.5))
    root.set_meta("floor_sound",material)

func store(role: String,title: String,x: float,z: float,yaw:=0.,s:=1.) -> void:
    if not bank:
        bank=Node3D.new()
        bank.name="Storage"
        root.add_child(bank)
        root.add_to_group(&"field_loot_building",true)
    var piece: Node3D=load("res://scenes/props/searchable/"+role+".tscn").instantiate()
    piece.name=title
    piece.instance_id=title.to_snake_case()
    piece.position=Vector3(x,.013,z)
    piece.rotation.y=yaw
    piece.scale=Vector3.ONE*s
    bank.add_child(piece)

# A pitched sheet roof with exposed boards at both ends and a rolled ridge.
func gable(at: Vector3,w: float,half: float,rise: float,metal: String,fill: String) -> void:
    var slope:=atan2(rise,w)
    var reach:=sqrt(w*w+rise*rise)
    for s: float in [-1.,1.]:
        box(metal,at+Vector3(w*.5*s,rise*.5,0),Vector3(reach+.4,.11,half*2+.6),Vector3(0,0,-s*slope))
        box("oak",at+Vector3(s*(w-.22),-.058,0),Vector3(.125,.195,half*2+.56))
        var m:=at+Vector3(0,0,s*half)
        tri(fill,m-Vector3.RIGHT*w,m+Vector3.RIGHT*w,m+Vector3.UP*rise,Vector3.BACK*s)
        for t: float in [-1.,1.]:
            var top:=m+Vector3(0,rise,s*.265)
            beam("trim",top,top+Vector3(t*(w+.19),-rise-.05,0),.11,.149)
        for i in range(ceili(half/.68)+1):
            var z:=lerpf(-half-.23,half+.23,i/float(ceili(half/.68)))
            var top:=at+Vector3(0,rise+.073,z)
            beam("oil",top,top+Vector3(s*(w+.15),-rise-.15*rise/w,0),.027,.023)
    rod("oil",at+Vector3(0,rise+.049,-half-.32),at+Vector3(0,rise+.049,half+.32),.088,8)

func window(at: Vector3,w: float,h: float,yaw: float,paint: String,ruin:=0) -> void:
    var facing:=Basis(Vector3.UP,yaw)
    var turn:=Vector3(0,yaw,0)
    for side: float in [-1.,1.]:
        box(paint,at+facing*Vector3(w*.5*side,0,0),Vector3(.105,h+.144,.178),turn)
        box(paint,at+facing*Vector3(0,h*.5*side,0),Vector3(w+.172,.104,.16),turn)
    box("washed",at+facing*Vector3(0,-h*.5-.067,.056),Vector3(w+.266,.07,.273),turn)
    var cols:=maxi(2,ceili(w/.81))
    for i in range(1,cols):
        box(paint,at+facing*Vector3(w*i/cols-w*.5,0,0),Vector3(.047,h,.101),turn)
    box(paint,at+facing*Vector3(0,.206*h,0),Vector3(w,.051,.085),turn)
    for i in cols:
        var x:=w*(i+.5)/cols-w*.5
        var span:=w/cols
        for j in 2:
            var ht:=h*(.706 if j==0 else .294)
            var bottom:=(-.5 if j==0 else .206)*h
            var centre:=at+facing*Vector3(x,bottom+ht*.5,0)
            if ruin>0 and (j==0 or ruin>1) and (i+ruin)%2==0:
                for signum: float in [-1.,1.]:
                    var edge:=centre+facing*Vector3(0,signum*ht*.5,0)
                    tri("glass",edge+facing*Vector3(-span*.48,0,0),edge+facing*Vector3(span*.5,0,0),
                        edge+facing*Vector3(span*rand(-.37,.4),-signum*ht*rand(.14,.54),0),facing.z)
            else:
                box("glass",centre,Vector3(span-.035,ht-.03,.011),turn)
    solid("Sash",at,Vector3(w,h,.092),turn)
    if ruin>1:
        for j in 2:
            var a:=at+facing*Vector3(-w*.55,(-.25+.18*j)*h,.13+j*.046)
            var b:=at+facing*Vector3(w*.57,rand(-.18,.29)*h,.13+j*.046)
            beam("wood",a,b,.049,.166)

func crate(p: Vector3,yaw: float,full:=false) -> void:
    var face:=Basis(Vector3.UP,yaw)
    var rot:=Vector3(0,yaw,0)
    box("wood",p+Vector3.UP*.027,Vector3(.62,.053,.413),rot)
    for s: float in [-1.,1.]:
        for n in 3:
            wash(.69,.99)
            box("oak",p+face*Vector3(0,.08+n*.081,.191*s),Vector3(.61,.061,.018),rot)
            box("wood",p+face*Vector3(.298*s,.08+n*.081,0),Vector3(.021,.061,.406),rot)
        for t: float in [-1.,1.]:
            box("walnut",p+face*Vector3(.265*s,.14,.168*t),Vector3(.042,.28,.043),rot)
    wash()
    if full:
        for i in 22:
            ellipsoid("ochre" if i%3 else "red",p+face*Vector3(rand(-.248,.248),rand(.146,.21),rand(-.145,.145)),Vector3(.046,.042,.048),Vector3.ZERO,6)

func creeper(from: Vector3,width: float,drop: float,yaw:=0.) -> void:
    var face:=Basis(Vector3.UP,yaw)
    var original:=rng.state
    for i in ceili(width*6.13):
        var x:=rand(-width*.5,width*.5)
        var p:=Vector3(x,0,rand(.012,.081))
        var count:=ceili(drop*rand(.27,1.)/.103)
        var tendency:=rand(-.031,.036)
        var cover:=rand(.65,1.19)
        for j in count:
            var q:=Vector3(clampf(p.x+tendency+rand(-.059,.071),-width*.58,width*.58),
                p.y-rand(.081,.125),clampf(p.z+rand(-.028,.035),.014,.138))
            var strength:=1.-float(j)/count
            var branch:=from+face*q
            if j%3!=1 or strength>.27:
                rod("walnut",from+face*p,branch,.0035+.0052*strength,4)
            # Fanned, creased lobes sit on either side of a wandering runner.
            # The tips thin out into separate leaves and exposed lengths of stem.
            var leaves:=rng.randi_range(1,3) if strength>.25 else rng.randi_range(0,2)
            for k in leaves:
                if k==0 and rng.randf()<.127: continue
                var s: float=1. if (k+j)%2 else -1.
                var reach:=rand(.09,.182)*(.69+.47*strength)*cover
                var stem:=branch+face*Vector3(s*rand(.0,.051),rand(-.029,.046),rand(.0,.028))
                var axis:=(face*Vector3(s*rand(.13,.918),rand(-1.,-.464),rand(.038,.842))).normalized()
                var blade:=axis.cross(face.z).normalized()*reach*rand(.359,.571)
                var tip:=stem+axis*reach
                var joint:=stem+axis*reach*.341
                var mid:=joint+face.z*reach*.144
                var key: String="vine" if rand(0.,1.)<.291 else "ivy"
                wash(.621,.98)
                quad(key,stem,joint-blade,tip,mid,face.z)
                wash(.792,1.054)
                quad(key,stem,mid,tip,joint+blade,face.z)
            p=q
    rng.state=original
    pigment=Color.WHITE
