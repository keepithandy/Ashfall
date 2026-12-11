extends RefCounted
## Original small, tapered, curved blade clusters, shared across all chunks.
## LODs keep the same seeded first blades; no alpha cards or emission.
const SHADER = preload("res://assets/shaders/ashfall_grass_coverage.gdshader")

static func build(tier: int, style: int, material: ShaderMaterial) -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = 78129+style*117
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var count: int = [7,4,2][clampi(tier,0,2)]
    for i in range(count):
        var a := rng.randf_range(0.0,TAU)
        var outward := Vector3(cos(a),0.0,sin(a))
        var across := Vector3(-outward.z,0.0,outward.x)
        var root := outward*rng.randf_range(0.015,0.095)
        var h: float = rng.randf_range(0.075,0.22)*float([0.75,1.0,1.38,0.82][style])
        var width := rng.randf_range(0.005,0.012)
        var bend := rng.randf_range(0.18,0.65)*h
        var tint := Color(0.14,0.23,0.10).lerp(Color(0.28,0.36,0.17),rng.randf())
        if style==2 and i%3==0:
            tint = Color(0.30,0.29,0.15)
        elif style==3:
            tint = tint.darkened(0.17)
        var tip := root+Vector3.UP*h+outward*bend
        var n := (outward*0.55+Vector3.UP*0.7).normalized()
        var left := root-across*width*0.5
        var right := root+across*width*0.5
        if tier==0 or (tier==1 and i<2):
            var mid := root+Vector3.UP*h*0.55+outward*bend*0.30
            # Slight asymmetric fold and taper break the flat triangular silhouette.
            var ml := mid-across*width*0.40
            var mr := mid+across*width*0.29
            if tier==0 and i<2:
                var upper := root+Vector3.UP*h*0.82+outward*bend*0.65
                var ul := upper-across*width*0.15
                var ur := upper+across*width*0.10
                _tri(st,left,ml,right,n,tint,0.0,0.55,0.0)
                _tri(st,right,ml,mr,n,tint,0.0,0.55,0.55)
                _tri(st,ml,ul,mr,n,tint,0.55,0.82,0.55)
                _tri(st,mr,ul,ur,n,tint,0.55,0.82,0.82)
                _tri(st,ul,tip,ur,n,tint,0.82,1.0,0.82)
                continue
            _tri(st,left,ml,right,n,tint,0.0,0.55,0.0)
            _tri(st,right,ml,mr,n,tint,0.0,0.55,0.55)
            _tri(st,ml,tip,mr,n,tint,0.55,1.0,0.55)
        else:
            _tri(st,left,tip,right,n,tint,0.0,1.0,0.0)
    st.index()
    return st.commit()

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,tint: Color,ya: float,yb: float,yc: float) -> void:
    var points := [a,b,c]
    var heights := [ya,yb,yc]
    for i in range(3):
        var v: float = heights[i]
        st.set_normal(n)
        st.set_color(tint.darkened((1.0-v)*0.23))
        st.set_uv(Vector2(0.5,v))
        st.add_vertex(points[i])
