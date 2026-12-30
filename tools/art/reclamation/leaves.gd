extends RefCounted
## Folded botanical geometry. One surface per species, no billboards, no
## transparent cards. Use the village's existing gust and backlight shader.
const Wind = preload("res://assets/shaders/reclaimed_foliage.gdshader")
const Kit = preload("res://tools/art/reclamation/kit.gd")
var builder := SurfaceTool.new()
var k: Kit
var count := 0

func _init(kit: Kit) -> void:
    k = kit
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    builder.set_material(k.wind)

func _vertex(pos: Vector3, uv: Vector2, normal: Vector3, color: Color) -> void:
    builder.set_normal(normal)
    builder.set_uv(uv)
    builder.set_color(color)
    builder.add_vertex(pos)

func face(a: Vector3,b: Vector3,c: Vector3,ca: Color,cb: Color,cc: Color,
        ua := Vector2(.5,0),ub := Vector2(0,.5),uc := Vector2(.5,1)) -> void:
    var n := (c-a).cross(b-a).normalized()
    if n.is_zero_approx():
        return
    _vertex(a,ua,n,ca)
    _vertex(b,ub,n,cb)
    _vertex(c,uc,n,cc)
    count += 1

func blade(p: Vector3, delta: Vector3, width: float, shade: Color, tip: Color, curved := true) -> void:
    var axis := Vector3(-delta.z,0,delta.x).normalized()*width
    if axis.is_zero_approx():
        axis = Vector3.RIGHT*width
    var end := p+delta
    if not curved:
        face(p-axis,p+axis,end,shade,shade,tip,Vector2.ZERO,Vector2.RIGHT,Vector2(.5,1))
        return
    var mid := p+Vector3(delta.x*.246,delta.y*.64,delta.z*.246)
    var l := mid-axis*.66
    var r := mid+axis*.66
    var col := shade.lerp(tip,.65)
    face(p-axis,p+axis,l,shade,shade,col,Vector2.ZERO,Vector2.RIGHT,Vector2(0,.55))
    face(l,p+axis,r,col,shade,col,Vector2(0,.55),Vector2.RIGHT,Vector2(1,.55))
    face(l,r,end,col,col,tip,Vector2(0,.55),Vector2(1,.55),Vector2(.5,1))

func leaflet(p: Vector3, delta: Vector3, radius: float, col: Color, roll := 0.0) -> void:
    var axis := delta.normalized()
    if axis.is_zero_approx():
        return
    var left := axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.BACK).normalized().rotated(axis,roll)
    var center := p+delta*.48
    var rim := center+axis.cross(left)*radius*.18
    var base := col.darkened(.33)
    var tip := col.lightened(.048)
    face(p,rim+left*radius,p+delta,base,col,tip)
    face(p,p+delta,rim-left*radius,base,tip,col.darkened(.14),Vector2(.5,0),Vector2(.5,1),Vector2(1,.48))

# 0 lanceolate, 1 heart, 2 lobed hop, 3 ruffled burdock.
func leaf(p: Vector3, delta: Vector3, radius: float, col: Color, roll: float, species: int) -> void:
    var axis := delta.normalized()
    if axis.is_zero_approx():
        return
    var u := axis.cross(Vector3.UP if absf(axis.y)<.97 else Vector3.RIGHT).normalized().rotated(axis,roll)
    var normal := u.cross(axis)
    var profile: Array
    match species:
        0: profile = [[.38,1.0],[.77,.58]]
        1: profile = [[.01,.64],[.26,1.0],[.61,.81],[.82,.44]]
        2: profile = [[-.07,.57],[.27,.68],[.47,1.17],[.58,.48],[.76,.64]]
        _: profile = [[-.05,.55],[.11,.81],[.21,1.0],[.31,.97],[.43,1.09],[.63,.89],[.77,.65],[.83,.46]]
    var first := true
    var m := p
    var last_left := p
    var last_right := p
    var old := col.darkened(.47)
    var prior := 0.0
    for i in profile.size():
        var t: float = profile[i][0]
        var width: float = profile[i][1]*radius
        var c := p+delta*t+normal*sin(t*PI)*radius*(.54 if species==3 else .29)
        var sides := c+normal*width*(.065*sin(13*t)+.196)
        var next_left := sides+u*width
        var next_right := sides-u*width+normal*radius*.042
        var color := col.darkened(.26*(1-t))
        var dark := color.darkened(.138)
        if not first:
            face(m,last_left,next_left,old,old,color,Vector2(.5,prior),Vector2(0,prior),Vector2(0,t))
            face(m,next_right,last_right,old,dark,old,Vector2(.5,prior),Vector2(1,t),Vector2(1,prior))
        face(m,next_left,c,old,color,color,Vector2(.5,prior),Vector2(0,t),Vector2(.5,t))
        face(m,c,next_right,old,color,dark,Vector2(.5,prior),Vector2(.5,t),Vector2(1,t))
        first = false
        last_left = next_left
        last_right = next_right
        m = c
        old = color
        prior = t
    face(m,last_left,p+delta,old,old,col,Vector2(.5,prior),Vector2(0,prior),Vector2(.5,1))
    face(m,p+delta,last_right,old,col,old,Vector2(.5,prior),Vector2(.5,1),Vector2(1,prior))

func stem(a: Vector3,b: Vector3,rad: float,col: Color) -> void:
    var along := (b-a).normalized()
    var u := along.cross(Vector3.RIGHT if absf(along.x)<.89 else Vector3.BACK).normalized()
    for axis: Vector3 in [u,along.cross(u)]:
        var left := axis*rad
        face(a-left,a+left,b+left*.59,col,col,col,Vector2.ZERO,Vector2.RIGHT,Vector2(1,.51))
        face(a-left,b+left*.59,b-left*.59,col,col,col,Vector2.ZERO,Vector2(1,.51),Vector2(0,.51))

func finish(name: String, distance: float, shadows := true) -> void:
    if not count:
        return
    builder.index()
    var mesh := builder.commit()
    var part := MeshInstance3D.new()
    part.name = name
    part.mesh = mesh
    part.visibility_range_end = distance
    part.visibility_range_end_margin = 3.0
    part.extra_cull_margin = .21
    if not shadows:
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    k.root.add_child(part)

func instances(label: String, list: Array[Transform3D], distance: float, shadow: bool, start := 0.0) -> void:
    if list.is_empty() or not count:
        return
    builder.index()
    var part := preload("res://scripts/levels/reclamation/sprays.gd").new()
    part.name = label
    part.prototype = builder.commit()
    if label=="Drifts":
        var still := k.wind.duplicate() as ShaderMaterial
        still.set_shader_parameter("strength",0.0)
        still.set_shader_parameter("flutter",0.0)
        part.prototype.surface_set_material(0,still)
    var data := PackedFloat32Array()
    data.resize(list.size()*12)
    for i in list.size():
        var tr := list[i]
        for row in 3:
            var j := i*12+row*4
            data[j] = tr.basis.x[row]
            data[j+1] = tr.basis.y[row]
            data[j+2] = tr.basis.z[row]
            data[j+3] = tr.origin[row]
    part.placements = data
    part.visibility_range_begin = start
    part.visibility_range_begin_margin = 1.0 if start>0 else 0.0
    part.visibility_range_end = distance
    part.visibility_range_end_margin = 2
    part.extra_cull_margin = .26
    if not shadow:
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    k.root.add_child(part)
