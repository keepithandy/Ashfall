extends RefCounted
## Level-local architectural quality pass. Measurements come from actual
## roof meshes and wall boxes; preserve all house, ramp and furniture collision.
const ROOF = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const RUST = preload("res://assets/materials/shared/rust.tres")
const AGE = preload("res://assets/shaders/crossroads_wall_age.gdshader")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
var timber: StandardMaterial3D
var metal: StandardMaterial3D
var stain: ShaderMaterial
var roof_variants: Dictionary = {}
var _drip_sources: Array[Dictionary] = []
var _drip_faces := 0
var mesh_cache: Dictionary = {}

func _init() -> void:
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.58,0.54,0.46)
    timber.ao_light_affect = 0.12
    metal = RUST.duplicate() as StandardMaterial3D
    metal.albedo_color = Color(0.60,0.62,0.60)
    metal.roughness = 0.91
    stain = ShaderMaterial.new()
    stain.shader = AGE

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> void:
    var key := str(size)
    if not mesh_cache.has(key):
        var box := BoxMesh.new()
        box.size = size
        mesh_cache[key] = box
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = mesh_cache[key] as Mesh
    visual.material_override = mat
    visual.position = at
    visual.visibility_range_end = 85.0 if size.length()>0.5 else 35.0
    if size.length()<0.15:
        visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(visual)

func _pipe(parent: Node3D,a: Vector3,b: Vector3) -> void:
    var cylinder := CylinderMesh.new()
    cylinder.height = a.distance_to(b)
    cylinder.top_radius = 0.043
    cylinder.bottom_radius = 0.043
    cylinder.radial_segments = 10
    var visual := MeshInstance3D.new()
    visual.name = "RainwaterPipe"
    visual.mesh = cylinder
    visual.material_override = metal
    visual.position = (a+b)*0.5
    visual.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
    visual.visibility_range_end = 85.0
    parent.add_child(visual)

func _gutter(parent: Node3D,side: float,edge: Vector3,wall_x: float,wall_z: float,half_length: float) -> void:
    var center := Vector3(edge.x+side*0.07,edge.y-0.095,0)
    _box(parent,"EaveFascia",Vector3(edge.x,edge.y-0.075,0),Vector3(0.095,0.17,half_length*2.0),timber)
    var channel := MeshInstance3D.new()
    channel.name = "OpenRainwaterChannel"
    channel.mesh = GEOMETRY.rainwater_channel(half_length*2.0)
    channel.material_override = metal
    channel.position = center+Vector3.UP*0.035
    channel.visibility_range_end = 85.0
    parent.add_child(channel)
    var count := maxi(2,ceili(half_length*2.0/1.65))
    for i in range(count):
        var z := lerpf(-half_length+0.28,half_length-0.28,float(i)/float(count-1))
        _box(parent,"GutterBracket",center+Vector3(0,-0.075,z),Vector3(0.19,0.036,0.06),metal)
    var drain_z := -wall_z+0.24
    var lower := Vector3(side*(wall_x+0.12),0.32,drain_z)
    var upper := Vector3(lower.x,edge.y-0.30,drain_z)
    _pipe(parent,lower,upper)
    _pipe(parent,upper,Vector3(center.x,edge.y-0.14,drain_z))
    _pipe(parent,lower,lower+Vector3(side*0.18,-0.10,0))

func _roof_material(home: Node3D) -> StandardMaterial3D:
    var key := posmod(str(home.name).hash(),4)
    if not roof_variants.has(key):
        var material := ROOF.duplicate() as StandardMaterial3D
        var tints := [Color(0.82,0.82,0.77),Color(0.72,0.73,0.69),Color(0.81,0.75,0.68),Color(0.76,0.79,0.76)]
        material.albedo_color = tints[key]
        roof_variants[key] = material
    return roof_variants[key] as StandardMaterial3D

func _roof_finish(home: Node3D,root: Node3D,kind: String,dimensions: Vector2) -> int:
    if str(home.name)=="SouthWhiteYard":
        # Benchmark already owns dimensioned drainage, roof and window repairs.
        return 0
    var roof_material := _roof_material(home)
    if kind in ["blue_sill","lane_brick"]:
        for label in ["CorrugatedPitchedRoof","SmallPorchRoof","LeanToRoof"]:
            for child in home.find_children(label,"MeshInstance3D",true,false):
                (child as MeshInstance3D).material_override = roof_material
        var mount := Node3D.new()
        mount.name = "RoofDrainage"
        root.add_child(mount)
        var width := dimensions.x
        var depth := dimensions.y
        if kind=="blue_sill":
            mount.rotation.y = PI*0.5
            width = dimensions.y
            depth = dimensions.x
        for side in [-1.0,1.0]:
            var s := float(side)
            _gutter(mount,s,Vector3(s*(width*0.5+0.58),3.23,0),width*0.5,depth*0.5,depth*0.5+0.58)
        return 2
    var half_x := 2.45 if kind=="white" else (3.2 if kind=="green" else 2.2)
    var count := 0
    for child in home.get_children():
        var part := child as Node3D
        if part==null or absf(absf(part.position.x)-half_x)>0.025 or absf(part.position.y-4.0)>0.025:
            continue
        var visual := part.get_node_or_null("Surface") as MeshInstance3D
        if visual==null or not visual.mesh is BoxMesh:
            continue
        var roof_box := visual.mesh as BoxMesh
        var s := signf(part.position.x)
        part.rotation.z = -s*atan2(0.80,half_x)
        visual.material_override = roof_material
        var local_edge := part.transform*Vector3(s*roof_box.size.x*0.5,-roof_box.size.y*0.5,0)
        _gutter(root,s,local_edge,dimensions.x*0.5,dimensions.y*0.5,roof_box.size.z*0.5)
        count += 1
    if count==2:
        var old := home.get_node_or_null("ArchitecturalWeathering") as Node3D
        if old!=null:
            old.hide()
        var ridge := home.get_node_or_null("RidgeCap/Surface") as MeshInstance3D
        if ridge!=null:
            ridge.material_override = roof_material
        var canopy := home.get_node_or_null("PorchCanopy/Surface") as MeshInstance3D
        if canopy!=null:
            canopy.material_override = roof_material
    return count

# Pick a real sill corner projected onto a fitted wall face. The mask is
# encoded per face, not a floating decal or shader loop over every window.
static func runoff_mask(center: Vector3, half_across: Vector3, half_up: Vector3, normal: Vector3, sources: Array[Dictionary]) -> Vector3:
    var span := half_across.length()
    if span < 0.01:
        return Vector3.ZERO
    var tangent := half_across.normalized()
    var best := INF
    var result := Vector3.ZERO
    for source in sources:
        var at: Vector3 = source["at"]
        var facing: Vector3 = source["normal"]
        if normal.dot(facing) < 0.7:
            continue
        var delta := at-center
        if absf(delta.dot(normal)) > 0.55:
            continue
        var x := delta.dot(tangent)
        if absf(x) > span+0.12:
            continue
        if at.y < center.y-half_up.length()+0.05 or at.y > center.y+half_up.length()+0.95:
            continue
        var score := absf(x)+absf(delta.dot(normal))
        if score < best:
            best = score
            result = Vector3(clampf(0.5+x/(2.0*span),0.0,1.0),at.y,clampf(0.12/(2.0*span),0.012,0.48))
    return result

func _collect_sills(home: Node3D,root: Node3D) -> void:
    _drip_sources.clear()
    for child in home.find_children("*","Node3D",true,false):
        var window := child as Node3D
        if window==null or root.is_ancestor_of(window):
            continue
        var original := window.has_node("WindowJamb") and window.has_node("FrameRail")
        var modular := window.has_node("PaintedSill") and window.has_node("OldGlazing")
        if not original and not modular:
            continue
        var relative := home.global_transform.affine_inverse()*window.global_transform
        var y := -0.80 if original else 0.935
        var half := 0.67 if original else 0.74
        for side in [-1.0,1.0]:
            var at := relative*Vector3(float(side)*half,y,0.0)
            _drip_sources.append({"at":at,"normal":relative.basis.z.normalized()})

func _face(st: SurfaceTool,relative: Transform3D,center: Vector3,across: Vector3,up: Vector3,normal: Vector3) -> void:
    var points: Array[Vector3] = [center-across-up,center+across-up,center-across+up,center+across+up]
    var uvs: Array[Vector2] = [Vector2.ZERO,Vector2.RIGHT,Vector2(0,1),Vector2.ONE]
    var n := (relative.basis*normal).normalized()
    var mask := runoff_mask(relative*center,relative.basis*across,relative.basis*up,n,_drip_sources)
    if mask.z>0.0:
        _drip_faces += 1
    for index in [0,1,2,1,3,2]:
        st.set_normal(n)
        st.set_uv(uvs[index])
        st.set_uv2(Vector2(mask.x,mask.y))
        st.set_color(Color(mask.z,0,0,1))
        st.add_vertex(relative*points[index])

func _wall_age(home: Node3D,root: Node3D) -> int:
    # Batch both faces of actual wall boxes. Openings stay open; no arbitrary
    # floating decal rectangles across window/door holes. One draw per house.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    _collect_sills(home,root)
    _drip_faces = 0
    var surface := stain.duplicate() as ShaderMaterial
    var exposure := 0.55+float(posmod(str(home.name).hash(),5))*0.10
    surface.set_shader_parameter("exposure",exposure)
    st.set_material(surface)
    root.set_meta("er03_wall_exposure",exposure)
    var faces := 0
    var built := home.get_node_or_null("BuiltHouse")
    if built!=null:
        # Imported modular GLB visuals have ArrayMesh, not BoxMesh. Their
        # authored wall colliders provide the exact face extents instead.
        for child in built.find_children("*","CollisionShape3D",true,false):
            var hit := child as CollisionShape3D
            if hit==null or not hit.shape is BoxShape3D:
                continue
            var body := hit.get_parent() as CollisionObject3D
            if hit.disabled or body==null or body.collision_layer==0 or body is AnimatableBody3D:
                continue
            var size := (hit.shape as BoxShape3D).size
            if size.y<0.45 or minf(size.x,size.z)>0.55 or maxf(size.x,size.z)<0.55:
                continue
            var relative := home.global_transform.affine_inverse()*hit.global_transform
            if absf(relative.basis.y.normalized().dot(Vector3.UP))<0.97:
                continue
            var up := Vector3.UP*(size.y*0.5-0.009)
            var across := Vector3.RIGHT*(size.x*0.5-0.009) if size.z<size.x else Vector3.BACK*(size.z*0.5-0.009)
            var axis := Vector3.BACK if size.z<size.x else Vector3.RIGHT
            var extent := minf(size.x,size.z)*0.5+0.008
            for side in [-1.0,1.0]:
                _face(st,relative,axis*extent*float(side),across,up,axis*float(side))
                faces += 1
    for child in home.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if visual==null or not visual.is_visible_in_tree() or not visual.mesh is BoxMesh:
            continue
        if root.is_ancestor_of(visual) or home.get_node("InteriorFinish").is_ancestor_of(visual) or (built!=null and built.is_ancestor_of(visual)):
            continue
        var mat := visual.get_active_material(0) as StandardMaterial3D
        if mat==null or mat.albedo_texture==null:
            continue
        var path := mat.albedo_texture.resource_path
        if not ("grey_plaster/" in path or "rough_plaster_brick_02/" in path):
            continue
        var size := (visual.mesh as BoxMesh).size
        if size.y<0.45 or minf(size.x,size.z)>0.55 or maxf(size.x,size.z)<0.55:
            continue
        var relative := home.global_transform.affine_inverse()*visual.global_transform
        if absf(relative.basis.y.normalized().dot(Vector3.UP))<0.97:
            continue
        var up := Vector3.UP*(size.y*0.5-0.009)
        var across := Vector3.RIGHT*(size.x*0.5-0.009) if size.z<size.x else Vector3.BACK*(size.z*0.5-0.009)
        var axis := Vector3.BACK if size.z<size.x else Vector3.RIGHT
        var extent := minf(size.x,size.z)*0.5+0.006
        for side in [-1.0,1.0]:
            _face(st,relative,axis*extent*float(side),across,up,axis*float(side))
            faces += 1
    if faces>0:
        var overlay := MeshInstance3D.new()
        overlay.name = "PlasterDampAndFlaking"
        overlay.mesh = st.commit()
        overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        overlay.visibility_range_end = 45.0
        root.add_child(overlay)
    root.set_meta("er03_sill_sources",_drip_sources.size())
    root.set_meta("er03_runoff_faces",_drip_faces)
    return faces

func _window_finish(home: Node3D,root: Node3D) -> int:
    if str(home.name)=="SouthWhiteYard":
        return 0
    var count := 0
    for child in home.find_children("*","Node3D",true,false):
        var window := child as Node3D
        if window==null or root.is_ancestor_of(window):
            continue
        var original := window.has_node("WindowJamb") and window.has_node("FrameRail")
        var modular := window.has_node("PaintedSill") and window.has_node("OldGlazing")
        if not original and not modular:
            continue
        var mount := Node3D.new()
        mount.name = "WindowWeathering"
        root.add_child(mount)
        mount.transform = home.global_transform.affine_inverse()*window.global_transform
        var center_y := 0.0 if original else 1.53
        var width := 1.68 if original else 1.85
        var offset := 0.22 if original else 0.135
        # Slim head flashing and narrow casing, fitted to the actual window
        # mount. Do not seal any broken pane or alter the opening's collision.
        _box(mount,"HeadDripFlashing",Vector3(0,center_y+0.76 if original else 2.16,offset),Vector3(width,0.035,0.11),metal)
        for side in [-1.0,1.0]:
            var s := float(side)
            var x := s*(width*0.5-0.045)
            _box(mount,"WeatheredCasing",Vector3(x,center_y,offset),Vector3(0.065,1.50 if original else 1.22,0.04),timber)
            for y in [-0.48,0.48]:
                _box(mount,"CasingFastener",Vector3(x,center_y+float(y),offset+0.024),Vector3(0.012,0.012,0.006),metal)
        var sill_y := -0.80 if original else 0.935
        var sill_z := 0.35 if original else 0.19
        _box(mount,"SillDripEdge",Vector3(0,sill_y,sill_z),Vector3(width,0.035,0.05),metal)
        count += 1
    return count

func finish(home: Node3D,kind: String,dimensions: Vector2) -> Dictionary:
    var root := Node3D.new()
    root.name = "RealismFinish"
    home.add_child(root)
    var roof_count := _roof_finish(home,root,kind,dimensions)
    var wall_faces := _wall_age(home,root)
    var windows := _window_finish(home,root)
    root.set_meta("drainage_runs",roof_count)
    root.set_meta("aged_wall_faces",wall_faces)
    root.set_meta("window_repairs",windows)
    return {"drainage_runs":roof_count,"aged_wall_faces":wall_faces,"window_repairs":windows}
