extends "res://tools/art/reclamation/trees.gd"
## Field versions of the pear, birch and aspen. The builder uses the exact
## bole, fork, bud and root generators from the three damaged houses.
## Each variant shares its mesh between all of its positions on the map.
const SHADE = preload("res://assets/shaders/crossroads_groves.gdshader")
const SPECIES := ["pear","birch","aspen"]
const RADIUS := [.159,.127,.093]
const HEIGHT := [5.73,8.32,7.64]
const TINT := {
    "bark":Color("685040"),"birch":Color("c7c3b2"),"aspen":Color("a6a18b"),
    "iron":Color("342822"),"timber":Color("6b4931"),"reed":Color("987237"),"ochre":Color("aea04a")
}

class FieldKit extends "res://tools/art/reclamation/kit.gd":
    func _init(holder: Node3D, distant: bool) -> void:
        super(holder,PLANS.S04,distant)
    func grade(_x: float,_z: float) -> float:
        return -.09
    func solid(_label: String,_center: Vector3,_size: Vector3,_rotation := Vector3.ZERO) -> void:
        pass

var buds: Array[Transform3D] = []
var knots := PackedVector3Array()
var stock_id: int
var variant: int

static func material() -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = SHADE
    m.set_shader_parameter("bark",Kit.AGE.BARK)
    var palette := Kit.AGE.materials("S04")
    m.set_shader_parameter("paper",palette.birch.albedo_texture)
    return m

func _init(kind: int, form: int) -> void:
    var holder := Node3D.new()
    super(FieldKit.new(holder,false),FieldKit.new(holder,true))
    stock_id = kind
    variant = form
    k.plot = "stand-"+SPECIES[kind]+str(form)

func _bole(key: String,a: Vector3,b: Vector3,ra: float,rb: float) -> void:
    knots.append(b)
    super._bole(key,a,b,ra,rb)

func _spray(point: Vector3, scale: float, _fruit: bool) -> void:
    var basis := Basis.from_euler(Vector3(k.pick(-.375,.45),k.pick(-PI,PI),k.pick(-.391,.31)))
    buds.append(Transform3D(basis.scaled(Vector3.ONE*scale),point))

func _new_surface(mat: Material) -> SurfaceTool:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(mat)
    return st

func _append(st: SurfaceTool, source: SurfaceTool, flag: Vector2, ink := Color.WHITE) -> void:
    var arrays := source.commit_to_arrays()
    var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    st.set_uv2(flag)
    for i in points.size():
        st.set_normal(normals[i])
        st.set_color(colors[i]*ink)
        st.set_uv(uv[i])
        st.add_vertex(points[i])

func _leaves(fine: Leaves, medium: Leaves, distant: Leaves) -> void:
    var dark: Color = [Color(.053,.094,.026),Color(.11,.156,.038),Color(.044,.099,.037)][stock_id]
    var pale: Color = [Color(.304,.398,.087),Color(.486,.554,.135),Color(.287,.423,.122)][stock_id]
    if variant==1:
        pale = pale.lerp(Color(.534,.425,.091),.241)
    k.rng.seed = hash("buds-"+k.plot)
    var scale: float = [1.18,1.075,1.095][stock_id]
    for j in buds.size():
        var tr := buds[j]
        var p := tr.origin
        var width := tr.basis.get_scale().x*scale
        var light := clampf(.176+.51*p.y/float(HEIGHT[stock_id])+k.pick(-.346,.302),0,1)
        var hue := dark.lerp(pale,light)
        var sign_y := -.14 if stock_id==1 else .087
        for i in 5:
            var angle := i*2.399963
            var out := Vector3(cos(angle),0,sin(angle))
            var side := out.cross(Vector3.UP)
            var q := tr.basis*(out*k.pick(.276,.413)+Vector3.UP*(k.pick(-.192,.218)+sign_y))*scale
            var foot := p+q*.183
            var tip := p+q
            var radial := tr.basis*side
            fine.stem(p,tip,.00357,Color(.127,.104,.043))
            for n in 5:
                var base := p.lerp(tip,(n+1)*.199)
                var delta := radial*k.pick(.068,.171)*(-1 if n%2 else 1)+q*.27
                delta.y += k.pick(-.136,.075)*width
                var tone := hue.lerp(pale,k.pick(-.27,.203))
                fine.leaflet(base,delta,k.pick(.053,.095)*width,tone,k.pick(-1.36,1.33))
            medium.leaflet(foot,q*.968,.144*width,hue,k.pick(-1.259,1.414))
            if i%2==0:
                medium.leaflet(foot+q*.31,q*.738+radial*.223,.13*width,hue.darkened(.113),k.pick(-1.12,1.12))
        # Preserve gaps and branch asymmetry in the silhouette, even on the hills.
        if j%2==0:
            var dir := tr.basis*Vector3(.437,.281,.098)
            var cross := tr.basis*Vector3(-.168,.137,.513)
            distant.leaflet(p-dir,dir*2,.467*width,hue,k.pick(-1.21,1.34))
            distant.leaflet(p-cross,cross*2,.439*width,hue*.87,k.pick(-1.23,1.03))

func _trunk(st: SurfaceTool, model: Kit, quality: bool) -> void:
    for key: String in model._batches:
        var mark := Vector2(0,1.0 if key in ["birch","aspen"] else .46) if quality else Vector2.ZERO
        var ink: Color = TINT.get(key,Color.WHITE) if quality else Color(.751,.733,.68)
        _append(st,model._batches[key],mark,ink)
    if quality:
        _append(st,twigs.builder,Vector2.ZERO,Color(1.85,1.742,1.39))
        if scars.count>0:
            _append(st,scars.builder,Vector2.ZERO)

func grow(mat: Material) -> Dictionary:
    var stock := "bark" if stock_id==0 else str(SPECIES[stock_id])
    var h: float = HEIGHT[stock_id]*(1.096 if variant else .978)
    var r: float = RADIUS[stock_id]*(.973 if variant else 1.06)
    var lean := Vector3(.868,0,-.517) if variant else Vector3(-.284,0,.142)
    _tree(Vector3.ZERO,r,h,lean,stock,variant+6)
    var close := Leaves.new(k)
    var mid := Leaves.new(k)
    var far := Leaves.new(k)
    _leaves(close,mid,far)
    var result := {"radius":r,"height":h,"knots":knots,"kind":stock_id}
    for entry: Array in [["close",close],["mid",mid],["far",far]]:
        var st := _new_surface(mat)
        _trunk(st,k if entry[0]=="close" else horizon,entry[0]=="close")
        _append(st,entry[1].builder,Vector2.RIGHT)
        st.index()
        var mesh := st.commit()
        mesh.resource_name = SPECIES[stock_id]+" "+str(variant)+" / "+entry[0]
        result[entry[0]] = mesh
    k.root.free()
    return result
