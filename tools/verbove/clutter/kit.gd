extends "res://scripts/levels/c07/kit.gd"
## Construction helpers in metres. All small cuts in one layer share a
## single surface. The alpha byte selects the finish in remains.gdshader.
const Stock = preload("res://tools/verbove/clutter/stock.gd")
const TONES := {
    "oak":"977556ff","slat":"b49772ff","rotted":"6a5241ff","peat":"4a3b2eff","split":"998267ff",
    "paint":"48594fff","slate":"515353ff","char":"312a24ff","birch":"b9a88bff","bark":"625342ff","cream":"a69f83ff","pine":"7f674fff","flax":"a48e69ff",
    "zinc":"92948bd1","steel":"757770d1","pipe":"72604ed1","oxide":"955f3ed1","rim":"475659d1",
    "iron":"48463ed1","wire":"403f39d1","brass":"ae8853d1","teal":"527474d1","tin":"b1ada0d1",
    "olive":"515131a1","amber":"674026a1","bottle":"2e493fa1","jar":"6d7864a1","ink":"273435a1",
    "brick":"a05b4270","brick2":"9a694e70","tile":"ba735470","dark":"75483870","ash":"928b7f70",
    "stone":"807b6c70","slime":"68664b70","flake":"ccc0a670","coal":"3a342d70","chalk":"a9a49470",
    "milk":"c5beaa70","blue":"40657570","shard":"a3896570","tarnish":"513d3170","earth":"52403270",
    "leaf":"905e3034","ochre":"ad864b34","dry":"87633834","rust":"86432934","sedge":"6a693a34",
    "fern":"ac713a34","faded":"97703d34","reed":"9d8d5334","sprig":"535e3434","rush":"77734934","shadow":"3c442834","moss":"59563234",
    "stem":"92774634","seed":"b29a6034","pulp":"a8987834","paper":"92846834","rag":"75654c34",
    "rope":"9d805734","apple":"8e482934","bruised":"593d2734","print":"62533f34"
}
const HALF := PI*.5
var stock: Stock
var rng := RandomNumberGenerator.new()
var shade := Color.WHITE
var stains := []
var objects := 0
var hard_radius := 0.
var cast_from := .0

func _init(node: Node3D,library: Stock,pattern: int) -> void:
    super(node,[],{"paint":StandardMaterial3D.new()})
    rng.seed = pattern
    stock = library

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func pick(keys: Array) -> String:
    return keys[rng.randi_range(0,keys.size()-1)]

func _batch(key: String) -> SurfaceTool:
    shade = Color(TONES[key])
    return super("paint")

func _vertex(batch: SurfaceTool,p: Vector3,n: Vector3,frame: Basis,chart: MAP.Chart=null) -> void:
    batch.set_color(shade)
    super(batch,p,n,frame,chart)

func _attach(mesh: ArrayMesh,_transparent: bool,label: String) -> void:
    if mesh.get_surface_count() == 0:
        return
    mesh.surface_set_material(0,stock.remains)
    var extent := mesh.get_aabb().size
    var distance := clampf(19.+extent.y*31.+extent.x*2.,22.,47.)
    if root.get_meta("category","")=="scatter":
        distance = 21.
    piece(label,mesh,Transform3D.IDENTITY,{"Windblown":14.5,"Regrowth":21.}.get(label,distance),label=="Salvage")

func piece(label: String,mesh: Mesh,pose: Transform3D,distance: float,shadows: bool) -> void:
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.transform = pose
    part.visibility_range_end = distance
    part.visibility_range_end_margin = distance*.085
    part.lod_bias = .68
    if not shadows:
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(part,true)
    part.owner = root
    if label not in ["Windblown","Regrowth","GroundMarks"]:
        var bounds := pose*mesh.get_aabb()
        for i in 8:
            var corner := bounds.get_endpoint(i)
            hard_radius = maxf(hard_radius,Vector2(corner.x,corner.z).length())
        cast_from = maxf(cast_from,bounds.end.y)

func mark(x: float,z: float,w: float,h: float,yaw:=0.,tone:="251b11",strength:=.71) -> void:
    var color := Color(tone)
    color.a = strength
    stains.append([Vector3(x,.009,z),Basis(Vector3.UP,yaw),Vector2(w,h),color])

func build_marks() -> void:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(stock.marks)
    # Wide stains go down first. A narrow contact shade sits over them.
    for stamp in stains:
        for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]:
            var offset: Vector2 = (uv*2.-Vector2.ONE)*stamp[2]
            surface.set_uv(uv)
            surface.set_color(stamp[3])
            surface.set_normal(Vector3.UP)
            surface.add_vertex(stamp[0]+stamp[1]*Vector3(offset.x,0.,offset.y))
    piece("GroundMarks",surface.commit(),Transform3D.IDENTITY,20.,false)

func article(key: String,x: float,z: float,yaw:=0.,size:=1.,tilt:=0.,roll:=0.,base:=0.) -> void:
    var frame := Basis.from_euler(Vector3(tilt,yaw,roll)).scaled(Vector3.ONE*size)
    var b := stock.bounds(key,frame)
    var center := b.get_center()
    var pose := Transform3D(frame,Vector3(x-center.x,base-b.position.y,z-center.z))
    var distance := clampf(12.7+b.size.length()*31.,19.,52.)
    piece(key.capitalize(),stock.meshes[key],pose,distance,b.size.y>.078)
    if base < .025:
        var flat := stock.bounds(key,Basis(Vector3.UP,-yaw)*frame)
        mark(x,z,flat.size.x*.97+.035,flat.size.z*.97+.035,yaw,"1a1611",.91)
    objects += 1

func bar(key: String,a: Vector3,b: Vector3,w: float,h: float) -> void:
    var aim := (b-a).normalized()
    var rot := Basis.looking_at(aim,Vector3.UP if absf(aim.y)<.99 else Vector3.FORWARD)
    box(key,(a+b)*.5,Vector3(w,h,a.distance_to(b)),rot.get_euler())

# Turn a broken enamel rim, jar or bottle about its own axis. Repeated
# radial samples give a small dent on one side of the zinc and clay.
func lathe(center: Vector3,basis: Basis,profile: Array,finishes: Array,sides:=16,dent:=.012) -> void:
    var start := f(0.,TAU)
    for i in sides:
        var u := TAU*i/sides
        var v := TAU*(i+1)/sides
        var left := Vector3(cos(u),0,sin(u))*(1.+dent*sin(start+u*3.))
        var right := Vector3(cos(v),0,sin(v))*(1.+dent*sin(start+v*3.))
        for j in range(1,profile.size()):
            var a: Vector2 = profile[j-1]
            var b: Vector2 = profile[j]
            var n := (left+right)*.5*(b.y-a.y)+Vector3.UP*(a.x-b.x)
            quad(finishes[mini(j-1,finishes.size()-1)],center+basis*(left*a.x+Vector3.UP*a.y),
                center+basis*(right*a.x+Vector3.UP*a.y),center+basis*(right*b.x+Vector3.UP*b.y),
                center+basis*(left*b.x+Vector3.UP*b.y),basis*n)

func glass(x: float,z: float,yaw: float,key: String,down:=true,size:=1.,base:=0.) -> void:
    var jar := key=="jar"
    var radius := .055 if jar else .038
    var h := .158 if jar else .283
    var neck := .047 if jar else .014
    var pos := Vector3(x,base,z)
    var frame := Basis.from_euler(Vector3(HALF if down else 0.,yaw,0.))
    if down:
        pos += Vector3.UP*(radius*size)+frame*Vector3.DOWN*h*size*.5
    var color := pick(["iron","brass","teal","oxide"])
    lathe(pos,frame.scaled(Vector3.ONE*size),[Vector2(0,.003),Vector2(radius*.91,0),Vector2(radius,.007),
        Vector2(radius,h*.60),Vector2(radius*.986,h*.644),Vector2(neck*1.21,h*.747),
        Vector2(neck,h*.79),Vector2(neck,h-.021),Vector2(neck*1.14,h-.018),
        Vector2(neck*1.14,h-.014),Vector2(neck,h-.012),Vector2(neck+.002,h-.01),
        Vector2(neck+.002,h),Vector2(0,h)],[key,key,key,key,key,key,key,key,key,key,color],14,.004)
    if base < .02:
        mark(x,z,radius*size*2.1,(h*1.02 if down else radius*2.)*size,yaw)
    objects += 1

func basin(x: float,z: float,r: float,h: float,yaw:=0.,zinc:=false,base:=0.) -> void:
    var skin := "zinc" if zinc else "milk"
    var trim := "rim" if zinc else "blue"
    var p := Vector3(x,base,z)
    var frame := Basis(Vector3.UP,yaw)
    lathe(p,frame,[Vector2(0,0),Vector2(r*.65,0),Vector2(r*.72,h*.094),Vector2(r*.94,h*.78),
        Vector2(r,h*.87),Vector2(r,h*.98),Vector2(r*.962,h),Vector2(r*.949,h*.89),
        Vector2(r*.91,h*.81),Vector2(r*.685,h*.106),Vector2(0,h*.106)],
        [skin,skin,skin,skin,trim,trim,trim,skin,skin,skin],24,.038)
    if zinc:
        for side in [-1.,1.]:
            var c := p+frame*Vector3(side*r*.907,h*.729,0.)
            var a := c+Vector3.UP*.036+frame*Vector3(side*.047,0,0)
            var edge := frame*Vector3.BACK*.064
            rod("iron",a-edge,a+edge,.006)
            for s in [-1.,1.]:
                rod("pipe",c+edge*s,a+edge*s,.006)
    for j in 7:
        var a := f(0,TAU)
        var d := Vector3(cos(a),0,sin(a))
        var c := p+d*r*.982+Vector3.UP*h*.984
        ellipsoid("tarnish",c,Vector3(.004,.003,f(.003,.012)),Vector3(0,-a,0),5)
    for j in 9:
        var s := r*f(.02,.15)
        var c := p+Vector3(f(-.39,.39)*r,h*.115,f(-.37,.37)*r)
        ellipsoid(pick(["earth","leaf","moss","tarnish"]),c,Vector3(s,.003,s*.65),Vector3(0,f(0,PI),0),5)
    if base < .02:
        mark(x,z,r*1.68,r*1.72)
    objects += 1

# A fruit box with individual boards, corner blocks, nail heads and gaps.
# mode 1 tips the open side into the spill, towards local +Z.
func crate(x: float,z: float,yaw: float,mode:=0,size:=1.,painted:=false,base:=0.) -> void:
    var frame := Basis.from_euler(Vector3(HALF if mode==1 else 0.,yaw,0.))
    var origin := Vector3(x,base+size*(.186 if mode==1 else .144),z)
    var rot := frame.get_euler()
    var planks := ["oak","rotted","slat","oak"]
    if painted:
        planks = ["paint","slate","rotted","paint"]
    for side in [-1.,1.]:
        for end in [-1.,1.]:
            box("rotted",origin+frame*Vector3(end*.267,-.003,side*.149)*size,Vector3(.034,.261,.034)*size,rot)
        for row in 3:
            var h := -.078+.091*row
            var broken: bool = row==2 and side<0
            var length := .387 if broken else .604
            var shift := -.1085 if broken else 0.
            var c := origin+frame*Vector3(shift,h,side*.177)*size
            box(pick(planks),c,Vector3(length,.078,.018)*size,rot)
            for j in 9:
                var start := c+frame*Vector3(f(-.472,.247)*length,f(-.037,.037),.0094*side)*size
                var end := start+frame.x*f(.017,.173)*size
                tri("peat" if j%2 else "oak",start,start+frame.y*f(.001,.006),end,frame.z*side)
            if broken:
                for j in 4:
                    var top := Vector3(.193,-.04+.019*j,0.)
                    tri("split",c+frame*top*size,c+frame*(top+Vector3(f(.01,.078),.007,0))*size,
                        c+frame*(top+Vector3.UP*.019)*size,frame.z)
            box(pick(planks),origin+frame*Vector3(side*.293,h,0)*size,Vector3(.018,.078,.339)*size,rot)
            for end in [-1.,1.]:
                if broken and end>0:
                    continue
                var nail := origin+frame*Vector3(end*.27,h,side*.187)*size
                rod("iron",nail,nail+frame.z*side*.0025,.005*size,6)
    for j in 5:
        box("rotted" if j%2==0 else "oak",origin+frame*Vector3(0,-.132,(j-2)*.073)*size,
            Vector3(.60,.024,.068)*size,rot)
    if base<.02:
        mark(x,z,.586*size,.375*size,yaw)
    objects += 1

func shard(pos: Vector3,s: float,yaw: float,key: String,base: String) -> void:
    var frame := Basis(Vector3.UP,yaw)
    var a := pos+frame*Vector3(-s*.38,0.,-s*.53)
    var b := pos+frame*Vector3(s*.48,s*.107,-s*.31)
    var c := pos+frame*Vector3(s*.38,0.,s*.39)
    var d := pos+frame*Vector3(-s*.34,s*.033,s*.22)
    var rise := Vector3.UP*(s*.115+.003)
    quad(base,a,b,c,d,Vector3.DOWN)
    quad(key,a+rise,b+rise,c+rise,d+rise,Vector3.UP)
    quad(base,a,b,b+rise,a+rise,-frame.z)
    quad(base,b,c,c+rise,b+rise,frame.x)
    quad(base,c,d,d+rise,c+rise,frame.z)
    quad(base,d,a,a+rise,d+rise,-frame.x)

func brick(x: float,z: float,yaw: float,key: String,cut:=1.,base:=0.,tilt:=0.) -> void:
    var frame := Basis.from_euler(Vector3(tilt,yaw,0))
    var c := Vector3(x,base+.033+absf(sin(tilt))*.059,z)
    var length := .248*cut
    round_box(key,c,Vector3(length,.066,.118),.005,frame.get_euler())
    for i in 7:
        var p := c+frame*Vector3(f(-.43,.43)*length,.032,f(-.048,.048))
        shard(p,f(.009,.041),yaw+f(-.71,.8),pick(["stone","chalk",key,"ash"]),"stone")
    if base<.03:
        mark(x,z,length*.97,.124,yaw)
    objects += 1

func pipe(a: Vector3,b: Vector3,r: float) -> void:
    var axis := (b-a).normalized()
    var basis := Basis(Quaternion(Vector3.UP,axis))
    var l := a.distance_to(b)
    lathe(a,basis,[Vector2(r*.84,0),Vector2(r,0),Vector2(r,l),Vector2(r*.84,l),
        Vector2(r*.84,l-.063),Vector2(0,l-.063)],["oxide","pipe","oxide","iron","wire"],12)
    cylinder("wire",a+axis*.042,r*.876,.007,basis.get_euler(),12)
    cylinder("oxide",a+axis*.054,r+.004,.021,basis.get_euler(),12)
    mark((a.x+b.x)*.5,(a.z+b.z)*.5,r*2.3,l,-atan2(axis.z,axis.x)+HALF)
    objects += 1

func board(a: Vector3,b: Vector3,w: float,h: float,key: String) -> void:
    bar(key,a,b,w,h)
    var dir := (b-a).normalized()
    var cross_axis := dir.cross(Vector3.UP).normalized()
    var normal := cross_axis.cross(dir).normalized()
    for j in 6:
        var point := b+cross_axis*w*(j/6.-.5)+normal*h*.5
        tri("split" if j%3==0 else key,point,point+cross_axis*w*.156,
            point+dir*f(.009,.09)+cross_axis*w*.042-normal*f(.0,h*.4),normal)
    for k in 5:
        var point := a.lerp(b,f(.04,.63))+cross_axis*f(-.41,.41)*w+normal*(.5*h+.0007)
        tri("peat",point,point+cross_axis*f(.001,.005),point+dir*f(.034,.3),normal)
    rod("iron",a+dir*.045+normal*h*.5,a+dir*.045+normal*(h*.5+.008),.005,6)
    if minf(a.y,b.y)<.07:
        mark((a.x+b.x)*.5,(a.z+b.z)*.5,a.distance_to(b)*.93,w*1.1,-atan2(dir.z,dir.x))
    objects += 1

func sheet(x: float,z: float,yaw: float,l: float,w: float,base: float,twist: float) -> void:
    var frame := Basis(Vector3.UP,yaw)
    var start := Vector3(x,base,z)
    var row := []
    var band_count := 7
    var runs := 8
    for i in range(band_count*6+1):
        var v := i/(band_count*6.)
        var next := []
        var height := .015*(1.-cos(v*TAU*band_count))
        for j in range(runs+1):
            var u := float(j)/runs
            var bend := v*v*u*u*twist+.008*sin(12.*u)*v
            var rip := (u-.5)*l
            if j==runs:
                rip -= .028*maxf(0.,sin(v*36.))+(.118 if i>27 and i<31 else 0.)
            var point := start+frame*Vector3(rip,bend+height,(v-.5)*w)
            next.append(point)
            if i>0 and j>0:
                var n: Vector3 = (point-row[j]).cross(point-next[j-1]).normalized()
                var key := "oxide" if (i>27 and j>6) or (i<3 and j<5) else "steel"
                quad(key,row[j-1],next[j-1],point,row[j],n)
        row = next
    mark(x,z,l*.88,w*.912,yaw)
    objects += 1

func paper(x: float,z: float,yaw: float,sz: float,ink: bool,base:=0.) -> void:
    var frame := Basis(Vector3.UP,yaw)
    var start := Vector3(x,base+.009,z)
    var prev := []
    for i in 5:
        var u := i/4.-.5
        var next := []
        for j in 5:
            var v := j/4.-.5
            var p := start+frame*Vector3(u,f(.001,.023)+.41*pow(maxf(u+.49*v,0),4),v*1.27)*sz
            if j==4 and i==2:
                p -= frame.z*sz*.14
            next.append(p)
            if j>0 and i>0:
                quad("paper" if i>1 else "pulp",prev[j-1],prev[j],p,next[j-1],Vector3.UP)
        if i>0 and ink:
            for j in range(1,4):
                for k in 3:
                    var t := k/4.+.183
                    var a: Vector3 = prev[j-1].lerp(prev[j],t)+Vector3.UP*.0019
                    var b: Vector3 = next[j-1].lerp(next[j],t)+Vector3.UP*.0019
                    if i in [2,3] or (i==4 and k!=1):
                        bar("print",a,b,.007 if j==1 and k==0 else .002,.0008)
        prev = next
    mark(x,z,sz,sz*1.26,yaw,"493d27",.34)
    objects += 1

func chip(x: float,z: float,y: float,sz: float,key: String,squash:=.55) -> void:
    var axis := Basis(Vector3.UP,f(0.,PI))
    var h := sz*squash
    var center := Vector3(x,y,z)
    var top := center+Vector3(.037*sz,h,.05*sz)
    var ring := []
    for j in 6:
        var t := j*PI/3.
        var p := center+axis*Vector3(cos(t)*sz*f(.69,1.),h*f(.28,.76),sin(t)*sz*f(.44,.76))
        ring.append(p)
    for j in 6:
        var a: Vector3 = ring[j]
        var b: Vector3 = ring[(j+1)%6]
        var d := (a+b)*.5-center
        var low := Vector3(a.x,center.y-.004,a.z)
        var low_b := Vector3(b.x,center.y-.004,b.z)
        quad(key,low,a,b,low_b,Vector3(d.x,0,d.z))
        tri(key,a,top,b,Vector3.UP+d.normalized()*.468)

func fallen(p: Vector3,sz: float,yaw: float,key: String) -> void:
    var frame := Basis.from_euler(Vector3(f(-.07,.07),yaw,f(-.18,.18)))
    var tip := p+frame*Vector3(0,f(.07,.26),.53)*sz
    var base := p-frame.z*.45*sz
    for side in [-1.,1.]:
        var a := p+frame*Vector3(side*.26,.087,-.224)*sz
        var b := p+frame*Vector3(side*.179,.162,.19)*sz
        var lobe := p+frame*Vector3(side*.34,.085,.092)*sz
        tri(key,base,a,p,Vector3.UP+frame.x*side*.341)
        tri(key,a,lobe,p,Vector3.UP+frame.x*side*.341)
        tri(key,lobe,b,p,Vector3.UP+frame.x*side*.461)
        tri(key,b,tip,p,Vector3.UP+frame.x*side*.57)
    tri("stem",p-frame.z*.662*sz,p+frame.x*.014*sz+Vector3.UP*.001,tip,Vector3.UP)

func tuft(start: Vector3,size: float,reeds: bool) -> void:
    var green := pick(["sprig","rush","sedge","shadow"])
    for i in 11:
        var t := f(0,TAU)
        var out := Vector3(cos(t),0,sin(t))
        var side := out.cross(Vector3.UP)*f(.011,.053)*size
        var h := f(.32,1.09)*size
        var s := start+out*f(.001,.19)*size
        var knee := s+Vector3.UP*h*.74+out*h*.19
        var tip := s+Vector3.UP*h+out*f(.25,.79)*h
        var key := pick(["reed","stem",green]) if reeds else pick([green,green,"shadow"])
        quad(key,s-side,s+side,knee+side*.62,knee-side*.62,out)
        tri(key,knee-side*.62,knee+side*.62,tip,(out+Vector3.UP*.51).normalized())
    var lean := Vector3(f(-.12,.12),f(1.,1.72),f(-.24,.24))*size
    var end := start+lean
    rod("stem",start,end,size*.009,4)
    for i in 5:
        var a := TAU*i*.382
        var at := start.lerp(end,.36+.105*i)
        var out := Vector3(cos(a),0,sin(a))
        var edge := out.cross(Vector3.UP)*size*f(.036,.091)
        var middle := at+out*.174*size+Vector3.UP*f(.088,.174)*size
        var point := at+out*f(.28,.46)*size+Vector3.UP*f(.051,.197)*size
        for side in [-1.,1.]:
            tri(green,at,middle+edge*side,middle,Vector3.UP)
            tri(green,point,middle+edge*side,middle,Vector3.UP)
    if reeds:
        rod("dry",end-lean*.142,end,.024*size,6)
    else:
        for j in 4:
            var tip := end+Vector3(f(-.132,.132),f(.04,.23),f(-.132,.132))*size
            rod("stem",end-lean*.133,tip,.0012,4)
            ellipsoid("seed",tip,Vector3(.028,.053,.028)*size,Vector3(0,0,f(-.6,.6)),4)

func finish_group(theme: String,span: Vector2,pattern: int) -> void:
    root.set_meta("category",theme)
    finish("Salvage")
    var nature := theme in ["woods","river","orchard"]
    var scatter := ["leaf","dry","rust","ochre"] if nature else ["dry","leaf","ochre","moss"]
    var pockets := [Vector2(.43,-.24),Vector2(-.51,.13),Vector2(.03,.235)]
    for j in (56 if nature else 36):
        var p: Vector2 = (pockets[j%3]+Vector2(f(-.391,.39),f(-.39,.39)))*span
        fallen(Vector3(p.x,f(.006,.012),p.y),f(.036,.117),f(-1.43,2.13)+j%3,pick(scatter))
    for j in 21:
        var p := Vector2(f(-.868,.87),f(-.77,.77))*span
        var s := f(.008,.034)
        if j%4==0 and not nature:
            shard(Vector3(p.x,.002,p.y),s*1.53,f(0.,PI),pick(["milk","slat","tile"]),"earth")
        else:
            chip(p.x,p.y,-.002,s,pick(["ash","earth","slime","stone","coal"]))
    for j in 9:
        var p := Vector3(f(-.71,.71)*span.x,.009,f(-.745,.687)*span.y)
        var end := p+Vector3(f(-.119,.17),.002,f(-.11,.136))
        rod("bark",p,end,f(.002,.006),4)
        rod("oak",p.lerp(end,.71),end+Vector3(.011,.004,.045),.0025,4)
    finish("Windblown")
    # Regrowth clings to the back and one end. Leave a readable front.
    var side := -1. if pattern%2==0 else 1.
    for i in (10 if nature else (3 if theme=="scatter" else 7)):
        var a := f(-.77,.74)
        var pos := Vector3(a*span.x,-.029,f(-.74,-.38)*span.y)
        if i%3==1:
            pos = Vector3(side*f(.51,.77)*span.x,-.028,f(-.35,.61)*span.y)
        tuft(pos,f(.139,.373) if nature else (f(.079,.143) if theme=="scatter" else f(.107,.287)),
            theme=="river" or i%3==0)
    finish("Regrowth")
    build_marks()
    root.set_meta("objects",objects)
    root.set_meta("radius",snappedf(maxf(hard_radius,span.length()*.829)+.045,.001))
    root.set_meta("height",snappedf(cast_from,.001))
    root.set_meta("extent",span)
    root.set_meta("units","metres")
    root.set_meta("collidable",false)
