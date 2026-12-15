extends RefCounted
## Reusable metre-scale fine-bladed grass library. Each variant is one mesh,
## shared by the entire placement layer. No scene-dependent state or collision.
const NAMES := ["ShortVerge","Meadow","FenceEdge","SeedHead","DryGrass"]
const MATERIAL = preload("res://assets/materials/crossroads/grass_blades.tres")
static var grass_meshes: Dictionary = {}

static func _triangle(st: SurfaceTool,points: Array,uvs: Array,tint: Color,n: Vector3) -> void:
    for i in range(3):
        st.set_color(tint)
        st.set_normal(n)
        st.set_uv(uvs[i])
        st.add_vertex(points[i])

static func build(variant: int=1,far: bool=false) -> ArrayMesh:
    variant = clampi(variant,0,4)
    var key := Vector2i(variant,int(far))
    if grass_meshes.has(key):
        return grass_meshes[key] as ArrayMesh
    var random := RandomNumberGenerator.new()
    random.seed = 870125+variant*13
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(MATERIAL)
    var heights := [Vector2(0.055,0.19),Vector2(0.105,0.36),Vector2(0.18,0.49),Vector2(0.15,0.43),Vector2(0.07,0.28)]
    var counts := [54,60,48,45,42]
    var extent := 0.37 if variant==0 else 0.32
    var count: int = floori(float(counts[variant])/3.0) if far else counts[variant]
    var height_range: Vector2 = heights[variant]
    # Both tiers share the tip and upper bend. Distant blades can skip the
    # lower segment while retaining their planted position and distribution.
    var segments := [2,3] if far else [1,2,3]
    for i in range(count):
        var angle := float(i)*2.399963+random.randf_range(-0.3,0.3)
        var outward := Vector3(cos(angle),0,sin(angle))
        var across := Vector3(-outward.z,0,outward.x)
        var center := outward*sqrt(random.randf())*extent*(0.72+0.28*sin(angle*2.0+float(variant)))
        var h := random.randf_range(height_range.x,height_range.y)
        # Width is the full blade width, not a 3-5 cm ribbon.
        var w := random.randf_range(0.0035,0.0090)*(1.3 if far else 1.0)
        var bend := h*random.randf_range(0.24,0.70)
        var tint := Color(0.11,0.21,0.106).lerp(Color(0.24,0.35,0.18),random.randf())
        if i%9==0:
            tint = Color(0.25,0.33,0.148)
        if variant==4:
            tint = Color(0.24,0.19,0.105).lerp(Color(0.43,0.34,0.20),random.randf())
        var previous: Array[Vector3] = [center-across*w*0.5,center+across*w*0.5]
        var prev_t := 0.0
        for j in segments:
            var t := float(j)/3.0
            var point := center+Vector3.UP*h*t+outward*bend*t*t
            var half := w*0.5*(1.0-t*0.78)
            var current: Array[Vector3] = [point-across*half,point+across*half]
            var n := (outward*0.75+Vector3.UP*0.40).normalized()
            var color := tint.lerp(tint.darkened(0.24),1.0-t)
            if j==3:
                _triangle(st,[previous[0],point,previous[1]],[Vector2(0,prev_t),Vector2(0.5,t),Vector2(1,prev_t)],color,n)
            else:
                _triangle(st,[previous[0],current[0],previous[1]],[Vector2(0,prev_t),Vector2(0,t),Vector2(1,prev_t)],color,n)
                _triangle(st,[previous[1],current[0],current[1]],[Vector2(1,prev_t),Vector2(0,t),Vector2(1,t)],color,n)
            previous = current
            prev_t = t
        if variant==3 and i%9==0 and not far:
            var top := center+Vector3.UP*h*1.42+outward*bend*0.44
            var bottom := center+Vector3.UP*h*0.55
            var seed_color := Color(0.24,0.29,0.13)
            _triangle(st,[bottom-across*0.0018,top,bottom+across*0.0018],[Vector2(0,0.4),Vector2(0.5,1),Vector2(1,0.4)],seed_color,Vector3.UP)
            for k in range(4):
                var point := top-Vector3.UP*float(k)*0.016
                _triangle(st,[point-across*0.011-Vector3.UP*0.015,point+Vector3.UP*0.016,point+across*0.011-Vector3.UP*0.015],[Vector2(0,0.8),Vector2(0.5,1),Vector2(1,0.8)],seed_color,Vector3.UP)
    st.index()
    var mesh := st.commit()
    grass_meshes[key] = mesh
    return mesh
