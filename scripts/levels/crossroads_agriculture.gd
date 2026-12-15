@tool
extends Node3D
## Authored agricultural parcel pilot; no terrain or mission relocation.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const GRAVEL = preload("res://scripts/terrain/crossroads_gravel.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
var land := PROFILE.new()

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    if has_node("OrchardRows"):
        return
    var orchard := Node3D.new()
    orchard.name = "OrchardRows"
    add_child(orchard)
    var random := RandomNumberGenerator.new()
    random.seed = 761401
    var crowns: Array[Mesh] = [TREES.crown("broadleaf"),TREES.crown("broadleaf",false,false,1)]
    var distant: Array[Mesh] = [TREES.crown("broadleaf",true),TREES.crown("broadleaf",true,false,1)]
    var skipped := 0
    var planted := 0
    # Three staggered rows parallel to the farm lane, grass between them,
    # ample turning space at both ends, occasional missing mature trees.
    for row in range(3):
        for slot in range(6):
            if (row*7+slot)%11==4:
                skipped += 1
                continue
            var at := PROFILE.ORCHARD.position+Vector2(4.0+row*6.0+random.randf_range(-0.32,0.32),6.0+slot*6.0+random.randf_range(-0.40,0.40))
            if not can_plant(at):
                skipped += 1
                continue
            var tree := BARE.instantiate() as Node3D
            tree.name = "FruitTree_%d_%d" % [row,slot]
            tree.position = Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)
            tree.rotation.y = random.randf_range(-PI,PI)
            var stature := random.randf_range(0.53,0.76)
            # Old orchard stock: low broad crowns, with individually varied
            # trunks, rather than a miniature copy of the surrounding forest.
            tree.scale = Vector3(stature*1.10,stature*0.80,stature*1.10)
            TREES.dress_tree(tree,crowns[(row+slot)%2],distant[(row+slot)%2])
            STYLE.apply(tree)
            orchard.add_child(tree)
            TREES.ground_roots(tree,land)
            planted += 1
    _build_field_access()
    _build_service_link()
    _build_farm_details()
    orchard.set_meta("planted",planted)
    orchard.set_meta("skipped",skipped)
    print("MP01_4_ORCHARD: planted=",planted," skipped=",skipped)

func can_plant(at: Vector2) -> bool:
    if not PROFILE.ORCHARD.grow(-2.5).has_point(at) or land.farm_access_reserved(at,1.3):
        return false
    if land.is_thoroughfare(at.x,at.y,3.0) or land.creek_excludes_planting(at,3.0):
        return false
    if DESTINATIONS.blocks_planting(at,3.0) or SERVICES.blocks_planting(land,at) or EVERYDAY.blocks_planting(at,3.0) or VEHICLES.blocks_planting(land,at,3.0):
        return false
    for site in PROFILE.HOMES:
        if at.distance_to(Vector2(site["x"],site["z"]))<25.0:
            return false
    var dx := (land.surface_height_at(at.x+1.0,at.y)-land.surface_height_at(at.x-1.0,at.y))*0.5
    var dz := (land.surface_height_at(at.x,at.y+1.0)-land.surface_height_at(at.x,at.y-1.0))*0.5
    return Vector2(dx,dz).length()<=0.30

# Shared heightfield remains the sole walk surface. No floating driveways.
func _build_field_access() -> void:
    var root := Node3D.new()
    root.name = "FarmAccess"
    add_child(root)
    var timber := WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.58,0.52,0.41)
    var box := GEOMETRY.bevelled_box(Vector3.ONE,0.045)
    var hedge := TREES.crown("shrub",true,false,1)
    for i in range(3):
        var parcel: Rect2 = [PROFILE.CROP_FIELD,PROFILE.PASTURE,PROFILE.ORCHARD][i]
        var field := Node3D.new()
        field.name = ["CultivatedField","Pasture","Orchard"][i]
        root.add_child(field)
        _entrance_strip(field,i)
        var gate := land.farm_gate_center(i)
        field.set_meta("gate_center",gate)
        field.set_meta("gate_clear_width",PROFILE.FARM_GATE_HALF_WIDTH*2.0)
        var wood: Array[Transform3D] = []
        var hedge_poses: Array[Transform3D] = []
        for side in [-1.0,1.0]:
            var at := gate+Vector2(0,float(side)*2.38)
            var ground := _ground_at(at)
            _timber(field,wood,Transform3D(Basis.IDENTITY,ground+Vector3.UP*0.60),Vector3(0.24,1.40,0.24))
        if i==1:
            # Working pasture: a weathered two-rail fence. The only planned
            # vehicle opening is exactly between the heavy gateway posts.
            var a := parcel.position
            var b := Vector2(parcel.end.x,parcel.position.y)
            var c := parcel.end
            var d := Vector2(parcel.position.x,parcel.end.y)
            _fence_run(field,wood,a,b)
            _fence_run(field,wood,b,c)
            _fence_run(field,wood,c,d)
            _fence_run(field,wood,d,gate+Vector2(0,2.38))
            _fence_run(field,wood,gate-Vector2(0,2.38),a)
        else:
            # Broken hedges on the outer edges; keep both turning headlands
            # and the entrance clear. These soft plants add no collision.
            var x := parcel.position.x+0.15 if i==0 else parcel.end.x-0.15
            for j in range(1,18):
                var hedge_at := Vector2(x,parcel.position.y+3.0+float(j)*2.0)
                if hedge_at.y>parcel.end.y-3.0 or absf(hedge_at.y-gate.y)<4.2 or j%5==0:
                    continue
                var scale_factor := 0.65+0.17*absf(sin(float(j)*2.31))
                hedge_poses.append(Transform3D(Basis(Vector3.UP,float(j)*1.73).scaled(Vector3(scale_factor,scale_factor*0.72,scale_factor)),_ground_at(hedge_at)))
        _batch_field(field,"WeatheredTimber",box,timber,wood)
        _batch_field(field,"BoundaryHedge",hedge,null,hedge_poses)

func _ground_at(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _entrance_strip(parent: Node3D,index: int) -> void:
    var path := land.farm_access_path(index)
    _gravel_segment(parent,"PackedWheelTracks",path[0],path[1],1.65,PROFILE.FARM_GATE_HALF_WIDTH)

func _gravel_segment(parent: Node3D,label: String,start: Vector2,finish: Vector2,start_width: float,end_width: float) -> void:
    var length := start.distance_to(finish)
    var direction := (finish-start).normalized()
    var across := Vector2(-direction.y,direction.x)
    var count := maxi(1,ceili(length/0.20))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(GRAVEL.material_for(GRAVEL.Surface.FARM_TRACK))
    const BANDS := 8
    for row in range(count+1):
        var t := float(row)/float(count)
        var center := start.lerp(finish,t)
        var width := lerpf(start_width,end_width,smoothstep(0.0,0.45,t))
        for col in range(BANDS+1):
            var cross := float(col)/float(BANDS)*2.0-1.0
            var at := center+across*cross*width
            st.set_uv(at/3.0)
            st.set_uv2(Vector2(cross,minf(t*length,(1.0-t)*length)))
            st.add_vertex(_ground_at(at)+Vector3.UP*0.032)
    for row in range(count):
        for col in range(BANDS):
            var a := row*(BANDS+1)+col
            var b := a+BANDS+1
            for v in [a,b,a+1,a+1,b,b+1]:
                st.add_index(v)
    st.generate_normals()
    st.generate_tangents()
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = st.commit()
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(visual)

func _timber(parent: Node3D,poses: Array[Transform3D],pose: Transform3D,size: Vector3) -> void:
    poses.append(Transform3D(pose.basis*Basis.from_scale(size),pose.origin))
    var body := StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.transform = pose
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    parent.add_child(body)

func _fence_run(parent: Node3D,poses: Array[Transform3D],a: Vector2,b: Vector2) -> void:
    var count := maxi(1,ceili(a.distance_to(b)/2.6))
    for i in range(count):
        var start := _ground_at(a.lerp(b,float(i)/float(count)))
        var finish := _ground_at(a.lerp(b,float(i+1)/float(count)))
        var along := (finish-start).normalized()
        var across := Vector3.UP.cross(along).normalized()
        var up := along.cross(across).normalized()
        # Rails follow the grade between posts, not arbitrary level spans.
        var fence_basis := Basis(across,up,along)
        _timber(parent,poses,Transform3D(Basis.IDENTITY,start+Vector3.UP*0.49),Vector3(0.14,1.18,0.14))
        for height in [0.38,0.85]:
            var center := (start+finish)*0.5+Vector3.UP*float(height)
            _timber(parent,poses,Transform3D(fence_basis,center),Vector3(0.09,0.14,start.distance_to(finish)))
    # End post is provided by the following perimeter run or gateway pier.

func _batch_field(parent: Node3D,label: String,mesh: Mesh,material: Material,poses: Array[Transform3D]) -> void:
    if poses.is_empty():
        return
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.instance_count = poses.size()
    for i in range(poses.size()):
        mm.set_instance_transform(i,poses[i])
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = mm
    node.material_override = material
    node.visibility_range_end = 150.0
    parent.add_child(node)

# Grounded link between the pre-existing approach aprons. No collision
# overlay, no equipment placement across the live entrance corridors.
func _build_service_link() -> void:
    var root := Node3D.new()
    root.name = "FarmServiceLink"
    add_child(root)
    var path: Array = PROFILE.FARM_SERVICE_LINK
    # Continuous ribbon with shared joints; fade only the outer ends.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(GRAVEL.material_for(GRAVEL.Surface.FARM_TRACK))
    var points: Array[Vector2] = [path[0]]
    var stations: Array[float] = [0.0]
    for i in range(path.size()-1):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i+1]
        var count := maxi(1,ceili(a.distance_to(b)/0.20))
        for j in range(1,count+1):
            var sample_at := a.lerp(b,float(j)/float(count))
            stations.append(stations[-1]+points[-1].distance_to(sample_at))
            points.append(sample_at)
    const BANDS := 6
    for i in range(points.size()):
        var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
        var across := Vector2(-tangent.y,tangent.x)
        for col in range(BANDS+1):
            var f := float(col)/float(BANDS)*2.0-1.0
            var ribbon_at := points[i]+across*f*1.45
            st.set_uv(ribbon_at/3.0)
            st.set_uv2(Vector2(f,minf(stations[i],stations[-1]-stations[i])))
            st.add_vertex(_ground_at(ribbon_at)+Vector3.UP*0.035)
    for i in range(points.size()-1):
        for j in range(BANDS):
            var a := i*(BANDS+1)+j
            var b := a+BANDS+1
            for v in [a,b,a+1,a+1,b,b+1]:
                st.add_index(v)
    st.generate_normals()
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = "WornServiceTrack"
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(mesh)
    root.set_meta("length_m",stations[-1])

# Distinct working-landscape details, using existing material assets.
# Never place a prop inside a gate, live route or destination access.
func detail_clear(at: Vector2,margin: float) -> bool:
    return not land.farm_access_reserved(at,margin) and not land.farm_service_reserved(at,margin) and not land.farm_turnout_reserved(at,margin) and not land.is_thoroughfare(at.x,at.y,margin) and not land.creek_excludes_planting(at,margin) and not DESTINATIONS.blocks_planting(at,margin) and not EVERYDAY.blocks_planting(at,margin) and not VEHICLES.blocks_planting(land,at,margin) and not SERVICES.blocks_planting(land,at)

func _build_farm_details() -> void:
    var root := Node3D.new()
    root.name = "WorkingLandscapeDetails"
    add_child(root)
    _gravel_segment(root,"LoadingTurnout",PROFILE.FARM_TURNOUT[0],PROFILE.FARM_TURNOUT[1],1.45,PROFILE.FARM_TURNOUT_HALF_WIDTH)
    var rng := RandomNumberGenerator.new()
    rng.seed = 761403
    var margin_poses: Array[Transform3D] = []
    # Small discontinuous sedge clumps along the infiltration margin. Keep
    # the worked ground, turning headlands and existing gate open.
    for i in range(32):
        var at := Vector2(-64.0+rng.randf_range(-0.85,0.85),-150.0+float(i)*0.52+rng.randf_range(-0.15,0.15))
        if i%7==0 or land.crop_drain_weight(at)<0.35 or not detail_clear(at,0.45):
            continue
        var scale_factor := rng.randf_range(0.48,0.82)
        margin_poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(scale_factor,scale_factor,scale_factor)),_ground_at(at)))
    _batch_field(root,"DrainMarginSedges",UNDERSTORY.sedge(1),null,margin_poses)
    root.set_meta("sedge_count",margin_poses.size())
    var timber := WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.56,0.48,0.36)
    var stone := CONCRETE.duplicate() as StandardMaterial3D
    stone.albedo_color = Color(0.64,0.63,0.57)
    var box := GEOMETRY.bevelled_box(Vector3.ONE,0.035)
    var poses: Array[Transform3D] = []
    var trough_at := PROFILE.PASTURE_TROUGH_AT
    if detail_clear(trough_at,1.55):
        # Empty concrete livestock trough with actual hollow geometry. Fit
        # base to the highest corner so the basin never intersects terrain.
        var floor_y := _ground_at(trough_at).y
        var low_y := floor_y
        for dx in [-1.25,1.25]:
            for dz in [-0.42,0.42]:
                var h := _ground_at(trough_at+Vector2(float(dx),float(dz))).y
                floor_y = maxf(floor_y,h)
                low_y = minf(low_y,h)
        var base := Vector3(trough_at.x,floor_y,trough_at.y)
        var depth := floor_y-low_y+0.14
        _timber(root,poses,Transform3D(Basis.IDENTITY,base+Vector3.UP*(0.11-depth*0.5)),Vector3(2.50,depth,0.84))
        for side in [-1.0,1.0]:
            _timber(root,poses,Transform3D(Basis.IDENTITY,base+Vector3(0,0.36,float(side)*0.36)),Vector3(2.50,0.52,0.12))
            _timber(root,poses,Transform3D(Basis.IDENTITY,base+Vector3(float(side)*1.19,0.36,0)),Vector3(0.12,0.52,0.60))
        _batch_field(root,"ConcreteWaterTrough",box,stone,poses)
        root.set_meta("trough_installed",true)
    else:
        root.set_meta("trough_installed",false)
    # Disused pallet stack off the loading aisle, not a searchable container.
    poses = []
    var installed := 0
    for i in range(2):
        var at := PROFILE.FARM_PALLET_PAD.position+Vector2(0.80+float(i)*1.35,1.12)
        if not detail_clear(at,0.80):
            continue
        var high := _ground_at(at).y
        var low := high
        for dx in [-0.58,0.58]:
            for dz in [-0.48,0.48]:
                var h := _ground_at(at+Vector2(float(dx),float(dz))).y
                high = maxf(high,h)
                low = minf(low,h)
        if high-low>0.28:
            continue
        var origin := Vector3(at.x,high,at.y)
        for dx in [-0.47,0.0,0.47]:
            var foot := _ground_at(at+Vector2(float(dx),0))
            var h := high+0.11-foot.y
            _timber(root,poses,Transform3D(Basis.IDENTITY,Vector3(foot.x,foot.y+h*0.5,foot.z)),Vector3(0.10,h,0.95))
        for j in range(5):
            _timber(root,poses,Transform3D(Basis.IDENTITY,origin+Vector3(0,0.135,-0.39+float(j)*0.195)),Vector3(1.16,0.05,0.15))
        installed += 1
    _batch_field(root,"WeatheredLoadingPallets",box,timber,poses)
    root.set_meta("pallets_installed",installed)
    print("MP01_4_DETAILS: sedges=",margin_poses.size()," trough=",root.get_meta("trough_installed")," pallets=",installed)
