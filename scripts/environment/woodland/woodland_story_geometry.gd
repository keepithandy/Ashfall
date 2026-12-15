@tool
extends RefCounted
## Original small environmental narratives, no loot or interactive props.
const FLOOR = preload("res://scripts/environment/woodland/forest_floor_geometry.gd")
const WOOD_ALBEDO = preload("res://assets/materials/wood_peeling_paint_weathered/albedo.jpg")
const WOOD_NORMAL = preload("res://assets/materials/wood_peeling_paint_weathered/normal.jpg")
const WOOD_ROUGH = preload("res://assets/materials/wood_peeling_paint_weathered/roughness.jpg")
const METAL_ALBEDO = preload("res://assets/materials/rusty_corrugated_iron/albedo.jpg")
const METAL_NORMAL = preload("res://assets/materials/rusty_corrugated_iron/normal.jpg")
const METAL_ROUGH = preload("res://assets/materials/rusty_corrugated_iron/roughness.jpg")
const LABELS := ["AbandonedCamp","BrokenBoundary","ForgottenEquipment","Stormfall"]
const RADIUS := 3.15
static var materials: Dictionary = {}

static func material(kind: String) -> StandardMaterial3D:
    if materials.has(kind):
        return materials[kind]
    var m := StandardMaterial3D.new()
    m.roughness = 1.0
    m.metallic_specular = 0.04
    match kind:
        "wood","metal":
            var wooden := kind=="wood"
            m.albedo_texture = WOOD_ALBEDO if wooden else METAL_ALBEDO
            m.normal_texture = WOOD_NORMAL if wooden else METAL_NORMAL
            m.roughness_texture = WOOD_ROUGH if wooden else METAL_ROUGH
            m.normal_enabled = true
            m.normal_scale = 0.55
            m.albedo_color = Color(0.53,0.49,0.41) if wooden else Color(0.42,0.39,0.33)
            m.uv1_triplanar = true
            m.uv1_scale = Vector3(1.4,1.4,1.4)
        "canvas": m.albedo_color = Color(0.15,0.18,0.12)
        "strap": m.albedo_color = Color(0.095,0.086,0.069)
        "stone": m.albedo_color = Color(0.24,0.23,0.20)
        "ash": m.albedo_color = Color(0.09,0.085,0.073)
        "soil": m.albedo_color = Color(0.19,0.16,0.10)
        _: m.albedo_color = Color(0.30,0.27,0.20)
    materials[kind] = m
    return m

static func _part(root: Node3D,label: String,mesh: Mesh,at: Vector3,kind: String,rotation: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = label
    node.set_meta("story_part",label)
    node.mesh = mesh
    node.position = at
    node.rotation = rotation
    if not kind.is_empty():
        node.material_override = material(kind)
    node.visibility_range_end = 95.0
    root.add_child(node)
    return node

static func _box(root: Node3D,label: String,at: Vector3,size: Vector3,kind: String,rotation: Vector3=Vector3.ZERO) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    _part(root,label,mesh,at,kind,rotation)

static func _rod(root: Node3D,label: String,a: Vector3,b: Vector3,radius: float,kind: String) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius*0.85
    mesh.bottom_radius = radius
    mesh.radial_segments = 7
    mesh.rings = 1
    mesh.height = a.distance_to(b)
    var node := _part(root,label,mesh,(a+b)*0.5,kind)
    node.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

static func _stone(root: Node3D,label: String,at: Vector3,scale: Vector3,yaw: float) -> void:
    var rock := SphereMesh.new()
    rock.radius = 0.5
    rock.height = 1.0
    rock.radial_segments = 7
    rock.rings = 3
    var node := _part(root,label,rock,at,"stone",Vector3(0.12,yaw,0.21))
    node.scale = scale

static func _cloth(root: Node3D) -> void:
    # Slumped stitched tarp on a low, collapsed frame. Uneven folded
    # triangles, no hovering flat rectangle or intact bright tent.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material("canvas"))
    var rows: Array[Vector3] = [
        Vector3(-1.05,0.10,-0.53),Vector3(-0.25,0.56,-0.61),Vector3(0.57,0.22,-0.57),
        Vector3(-1.14,0.03,0.02),Vector3(-0.34,0.37,0.09),Vector3(0.68,0.06,0.02),
        Vector3(-0.98,0.06,0.66),Vector3(-0.24,0.11,0.72),Vector3(0.49,0.02,0.61)]
    for z in range(2):
        for x in range(2):
            var i := z*3+x
            for j in [i,i+1,i+3,i+1,i+4,i+3]:
                st.set_uv(Vector2(float(j%3)*0.5,float(floori(float(j)/3.0))*0.5))
                st.add_vertex(rows[j])
    st.generate_normals()
    var tarp := _part(root,"SlumpedCanvas",st.commit(),Vector3(-0.65,0.0,-0.65),"")
    var cloth_mat := material("canvas").duplicate() as StandardMaterial3D
    cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    tarp.material_override = cloth_mat
    _rod(root,"CollapsedRidgePole",Vector3(-1.55,0.07,-1.12),Vector3(-0.62,0.49,-1.2),0.035,"wood")
    _rod(root,"LoosePole",Vector3(-0.6,0.06,-1.1),Vector3(0.02,0.10,-1.72),0.026,"wood")

static func _crate(root: Node3D,at: Vector3) -> void:
    for side in [-1.0,1.0]:
        for i in range(4):
            _box(root,"CrateSlat",at+Vector3(float(i)*0.14-0.21,0.20,side*0.23),Vector3(0.13,0.32,0.025),"wood")
            _box(root,"CrateEndSlat",at+Vector3(side*0.29,0.20,float(i)*0.11-0.165),Vector3(0.025,0.32,0.10),"wood")
    _box(root,"CrateBase",at+Vector3(0,0.045,0),Vector3(0.58,0.06,0.46),"wood")
    _box(root,"LooseLid",at+Vector3(0.22,0.14,0.43),Vector3(0.61,0.035,0.47),"wood",Vector3(0.22,0.16,-0.18))
    _box(root,"DarkOldContents",at+Vector3(0,0.12,0),Vector3(0.43,0.09,0.31),"canvas")

static func build(kind: int) -> Node3D:
    kind = clampi(kind,0,LABELS.size()-1)
    var root := Node3D.new()
    root.name = LABELS[kind]
    root.set_meta("decorative_only",true)
    match kind:
        0:
            _cloth(root)
            # Cold fire ring: charred ash, uneven stones, no fire or loot.
            var center := Vector3(0.82,0,0.58)
            var ash := CylinderMesh.new()
            ash.top_radius = 0.32
            ash.bottom_radius = 0.35
            ash.height = 0.025
            ash.radial_segments = 13
            _part(root,"ColdAsh",ash,center+Vector3.UP*0.015,"ash")
            for i in range(9):
                var a := float(i)*TAU/9.0
                _stone(root,"FireRingStone",center+Vector3(cos(a)*0.39,0.07,sin(a)*0.39),Vector3(0.25,0.16+0.03*sin(a*3),0.22),a)
            _rod(root,"CharredWood",center+Vector3(-0.21,0.04,0.05),center+Vector3(0.19,0.08,-0.10),0.036,"ash")
            _crate(root,Vector3(1.55,0,-0.76))
            _box(root,"AbandonedBedroll",Vector3(-0.62,0.12,1.36),Vector3(0.70,0.20,0.38),"canvas",Vector3(0.10,-0.25,0.0))
            for x in [-0.83,-0.42]:
                _box(root,"BedrollStrap",Vector3(x,0.23,1.36),Vector3(0.04,0.018,0.40),"strap")
        1:
            # An incomplete property boundary with no invisible closed fence.
            for i in range(4):
                var x := -2.10+float(i)*1.25
                var lean := 0.12 if i==2 else -0.06
                _box(root,"SplitPost",Vector3(x,0.50,0.50+0.13*sin(float(i))),Vector3(0.13,1.05,0.16),"wood",Vector3(0.03,0,lean))
            for i in [0,2]:
                var x := -1.48+float(i)*1.25
                _box(root,"WeatheredUpperRail",Vector3(x,0.76,0.50),Vector3(1.36,0.12,0.075),"wood",Vector3(0.0,0.04,-0.11))
            _box(root,"BrokenLowerRail",Vector3(-1.50,0.29,0.53),Vector3(1.30,0.10,0.07),"wood",Vector3(0.0,0.0,0.09))
            _box(root,"FallenRail",Vector3(-0.15,0.06,0.12),Vector3(1.43,0.10,0.07),"wood",Vector3(0.0,-0.46,0.05))
            _box(root,"BlankOldBoundaryBoard",Vector3(-2.08,0.92,0.60),Vector3(0.32,0.20,0.035),"wood",Vector3(0.0,0.10,0.11))
            _part(root,"Regrowth",FLOOR.build(5,1),Vector3(1.52,0,-0.77),"")
            _part(root,"FernAtPost",FLOOR.build(4,0),Vector3(-1.86,0,1.12),"")
        2:
            # Retired hand equipment: rusted trough and broken handle.
            _box(root,"TroughBottom",Vector3(-0.45,0.35,0),Vector3(0.86,0.055,0.52),"metal")
            for side in [-1.0,1.0]:
                _box(root,"BentTroughWall",Vector3(-0.45,0.47,side*0.29),Vector3(0.90,0.24,0.035),"metal",Vector3(side*0.28,0,0))
                _box(root,"TroughEnd",Vector3(-0.45+side*0.46,0.45,0),Vector3(0.035,0.21,0.56),"metal",Vector3(0,0,side*0.20))
                _rod(root,"TroughFrame",Vector3(-0.2,0.28,side*0.22),Vector3(0.88,0.13,side*0.30),0.035,"metal")
                _rod(root,"RestLeg",Vector3(-0.15,0.28,side*0.23),Vector3(0.03,0.02,side*0.25),0.027,"metal")
            var wheel := TorusMesh.new()
            wheel.inner_radius = 0.15
            wheel.outer_radius = 0.22
            wheel.rings = 12
            wheel.ring_segments = 7
            _part(root,"RustWheel",wheel,Vector3(-0.97,0.22,0),"metal",Vector3(PI*0.5,0,0))
            _rod(root,"WheelAxle",Vector3(-0.97,0.22,-0.28),Vector3(-0.97,0.22,0.28),0.036,"metal")
            _crate(root,Vector3(1.35,0,0.87))
            _part(root,"OvergrownSapling",FLOOR.build(5,0),Vector3(-1.3,0,1.05),"")
            _part(root,"OvergrownFern",FLOOR.build(4,1),Vector3(0.15,0,-0.85),"")
        _:
            _part(root,"RottedRootStump",FLOOR.build(8,1),Vector3(-1.45,0,0.25),"")
            var fallen_trunk := _part(root,"StormFallenTrunk",FLOOR.build(0,1),Vector3(0.33,0,0.14),"",Vector3(0,0.09,0))
            fallen_trunk.scale = Vector3(1.45,1.55,1.40)
            _part(root,"BrokenCrownBranch",FLOOR.build(1,0),Vector3(1.32,0,-0.87),"",Vector3(0,-0.70,0))
            _part(root,"FungiAtStump",FLOOR.build(6,0),Vector3(-1.55,0,-0.49),"")
            _part(root,"YoungRegeneration",FLOOR.build(5,1),Vector3(0.15,0,1.38),"")
            _part(root,"LeafLitterMoss",FLOOR.build(3,0),Vector3(-0.66,0,-0.87),"")
    return root

## Production only: original editable assemblies remain available to V6
## and the asset review. Each site owns a single static collision body.
static func build_production(kind: int) -> Node3D:
    var root := build(kind)
    root.set_meta("decorative_only",false)
    var body := StaticBody3D.new()
    body.name = "LandmarkCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var source_count := 0
    var source_surfaces := 0
    var source_triangles := 0
    var groups: Dictionary = {}
    var kept: Array[MeshInstance3D] = []
    for child in root.get_children():
        var visual := child as MeshInstance3D
        if visual==null:
            continue
        source_count += 1
        source_surfaces += visual.mesh.get_surface_count()
        source_triangles += triangles(visual.mesh)
        var label := str(visual.get_meta("story_part",""))
        if label in ["SplitPost","WeatheredUpperRail","BrokenLowerRail","TroughBottom","BentTroughWall","TroughEnd"]:
            _box_hit(body,visual.transform,(visual.mesh as BoxMesh).size)
        elif label=="CrateBase":
            _box_hit(body,Transform3D(Basis.IDENTITY,visual.position+Vector3.UP*0.13),Vector3(0.56,0.32,0.44))
        elif label=="StormFallenTrunk":
            # Fit the main log, not its branch tips or wide visual AABB.
            var shape := CylinderShape3D.new()
            shape.height = 2.62
            shape.radius = 0.16
            _hit(body,shape,Transform3D(visual.basis.orthonormalized()*Basis(Vector3.FORWARD,PI*0.5),visual.position+Vector3.UP*0.15))
        elif label=="RottedRootStump":
            var shape := CylinderShape3D.new()
            shape.height = 0.40
            shape.radius = 0.15
            _hit(body,shape,Transform3D(Basis.IDENTITY,visual.position+Vector3.UP*0.20))
        # Merge rigid primitives that share an override and vertex layout.
        # Keep flora, cloth and non-uniform scaled rocks in their original
        # meshes, retaining all surface materials, normals and silhouettes.
        if (visual.mesh is BoxMesh or visual.mesh is CylinderMesh) and visual.material_override!=null:
            var key := "%d:%s" % [visual.material_override.get_instance_id(),visual.mesh.get_class()]
            if not groups.has(key):
                groups[key] = []
            groups[key].append(visual)
        else:
            kept.append(visual)
    for key in groups:
        var parts: Array = groups[key]
        if parts.size()<2:
            kept.append(parts[0])
            continue
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        var first: MeshInstance3D = parts[0]
        surface.set_material(first.material_override)
        for visual in parts:
            surface.append_from(visual.mesh,0,visual.transform)
        # append_from retains the input attributes and indices.
        var merged := MeshInstance3D.new()
        merged.name = "RigidBatch"
        merged.mesh = surface.commit()
        merged.material_override = first.material_override
        merged.visibility_range_end = 95.0
        root.add_child(merged)
        kept.append(merged)
        for visual in parts:
            root.remove_child(visual)
            visual.free()
    var final_surfaces := 0
    var final_triangles := 0
    for visual in kept:
        final_surfaces += visual.mesh.get_surface_count()
        final_triangles += triangles(visual.mesh)
    root.set_meta("production_stats",{"source_meshes":source_count,"source_surfaces":source_surfaces,"source_triangles":source_triangles,"meshes":kept.size(),"surfaces":final_surfaces,"triangles":final_triangles,"collision_shapes":body.get_child_count()})
    return root

static func _box_hit(body: StaticBody3D,pose: Transform3D,size: Vector3) -> void:
    var shape := BoxShape3D.new()
    shape.size = size
    _hit(body,shape,pose)

static func _hit(body: StaticBody3D,shape: Shape3D,pose: Transform3D) -> void:
    var hit := CollisionShape3D.new()
    hit.shape = shape
    hit.transform = pose
    body.add_child(hit)

static func triangles(mesh: Mesh) -> int:
    var total := 0
    for i in range(mesh.get_surface_count()):
        var arrays := mesh.surface_get_arrays(i)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
        total += int(float(indices.size() if not indices.is_empty() else vertices.size())/3.0)
    return total
