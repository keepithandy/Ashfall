@tool
extends RefCounted
## Short garden-scale fieldstone walls. No relocation of homes or gates.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const GEO = preload("res://scripts/architecture/production_geometry.gd")
const STONE = preload("res://assets/extra_dressing/stone_surface.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const GRASS = preload("res://scripts/environment/ashfall_grass_library.gd")
const GRAVEL = preload("res://scripts/terrain/crossroads_gravel.gd")
const DRAIN_MATERIAL = preload("res://assets/shaders/residential_drainage.gdshader")

static func _pose(at: Vector3,along: Vector3,size: Vector3) -> Transform3D:
    var across := Vector3.UP.cross(along).normalized()
    return Transform3D(Basis(across*size.x,Vector3.UP*size.y,along*size.z),at)

static func _batch(parent: Node3D,label: String,mesh: Mesh,mat: Material,poses: Array[Transform3D],tint: bool=false) -> void:
    if poses.is_empty():
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = tint
    mm.mesh = mesh
    mm.instance_count = poses.size()
    for i in range(poses.size()):
        mm.set_instance_transform(i,poses[i])
        if tint:
            var v := 0.78+0.22*absf(sin(float(i)*1.731+poses[i].origin.z))
            mm.set_instance_color(i,Color(v,v*0.98,v*0.94))
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = mm
    node.material_override = mat
    node.visibility_range_end = 125.0
    parent.add_child(node)

static func build(plot: Node3D,land,index: int) -> void:
    if plot.has_node("GardenTerrace"):
        return
    var root := Node3D.new()
    root.name = "GardenTerrace"
    plot.add_child(root)
    var site: Dictionary = PROFILE.HOMES[index]
    var path: PackedVector2Array = land.terrace_wall_path(index)
    var random := RandomNumberGenerator.new()
    random.seed = 760311+index*137
    var stones: Array[Transform3D] = []
    var backing: Array[Transform3D] = []
    var retained := 0
    var edging := 0
    var skipped := 0
    for i in range(path.size()-1):
        var a := path[i]
        var b := path[i+1]
        var center := (a+b)*0.5
        var tangent := (b-a).normalized()
        var normal := Vector2(tangent.y,-tangent.x)
        var along := Vector3(tangent.x,0,tangent.y)
        var low := INF
        var high := -INF
        var cross_grade := 0.0
        # Sample both sides of the actual terrain triangle mesh at
        # both ends and midpoint. Reject steep segments rather than
        # create unsupported tall walls or bury them in the slope.
        for sample in [a,center,b]:
            var station: Vector2 = sample
            var left := station-normal*0.55
            var right := station+normal*0.55
            var lh: float = land.surface_height_at(left.x,left.y)
            var rh: float = land.surface_height_at(right.x,right.y)
            low = minf(low,minf(lh,rh))
            high = maxf(high,maxf(lh,rh))
            cross_grade = maxf(cross_grade,absf(lh-rh))
        if high-low>0.52 or land.is_thoroughfare(center.x,center.y,1.0):
            skipped += 1
            continue
        var retaining := cross_grade>=0.14
        var top := high+(0.09 if retaining else 0.13)
        var bottom := low-0.10
        var height := top-bottom
        var span := a.distance_to(b)+0.025
        var world := Vector3(center.x,(top+bottom)*0.5,center.y)
        # Mortar/backing closes seams behind the individual rounded stones.
        backing.append(_pose(world,along,Vector3(0.35,height-0.04,span)))
        var courses := maxi(1,ceili((height-0.075)/0.19))
        var course_height := (height-0.075)/float(courses)
        for row in range(courses):
            # Stagger joints and vary each stone length slightly; no
            # repeated uniform brick pattern. The backing fills the joints.
            var cursor := -span*0.5
            var first := true
            while cursor<span*0.5-0.01:
                var wanted := random.randf_range(0.24,0.43)
                if first and row%2==1:
                    wanted *= 0.56
                var length := minf(wanted,span*0.5-cursor)
                if span*0.5-cursor-length<0.10:
                    length = span*0.5-cursor
                var y := bottom+(float(row)+0.5)*course_height
                var offset := cursor+length*0.5
                stones.append(_pose(Vector3(center.x,y,center.y)+along*offset,along,Vector3(random.randf_range(0.39,0.45),maxf(0.05,course_height-0.012),maxf(0.05,length-0.012))))
                cursor += length
                first = false
        stones.append(_pose(Vector3(center.x,top-0.039,center.y),along,Vector3(0.47,0.078,span-0.009)))
        var body := StaticBody3D.new()
        body.name = "RetainingSection%02d" % i if retaining else "GardenEdging%02d" % i
        body.collision_layer = 1
        body.collision_mask = 0
        body.transform = Transform3D(Basis(Vector3.UP.cross(along).normalized(),Vector3.UP,along),world)
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.47,height,span)
        var collider := CollisionShape3D.new()
        collider.shape = shape
        body.add_child(collider)
        body.set_meta("wall_top",top)
        body.set_meta("cross_grade",cross_grade)
        body.set_meta("retaining",retaining)
        root.add_child(body)
        if retaining:
            retained += 1
        else:
            edging += 1
    var mortar := CONCRETE.duplicate() as StandardMaterial3D
    mortar.albedo_color = Color(0.36,0.34,0.30)
    _batch(root,"BuriedBacking",GEO.bevelled_box(Vector3.ONE,0.035),mortar,backing)
    _batch(root,"WeatheredFieldstone",GEO.bevelled_box(Vector3.ONE,0.13),STONE,stones,true)
    # Broken meadow tufts at the outside shoulder, including a narrow
    # skirt beyond the fence. No shrubs/solid obstacles or gate blockage.
    var growth: Array[Transform3D] = []
    var side := float(site["side"])
    var x := float(site["x"])
    var z := float(site["z"])
    var rear := 18.0+float(index%4)*0.8
    var attempts := 105 if index==3 else (48 if index in [2,4,9] else 80)
    for j in range(attempts):
        var at := Vector2(x+side*random.randf_range(16.3,rear+2.0),z+random.randf_range(-10.7,-3.4))
        if land.terrace_wall_reserved(at,0.38) or land.terrace_access_reserved(at,0.45) or land.garden_swale_reserved(at,0.25) or land.is_thoroughfare(at.x,at.y,0.65):
            continue
        if sin(at.x*1.38+at.y*0.89)+cos(at.y*0.59)<-0.20:
            continue
        var factor := random.randf_range(0.45,0.85)
        var y: float = land.surface_height_at(at.x,at.y)
        growth.append(Transform3D(Basis(Vector3.UP,random.randf_range(-PI,PI)).scaled(Vector3(factor,random.randf_range(0.48,0.85),factor)),Vector3(at.x,y-0.015,at.y)))
    var grass_mesh: Mesh = GRASS.build(1)
    _batch(root,"MeadowTransition",grass_mesh,null,growth)
    _garden_access(root,land,index)
    _garden_drainage(root,land,index)
    root.set_meta("garden_character",site["garden"])
    root.set_meta("retaining_sections",retained)
    root.set_meta("edging_sections",edging)
    root.set_meta("skipped_sections",skipped)
    root.set_meta("stone_count",stones.size())
    root.set_meta("meadow_clumps",growth.size())
    print("MP01_3_GARDEN: ",site["name"]," retaining=",retained," edging=",edging," skipped=",skipped," stones=",stones.size()," meadow=",growth.size())

# The original physical terrain remains the walk surface under the grit.
# Only short, bounded stone treads introduce collision, and only on a
# measured local grade. Do not put a stair where the garden is flat.
static func _garden_access(parent: Node3D,land,index: int) -> void:
    var access := Node3D.new()
    access.name = "GardenAccess"
    parent.add_child(access)
    var path: Array[Vector2] = land.terrace_access_path(index)
    var points: Array[Vector2] = [path[0]]
    for i in range(path.size()-1):
        var count := maxi(1,ceili(path[i].distance_to(path[i+1])/0.24))
        for j in range(1,count+1):
            points.append(path[i].lerp(path[i+1],float(j)/float(count)))
    var cumulative := PackedFloat32Array()
    cumulative.resize(points.size())
    for i in range(1,points.size()):
        cumulative[i] = cumulative[i-1]+points[i].distance_to(points[i-1])
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(GRAVEL.material_for(GRAVEL.Surface.YARD_WALK))
    const BANDS := 4
    for i in range(points.size()):
        var direction := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
        var across := Vector2(-direction.y,direction.x)
        var station := minf(cumulative[i],cumulative[-1]-cumulative[i])
        var half: float = land.garden_character(index).z+0.055*sin(cumulative[i]*2.3+index)
        for j in range(BANDS+1):
            var f := float(j)/float(BANDS)*2.0-1.0
            var at := points[i]+across*half*f
            st.set_uv(at/3.0)
            st.set_uv2(Vector2(f,station))
            st.add_vertex(Vector3(at.x,land.surface_height_at(at.x,at.y)+0.035,at.y))
    var stride := BANDS+1
    for i in range(points.size()-1):
        for j in range(BANDS):
            var a := i*stride+j
            var b := a+stride
            for v in [a,b,a+1,a+1,b,b+1]:
                st.add_index(v)
    st.generate_normals()
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = "PackedGardenGrit"
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    access.add_child(mesh)
    var treads: Array[Transform3D] = []
    var measured_max_grade := 0.0
    var last_tread := -INF
    for i in range(1,points.size()-1):
        var station := cumulative[i]
        if station<1.35 or cumulative[-1]-station<0.7:
            continue
        var at := points[i]
        var along2 := (points[i+1]-points[i-1]).normalized()
        var across2 := Vector2(-along2.y,along2.x)
        var before := at-along2*0.28
        var after := at+along2*0.28
        var rise := absf(land.surface_height_at(after.x,after.y)-land.surface_height_at(before.x,before.y))
        measured_max_grade = maxf(measured_max_grade,rise/0.56)
        if rise<0.065 or station-last_tread<0.64 or land.terrace_wall_reserved(at,0.85):
            continue
        var low := INF
        var high := -INF
        # Sample a 3x3 grid over the tread footprint. Keep all lips below
        # the controller's 0.29 m step limit, with conservative reserve.
        for u in [-0.23,0.0,0.23]:
            for v in [-0.42,0.0,0.42]:
                var q := at+along2*float(u)+across2*float(v)
                var ground: float = land.surface_height_at(q.x,q.y)
                low = minf(low,ground)
                high = maxf(high,ground)
        if high-low>0.14:
            continue
        var top := high+0.045
        var bottom := low-0.055
        var height := top-bottom
        var position := Vector3(at.x,(top+bottom)*0.5,at.y)
        var along := Vector3(along2.x,0,along2.y)
        var size := Vector3(0.84,height,0.46)
        treads.append(_pose(position,along,size))
        var body := StaticBody3D.new()
        body.name = "StoneTread%02d" % treads.size()
        body.collision_layer = 1
        body.collision_mask = 0
        body.transform = Transform3D(Basis(Vector3.UP.cross(along).normalized(),Vector3.UP,along),position)
        var box := BoxShape3D.new()
        box.size = size
        var collision := CollisionShape3D.new()
        collision.shape = box
        body.add_child(collision)
        body.set_meta("tread_top",top)
        body.set_meta("max_sampled_lip",top-low)
        access.add_child(body)
        last_tread = station
    _batch(access,"WeatheredStoneTreads",GEO.bevelled_box(Vector3.ONE,0.065),STONE,treads,true)
    access.set_meta("path_length_m",cumulative[-1])
    access.set_meta("max_sampled_grade",measured_max_grade)
    access.set_meta("stone_treads",treads.size())
    print("MP01_3_1_ACCESS: ",PROFILE.HOMES[index]["name"]," length=",cumulative[-1]," grade=",measured_max_grade," treads=",treads.size())

# Dress the existing shallow grade depression, without altering collision.
static func _garden_drainage(parent: Node3D,land,index: int) -> void:
    var points: Array[Vector2] = land.garden_swale_path(index)
    var site: Dictionary = PROFILE.HOMES[index]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var mat := ShaderMaterial.new()
    mat.shader = DRAIN_MATERIAL
    mat.set_shader_parameter("dampness",0.75 if site["garden"]=="well" else 0.40)
    st.set_material(mat)
    var count := 0
    var low := INF
    var high := -INF
    for i in range(points.size()-1):
        var a := points[i]
        var b := points[i+1]
        var direction := (b-a).normalized()
        var normal := Vector2(-direction.y,direction.x)
        var n := maxi(1,ceili(a.distance_to(b)/0.16))
        for j in range(n):
            var start := a.lerp(b,float(j)/float(n))
            var finish := a.lerp(b,float(j+1)/float(n))
            var at := (start+finish)*0.5
            if land.terrace_wall_reserved(at,0.32) or land.terrace_access_reserved(at,0.45) or land.is_thoroughfare(at.x,at.y,0.65):
                continue
            var width := 0.23+0.045*sin(at.y*2.1+float(index))
            var corners := [start-normal*width,start+normal*width,finish-normal*width,finish+normal*width]
            # A center-only test can leave the visible strip across a path
            # edge. Reject the whole segment if any corner is protected.
            var clear := true
            for corner in corners:
                var q: Vector2 = corner
                if land.terrace_wall_reserved(q,0.18) or land.terrace_access_reserved(q,0.25) or land.is_thoroughfare(q.x,q.y,0.45):
                    clear = false
                    break
            if not clear:
                continue
            for k in [0,2,1,1,2,3]:
                var q: Vector2 = corners[k]
                var y: float = land.surface_height_at(q.x,q.y)
                low = minf(low,y)
                high = maxf(high,y)
                st.set_uv(q)
                st.set_uv2(Vector2(-1.0 if k%2==0 else 1.0,float(j)/float(n)))
                st.add_vertex(Vector3(q.x,y+0.027,q.y))
            count += 1
    if count>0:
        st.generate_normals()
        var mesh := MeshInstance3D.new()
        mesh.name = "ShallowInfiltrationSwale"
        mesh.mesh = st.commit()
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(mesh)
    parent.set_meta("swale_segments",count)
    parent.set_meta("swale_sampled_relief",high-low if count>0 else 0.0)
