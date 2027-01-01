extends SceneTree
## West-bank willows, old orchards, hedgerow gaps and the encircling forest.
## Sector instancing keeps one draw per species and range band.
const Land=preload("res://scripts/verbove/land.gd")
const Farmsteads=preload("res://scripts/terrain/verbove_farmsteads.gd")
const Habitat=preload("res://scripts/verbove/habitat.gd")
const Roads=Land.Roads
const Nursery=preload("res://tools/art/reclamation/nursery.gd")
const Willow=preload("res://tools/verbove/willow.gd")
const Trees=preload("res://scripts/levels/crossroads_living_trees.gd")
const DEST="res://scenes/levels/verbove_woods.scn"
const RADII=[.159,.128,.099,.194,.394,.344]
const SIDE=62.
var land:=Land.new()
var habitat:=Habitat.new()
var grove:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var groups:={}
var occupied:={}
var trees:=0
var willows:=0
var fruit_count:=0
var stock:=[]
var forest_surface:=Nursery.material()
var under:=[]
var pine_at:=PackedVector3Array()
var broad_at:=PackedVector3Array()
var shrub_origins:=PackedVector3Array()
var counts:={}

func _initialize() -> void:
    rng.seed=19011980
    grove.name="LocalNature"
    grove.set_script(preload("res://scripts/verbove/woods.gd"))
    _library()
    # Leave the initial approach, bell tower and bus stop readable from the road.
    for row: Array in [[-94,-52,1.87],[77,-35,1.17],[72,2,.97],[130,-8,1.239],
        [123,6,1.3],[90,19,.91],[115,-42,1.31],[119,-46,1.16],[92,-42,.968],
        [75,-32,1.22],[95,29,.88],[131,13,1.12],[96,8,.91],[88,12,1.35],
        [1,162,1.118],[-8,183,1.117],[55,80,1.293],[94,66,1.21],[-297,-139,1.3]]:
        _put(1 if row[0]!=90 else 0,Vector2(row[0],row[1]),row[2],true,3.13)
    for s: float in [-1.,1.]:
        var z:=-740.
        while z<740.:
            var pos:=Vector2(land.creek_x(z)+s*rand(7.8,14.2),z)
            var kind:=4 if rand(0,1)<.67 else (1 if rand(0.,1.)<.81 else 5)
            _put(kind,pos,rand(.806,1.47),false,5.1)
            z+=rand(8.56,21.15)
    _field_rows()
    # Tree-lined stretches with natural breaks at gates and junctions.
    for name: String in Land.Plan.STREETS:
        if Land.Plan.STREETS[name].kind==2: continue
        var path:=Roads.path(name)
        var width:float=Land.Plan.STREETS[name].width*.5
        var side:=1. if rng.randi()%2 else -1.
        for j in range(2,path.size()-1):
            if rng.randf()<.33:side=-side
            if rand(0,1)<(.41 if path[j].length()<295. else .69):continue
            var at:=path[j]+path[j-1].direction_to(path[j+1]).orthogonal()*side*(width+rand(3.11,7.26))
            var kind:=rng.randi_range(0,2)
            if rand(0.,1.)<.097:kind=5
            _put(kind,at,rand(.706,1.327),false,4.16)
    # Sampling in an outer collar avoids any abrupt tree cutoff at the limit.
    for i in 69785:
        var p:=Vector2(rand(-874.,874.),rand(-930.,930.))
        var v:=habitat.canopy(p)
        var inner:=maxf(absf(p.x)/699.,absf(p.y)/749.)<1.
        if rng.randf()>v*v*(.938 if inner else .918)+(.045 if p.length()<294. else .032): continue
        var kind:=2
        var coin:=rng.randf()
        if coin<.05: kind=5
        elif coin<.07 and inner: kind=0
        elif coin<.35: kind=1
        elif coin<.68 and v>.35: kind=3
        var scale_factor:=rand(.742,1.764)
        if kind==3: scale_factor*=1.22
        _put(kind,p,scale_factor,false,rand(4.117,6.635))
    _understory()
    _supplement_creek_willows()
    for cell: Vector2i in groups:
        _sector(cell,groups[cell])
    var stacks:=preload("res://tools/verbove/hay.gd").new().add_to(grove,land,_clear)
    grove.set_meta("pines",pine_at)
    grove.set_meta("broadleaf",broad_at)
    grove.set_meta("trees",trees)
    grove.set_meta("willows",willows)
    grove.set_meta("orchard_trees",fruit_count)
    grove.set_meta("understory",counts)
    for child in grove.find_children("*","",true,false): child.owner=grove
    var packed:=PackedScene.new()
    var ok:=packed.pack(grove)==OK and ResourceSaver.save(packed,DEST,ResourceSaver.FLAG_COMPRESS)==OK
    print("WOODS ",trees," trees, ",willows," willows, ",fruit_count," fruit, ",stacks," stacks, ",groups.size()," sectors, ",counts," ok=",ok)
    grove.free()
    quit(0 if ok else 1)

func _supplement_creek_willows() -> void:
    # Add a handful to the inhabited reach after the existing woodland is
    # planned, so changing this pass does not reshuffle the rest of the map.
    # _put applies the same road, property, water and trunk clearance rules.
    var old_state:=rng.state
    rng.seed=19011981
    var added:=0
    for i in 1600:
        if added>=16: break
        var z:=rand(-320.,320.)
        var side: float=-1. if i%2==0 else 1.
        var pos:=Vector2(land.creek_x(z)+side*rand(8.5,20.),z)
        if _put(4,pos,rand(.83,1.25),false,8.):
            added+=1
    rng.state=old_state
    print("CREEK_WILLOWS_ADDED: ",added)

func _library() -> void:
    var mat:=forest_surface
    var first=mat.get_shader_parameter("bark")
    var second=mat.get_shader_parameter("paper")
    mat.shader=preload("res://assets/shaders/verbove_groves.gdshader")
    mat.set_shader_parameter("bark",first)
    mat.set_shader_parameter("paper",second)
    for name: String in ["pear_2","birch_1","aspen_2"]:
        var path:="res://assets/models/groves/"+name
        stock.append([load(path+"_close.res"),load(path+"_mid.res"),Willow.new().horizon(mat,stock.size())])
    stock.append([Trees.crown("pine",false,true,2),Trees.crown("pine",true,true,2),Willow.new().horizon(mat,3)])
    stock.append([Willow.new().grow(mat,0),Willow.new().grow(mat,1),Willow.new().grow(mat,2)])
    stock.append([Willow.new().grow(mat,0,true),Willow.new().grow(mat,1,true),Willow.new().grow(mat,2,true)])
    under.append(Trees.crown("shrub",false,false,1))
    for name: String in ["burdock","nettles","fireweed","fern","wild_carrot","bent_grass","rye"]:
        var src: Node=load("res://scenes/nature/reclaimed/"+name+".scn").instantiate()
        var part:=src.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
        var m: Mesh=part.mesh
        if part.material_override:
            m=m.duplicate()
            m.surface_set_material(0,part.material_override)
        if name=="fireweed": m=_dry_seed(m)
        under.append(m)
        src.free()

func rand(a: float,b: float) -> float:
    return rng.randf_range(a,b)

static func _inside(p:Vector2)->bool:
    return absf(p.x)<698. and absf(p.y)<749.

func _clear(p: Vector2,radius: float) -> bool:
    const CELL_SIZE:=7.
    var cell:=Vector2i((p/CELL_SIZE).floor())
    var reach:=ceili(radius/CELL_SIZE)
    for j in range(cell.y-reach,cell.y+reach+1):
        for i in range(cell.x-reach,cell.x+reach+1):
            for q: Vector2 in occupied.get(Vector2i(i,j),[]):
                if p.distance_squared_to(q)<radius*radius: return false
    if not occupied.has(cell): occupied[cell]=[]
    occupied[cell].append(p)
    return true

func _put(kind: int,p: Vector2,size: float,planned: bool,spacing: float) -> bool:
    if Roads.reserved(p,1.91 if kind!=4 else 2.969):return false
    var usage:=Roads.lot_at(p,1.65 if kind!=4 else 3.68)
    if usage>=0 and not (planned and usage in [1,3]): return false
    if planned and usage==1:
        for key: String in Land.Plan.PLACES:
            var q:Vector2=Land.Plan.PLACES[key]
            var rect:Vector3=Land.Plan.CIVIC[key]
            var off:=(p-q).rotated(rect.z)
            if absf(off.x)<rect.x+2.05 and absf(off.y)<rect.y+2.05: return false
    if p.distance_to(Vector2(73,34))<5.8 or Rect2(74,-2,27,29).has_point(p) and not planned:return false
    var y:=land.ground(p.x,p.y)
    if y<land.creek_water_y(p.y)+.36: return false
    if not _clear(p,spacing):return false
    var loc:=Vector3(p.x,y-.154*size,p.y)
    if not _inside(p):
        loc.y+=Land.fringe(p)
    var basis:=Basis(Vector3.UP,rand(-PI,PI)).scaled(Vector3(size*rand(.89,1.12),size,size*rand(.9,1.14)))
    # Consume spacing and rotation before omitting a trunk, so opening a
    # gate leaves the seed sequence for the rest of the forest unchanged.
    if Roads.Fields.access_reserved(p,.37*size):return false
    # Reserve the same understory rolls even for the few trunks removed
    # by an outbuilding. Distant tree lines and bushes stay in place.
    if kind!=3 and _inside(p):shrub_origins.append(loc)
    if Farmsteads.reserved(p,1.664*size):return false
    _add(kind,Transform3D(basis,loc))
    if _inside(p):
        if kind==3: pine_at.append(loc)
        else: broad_at.append(loc)
    if kind==4:willows+=1
    trees+=1
    return true

func _add(kind: int,pose: Transform3D) -> void:
    var cell:=Vector2i(floori(pose.origin.x/SIDE),floori(pose.origin.z/SIDE))
    if not groups.has(cell):groups[cell]={}
    if not groups[cell].has(kind):groups[cell][kind]=[]
    groups[cell][kind].append(pose)

func _plant(p:Vector2,kind:int,size:float) -> void:
    if not _inside(p) or Roads.reserved(p,.19) or Roads.lot_at(p,.19) in [0,1,2]:return
    var y:=land.ground(p.x,p.y)
    if y<land.creek_water_y(p.y)-.19:return
    var basis:=Basis(Vector3.UP,rand(-PI,PI)).scaled(Vector3(size,rand(.78,1.2)*size,size))
    if Farmsteads.reserved(p,.425*size):return
    counts[kind]=counts.get(kind,0)+1
    _add(kind+8,Transform3D(basis,Vector3(p.x,y-.027*size,p.y)))

func _understory() -> void:
    for p: Vector3 in shrub_origins:
        if rng.randf()>.26:continue
        var pos:=Vector2(p.x,p.z)
        _plant(pos+Vector2.from_angle(rand(0,TAU))*rand(1.,2.7),0,rand(.813,1.97))
        for u in 5:
            _plant(pos+Vector2.from_angle(rand(0,TAU))*rand(.61,3.),4 if u%2 else 2,rand(.69,1.5))
    for key: String in Land.Plan.STREETS:
        var r: Dictionary=Land.Plan.STREETS[key]
        var pts:=Roads.path(key)
        for i in range(1,pts.size()):
            var right:=pts[i-1].direction_to(pts[i]).orthogonal()
            for s: float in [-1.,1.]:
                var base:=pts[i].lerp(pts[i-1],rng.randf())+right*s*rand(r.width*.5+1.,r.width*.5+2.32)
                if rng.randf()<.143:
                    _plant(base+right*s*2.26,0,rand(.975,1.911))
                var kind:=rng.randi_range(1,7)
                for j in rng.randi_range(4,12):
                    var p:=base+Vector2.from_angle(rand(0,TAU))*rand(.031,1.643)
                    _plant(p,kind if j%3 else 6,rand(.705,1.29))
    for i in 5309:
        var z:=rand(-746.,746.)
        var p:=Vector2(land.creek_x(z)+rand(4.66,10.31)*(-1. if i%2 else 1.),z)
        _plant(p,7 if i%4 else 1,rand(.951,2.02))
    for i in 1411:
        var pos:=Vector2(rand(-88.,218.),rand(-150.,220.))
        for j in 6: _plant(pos+Vector2.from_angle(rand(0.,TAU))*rand(.051,1.341),rng.randi_range(1,7),rand(.613,1.219))

func _sector(cell: Vector2i,group: Dictionary) -> void:
    var root:=StaticBody3D.new()
    root.name="Stand_%d_%d"%[cell.x,cell.y]
    root.collision_mask=0
    var centre:=(Vector2(cell)+Vector2.ONE*.5)*SIDE
    root.position=Vector3(centre.x,0,centre.y)
    grove.add_child(root)
    for kind: int in group:
        var poses: Array=group[kind]
        for i in poses.size():
            var tr:Transform3D=poses[i]
            if kind<6 and _inside(Vector2(tr.origin.x,tr.origin.z)):
                var shape:=CylinderShape3D.new()
                shape.radius=RADII[kind]*tr.basis.get_scale().x
                shape.height=3.63
                var hit:=CollisionShape3D.new()
                hit.shape=shape
                hit.position=tr.origin-root.position+Vector3.UP*1.56
                root.add_child(hit)
            tr.origin-=root.position
            poses[i]=tr
        if kind<6:
            var close:=_multi(root,stock[kind][0],poses,0.,45.,true)
            var mid:=_multi(root,stock[kind][1],poses,45.,105.,true)
            var far:=_multi(root,stock[kind][2],poses,105.,491.,false)
            if kind<3:
                close.material_override=forest_surface
                mid.material_override=forest_surface
            close.name="Near"+str(kind)
            mid.name="Mid"+str(kind)
            far.name="Far"+str(kind)
        elif kind>=8:
            var m:=_multi(root,under[kind-8],poses,0.,88. if kind==8 else 55.,kind==8)
            m.name="Low"+str(kind)

func _multi(root:Node3D,mesh:Mesh,poses:Array,lo:float,hi:float,casts:bool) -> MultiMeshInstance3D:
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=mesh
    mm.instance_count=poses.size()
    var values:=PackedFloat32Array()
    for pose: Transform3D in poses:
        var x:=pose.basis.x
        var y:=pose.basis.y
        var z:=pose.basis.z
        var c:=pose.origin
        values.append_array(PackedFloat32Array([x.x,y.x,z.x,c.x,x.y,y.y,z.y,c.y,x.z,y.z,z.z,c.z]))
    var node:=MultiMeshInstance3D.new()
    node.set_meta("poses",values)
    node.multimesh=mm
    node.visibility_range_begin=lo
    node.visibility_range_end=hi
    node.extra_cull_margin=.19
    if not casts: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(node)
    return node


func _field_rows() -> void:
    for farm: Dictionary in Roads.Fields.farms:
        rng.seed=hash("shelter/"+farm.name)
        # Weather side shelter belts and gaps on the old farm approaches.
        var start:=rand(0.,farm.length)
        var count:=rand(.22,.581)*float(farm.length)
        var at:=0.
        while at<count:
            var p:=Roads.Fields.on_margin(farm,fposmod(start+at,farm.length),rand(.63,2.17))
            at+=rand(5.91,17.06)
            if Roads.Fields.in_gateway(farm,p,5.) or Roads.lot_at(p) in [0,1,2,3]:continue
            _put(2 if rng.randf()<.61 else 1,p,rand(.641,1.362),true,5.)
        if farm.crop!=3: continue
        for line:PackedVector2Array in farm.tracks:
            var length:=0.
            for i in range(1,line.size()):length+=line[i-1].distance_to(line[i])
            var s:=rand(.62,3.78)
            while s<length:
                var p:=Roads.Fields.at_distance(line,s)+Vector2(rand(-.54,.54),rand(-.46,.47))
                if not Roads.Fields.in_gateway(farm,p) and rng.randf()>.238:
                    if _put(0,p,rand(.712,1.164),true,3.92):fruit_count+=1
                s+=rand(5.62,7.16)
    # Don't let a single missing pear tree change the whole outer forest.
    rng.seed=19061983


func _dry_seed(source: Mesh) -> ArrayMesh:
    var dry:=ArrayMesh.new()
    for i in source.get_surface_count():
        var arrays:=source.surface_get_arrays(i)
        var color: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
        for j in color.size():
            var tone:=color[j]
            if tone.r>tone.g*1.34 and tone.b>tone.g:
                var faded:=Color(.19,.138,.071)*(.55+.482*tone.r)
                color[j]=tone.lerp(faded,.715)
        arrays[Mesh.ARRAY_COLOR]=color
        dry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        dry.surface_set_material(i,source.surface_get_material(i))
    return dry
