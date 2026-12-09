extends RefCounted
## Render-only refit of measured existing shells. Never adds/moves collision,
## fills an opening, changes an interaction ID or merges an operable drawer.
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const PLASTER = preload("res://assets/materials/architecture/plaster.tres")
const SKIM = preload("res://assets/materials/architecture/skim_plaster.tres")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const PAINT = preload("res://assets/materials/architecture/painted_timber.tres")
const SHEET = preload("res://assets/materials/architecture/painted_sheet.tres")
const OLD_SHEET = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
var batches: Dictionary = {}
var home: Node3D
var output: Node3D
var size: Vector2
var kind: String
var inside: ShaderMaterial
var outside: ShaderMaterial
var roof_material: Material
var old_roof := false
var wall_faces := 0
var direct_plaster_surfaces := 0
var finish_only_batches := 0
var roof_planes := 0
var bevelled_parts := 0
var saved_draws := 0
var wood_materials: Dictionary = {}
var ridge_height := -INF
var ridge_min := INF
var ridge_max := -INF

func _tool(material: Material) -> SurfaceTool:
    var id := material.get_instance_id()
    if not batches.has(id):
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(material)
        batches[id] = st
    return batches[id] as SurfaceTool

func _quad(st: SurfaceTool,points: Array[Vector3],normal: Vector3,scale_uv: float=0.5) -> void:
    var indices := [0,1,2,1,3,2]
    if (points[1]-points[0]).cross(points[2]-points[0]).dot(normal)>0.0:
        indices = [0,2,1,1,2,3]
    var u := (points[1]-points[0]).normalized()
    var v := (points[2]-points[0]).normalized()
    for i in indices:
        var p := points[i]
        st.set_normal(normal)
        st.set_uv(Vector2(p.dot(u),p.dot(v))*scale_uv)
        st.add_vertex(p)

func _outside(point: Vector3,normal: Vector3) -> bool:
    return (absf(normal.x)>0.7 and absf(point.x)>size.x*0.5-0.44 and point.x*normal.x>0.0) or (absf(normal.z)>0.7 and absf(point.z)>size.y*0.5-0.44 and point.z*normal.z>0.0)

func _wall_box(transform: Transform3D,dimensions: Vector3,exterior_only: bool=false) -> void:
    if dimensions.y<0.45 or minf(dimensions.x,dimensions.z)>0.55 or maxf(dimensions.x,dimensions.z)<0.55:
        return
    if absf(transform.basis.y.normalized().dot(Vector3.UP))<0.98:
        return
    var axis := Vector3.BACK if dimensions.z<dimensions.x else Vector3.RIGHT
    var across := Vector3.RIGHT*(dimensions.x*0.5-0.004) if dimensions.z<dimensions.x else Vector3.BACK*(dimensions.z*0.5-0.004)
    var up := Vector3.UP*(dimensions.y*0.5-0.004)
    var extent := minf(dimensions.x,dimensions.z)*0.5+0.014
    for side in [-1.0,1.0]:
        var center := axis*extent*float(side)
        var p := transform*center
        var normal := (transform.basis*axis*float(side)).normalized()
        var external := _outside(p,normal)
        # Retain exposed brick outside the two brick houses. Their room faces
        # receive the same appropriate interior skim as the other residences.
        if (external and kind=="lane_brick") or (exterior_only and not external):
            continue
        var corners: Array[Vector3] = []
        for point in [center-across-up,center+across-up,center-across+up,center+across+up]:
            corners.append(transform*point)
        _quad(_tool(outside if external else inside),corners,normal)
        wall_faces += 1

func _walls() -> void:
    var built := home.get_node_or_null("BuiltHouse")
    if built!=null:
        for child in built.find_children("*","CollisionShape3D",true,false):
            var hit := child as CollisionShape3D
            # An authored propped-open decorative leaf is not masonry.
            # Never bake a moving/disabled door collider into static plaster.
            var body := hit.get_parent() as CollisionObject3D
            if hit.disabled or body==null or body.collision_layer==0 or body is AnimatableBody3D:
                continue
            if hit.shape is BoxShape3D:
                # Blue Sill already has a complete textured structural mesh.
                # Brick needs the separate interior finish to retain its exterior.
                _wall_box(home.global_transform.affine_inverse()*hit.global_transform,(hit.shape as BoxShape3D).size,kind!="lane_brick")
    for child in home.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if visual==null or not visual.is_visible_in_tree() or output.is_ancestor_of(visual):
            continue
        var material := visual.get_active_material(0) as StandardMaterial3D
        if material==null or material.albedo_texture==null:
            continue
        var path := material.albedo_texture.resource_path
        if not ("grey_plaster/" in path or "rough_plaster_brick_02/" in path):
            continue
        var in_built := built!=null and built.is_ancestor_of(visual)
        var transform := home.global_transform.affine_inverse()*visual.global_transform
        if visual.mesh is BoxMesh and not in_built:
            var dimensions := (visual.mesh as BoxMesh).size
            # Keep interior walls and ceilings as a single opaque surface.
            # The SKIM material already carries the complete photographic PBR set.
            # Only weathered exterior faces need the fitted shader layer.
            _wall_box(transform,dimensions,true)
        var label := str(visual.name).to_lower()
        var partition := in_built and visual.mesh is BoxMesh and absf(transform.origin.x)<size.x*0.5-0.44 and absf(transform.origin.z)<size.y*0.5-0.44
        if kind!="lane_brick" or partition or (in_built and ("concrete" in label or "foundation" in label)):
            visual.material_override = SKIM
            direct_plaster_surfaces += 1
    var prior := home.get_node_or_null("RealismFinish/PlasterDampAndFlaking") as GeometryInstance3D
    if prior!=null:
        # The new opaque finish includes grade-localized wear itself.
        prior.hide()

func _wave(x: float) -> float:
    if old_roof:
        return 0.008*(0.5+0.5*sin(x*TAU/0.076))
    var phase := fposmod(x/(3.0/7.0),1.0)
    var distance := absf(phase-0.12)
    distance = minf(distance,1.0-distance)
    return 0.024*(1.0-smoothstep(0.055,0.15,distance))

func _panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
    var highest := maxf(maxf(a.y,b.y),maxf(c.y,d.y))
    if highest>ridge_height+0.025:
        ridge_height = highest
        ridge_min = INF
        ridge_max = -INF
    if absf(highest-ridge_height)<0.025:
        for point in [a,b,c,d]:
            if point.y>=highest-0.025:
                var coordinate: float = point.x if kind=="blue_sill" else point.z
                ridge_min = minf(ridge_min,coordinate)
                ridge_max = maxf(ridge_max,coordinate)
    var across := (b-a).normalized()
    var normal := (b-a).cross(c-a).normalized()
    if normal.y<0.0:
        normal = -normal
    var width := a.distance_to(b)
    var length := a.distance_to(c)
    var pitch := 0.076 if old_roof else 3.0/7.0
    var segments := ceili(width/(pitch/(4.0 if old_roof else 16.0)))
    var st := _tool(roof_material)
    for i in range(segments):
        var corners: Array[Vector3] = []
        var normals: Array[Vector3] = []
        var uvs: Array[Vector2] = []
        for coord in [Vector2(float(i)/segments,0),Vector2(float(i+1)/segments,0),Vector2(float(i)/segments,1),Vector2(float(i+1)/segments,1)]:
            var x: float = coord.x*width
            var p: Vector3 = a.lerp(b,coord.x).lerp(c.lerp(d,coord.x),coord.y)
            var slope := (_wave(x+0.001)-_wave(x-0.001))/0.002
            corners.append(p+normal*_wave(x))
            normals.append((normal-across*slope).normalized())
            uvs.append(Vector2(x,coord.y*length)/(2.0 if old_roof else 3.0))
        var indices := [0,1,2,1,3,2]
        if (corners[1]-corners[0]).cross(corners[2]-corners[0]).dot(normal)>0.0:
            indices = [0,2,1,1,2,3]
        for j in indices:
            st.set_normal(normals[j])
            st.set_uv(uvs[j])
            st.add_vertex(corners[j])
    roof_planes += 1

func _roofs() -> void:
    for child in home.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if not visual.is_visible_in_tree() or output.is_ancestor_of(visual):
            continue
        if str(visual.name)=="CorrugatedPitchedRoof":
            var x := size.x*0.5+0.58
            var z := size.y*0.5+0.58
            if kind=="blue_sill":
                _panel(Vector3(-x,3.23,z),Vector3(x,3.23,z),Vector3(-x,4.85,0),Vector3(x,4.85,0))
                _panel(Vector3(-x,4.85,0),Vector3(x,4.85,0),Vector3(-x,3.23,-z),Vector3(x,3.23,-z))
            else:
                _panel(Vector3(-x,3.23,z),Vector3(-x,3.23,-z),Vector3(0,5.13,z),Vector3(0,5.13,-z))
                _panel(Vector3(0,5.13,z),Vector3(0,5.13,-z),Vector3(x,3.23,z),Vector3(x,3.23,-z))
            visual.hide()
            continue
        var material := visual.get_active_material(0) as StandardMaterial3D
        if material==null or material.albedo_texture==null or not "rusty_corrugated_iron/" in material.albedo_texture.resource_path:
            continue
        if not visual.mesh is BoxMesh:
            continue
        var dimensions := (visual.mesh as BoxMesh).size
        if dimensions.y>0.30 or minf(dimensions.x,dimensions.z)<1.0:
            continue
        var relative := home.global_transform.affine_inverse()*visual.global_transform
        var h := dimensions*0.5
        var a := Vector3(-h.x,h.y,-h.z)
        var b := Vector3(-h.x,h.y,h.z)
        var c := Vector3(h.x,h.y,-h.z)
        var d := Vector3(h.x,h.y,h.z)
        if absf(relative.basis.y.y)>0.99 and dimensions.x>dimensions.z:
            b = Vector3(h.x,h.y,-h.z)
            c = Vector3(-h.x,h.y,h.z)
        _panel(relative*a,relative*b,relative*c,relative*d)
        visual.hide()
    # Bent sheet over the real peak and its measured longitudinal extents,
    # including the transverse ridge on Blue Sill. Hide the old solid box cap.
    for child in home.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if "RidgeCap/" in str(visual.get_path()) or str(visual.name)=="RidgeFlashing":
            visual.hide()
    if is_finite(ridge_height):
        var st := _tool(roof_material)
        for side in [-1.0,1.0]:
            var s := float(side)
            var a := Vector3(s*0.18,ridge_height-0.048,ridge_min-0.025)
            var b := Vector3(s*0.18,ridge_height-0.048,ridge_max+0.025)
            var c := Vector3(0,ridge_height+0.018,ridge_min-0.025)
            var d := Vector3(0,ridge_height+0.018,ridge_max+0.025)
            if kind=="blue_sill":
                a = Vector3(a.z,a.y,a.x)
                b = Vector3(b.z,b.y,b.x)
                c = Vector3(c.z,c.y,c.x)
                d = Vector3(d.z,d.y,d.x)
            var normal := (b-a).cross(c-a).normalized()
            if normal.y<0:
                normal = -normal
            _quad(st,[a,b,c,d],normal,1.0/3.0)

func _gable_face(st: SurfaceTool,plane: Vector3,across: Vector3,normal: Vector3,half_span: float,shoulder: float,peak: float) -> void:
    # The roof continues beyond the wall. Its height at the wall is above
    # the eave, so a triangle starting at eave height leaves a visible slit.
    var outline: Array[Vector2] = [Vector2(-half_span,3.18),Vector2(half_span,3.18),Vector2(half_span,shoulder),Vector2(0,peak),Vector2(-half_span,shoulder)]
    for i in range(1,outline.size()-1):
        var vertices: Array[Vector3] = []
        for p in [outline[0],outline[i],outline[i+1]]:
            vertices.append(plane+across*p.x+Vector3.UP*p.y)
        if (vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).dot(normal)>0:
            vertices.reverse()
        for p in vertices:
            st.set_normal(normal)
            st.set_uv(Vector2(p.dot(across),p.y)*0.5)
            st.add_vertex(p)

func _close_gables() -> void:
    var prior := home.get_node_or_null("BuiltHouse/Shell/SolidGableEnds") as MeshInstance3D
    if prior==null:
        return
    # The imported assembly winds both original ends in one direction.
    # Replace them with opposite outward faces and their interior returns.
    var outer_material: Material = prior.get_active_material(0) if kind=="lane_brick" else outside
    var across := Vector3.BACK if kind=="blue_sill" else Vector3.RIGHT
    var along := Vector3.RIGHT if kind=="blue_sill" else Vector3.BACK
    var span := size.y*0.5+0.134 if kind=="blue_sill" else size.x*0.5+0.134
    var extent := size.x*0.5 if kind=="blue_sill" else size.y*0.5
    var peak := 4.85 if kind=="blue_sill" else 5.13
    var roof_span := (size.y if kind=="blue_sill" else size.x)*0.5+0.58
    var shoulder := peak-(peak-3.23)*span/roof_span
    var mesh := ArrayMesh.new()
    for exterior in [true,false]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(outer_material if exterior else inside)
        for side in [-1.0,1.0]:
            var normal := along*float(side)*(1.0 if exterior else -1.0)
            var plane := along*float(side)*(extent+(0.134 if exterior else -0.134))
            _gable_face(st,plane,across,normal,span,shoulder,peak-0.006)
        st.generate_tangents()
        st.commit(mesh)
    var closure := MeshInstance3D.new()
    closure.name = "ClosedGableEnds"
    closure.mesh = mesh
    output.add_child(closure)
    prior.hide()

func _benchmark_drainage() -> void:
    var root := home.get_node_or_null("BenchmarkPolish") as Node3D
    if root==null:
        return
    var channels: Array[Vector3] = []
    var material: Material
    for child in root.get_children():
        var visual := child as MeshInstance3D
        if visual==null or not visual.mesh is BoxMesh:
            continue
        var dimensions := (visual.mesh as BoxMesh).size
        var mat := visual.get_active_material(0) as StandardMaterial3D
        if dimensions.z<10.7 or maxf(dimensions.x,dimensions.y)>0.25 or mat==null or mat.albedo_texture!=null:
            continue
        if dimensions.x>0.17 and dimensions.y<0.05:
            channels.append(visual.position+Vector3.UP*0.085)
            material = mat
        visual.hide()
    for at in channels:
        var channel := MeshInstance3D.new()
        channel.name = "OpenRainwaterChannel"
        channel.mesh = GEOMETRY.rainwater_channel(10.78)
        channel.material_override = material
        channel.position = at
        channel.visibility_range_end = 85.0
        root.add_child(channel)

func _wood(original: StandardMaterial3D,exterior: bool=false) -> Material:
    var color := original.albedo_color
    var key := str(color)+str(exterior)
    if not wood_materials.has(key):
        if exterior:
            var coating := PAINT.duplicate() as ShaderMaterial
            var colors := {"white":Color(0.72,0.73,0.67),"blue_sill":Color(0.35,0.48,0.55),"green":Color(0.43,0.49,0.38),"ochre":Color(0.58,0.48,0.35),"lane_brick":Color(0.43,0.49,0.40)}
            coating.set_shader_parameter("paint_tint",colors[kind])
            wood_materials[key] = coating
            return coating
        var material := TIMBER.duplicate() as StandardMaterial3D
        # Keep joinery identities, with restrained stain over actual timber
        # grain instead of the same peeling black paint on every component.
        var value := clampf(color.get_luminance(),0.34,0.82)
        material.albedo_color = Color(value*1.02,value,value*0.93)
        wood_materials[key] = material
    return wood_materials[key] as Material

func _joinery() -> void:
    for child in home.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if not visual.is_visible_in_tree() or output.is_ancestor_of(visual) or visual.mesh==null:
            continue
        var original := visual.get_active_material(0) as StandardMaterial3D
        if original==null:
            continue
        if original.albedo_texture!=null:
            var path := original.albedo_texture.resource_path
            if "wood_peeling_paint_weathered/" in path or "reclaimed_wood.res" in path:
                var point := home.to_local(visual.global_position)
                var exterior := not home.get_node("InteriorFinish").is_ancestor_of(visual) and (absf(point.x)>size.x*0.5-0.5 or absf(point.z)>size.y*0.5-0.5)
                visual.material_override = _wood(original,exterior)
        if visual.mesh is BoxMesh:
            var dimensions := (visual.mesh as BoxMesh).size
            var is_wood := visual.material_override is StandardMaterial3D and (visual.material_override as StandardMaterial3D).albedo_texture==TIMBER.albedo_texture
            is_wood = is_wood or (visual.material_override is ShaderMaterial and (visual.material_override as ShaderMaterial).shader==PAINT.shader)
            var is_fixture := home.get_node("InteriorFinish").is_ancestor_of(visual) and dimensions.length()<1.5 and minf(dimensions.x,minf(dimensions.y,dimensions.z))>=0.02
            if is_wood or is_fixture:
                var material := visual.get_active_material(0)
                visual.mesh = GEOMETRY.bevelled_box(dimensions,0.007)
                visual.material_override = material
                bevelled_parts += 1
    var furnishings := home.get_node("InteriorFinish/Furnishings")
    for body in furnishings.get_children():
        if not body is Node3D:
            continue
        if str(body.name)=="StorageCabinet":
            for drawer in body.get_children():
                if not drawer is Node3D or not str(drawer.name).begins_with("Drawer"):
                    continue
                var pull := drawer.get_node_or_null("IronPull") as MeshInstance3D
                if pull!=null:
                    pull.hide()
                    var handle := MeshInstance3D.new()
                    handle.name = "ForgedBailPull"
                    var path: Array[Vector3] = [Vector3(-0.075,0,0.247),Vector3(-0.075,0,0.258),Vector3(-0.069,0,0.265),Vector3(0.069,0,0.265),Vector3(0.075,0,0.258),Vector3(0.075,0,0.247)]
                    handle.mesh = GEOMETRY.tube(path,0.006,12)
                    handle.material_override = IRON
                    drawer.add_child(handle)
                # Recessed central fields and rails give the drawer a real
                # framed front. Every new surface stays inside its grip's
                # existing envelope and follows the operable drawer parent.
                var front := drawer.get_node("DrawerFront") as MeshInstance3D
                var timber := front.material_override
                for side in [-1.0,1.0]:
                    var rail := MeshInstance3D.new()
                    rail.name = "DrawerStile"
                    rail.mesh = GEOMETRY.bevelled_box(Vector3(0.055,0.34,0.010),0.003)
                    rail.position = Vector3(float(side)*0.416,0,0.251)
                    rail.material_override = timber
                    drawer.add_child(rail)
                    var crossrail := MeshInstance3D.new()
                    crossrail.name = "DrawerRail"
                    crossrail.mesh = GEOMETRY.bevelled_box(Vector3(0.79,0.048,0.010),0.003)
                    crossrail.position = Vector3(0,float(side)*0.146,0.251)
                    crossrail.material_override = timber
                    drawer.add_child(crossrail)
                saved_draws += GEOMETRY.merge_direct(drawer,"DrawerSurfaces")
        saved_draws += GEOMETRY.merge_direct(body,"FurnitureSurfaces")

func finish(residence: Node3D,house_kind: String,dimensions: Vector2) -> void:
    home = residence
    kind = house_kind
    size = dimensions
    output = Node3D.new()
    output.name = "ProductionArchitecture"
    home.add_child(output)
    inside = PLASTER.duplicate() as ShaderMaterial
    inside.set_shader_parameter("paint_tint",Color(0.91,0.89,0.83))
    outside = PLASTER.duplicate() as ShaderMaterial
    var palette := {"white":Color(0.91,0.90,0.84),"blue_sill":Color(0.69,0.78,0.79),"green":Color(0.73,0.79,0.65),"ochre":Color(0.88,0.77,0.55),"lane_brick":Color(0.83,0.78,0.68)}
    outside.set_shader_parameter("paint_tint",palette[kind])
    outside.set_shader_parameter("outdoor",1.0)
    old_roof = str(home.name) in ["OchreCollapsedFence","TheOldBrick"]
    roof_material = OLD_SHEET if old_roof else SHEET
    _walls()
    _roofs()
    _close_gables()
    _benchmark_drainage()
    _joinery()
    for key in batches:
        var st := batches[key] as SurfaceTool
        st.generate_tangents()
        var visual := MeshInstance3D.new()
        visual.name = "ShellSurface"+str(key)
        visual.mesh = st.commit()
        # Fitted plaster is finish-only; the original structural mesh still
        # casts shadows. Never double-cast a wall separated by only 14 mm.
        if int(key) in [inside.get_instance_id(),outside.get_instance_id()]:
            visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            visual.set_meta("finish_only",true)
            finish_only_batches += 1
        output.add_child(visual)
    output.set_meta("direct_plaster_surfaces",direct_plaster_surfaces)
    output.set_meta("finish_only_batches",finish_only_batches)
    output.set_meta("wall_faces",wall_faces)
    output.set_meta("roof_planes",roof_planes)
    output.set_meta("bevelled_parts",bevelled_parts)
    output.set_meta("saved_furniture_draws",saved_draws)
