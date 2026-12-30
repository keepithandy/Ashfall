extends RefCounted
## A soft apron of fallen leaves, grass and saplings for each group.
## All heights sample the same triangle halves as the player collision.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Leaves = preload("res://tools/art/reclamation/leaves.gd")
const Sprays = preload("res://scripts/levels/reclamation/sprays.gd")
const Surface = preload("res://assets/shaders/reclaimed_soil.gdshader")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
var land: Land
var random := RandomNumberGenerator.new()
var ground := ShaderMaterial.new()
var tufts: ArrayMesh
var scrub: ArrayMesh
var seed_heads: ArrayMesh

func _init(terrain: Land) -> void:
    land = terrain
    var dummy := Node3D.new()
    var k := Kit.new(dummy,Kit.PLANS.S04)
    ground.shader = Surface
    ground.set_shader_parameter("litter",k.mat("field").albedo_texture)
    ground.set_shader_parameter("silt",k.mat("soil").albedo_texture)
    ground.set_shader_parameter("rough_ground",k.mat("field").normal_texture)
    random.seed = 48862
    tufts = _grass(k)
    scrub = _scrub(k)
    seed_heads = _straw(k)
    dummy.free()

func _grass(k: Kit) -> ArrayMesh:
    var mesh := Leaves.new(k)
    for j in 19:
        var angle := 2.4*j
        var out := Vector3(cos(angle),0,sin(angle))
        var p := out*random.randf_range(.0,.169)
        var color := Color(.244,.312,.081).lerp(Color(.494,.368,.151),random.randf_range(.0,.69))
        var delta := out*random.randf_range(.031,.203)+Vector3.UP*random.randf_range(.156,.418)
        mesh.blade(p,delta,random.randf_range(.009,.022),Color(.045,.064,.019),color,j%3==1)
        if j%4==2:
            mesh.leaflet(p,out*.21+Vector3.UP*random.randf_range(.073,.174),.054,Color(.137,.243,.048),.326)
    mesh.builder.index()
    return mesh.builder.commit()

func _scrub(k: Kit) -> ArrayMesh:
    var mesh := Leaves.new(k)
    for i in 7:
        var a := i*2.4
        var out := Vector3(cos(a),0,sin(a))
        var tangent := out.cross(Vector3.UP)
        var end := out*random.randf_range(.201,.54)+Vector3.UP*random.randf_range(.256,.727)
        mesh.stem(Vector3.ZERO,end,.014,Color(.138,.113,.053))
        for j in 9:
            var t := (j+2)*.098
            var p := t*end
            var q := out*random.randf_range(.113,.238)+tangent*(.202 if j%2 else -.202)
            q.y = random.randf_range(-.086,.138)
            var color := Color(.048,.078,.027).lerp(Color(.279,.388,.064),t*.81)
            mesh.leaflet(p,q,.092,color,random.randf_range(-1.21,1.24))
            mesh.leaflet(p+q*.429,q*.527+Vector3.UP*.113,.058,color.lightened(.068),.54)
    mesh.builder.index()
    return mesh.builder.commit()

func _plant(buffer: PackedFloat32Array,origin: Vector3,p: Vector2,scale: float) -> void:
    var pose := Basis(Vector3.UP,random.randf_range(-PI,PI)).scaled(Vector3.ONE*scale)
    # The tallest trees spread beyond the minimum trunk setback.
    if land.is_thoroughfare(p.x,p.y,.17) or land.plot_reserved(p,.13):
        return
    var y := land.surface_height_at(p.x,p.y)
    var v := Vector3(p.x,y-.026,p.y)-origin
    buffer.append_array([pose.x.x,0,pose.z.x,v.x,0,pose.y.y,0,v.y,pose.x.z,0,pose.z.z,v.z])

func _patch(parent: Node3D,mesh: ArrayMesh,buffer: PackedFloat32Array,label: String,range_end: float) -> void:
    if buffer.is_empty():
        return
    var layer := Sprays.new()
    layer.name = label
    layer.placements = buffer
    layer.prototype = mesh
    layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    layer.visibility_range_end = range_end
    layer.visibility_range_end_margin = 3.0
    layer.extra_cull_margin = .26
    parent.add_child(layer)

func dress(group: Node3D,trees: Array) -> void:
    random.seed = hash(str(group.name)+"-verge")
    var grass := PackedFloat32Array()
    var suckers := PackedFloat32Array()
    var deposits: Array[Vector3] = []
    var centers := PackedVector2Array()
    for entry: Array in trees:
        var tr: Transform3D = entry[1]
        var p := Vector2(tr.origin.x,tr.origin.z)
        centers.append(p)
        var radius := clampf(tr.basis.get_scale().x*3.084,1.918,3.58)
        if not _gap(p,radius):
            radius = minf(radius,2.35)
        deposits.append(Vector3(p.x,p.y,radius))
        var angle := random.randf_range(-PI,PI)
        for j in 66:
            var u := Vector2.RIGHT.rotated(angle+j*2.4+random.randf_range(-.52,.52))
            var step := random.randf_range(.159,1.0)
            var at := p+u*step*radius*.839
            var size := random.randf_range(.564,1.588)*(1.0-.33*step)
            _plant(grass,group.position,at,size)
            if j%23==0 and step<.883 and random.randf()<.794:
                _plant(suckers,group.position,at,random.randf_range(.43,1.18))
        for i in 2:
            var patch := p+Vector2.UP.rotated(angle+i*2.6)*radius*.63
            if _gap(patch,radius*.542):
                deposits.append(Vector3(patch.x,patch.y,radius*.542))
    _fringe(group,centers,grass,suckers,deposits)
    _edge(group,centers,deposits,grass,suckers)
    _patch(group,tufts,grass,"Tufts",41)
    _patch(group,scrub,suckers,"Regrowth",59)
    _soil(group,deposits)

func _gap(p: Vector2,margin: float) -> bool:
    if land.is_thoroughfare(p.x,p.y,margin) or land.plot_reserved(p,margin):
        return false
    if Land.police_station_excludes_planting(p,margin) or land.agriculture_reserved(p,margin):
        return false
    if land.farm_fixture_reserved(p,margin) or land.farm_service_reserved(p,margin) or land.farm_access_reserved(p,margin):
        return false
    return not land.creek_excludes_planting(p,margin)

func _fringe(group: Node3D,centers: PackedVector2Array,grass: PackedFloat32Array,
        scrub_buffer: PackedFloat32Array,deposits: Array[Vector3]) -> void:
    var neighbors := {}
    var rows: Array[Vector3] = []
    for i in centers.size():
        var at := centers[i]
        var nearest := -1
        var d := 11.4
        for j in centers.size():
            var sep := centers[j].distance_to(at)
            if i!=j and sep<d:
                nearest = j
                d = sep
        # Secondary growth follows a crooked line between adjacent roots.
        if nearest>=0:
            var edge := Vector2i(mini(i,nearest),maxi(i,nearest))
            if not neighbors.has(edge):
                neighbors[edge] = true
                var normal := at.direction_to(centers[nearest]).orthogonal()
                var offset := random.randf_range(-1.39,1.29)
                var steps := ceili(d/1.42)
                for j in range(1,steps):
                    var t := float(j)/steps
                    var q := at.lerp(centers[nearest],t)+normal*offset*sin(PI*t)
                    rows.append(Vector3(q.x,q.y,random.randf_range(1.49,2.67)))
        # Off-centre islands of dry straw break up the outlines of the stands.
        var a := random.randf_range(-PI,PI)
        for j in random.randi_range(2,4):
            a += random.randf_range(.587,1.89)
            var q := at+Vector2.RIGHT.rotated(a)*random.randf_range(2.48,4.978)
            rows.append(Vector3(q.x,q.y,random.randf_range(1.09,2.53)))
    for row in rows:
        var p := Vector2(row.x,row.y)
        if not _gap(p,row.z*.942):
            continue
        deposits.append(row)
        var scale := random.randf_range(.47,1.27)
        if random.randf()<.199:
            _plant(scrub_buffer,group.position,p,scale*.691)
        for i in random.randi_range(7,16):
            var at := p+Vector2.RIGHT.rotated(2.39996*i)*row.z*random.randf_range(.116,.851)
            _plant(grass,group.position,at,random.randf_range(.439,1.268)*scale)

# Dry grass escapes along shallow hollows from the old tree lines. The
# controls are world X and Z. Stop short of the gravel and the garden gates.
const EDGES := {
    "Grove01":[
        [-12,162,-14,158,-20,155,-21,151,-18,146,-20,144],
        [-16,168,-24,169,-30,164,-27,157,-29,152,-26,149],
        [-18,163,-22,160,-21,155,-16,152,-15,148],
        [-18,169,-14,174,-15,181,-22,185]],
    "Grove03":[[-40,154,-37,152,-31,150,-29,148,-25,148,-23,145,-19,144,-15,145],
        [-46,154,-43,151,-45,146,-42,140,-45,136,-43,131]],
    "Grove05":[[-33,123,-28,128,-23,130,-23,135,-18,138,-16,135],
        [-38,123,-41,130,-37,133,-31,133,-25,132,-18,130],
        [-33,122,-26,125,-17,124,-14,119,-10,115]],
    "Grove06":[[-12,117,-16,125,-15,130,-19,134,-23,137]],
    "Grove07":[[17,138,13,149,10,152,12,159,9,166,14,170]],
    "Grove08":[[23,106,19,111,17,118,12,121,10,125]],
    "Grove25":[[44,3,41,7,41,13,37,15,36,21,35,24],
        [47,1,50,6,45,13,46,16,40,19,36,19,34,16],
        [49,3,54,3,52,8,56,13,54,20,48,23,44,22]],
    "Grove26":[[29,-6,23,-4,22,5,26,9,24,15,28,17,28,22],
        [28,-6,34,-6,38,-2,42,4,41,11,37,14]],
    "Grove27":[[16,19,22,21,26,19,29,20,28,25],
        [22,19,17,12,19,6,15,4,15,-2,21,-4]],
    "Grove29":[[49,44,41,39,35,35,29,38,24,34,21,32]],
    "Grove58":[[-78,-197,-78,-192,-75,-191,-72,-194,-70,-189,-69,-187],
        [-81,-204,-77,-205,-73,-201,-73,-197,-71,-193],
        [-80,-204,-83,-201,-82,-194,-79,-191,-75,-188]],
    "Grove59":[[-54,-214,-52,-208,-54,-203,-58,-201,-56,-195,-61,-193,-62,-187],
        [-62,-218,-70,-216,-74,-211,-74,-205,-77,-202]],
    "Grove60":[[-45,-197,-48,-195,-54,-197,-58,-192,-63,-191,-64,-188],
        [-45,-202,-55,-202,-53,-197,-50,-192,-51,-188]],
}

func _straw(k: Kit) -> ArrayMesh:
    var bunch := Leaves.new(k)
    var base := Color(.076,.073,.023)
    for i in 16:
        var axis := Vector3(cos(i*2.4),0,sin(i*2.4))
        var p := axis*random.randf_range(.051,.269)
        var tip := Color(.226,.277,.057).lerp(Color(.693,.468,.168),random.randf_range(.18,.95))
        var stalk := axis*random.randf_range(.059,.297)+Vector3.UP*random.randf_range(.168,.434)
        if i%5==1:
            # Continuous stalk to seed, including the wind weight at the join.
            stalk.y *= 1.44
            var cross := axis.cross(Vector3.UP)*.0046
            var joint := p+stalk*.837
            var head := p+stalk*.949+axis*.015
            var end := p+stalk*1.082+axis*.037
            var seed := tip.lerp(Color(.547,.432,.192),.65)
            var a := joint-cross*.621
            var b := joint+cross*.621
            var c := head-cross*1.867
            var d := head+cross*1.867
            var ua := Vector2(.344,.74)
            var ub := Vector2(.656,.74)
            var uc := Vector2(.181,.859)
            var ud := Vector2(.819,.859)
            bunch.face(p-cross,p+cross,a,base,base,tip,Vector2.ZERO,Vector2.RIGHT,ua)
            bunch.face(a,p+cross,b,tip,base,tip,ua,Vector2.RIGHT,ub)
            bunch.face(a,b,c,tip,tip,seed,ua,ub,uc)
            bunch.face(c,b,d,seed,tip,seed,uc,ub,ud)
            bunch.face(c,d,end,seed,seed,seed.lightened(.096),uc,ud,Vector2(.5,1))
        else:
            bunch.blade(p,stalk,.016,base,tip,false)
    bunch.builder.index()
    return bunch.builder.commit()

func _edge(parent: Node3D,centers: PackedVector2Array,deposits: Array[Vector3],
        grass: PackedFloat32Array,suckers: PackedFloat32Array) -> void:
    var dried := PackedFloat32Array()
    var lines: Array = EDGES.get(String(parent.name),[]).duplicate()
    # Usually short and open, with a few longer tails on the leeward side.
    # Stands beside the three houses have longer strips traced along the plots.
    for j in mini(3,centers.size()):
        var p := centers[j]
        var d := Vector2.UP.rotated(random.randf_range(-PI,PI))*random.randf_range(4.8,9.6)
        var q := p+d*.51+d.orthogonal()*random.randf_range(-.29,.29)
        var r := p+d
        lines.append([p.x,p.y,q.x,q.y,r.x,r.y])
    for line: Array in lines:
        var from := Vector2(line[0],line[1])
        var size := random.randf_range(1.48,2.71)
        for i in range(2,line.size(),2):
            var to := Vector2(line[i],line[i+1])
            var side := from.direction_to(to).orthogonal()
            var steps := ceili(from.distance_to(to)/1.03)
            for j in steps:
                var p := from.lerp(to,float(j)/steps)+side*random.randf_range(-1.21,1.21)
                var radius := size*random.randf_range(.63,1.29)
                if not _gap(p,radius*.937) or p.distance_to(Vector2(29.425,-47.013))<24.0:
                    continue
                deposits.append(Vector3(p.x,p.y,radius))
                var h := random.randf_range(.599,1.261)
                if random.randf()<.158:
                    _plant(suckers,parent.position,p,h*.728)
                var straw := random.randf_range(.154,.913)
                for k in random.randi_range(9,21):
                    var along := Vector2.RIGHT.rotated(2.4*k+random.randf_range(-.259,.259))
                    var step := random.randf_range(.053,.932)
                    var q := p+along*step*radius
                    var buffer := dried if random.randf()<straw else grass
                    _plant(buffer,parent.position,q,random.randf_range(.592,1.247)*h*(1.09-.37*step))
            from = to
    _patch(parent,seed_heads,dried,"BentGrass",39)

func _soil(group: Node3D,items: Array[Vector3]) -> void:
    var cover := {}
    # The 0.5 m lattice follows the terrain diagonal. Merge overlapping
    # circles before emitting faces, leaving a single surface at every root.
    for item: Vector3 in items:
        var p := Vector2(item.x,item.y)
        var n := ceili(item.z*2+.92)
        var center := Vector2i((p*2).round())
        for y in range(-n,n+1):
            for x in range(-n,n+1):
                var cell := center+Vector2i(x,y)
                var pt := Vector2(cell)*.5
                var d := p.distance_to(pt)/item.z
                var rim := .113*sin(pt.x*3.65+pt.y*2.9)+.136*sin(pt.y*2.13-pt.x*1.19)
                var alpha := 1.0-smoothstep(.368,1.019+rim,d)
                if alpha>float(cover.get(cell,0.0)):
                    cover[cell] = alpha
    var faces := {}
    for cell: Vector2i in cover:
        for off: Vector2i in [Vector2i.ZERO,Vector2i.UP,Vector2i.LEFT,Vector2i(-1,-1)]:
            faces[cell+off] = true
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(ground)
    var indices := {}
    for cell: Vector2i in faces:
        for off: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ONE]:
            var pt := cell+off
            if not indices.has(pt):
                var p := Vector2(pt)*.5
                var h := land.surface_height_at(p.x,p.y)
                var alpha := float(cover.get(pt,0))
                var green := .463+.196*sin(p.x*1.34+p.y*.556)+.277*sin(p.x*2.29-p.y*1.61)
                st.set_color(Color(.924-.389*alpha,green,0,alpha*.903))
                st.set_normal(Vector3.UP)
                st.set_uv(p)
                st.add_vertex(Vector3(p.x,h+.019,p.y)-group.position)
                indices[pt] = indices.size()
            st.add_index(indices[pt])
    st.generate_tangents()
    var part := MeshInstance3D.new()
    part.name = "LeafLitter"
    part.mesh = st.commit()
    part.visibility_range_end = 96
    part.visibility_range_end_margin = 5
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.add_child(part)
