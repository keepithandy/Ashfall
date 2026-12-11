extends RefCounted
## Shared articulated crowns: curved leaf blades, woody twigs and stable LOD
## scaffolds. Two surfaces per crown; no solid foliage balls or alpha cards.
const LEAVES = preload("res://assets/materials/production/foliage.tres")
const PINE_WIND = preload("res://assets/materials/woodland/pine_wind.tres")
const BROADLEAF_WIND = preload("res://assets/materials/woodland/broadleaf_wind.tres")
const BARK = preload("res://assets/materials/crossroads_bark.tres")
static var crown_cache: Dictionary = {}
const TRUNK = preload("res://scripts/environment/woodland/mature_tree_geometry.gd")
const ECO = preload("res://scripts/environment/woodland/woodland_ecology.gd")
const BIRCH_BARK = preload("res://assets/materials/woodland/river_birch_bark.tres")

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color,normal: Vector3) -> void:
    for p in [a,b,c]:
        st.set_color(color)
        st.set_normal(normal)
        st.add_vertex(p)

static func _branch(st: SurfaceTool,a: Vector3,b: Vector3,r0: float,r1: float,far: bool) -> void:
    # Fine twigs are subpixel beyond the crown's 68m split. Keep structural
    # limbs and identical leaf attachment points, omit invisible cylinders.
    if far and r0<0.0175:
        return
    var dir := (b-a).normalized()
    var axis := dir.cross(Vector3.UP)
    if axis.length()<0.01:
        axis = dir.cross(Vector3.RIGHT)
    axis = axis.normalized()
    var second := dir.cross(axis).normalized()
    var sides := 4 if far else 6
    for i in range(sides):
        var t := TAU*float(i)/float(sides)
        var u := TAU*float(i+1)/float(sides)
        var n := axis*cos(t)+second*sin(t)
        var m := axis*cos(u)+second*sin(u)
        var color := Color(0.86,0.83,0.78).lerp(Color.WHITE,float(i%3)*0.25)
        _tri(st,a+n*r0,b+n*r1,a+m*r0,color,n)
        _tri(st,a+m*r0,b+n*r1,b+m*r1,color,m)

static func _leaf(st: SurfaceTool,at: Vector3,axis: Vector3,side: Vector3,length: float,width: float,tint: Color,far: bool,species: String="") -> void:
    var n := axis.cross(side).normalized()
    if n.y<0:
        n = -n
    var outline: Array[Vector2] = [Vector2(0.5,0),Vector2(0.05,0.32),Vector2(0.0,0.58),Vector2(0.18,0.81),Vector2(0.5,1),Vector2(0.82,0.81),Vector2(1,0.58),Vector2(0.95,0.32)]
    if far:
        outline = [Vector2(0.5,0),Vector2(0,0.45),Vector2(0.5,1),Vector2(1,0.45)]
        for index in [0,1,2,0,2,3]:
            var uv := outline[index]
            st.set_uv(uv)
            st.set_color(tint)
            st.set_normal(n)
            st.add_vertex(at+axis*length*uv.y+side*(uv.x-0.5)*width)
        return
    outline = ECO.leaf_outline(species,outline)
    var mid_uv := Vector2(0.5,0.48)
    for i in range(outline.size()):
        var uvs: Array[Vector2] = [outline[i],mid_uv,outline[(i+1)%outline.size()]]
        for uv in uvs:
            var fold := sin(uv.y*PI)*width*(0.17 if uv.x==0.5 else -0.05)
            st.set_uv(uv)
            st.set_color(tint.darkened(absf(uv.x-0.5)*0.10))
            st.set_normal((n+side*(uv.x-0.5)*0.36).normalized())
            st.add_vertex(at+axis*length*uv.y+side*(uv.x-0.5)*width+n*fold)

static func _spray(st: SurfaceTool,wood: SurfaceTool,random: RandomNumberGenerator,start: Vector3,end: Vector3,count: int,size: float,needle: bool,far: bool,species: String="") -> void:
    var dir := (end-start).normalized()
    var across := dir.cross(Vector3.UP)
    if across.length()<0.01:
        across = Vector3.RIGHT
    across = across.normalized()
    var normal := dir.cross(across).normalized()
    _branch(wood,start,end,0.017 if not needle else 0.009,0.003,far)
    for j in range(count):
        var t := (float(j)+0.5)/float(count)
        var around := float(j)*2.399963
        var outward := across*cos(around)+normal*sin(around)
        var leaf_axis := (dir*0.28+outward*0.92+Vector3.UP*0.14).normalized()
        var side := leaf_axis.cross(dir).normalized()
        var at := start.lerp(end,t)
        var tint := Color(0.12,0.18,0.115).lerp(Color(0.24,0.29,0.17),random.randf()) if needle else Color(0.15,0.22,0.105).lerp(Color(0.29,0.36,0.17),random.randf())
        if j%11==0:
            tint = tint.lerp(Color(0.31,0.27,0.16),0.40)
        var length := size*random.randf_range(0.72,1.18)
        # Consume the same RNG sequence in both tiers. Keep every woody limb
        # and a subset of enlarged leaves rather than changing the tree.
        if far and j%3!=0:
            continue
        if far:
            length *= 1.48
        var width := length*(0.095 if needle else 0.48)
        tint *= ECO.tint(species)
        _leaf(st,at,leaf_axis,side,length,width,tint,far,species)
        if needle and not far:
            _leaf(st,at,(leaf_axis+dir*0.30).normalized(),side,length*0.9,width,tint.darkened(0.08),true)

static func crown(kind: String,distant: bool=false,with_trunk: bool=false,variant: int=0,species: String="") -> ArrayMesh:
    var cache_key := "%s:%s:%s:%d:%s" % [kind,distant,with_trunk,variant,species]
    if crown_cache.has(cache_key):
        return crown_cache[cache_key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(PINE_WIND if kind=="pine" else (BROADLEAF_WIND if kind=="broadleaf" else LEAVES))
    var wood := SurfaceTool.new()
    wood.begin(Mesh.PRIMITIVE_TRIANGLES)
    wood.set_material((BIRCH_BARK if species=="river_birch" else TRUNK.BARK) if with_trunk else BARK)
    var random := RandomNumberGenerator.new()
    random.seed = 5718+kind.hash()+variant*197
    if kind=="pine":
        if with_trunk:
            TRUNK.append_trunk(wood,"pine",variant,distant)
        var tiers := 9
        var count := 7
        for layer in range(tiers):
            var t := float(layer)/float(tiers-1)
            var h := lerpf(2.10,7.9,t)+0.10*sin(float(layer)*1.7+float(variant))
            var extent := lerpf(2.42,0.25,pow(t,0.83))*(0.88+0.17*sin(float(layer)*1.27+float(variant)*2.1))
            # Additional silhouettes: slender young growth and older
            # open-grown pines. Both LODs use the identical branch layout.
            if variant==2:
                extent *= lerpf(0.72,0.95,t)
            elif variant==3:
                extent *= lerpf(1.18,0.83,t)
            extent *= ECO.reach(species,t)
            for i in range(count):
                var angle := float(i)*TAU/float(count)+float(layer)*1.07+random.randf_range(-0.44,0.44)
                var radial := Vector3(cos(angle),0,sin(angle))
                var across := Vector3(-radial.z,0,radial.x)
                var start := TRUNK.center_at("pine",variant,h) if with_trunk else Vector3.UP*h
                var end := start+radial*extent*random.randf_range(0.83,1.18)+Vector3.UP*random.randf_range(-0.18,0.42)
                if TRUNK.damaged_limb(variant,layer*count+i):
                    TRUNK.append_broken_limb(wood,start,end,0.065*(1.0-t*0.65),distant)
                    continue
                var elbow := start.lerp(end,0.48)-Vector3.UP*extent*0.065
                _branch(wood,start,elbow,0.061*(1.0-t*0.65),0.028*(1.0-t*0.55),distant)
                _branch(wood,elbow,end,0.028*(1.0-t*0.55),0.009,distant)
                for j in range(5):
                    var a := start.lerp(end,0.27+float(j)*0.68/4.0)
                    var sign_side := -1.0 if j%2==0 else 1.0
                    var b := a+radial*(extent*0.25+0.10)+across*sign_side*extent*0.30+Vector3.UP*random.randf_range(0.13,0.37)
                    _spray(st,wood,random,a,b,18,0.18,true,distant,species)
                _spray(st,wood,random,end-radial*0.23,end+Vector3.UP*0.24,14,0.16,true,distant,species)
    elif kind=="broadleaf":
        if with_trunk:
            TRUNK.append_trunk(wood,"broadleaf",variant,distant)
        var limbs := 24
        for i in range(limbs):
            var tier := float(i%5)/4.0
            var angle := float(i)*2.399963+random.randf_range(-0.22,0.22)
            var radial := Vector3(cos(angle),0,sin(angle))
            var tangent := Vector3(-radial.z,0,radial.x)
            var h := 2.45+tier*2.13
            var start := TRUNK.center_at("broadleaf",variant,h) if with_trunk else Vector3.UP*h
            var uneven := 0.83+0.24*sin(angle+float(variant)*1.8)
            var reach := 1.0
            if variant==2:
                reach = lerpf(0.73,0.93,tier)
            elif variant==3:
                reach = lerpf(1.22,0.88,tier)*(0.89+0.11*cos(angle*2.0))
            reach *= ECO.reach(species,tier)
            var end := radial*lerpf(2.15,0.75,tier)*random.randf_range(0.82,1.15)*uneven*reach+Vector3.UP*(3.7+tier*2.6+random.randf_range(-0.23,0.28))
            if TRUNK.damaged_limb(variant,i):
                TRUNK.append_broken_limb(wood,start,end,0.082,distant)
                continue
            var elbow := start.lerp(end,0.42)+Vector3.UP*0.12
            _branch(wood,start,elbow,0.085,0.045,distant)
            _branch(wood,elbow,end,0.045,0.014,distant)
            for j in range(6):
                var a := start.lerp(end,0.30+float(j)*0.70/5.0)
                var sign_side := -1.0 if j%2==0 else 1.0
                var b := a+radial*random.randf_range(0.20,0.46)+tangent*sign_side*random.randf_range(0.32,0.72)+Vector3.UP*random.randf_range(0.15,0.58)
                _spray(st,wood,random,a,b,28,0.245,false,distant,species)
    else:
        for i in range(14):
            var angle := float(i)*2.399963
            var radial := Vector3(cos(angle),0,sin(angle))
            var tangent := Vector3(-radial.z,0,radial.x)
            var start := radial*0.075
            var asymmetry := 0.86+0.23*sin(angle*1.3+float(variant)*1.7)
            if variant==2:
                asymmetry *= 0.78
            elif variant==3:
                asymmetry *= 1.12+0.10*cos(angle*2.0)
            var end := radial*random.randf_range(0.34,0.72)*asymmetry+Vector3.UP*random.randf_range(0.37,0.93)
            _branch(wood,start,end,0.018,0.006,distant)
            for j in range(6):
                var a := start.lerp(end,0.27+float(j)*0.72/5.0)
                var b := a+radial*0.17+tangent*(0.21 if j%2==0 else -0.21)+Vector3.UP*0.18
                _spray(st,wood,random,a,b,24,0.13,false,distant)
    st.index()
    wood.index()
    var mesh := st.commit()
    wood.commit(mesh)
    crown_cache[cache_key] = mesh
    return mesh

# Third distance tier: broad, irregular groups of leaves on real branches.
# No repeated solid cones, billboard sprites or imported models.
static func woodland_crown(kind: String,variant: int=0,species: String="") -> ArrayMesh:
    var key := "woodland:"+kind+":"+str(variant)+":"+species
    if crown_cache.has(key):
        return crown_cache[key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(PINE_WIND if kind=="pine" else (BROADLEAF_WIND if kind=="broadleaf" else LEAVES))
    var wood := SurfaceTool.new()
    wood.begin(Mesh.PRIMITIVE_TRIANGLES)
    wood.set_material(BIRCH_BARK if species=="river_birch" else TRUNK.BARK)
    var rng := RandomNumberGenerator.new()
    rng.seed = 112719+variant*137+kind.hash()
    var pine := kind=="pine"
    var height := TRUNK.height_for(kind)
    TRUNK.append_trunk(wood,kind,variant,true)
    for layer in range(7):
        var t := float(layer)/6.0
        var y := lerpf(2.1,height-0.2,t)
        var spread := lerpf(2.45,0.28,t) if pine else (0.8+1.42*sin(t*PI))
        spread *= (0.78 if variant==2 else (1.12 if variant==3 else 1.0))*ECO.reach(species,t)
        for limb in range(5):
            var angle := float(limb)*TAU/5.0+float(layer)*1.07+rng.randf_range(-0.38,0.38)
            var radial := Vector3(cos(angle),0,sin(angle))
            var across := Vector3(-radial.z,0,radial.x)
            var start := TRUNK.center_at(kind,variant,y)
            var end := start+radial*spread*rng.randf_range(0.75,1.15)+Vector3.UP*rng.randf_range(-0.15,0.35)
            if TRUNK.damaged_limb(variant,layer*5+limb):
                TRUNK.append_broken_limb(wood,start,end,0.045,true)
                continue
            _branch(wood,start,end,0.042*(1.0-t*0.55),0.008,true)
            for j in range(4):
                var at := start.lerp(end,0.24+float(j)*0.23)
                var tint := Color(0.13,0.20,0.115).lerp(Color(0.25,0.32,0.17),rng.randf())
                tint *= ECO.tint(species)
                var reach := minf(spread*0.7+0.14,0.92)*rng.randf_range(0.70,1.12)
                for side in [-1.0,1.0]:
                    var axis := (radial*0.63+across*float(side)*0.55+Vector3.UP*rng.randf_range(0.20,0.55)).normalized()
                    _leaf(st,at,axis,axis.cross(Vector3.UP).normalized(),reach,reach*(0.64 if pine else 0.86),tint,true)
                _leaf(st,at,(radial*0.45+Vector3.UP).normalized(),across,reach*0.82,reach*0.72,tint.darkened(0.10),true)
    st.index()
    wood.index()
    var mesh := st.commit()
    wood.commit(mesh)
    crown_cache[key] = mesh
    return mesh

static func dress_tree(root: Node3D,mesh: Mesh,low_mesh: Mesh=null) -> void:
    for child in root.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if visual.material_override!=null and visual.material_override.resource_path in ["res://assets/nature/foliage.tres","res://assets/nature/dry.tres"]:
            visual.hide()
    var foliage := MeshInstance3D.new()
    foliage.name = "LivingCrown"
    foliage.mesh = mesh
    foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    root.add_child(foliage)
    if low_mesh!=null:
        add_distance_tier(root,foliage,low_mesh,68.0)

static func add_distance_tier(root: Node3D,near: MeshInstance3D,low_mesh: Mesh,split: float) -> void:
    var old_end := near.visibility_range_end
    near.visibility_range_end = split
    # Complementary thresholds; no duplicate crowns at the same distance.
    var far := MeshInstance3D.new()
    far.name = str(near.name)+"Distance"
    far.mesh = low_mesh
    far.transform = near.transform
    far.visibility_range_begin = split
    far.visibility_range_end = old_end
    far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(far)

static func ground_roots(tree: Node3D,profile) -> void:
    # The root collar flares into several unequal structural roots which
    # disappear at actual grade, rather than a radial set of floating tubes.
    if tree.has_node("RootFlare"):
        return
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(preload("res://assets/materials/crossroads_bark.tres"))
    var random := RandomNumberGenerator.new()
    random.seed = 1493+str(tree.name).hash()
    for i in range(5):
        var angle := float(i)*TAU/5.0+random.randf_range(-0.24,0.24)
        var radial := Vector3(cos(angle),0,sin(angle))
        var across := Vector3(-radial.z,0,radial.x)
        var extent := random.randf_range(0.45,0.92)
        var width := random.randf_range(0.08,0.15)
        var rings: Array = []
        for j in range(5):
            var t := float(j)/4.0
            var p := radial*(0.105+extent*t)+across*sin(t*2.0)*random.randf_range(-0.045,0.045)
            var world := tree.to_global(p)
            world.y = profile.surface_height_at(world.x,world.z)
            var at := tree.to_local(world)
            var high := lerpf(0.26,0.006,pow(t,0.65))
            var half := lerpf(width,0.012,t)
            rings.append([at-across*half-Vector3.UP*0.035,at-across*half*0.62+Vector3.UP*high*0.63,at+Vector3.UP*high,at+across*half*0.62+Vector3.UP*high*0.63,at+across*half-Vector3.UP*0.035])
        for j in range(4):
            for k in range(4):
                var a: Vector3 = rings[j][k]
                var b: Vector3 = rings[j+1][k]
                var c: Vector3 = rings[j][k+1]
                var d: Vector3 = rings[j+1][k+1]
                var n := (c-a).cross(b-a).normalized()
                if n.y<0.0:
                    n = -n
                # Godot clockwise front faces. Match winding to normal.
                if (b-a).cross(c-a).dot(n)>0:
                    _tri(st,a,c,b,Color.WHITE,n)
                    _tri(st,b,c,d,Color.WHITE,n)
                else:
                    _tri(st,a,b,c,Color.WHITE,n)
                    _tri(st,b,d,c,Color.WHITE,n)
    var visual := MeshInstance3D.new()
    visual.name = "RootFlare"
    visual.mesh = st.commit()
    visual.visibility_range_end = 42.0
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    tree.add_child(visual)

## Replace the visual tree only; the existing StaticBody and collision
## shape remain exactly as authored. Dead snags do not enter the canopy mask.
static func dress_mature_tree(root: Node3D,kind: String,variant: int,distant_only: bool=false) -> void:
    root.set_meta("woodland_species",kind)
    var species := ECO.species_for(kind,Vector2(root.position.x,root.position.z),variant)
    root.set_meta("woodland_taxon",species)
    for child in root.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        visual.hide()
    if kind=="dead":
        var snag := MeshInstance3D.new()
        snag.name = "StandingDeadwood"
        snag.mesh = TRUNK.snag(variant,distant_only)
        root.add_child(snag)
        if not distant_only:
            add_distance_tier(root,snag,TRUNK.snag(variant,true),68.0)
        return
    var foliage := MeshInstance3D.new()
    foliage.name = "LivingCrown"
    foliage.mesh = crown(kind,distant_only,true,variant,species)
    root.add_child(foliage)
    if not distant_only:
        add_distance_tier(root,foliage,crown(kind,true,true,variant,species),68.0)

# A continuous coarse field makes neighboring trees share age tendencies;
# local identity introduces mixed-age stands rather than stripes or rows.
static func stand_variant(at: Vector2,identity: int) -> int:
    var field := sin(at.x*0.037+sin(at.y*0.021)*1.7)*cos(at.y*0.029-at.x*0.014)
    var roll := posmod(identity*37+floori(at.x*3.0)*19+floori(at.y*3.0)*11,100)
    if roll<12 or (field>0.43 and roll<45):
        return 2
    if roll>86 or (field< -0.35 and roll>60):
        return 3
    return posmod(roll,2)
