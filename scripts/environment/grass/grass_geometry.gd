extends RefCounted
## Original small, tapered, curved blade clusters, shared across all chunks.
## LODs keep the same seeded first blades; no alpha cards or emission.
const SHADER = preload("res://assets/shaders/ashfall_grass_coverage.gdshader")

const MORPH_COUNT := 4
# 0 mixed meadow, 1 fine arching grass, 2 flowering bunchgrass, 3 basal herb.
static func build(tier: int, style: int, material: ShaderMaterial, morph: int = 0) -> ArrayMesh:
    tier = clampi(tier,0,2)
    style = clampi(style,0,3)
    var rng := RandomNumberGenerator.new()
    morph = clampi(morph,0,MORPH_COUNT-1)
    rng.seed = 78129+style*117+morph*3571
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    # UV2.x carries botanical response type; UV.y remains blade height.
    # Encode in [0,1] for renderers/mesh compression using normalized UVs.
    st.set_uv2(Vector2(float(morph)/3.0,0.0))
    var count: int = [7,4,2][clampi(tier,0,2)]
    if morph==2 or morph==3:
        count = [5,3,2][clampi(tier,0,2)]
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
        match morph:
            1:
                root *= 0.78
                h *= 0.88
                width *= 0.54
                bend = maxf(bend,h*0.85)
                tint = tint.lerp(Color(0.19,0.27,0.12),0.35)
            2:
                root *= 0.62
                h *= 1.22
                width *= 0.70
                tint = tint.lerp(Color(0.20,0.27,0.13),0.35)
            3:
                root *= 0.38
                h *= 0.42
                width *= 3.8
                bend = maxf(bend,h*1.85)
                tint = tint.lerp(Color(0.17,0.25,0.12),0.55)
        # Fine blades arch down at the tip; basal leaves widen into a
        # low rosette. Keep identical seeded blade geometry across tiers.
        var tip_height := h*(0.82 if morph==1 else (0.78 if morph==3 else 1.0))
        var tip := root+Vector3.UP*tip_height+outward*bend
        # Leaf normals lean out more toward the tip; avoid a rigid
        # identical normal along the whole blade in the night lighting.
        var n := (outward*0.62+Vector3.UP*0.78).normalized()
        var left := root-across*width*0.5
        var right := root+across*width*0.5
        if tier==0 or (tier==1 and i<2):
            var mid := root+Vector3.UP*h*(0.74 if morph==1 else (0.64 if morph==3 else 0.55))+outward*bend*(0.38 if morph==3 else 0.30)
            # Slight asymmetric fold and taper break the flat triangular silhouette.
            var fold := outward*width*0.12
            var ml := mid-across*width*(0.49 if morph==3 else 0.40)+fold
            var mr := mid+across*width*(0.42 if morph==3 else 0.29)-fold
            if tier==0 and i<2:
                var upper := root+Vector3.UP*h*(0.96 if morph==1 else (0.88 if morph==3 else 0.82))+outward*bend*0.65
                var ul := upper-across*width*(0.28 if morph==3 else 0.15)
                var ur := upper+across*width*(0.24 if morph==3 else 0.10)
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
    if morph==2 and tier<2:
        _seed_stem(st,tier,style)
    st.index()
    return st.commit()

# Simplified flowering bunchgrass: a bent stalk and tapered, staggered seed
# clusters, not a billboard or a claim of a taxonomically exact model.
static func _seed_stem(st: SurfaceTool,tier: int,style: int) -> void:
    var height: float = 0.36*float([0.75,1.0,1.38,0.82][style])
    var base := Vector3(0.012,0.0,-0.018)
    var mid := base+Vector3(0.018,height*0.57,0.008)
    var tip := base+Vector3(0.072,height,0.028)
    var side := Vector3(0.0025,0.0,-0.0025)
    var normal := Vector3(0.5,0.5,0.7).normalized()
    var stem_color := Color(0.23,0.29,0.12)
    if tier==0:
        _tri(st,base-side,mid-side*0.8,base+side,normal,stem_color,0.0,0.57,0.0)
        _tri(st,base+side,mid-side*0.8,mid+side*0.8,normal,stem_color,0.0,0.57,0.57)
        _tri(st,mid-side*0.8,tip,mid+side*0.8,normal,stem_color,0.57,1.0,0.57)
    else:
        _tri(st,base-side,tip,base+side,normal,stem_color,0.0,1.0,0.0)
    var seed_color := Color(0.36,0.32,0.19)
    var clusters := 3 if tier==0 else 2
    for i in range(clusters):
        # Each spike starts on the actual stalk, not an offset floating
        # point. Alternating asymmetric silhouettes suggest a seed panicle.
        var t := 1.0-float(i)*0.13
        var center := mid.lerp(tip,t) if tier==0 else base.lerp(tip,0.57+0.43*t)
        var spread := Vector3(0.013*(-1.0 if i%2==0 else 1.0),0.0,0.006)
        var stem_uv := 0.57+0.43*t
        _tri(st,center,center+Vector3.UP*0.018+spread,center+spread*0.75-Vector3.UP*0.006,normal,seed_color,stem_uv,minf(1.0,stem_uv+0.05),stem_uv)

## One inexpensive curled leaf with a central ridge; separate near-only batch.
static func build_litter(material: ShaderMaterial) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var base := Vector3(0.0,0.003,-0.038)
    var tip := Vector3(0.008,0.012,0.041)
    var left := Vector3(-0.024,0.004,-0.004)
    var right := Vector3(0.022,0.006,0.009)
    var ridge := Vector3(0.002,0.014,0.002)
    var tint := Color(0.27,0.185,0.092)
    st.set_uv2(Vector2.ZERO)
    _leaf_face(st,base,left,ridge,tint)
    _leaf_face(st,left,tip,ridge,tint.lightened(0.07))
    _leaf_face(st,tip,right,ridge,tint.darkened(0.08))
    _leaf_face(st,right,base,ridge,tint)
    st.index()
    return st.commit()

static func _leaf_face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
    var n := (b-a).cross(c-a).normalized()
    if n.y<0.0:
        n = -n
    _tri(st,a,b,c,n,tint,1.0,1.0,1.0)

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,tint: Color,ya: float,yb: float,yc: float) -> void:
    var points := [a,b,c]
    var heights := [ya,yb,yc]
    for i in range(3):
        var v: float = heights[i]
        # Soft longitudinal normal and pigment variation, no extra triangles.
        st.set_normal(n.lerp(Vector3.UP,v*0.18).normalized())
        st.set_color(tint.darkened((1.0-v)*0.30))
        st.set_uv(Vector2(0.5,v))
        st.add_vertex(points[i])

# One triangle stream interpolates between the full and simplified mesh.
# Surplus full-detail triangles collapse at the root at the coarse endpoint.
static func transition_mesh(fine: ArrayMesh,coarse: ArrayMesh,material: ShaderMaterial) -> ArrayMesh:
    var a := fine.surface_get_arrays(0)
    var b := coarse.surface_get_arrays(0)
    var ai: PackedInt32Array = a[Mesh.ARRAY_INDEX]
    var bi: PackedInt32Array = b[Mesh.ARRAY_INDEX]
    if bi.size()>ai.size():
        return null
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    for i in range(maxi(ai.size(),bi.size())):
        var has_a := i<ai.size()
        var has_b := i<bi.size()
        var ia := ai[i] if has_a else 0
        var ib := bi[i] if has_b else 0
        var ap: Vector3 = a[Mesh.ARRAY_VERTEX][ia] if has_a else Vector3.ZERO
        var bp: Vector3 = b[Mesh.ARRAY_VERTEX][ib] if has_b else Vector3.ZERO
        if absf(bp.x)>0.5 or absf(bp.z)>0.5:
            return null
        var an: Vector3 = a[Mesh.ARRAY_NORMAL][ia] if has_a else Vector3.UP
        var bn: Vector3 = b[Mesh.ARRAY_NORMAL][ib] if has_b else Vector3.UP
        var ac: Color = a[Mesh.ARRAY_COLOR][ia] if has_a else Color.WHITE
        var bc: Color = b[Mesh.ARRAY_COLOR][ib] if has_b else ac
        var auv: Vector2 = a[Mesh.ARRAY_TEX_UV][ia] if has_a else Vector2.ZERO
        var buv: Vector2 = b[Mesh.ARRAY_TEX_UV][ib] if has_b else Vector2.ZERO
        var auv2: Vector2 = a[Mesh.ARRAY_TEX_UV2][ia] if has_a else Vector2.ZERO
        var buv2: Vector2 = b[Mesh.ARRAY_TEX_UV2][ib] if has_b else Vector2.ZERO
        # Transition-only UV channels carry the coarse position, tint ratio,
        # blade height and both botanical types. Keep the source height in UV.y.
        # The shader decodes the normalized 22- and 23-bit fields below.
        st.set_normal(bn)
        st.set_tangent(Plane(an,1.0))
        var ratio := Vector3(bc.r/maxf(ac.r,0.001),bc.g/maxf(ac.g,0.001),bc.b/maxf(ac.b,0.001))/3.0
        var packed := clampi(roundi(ratio.x*31.0),0,31) | (clampi(roundi(ratio.y*31.0),0,31)<<5) | (clampi(roundi(ratio.z*31.0),0,31)<<10) | (clampi(roundi(buv.y*15.0),0,15)<<15) | (clampi(roundi(buv2.x*3.0),0,3)<<19) | (clampi(roundi(auv2.x*3.0),0,3)<<21)
        var packed_xz := (clampi(roundi((bp.x+0.5)*2047.0),0,2047)<<11) | clampi(roundi((bp.z+0.5)*2047.0),0,2047)
        st.set_color(ac)
        st.set_uv(Vector2(float(packed_xz)/4194303.0,auv.y))
        st.set_uv2(Vector2(float(packed)/8388607.0,bp.y))
        st.add_vertex(ap)
    st.index()
    var mesh := st.commit()
    mesh.custom_aabb = fine.get_aabb().merge(coarse.get_aabb()).grow(0.001)
    return mesh

