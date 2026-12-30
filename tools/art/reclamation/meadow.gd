extends RefCounted
## Litter, seed heads, clumps and herbaceous regrowth. All scatter is plot
## local, avoids walked lines and thins into the survey's existing ground.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Leaves = preload("res://tools/art/reclamation/leaves.gd")
const Ground = preload("res://assets/shaders/reclaimed_soil.gdshader")
var k: Kit
var gate: Vector2
var yard: Vector2
var grass: Array[Transform3D] = []
var straw: Array[Transform3D] = []
var clover: Array[Transform3D] = []
var umbel: Array[Transform3D] = []
var weed: Array[Transform3D] = []
var dock: Array[Transform3D] = []
var ferns: Array[Transform3D] = []
var shrub: Array[Transform3D] = []
var cut: Rect2

func _init(kit: Kit) -> void:
    k = kit
    gate = k.plan.path.front()
    yard = k.plan.path.back()
    cut = Rect2(Vector2.ZERO,k.plan.size).grow(k.wall)

func build() -> void:
    k.rng.seed = hash("cover-"+k.plot)
    _earth()
    _patches()
    _plantings()
    _indoors()
    _sward(grass,0)
    _sward(straw,1)
    _sward(clover,2)
    _heads()
    _fireweed()
    _broad()
    _fern()
    _nettles()

func _yard_weight(p: Vector2) -> float:
    var side := minf(p.x,k.width-p.x)
    var run := minf(p.y+2.4,gate.y-p.y)
    var edge := minf(side+2.25,run+.43)
    edge += .361*sin(p.x*2.6+p.y)+.42*sin(p.y*1.48-p.x*.79)+.22*sin(p.x*4.4+p.y*3.1)
    var weight := smoothstep(-1.63,.428,edge)
    if p.y>=gate.y-.34:
        weight *= smoothstep(.566,1.61,absf(p.x-gate.x))
    if p.y<=yard.y+.37:
        weight *= smoothstep(.47,1.15,absf(p.x-yard.x))
    return weight

func _gap(p: Vector2) -> float:
    var result := 3.0
    for rect in k.pads:
        var q := p.clamp(rect.position,rect.end)
        result = minf(result,q.distance_squared_to(p))
    return sqrt(result)

func _earth() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := ShaderMaterial.new()
    material.shader = Ground
    material.set_shader_parameter("litter",k.mat("field").albedo_texture)
    material.set_shader_parameter("silt",k.mat("soil").albedo_texture)
    material.set_shader_parameter("rough_ground",k.mat("field").normal_texture)
    st.set_material(material)
    var cols := ceili((k.width+10.46)/.354)
    var rows := ceili((gate.y+9.6)/.354)
    for i in rows+1:
        for j in cols+1:
            var p := Vector2(-5.22+j*.354,-5.95+.354*i)
            var gap := _gap(p)
            var a := _yard_weight(p)*smoothstep(.0,.282,gap)
            var weight := sin(p.x*2.57+p.y*.52)+.68*sin(p.y*3.766+p.x*.963)
            var clear := p.clamp(cut.position,cut.end).distance_to(p)
            var shade := smoothstep(0.02,.872,clear)
            var pos := k.at(p.x,p.y,.017)
            if cut.grow(-.25).has_point(p):
                a = 0
            st.set_color(Color(shade,clampf(.651+.237*weight,.022,1.0),0,a))
            st.set_uv(p)
            st.set_normal(Vector3.UP)
            st.add_vertex(pos)
            if i*j==0 or cut.grow(-.44).has_point(p):
                continue
            var h := i*(cols+1)+j
            for n in [h-cols-2,h-cols-1,h,h-cols-2,h,h-1]:
                st.add_index(n)
    st.generate_tangents()
    var part := MeshInstance3D.new()
    part.name = "LeafMould"
    part.mesh = st.commit()
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part.visibility_range_end = 92
    part.visibility_range_end_margin = 4
    k.root.add_child(part)

func _put(bank: Array[Transform3D],at: Vector3,s: float,spread := 1.0) -> void:
    # Keep the cup marks and the line of broken masonry beneath the bed visible.
    if k.plot=="C05" and Rect2(4.74,8.15,1.96,2.54).has_point(Vector2(at.x,at.z)):
        s *= .514
    if k.plot=="N04" and Rect2(3.79,6.86,1.13,1.41).has_point(Vector2(at.x,at.z)):
        s *= .428
    var axes := Basis(Vector3.UP,k.pick(-PI,PI)).scaled(Vector3(spread*s,s,spread*s))
    bank.append(Transform3D(axes,at))

func _patches() -> void:
    for n in 8950:
        var p := Vector2(k.pick(-4.24,k.width+4.24),k.pick(-5.01,gate.y+2.141))
        if cut.grow(.02).has_point(p):
            continue
        var weight := _yard_weight(p)
        if weight<.047 or k.rng.randf()>weight:
            continue
        var gap := _gap(p)
        if gap<.035:
            continue
        var at := k.at(p.x,p.y,-.026)
        var vigor := .61+.22*sin(p.x*2.432+p.y*.66)+.235*sin(p.y*2.94-p.x*1.316)
        var s := k.pick(.69,1.54)*(.47+vigor*.756)*smoothstep(-.13,.81,gap)*(.56+weight*.44)
        var can_grow := k.clear_route(p,.904) and gap>.19
        if k.plot=="C05" and p.y>gate.y-.357:
            s = minf(.538,s)
            can_grow = false
        if not can_grow:
            s *= .609
        var draw := k.rng.randf()
        if draw<.231 or s<.19:
            _put(clover,at,minf(s*1.246,1.58),k.pick(.88,1.4))
        elif draw<.557 or (k.plot=="S04" and draw<.764):
            _put(straw,at,s,k.pick(.795,1.319))
        else:
            _put(grass,at,s,k.pick(.818,1.26))
        if not can_grow or gap<.26:
            continue
        if n%29==0:
            _put(umbel,at,k.pick(.692,1.173))
        elif n%11==0 and gap>.32:
            _put(shrub,at,k.pick(.469,1.035))
        elif n%47==0 and gap>.61:
            _put(dock,at,k.pick(.377,.958))
        elif n%38==0 and gap>.388:
            _put(ferns,at,k.pick(.43,.988))

func _plantings() -> void:
    for mark: Vector3 in k.plan.growth:
        var p := Vector2(mark.x,mark.y)
        if _gap(p)<.074:
            continue
        var at := k.at(p.x,p.y)
        var s := clampf(mark.z*4.84,.603,1.38)
        var front := p.y>k.depth and p.x>k.width*.5
        if front and k.plot=="S04":
            _put(ferns,at,s*1.147)
            if k.rng.randf()<.457:
                _put(umbel,at,s*1.051)
        elif front and k.plot=="C05":
            if p.x<5.2 or p.x>6.26:
                _put(weed,at,s*.76)
            _put(dock,at+Vector3(.114,0,.148),s*.527)
        else:
            _put(shrub,at,s*.902)
            _put(ferns,at,s)
            if k.plot!="S04" and k.rng.randf()<.512:
                _put(weed,at,s*.814)
    if k.plot=="C05":
        for j in 27:
            var p := Vector2(k.pick(6.92,8.192),k.pick(8.51,9.892))
            _put(weed,k.at(p.x,p.y),k.pick(.851,1.534))
        for j in 9:
            _put(dock,k.at(k.pick(6.6,7.351),k.pick(9.333,9.895)),k.pick(.91,1.31))
    if k.plot=="N04":
        for j in 32:
            var a := j*.19635
            var p := Vector2(5.308+cos(a)*1.728,10.591+sin(a)*.646)
            _put(shrub,k.at(p.x,p.y),k.pick(.553,1.27))
    if k.plot=="S04":
        for j in 12:
            var x := k.pick(5.2,7.718)
            _put(ferns,k.at(x,9.539,.142),k.pick(.856,1.468))

func _indoors() -> void:
    for root: Vector3 in k.plan.trunks:
        for j in 46:
            var at := Vector3(root.x+k.pick(-.684,.688),0,root.y+k.pick(-.634,.626))
            if not k.clear_route(Vector2(at.x,at.z),.541):
                continue
            _put(grass,at,k.pick(.417,.889))
            if j%4==0:
                _put(shrub,at,k.pick(.344,.706))
    for j in 645:
        var p := Vector2(k.pick(.039,k.width-.04),k.pick(.051,k.depth-.053))
        if not Geometry2D.is_point_in_polygon(p,k.plan.exposure) or not k.clear_route(p,.762):
            continue
        var voids := minf(p.x,k.width-p.x)<.258 or minf(p.y,k.depth-p.y)<.25
        if not voids and j%5!=0:
            continue
        var at := Vector3(p.x,.002,p.y)
        _put(clover,at,k.pick(.469,1.01))
        if voids:
            _put(grass,at,k.pick(.234,1.062))
            if k.plot!="S04" and j%5==2:
                _put(shrub,at,k.pick(.408,.944))

func _sward(bank: Array[Transform3D],kind: int) -> void:
    var near := Leaves.new(k)
    var far := Leaves.new(k)
    var name: String = ["BentGrass","Rye","Clover"][kind]
    var root := Color(.052,.058,.019)
    var low: Color = [Color(.136,.209,.047),Color(.349,.307,.096),Color(.066,.107,.036)][kind]
    var high: Color = [Color(.407,.451,.133),Color(.632,.528,.218),Color(.271,.359,.094)][kind]
    for j in 11:
        var angle := j*2.3978
        var dir := Vector3(cos(angle),0,sin(angle))
        var a := dir*k.pick(.003,.139)
        var span := dir*k.pick(.023,.201)
        var color := low.lerp(high,k.rng.randf())
        span.y = k.pick(.202,.481) if kind==1 else k.pick(.117,.332)
        if kind==2:
            var m := a+span*.281
            near.blade(a,m-a,.007,root,low,false)
            near.leaflet(m,span*.44,k.pick(.019,.035),color,angle)
        else:
            near.blade(a,span,k.pick(.007,.018),root,color,j%3!=0)
            if j%6==0:
                var tip := a+span
                near.blade(tip,span*.161,.008,color,high,false)
        if j%3==0:
            far.blade(a,span*(.73 if kind==2 else .87),.023,root,color,false)
    near.instances(name,bank,28,false)
    far.instances(name+"Tufts",bank,68,false,28)

func _heads() -> void:
    var leaf := Leaves.new(k)
    var base := Color(.192,.196,.048)
    var bloom := Color(.942,.888,.688)
    for i in 3:
        var end := Vector3(k.pick(-.15,.16),k.pick(.451,.761),k.pick(-.15,.18))
        leaf.stem(Vector3.ZERO,end,.004,base)
        for j in 6:
            var a := Vector3(cos(j*2.4),0,sin(j*2.4))
            var p := end*(.14+.108*j)
            leaf.leaflet(p,a*.107+Vector3.UP*k.pick(.037,.147),.022,base,k.pick(-.71,.76))
            var v := end+a*k.pick(.025,.069)+Vector3.UP*k.pick(.026,.058)
            leaf.stem(end,v,.002,base)
            for m in 6:
                var dir := Vector3(cos(m*1.0472),0,sin(m*1.0472))
                var b := v+dir*.023+Vector3.UP*k.pick(-.008,.009)
                leaf.leaflet(v,b-v,.011,bloom,k.pick(-1.16,1.29))
    leaf.instances("WildCarrot",umbel,37,false)

func _fireweed() -> void:
    if weed.is_empty():
        return
    var leaf := Leaves.new(k)
    var pink := Color(.922,.203,.483)
    var light := Color(.975,.482,.752)
    var green := Color(.182,.31,.075)
    var end := Vector3(.064,1.135,-.039)
    var a := Vector3.ZERO
    for i in 28:
        var f := i/28.0
        var p := end*f+Vector3(sin(f*4.2)*.048,0,cos(f*3.43)*.023)
        var dir := Vector3(cos(i*2.39996),0,sin(i*2.39996))
        var u := dir.cross(Vector3.UP)
        leaf.stem(a,p,.005,green.darkened(.24))
        if i<18:
            leaf.leaf(p,dir*(.17-.136*f)+Vector3.UP*(.083+f*.041),.022,green.lerp(Color(.357,.403,.123),f),k.pick(-.85,.85),0)
        else:
            for j: int in [-1,1]:
                var at := p+dir*(.043*j)+Vector3.UP*.022
                leaf.stem(p,at,.003,pink.darkened(.26))
                var color := pink.lerp(light,k.rng.randf())
                var r := k.pick(.017,.034)*(1.0 if i<25 else .64)
                for y: int in [-1,1]:
                    for x: int in [-1,1]:
                        var q := at+(u*x+Vector3.UP*y+dir*.392)*r
                        leaf.leaflet(at,q-at,r*.57,color,k.pick(-1.41,1.19))
                leaf.leaflet(at,dir*.021+Vector3.UP*.009,.01,Color(.949,.726,.526))
        a = p
    leaf.instances("Fireweed",weed,49,false)

func _broad() -> void:
    var leaves := Leaves.new(k)
    for i in 9:
        var dir := Vector3(cos(i*2.398),0,sin(i*2.398))
        var p := dir*k.pick(.034,.155)+Vector3.UP*k.pick(.13,.369)
        var v := dir*k.pick(.273,.508)+Vector3.UP*k.pick(-.098,.183)
        var color := Color(.091,.153,.051).lerp(Color(.389,.415,.117),k.pick(.088,.877))
        leaves.stem(Vector3.ZERO,p,.011,color)
        leaves.leaf(p,v,k.pick(.088,.178),color,k.pick(-.731,.794),3)
    leaves.instances("Burdock",dock,43,true)

func _fern() -> void:
    var leaf := Leaves.new(k)
    for i in 7:
        var dir := Vector3(cos(i*2.39996),0,sin(i*2.39996))
        var side := dir.cross(Vector3.UP)
        var lift := k.pick(.416,.727)
        var travel := k.pick(.281,.569)
        var last := Vector3.ZERO
        for j in range(1,12):
            var t := j/11.0
            var p := dir*travel*t*t+Vector3.UP*(sin(t*1.774)*lift-.121*t*t)
            var length := .082*(.14+sin(t*PI))
            var col := Color(.137,.218,.048).lerp(Color(.446,.502,.109),t*.65+k.pick(.03,.25))
            leaf.stem(last,p,.004,col)
            for s: int in [-1,1]:
                var delta := side*length*s+(p-last).normalized()*.048
                leaf.leaflet(p,delta,.015*(1.363-t),col,s*.281)
            last = p
    leaf.instances("LadyFern",ferns,31,false)

func _nettles() -> void:
    var leaf := Leaves.new(k)
    for i in 5:
        var a := Vector3(cos(i*2.39996),0,sin(i*2.39996))*.183
        var end := a*1.31+Vector3.UP*k.pick(.374,.792)
        leaf.stem(a*.44,end,.006,Color(.077,.156,.038))
        for j in 11:
            var t := (j+3)/14.0
            var dir := Vector3(cos(j*2.399+i),0,sin(j*2.399+i))
            var p := (a*.44).lerp(end,t)
            var v := dir*(.188-.097*t)+Vector3.UP*k.pick(-.084,.082)
            var color := Color(.041,.123,.031).lerp(Color(.299,.381,.091),k.pick(.121,.722))
            leaf.leaflet(p,v,k.pick(.035,.068),color,k.pick(-.729,.812))
    leaf.instances("Nettles",shrub,43,false)
