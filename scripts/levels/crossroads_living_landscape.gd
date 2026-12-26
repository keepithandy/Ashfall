@tool
extends Node3D
## Crossroads-only vegetation and cultivated homestead detail.
## Geometry is deterministic, shared, and grouped into local culling cells.
## No billboard cards, no collision on soft vegetation, no edits to source prefabs.
const GRASS_LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const LIVING_TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const MUSHROOMS = preload("res://scenes/nature/extra/mushroom_cluster.tscn")
const STONE_SCATTER = preload("res://scenes/nature/extra/stone_scatter.tscn")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SOIL = preload("res://assets/materials/forest_ground_05/albedo.jpg")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const BARK = preload("res://assets/materials/crossroads_bark.tres")
const CELL := 28.0
const GRASS_CELL := 56.0
var land = PROFILE.new()
var rng := RandomNumberGenerator.new()
var grass_placements := 0
var orchard_canopies := 0
var vegetable_gardens := 0
var wood_stores := 0
var grass_batches := 0
var verge_growth_attempts := 0
var verge_growth_placements := 0
var verge_stones := 0
var verge_batches := 0
var understory_count := 0
var understory_batches := 0
var wildflower_patches := 0
var fern_patches := 0
var mushroom_patches := 0
var reed_patches := 0
var moss_stone_patches := 0
var leaf_material: StandardMaterial3D
var garden_soil: StandardMaterial3D
var endgrain: ShaderMaterial

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _build() -> void:
    if has_node("RoadVergeAggregate"):
        return
    rng.seed = 89261
    leaf_material = StandardMaterial3D.new()
    leaf_material.vertex_color_use_as_albedo = true
    leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    leaf_material.roughness = 0.96
    leaf_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    garden_soil = StandardMaterial3D.new()
    garden_soil.albedo_texture = SOIL
    garden_soil.albedo_color = Color(0.66,0.52,0.36)
    garden_soil.roughness = 0.96
    garden_soil.cull_mode = BaseMaterial3D.CULL_DISABLED
    # Terrain-wide coverage replaces the old fixed meadow/grass layers.
    # Preserve stone aggregate, herbs, ferns, sedges and other understory.
    if PROFILE.LOW_VEGETATION and not get_parent().has_node("AshfallGrassCoverage"):
        _meadow()
        _permanent_grass()
    _verge()
    _yards()
    _understory()
    print("CROSSROADS_LIVING: grass=",grass_placements," batches=",grass_batches," orchard=",orchard_canopies," gardens=",vegetable_gardens," wood_stores=",wood_stores)

func _ground(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _yard_point(site: Dictionary,offset_x: float,offset_z: float) -> Vector2:
    return Vector2(float(site["x"])+float(site["side"])*offset_x,float(site["z"])+offset_z)

func _garden_site(site: Dictionary) -> bool:
    return str(site["garden"]) in ["small-vegetable","vegetable","garden","chicken-yard"]

func _garden_center(site: Dictionary) -> Vector2:
    return PROFILE.HILL_KITCHEN_GARDEN if site["name"]=="BlueSillSouth" else _yard_point(site,7.8,9.2)

func _wood_site(site: Dictionary) -> bool:
    return str(site["garden"]) in ["firewood","workyard","stacked-wood","equipment"]

func _grass_clear(at: Vector2) -> bool:
    if land.plot_reserved(at,0.25):
        return false
    if land.cultivated_soil(at,0.45) or land.farm_access_reserved(at,0.25) or land.farm_service_reserved(at,0.25) or land.farm_turnout_reserved(at,0.25) or land.farm_fixture_reserved(at,0.15):
        return false
    if land.terrace_wall_reserved(at,0.18) or land.terrace_access_reserved(at,0.15) or land.garden_swale_reserved(at,0.12):
        return false
    if land.creek_excludes_planting(at,0.25) or land.creek_walk(at,0.25) or land.district_lane_reserved(at,0.35) or land.district_walk_reserved(at,0.25):
        return false
    if EVERYDAY.blocks_planting(at,0.15):
        return false
    if VEHICLES.blocks_planting(land,at,0.15):
        return false
    if DESTINATIONS.blocks_planting(at):
        return false
    if SERVICES.blocks_planting(land,at):
        return false
    if land.distance_to_line(at,PROFILE.MAIN_ROAD)<5.65:
        return false
    if land.distance_to_line(at,PROFILE.WEST_CART_TRACK)<2.25 or land.distance_to_line(at,PROFILE.EAST_FARM_LANE)<2.25 or land.on_blue_sill_walk(at):
        return false
    for site in PROFILE.HOMES:
        var center := Vector2(float(site["x"]),float(site["z"]))
        if at.distance_to(center)>24.0:
            continue
        var d := at-center
        var yaw := float(site["yaw"])
        var local := Vector2(cos(yaw)*d.x-sin(yaw)*d.y,sin(yaw)*d.x+cos(yaw)*d.y)
        var half: Vector2 = land.house_dimensions(str(site["kind"]))*0.5
        # Keep even the modular utility-wing envelope, porch, and rear doors clear.
        if absf(local.x)<half.x+1.6 and absf(local.y)<half.y+2.4:
            return false
        if str(site["kind"])=="lane_brick" and local.x>0.0 and local.x<9.0 and local.y<0.0 and local.y>-7.0:
            return false
        if land.distance_to_line(at,[land.approach_start(site),land.door_approach(site)])<1.35:
            return false
        if _garden_site(site):
            var garden_delta := at-_garden_center(site)
            if absf(garden_delta.x)<2.2 and absf(garden_delta.y)<2.6:
                return false
        if _wood_site(site) and at.distance_to(_yard_point(site,9.0,-10.0))<1.6:
            return false
    return true

func _triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,n: Vector3) -> void:
    st.set_color(tint)
    st.set_normal(n)
    st.add_vertex(a)
    st.set_color(tint)
    st.set_normal(n)
    st.add_vertex(b)
    st.set_color(tint)
    st.set_normal(n)
    st.add_vertex(c)

func _batch(parent: Node3D,label: String,mesh: Mesh,transforms: Array[Transform3D],distance: float) -> MultiMeshInstance3D:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.instance_count = transforms.size()
    for i in range(transforms.size()):
        mm.set_instance_transform(i,transforms[i])
    var visual := MultiMeshInstance3D.new()
    visual.name = label
    visual.multimesh = mm
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visual.visibility_range_end = distance
    parent.add_child(visual)
    return visual

func _meadow() -> void:
    var root := Node3D.new()
    root.name = "MeadowDetail"
    add_child(root)
    var distance_root := Node3D.new()
    distance_root.name = "MeadowDistance"
    add_child(distance_root)
    var meshes: Array[ArrayMesh] = [GRASS_LIBRARY.build(0),GRASS_LIBRARY.build(1),GRASS_LIBRARY.build(2),GRASS_LIBRARY.build(3)]
    var low_meshes: Array[ArrayMesh] = [GRASS_LIBRARY.build(0,true),GRASS_LIBRARY.build(1,true),GRASS_LIBRARY.build(2,true),GRASS_LIBRARY.build(3,true)]
    var cells: Dictionary = {}
    # Dense roadside bands, and softer irregular clusters in the surrounding yards.
    for i in range(15200):
        var z := rng.randf_range(-205.0,205.0)
        var side := -1.0 if i%2==0 else 1.0
        var x: float = land.main_road_x(z)+side*rng.randf_range(5.0,48.0)
        if i%5==0:
            x = side*rng.randf_range(48.0,115.0)
        elif i>=5100:
            # More nearby meadow, not uniform scattered tufts across bare soil.
            x = land.main_road_x(z)+side*rng.randf_range(6.4,19.0)
        if i>=11800:
            # Redistribute the former house-specific grass layer into the village.
            verge_growth_attempts += 1
            x = land.main_road_x(z)+side*rng.randf_range(7.2,48.0)
        var p := Vector2(x,z)
        if not _grass_clear(p):
            continue
        var density: float = land.noise.get_noise_2d(x*5.0,z*5.0)
        var patch: float = land.noise.get_noise_2d(x*15.0+41.0,z*15.0-17.0)
        if density+patch*0.28 < -0.31 and i%4!=0:
            continue
        # Shared silhouettes per spatial cell; only one detail tier is visible
        # at a time. Preserve every authored placement and its transform.
        var cell_x := floori(x/CELL)
        var cell_z := floori(z/CELL)
        var variant := posmod(cell_x*17+cell_z*31,meshes.size())
        if absf(x-land.main_road_x(z))<8.0:
            variant = 0
        elif i>=13600:
            variant = 2 if patch>0.05 else 1
        var key := Vector3i(cell_x,variant,cell_z)
        if not cells.has(key):
            var empty: Array[Transform3D] = []
            cells[key] = empty
        var transforms: Array[Transform3D] = cells[key]
        var scale_factor := rng.randf_range(0.58,1.45)
        var scale_vec := Vector3(scale_factor,rng.randf_range(0.62,1.19),scale_factor*rng.randf_range(0.82,1.13))
        transforms.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(scale_vec),_ground(p)-Vector3.UP*0.025))
        grass_placements += 1
        if i>=13600:
            verge_growth_placements += 1
    # Dedicated independent RNG for the far meadow skirts. Both existing LOD
    # tiers share identical transforms; settings continue to govern range.
    var ridge_rng := RandomNumberGenerator.new()
    ridge_rng.seed = 386113
    for i in range(2800):
        var ridge: Vector4 = PROFILE.LOCAL_RIDGES[i%PROFILE.LOCAL_RIDGES.size()]
        var x := ridge.x+ridge_rng.randf_range(-ridge.z,ridge.z)
        var z := ridge.y+ridge_rng.randf_range(-ridge.w,ridge.w)
        var at := Vector2(x,z)
        if absf(x)>177.0 or absf(z)>207.0 or not _grass_clear(at):
            continue
        if land.noise.get_noise_2d(x*6.0,z*6.0)<-0.24:
            continue
        var cell_x := floori(x/CELL)
        var cell_z := floori(z/CELL)
        var variant := posmod(cell_x*17+cell_z*31,meshes.size())
        var key := Vector3i(cell_x,variant,cell_z)
        if not cells.has(key):
            var empty: Array[Transform3D] = []
            cells[key] = empty
        var transforms: Array[Transform3D] = cells[key]
        var factor := ridge_rng.randf_range(0.62,1.30)
        var ridge_basis := Basis(Vector3.UP,ridge_rng.randf_range(0.0,TAU)).scaled(Vector3(factor,ridge_rng.randf_range(0.65,1.13),factor))
        transforms.append(Transform3D(ridge_basis,_ground(at)-Vector3.UP*0.025))
        grass_placements += 1
    for key in cells:
        var cell: Vector3i = key
        var transforms: Array[Transform3D] = cells[key]
        var label := "Meadow_%d_%d_%d" % [cell.x,cell.y,cell.z]
        _batch(root,label,meshes[cell.y],transforms,36.0)
        var low := _batch(distance_root,label,low_meshes[cell.y],transforms,96.0)
        low.visibility_range_begin = 36.0
        grass_batches += 1

func _permanent_grass() -> void:
    var root := Node3D.new()
    root.name = "PermanentGrass"
    add_child(root)
    var random := RandomNumberGenerator.new()
    random.seed = 310847
    var cells: Dictionary = {}
    var village_size := Vector2(PROFILE.WIDTH,PROFILE.DEPTH)
    _plant_grass_cover(cells,Rect2(-village_size*0.5,village_size),2.25,false,random)
    for field in ["NorthernFields","SouthernFields","WesternFields","EasternFields"]:
        var axes: Array = land.field_axes(field)
        var xs: PackedFloat32Array = axes[0]
        var zs: PackedFloat32Array = axes[1]
        var start := Vector2(xs[0],zs[0])
        var finish := Vector2(xs[-1],zs[-1])
        _plant_grass_cover(cells,Rect2(start,finish-start),8.0,true,random)

    var meadow_grass := GRASS_LIBRARY.build(1,true)
    var clumps := 0
    for key in cells:
        var cell: Vector2i = key
        var transforms: Array[Transform3D] = cells[cell]
        var batch := _batch(root,"Grass_%d_%d" % [cell.x,cell.y],meadow_grass,transforms,76.0)
        batch.visibility_range_end_margin = 8.0
        clumps += transforms.size()
    print("CROSSROADS_PERMANENT_GRASS: clumps=",clumps," batches=",cells.size())

func _plant_grass_cover(cells: Dictionary,area: Rect2,spacing: float,countryside: bool,random: RandomNumberGenerator) -> void:
    var columns := ceili(area.size.x/spacing)
    var rows := ceili(area.size.y/spacing)
    var cell_size := area.size/Vector2(columns,rows)
    for row in range(rows):
        for col in range(columns):
            var offset := Vector2(col+random.randf_range(0.13,0.87),row+random.randf_range(0.13,0.87))
            var at := area.position+offset*cell_size
            if countryside:
                if absf(at.x-land.main_road_x(at.y))<6.7:
                    continue
            elif not _grass_clear(at) or land.is_thoroughfare(at.x,at.y,0.25):
                continue
            var key := Vector2i(floori(at.x/GRASS_CELL),floori(at.y/GRASS_CELL))
            if not cells.has(key):
                var empty: Array[Transform3D] = []
                cells[key] = empty
            var transforms: Array[Transform3D] = cells[key]
            var spread := random.randf_range(1.40,1.92) * (1.28 if countryside else 1.0)
            var scale_vec := Vector3(spread,random.randf_range(0.67,1.02),spread)
            var understory_basis := Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(scale_vec)
            transforms.append(Transform3D(understory_basis,_ground(at)-Vector3.UP*0.027))

func _leaf(st: SurfaceTool,center: Vector3,axis: Vector3,width_axis: Vector3,length: float,width: float,tint: Color) -> void:
    # Six triangles follow the pointed ovate outline and folded central vein.
    var start := center-axis*length*0.52
    var end := center+axis*length*0.48
    var left := center-width_axis*width*0.50-axis*length*0.08
    var right := center+width_axis*width*0.50-axis*length*0.08
    var left_tip := center-width_axis*width*0.32+axis*length*0.22
    var right_tip := center+width_axis*width*0.32+axis*length*0.22
    var n := axis.cross(width_axis).normalized()
    if n.y<0.0:
        n = -n
    var vein := center+n*width*0.13
    _triangle(st,start,left,vein,tint.darkened(0.09),n)
    _triangle(st,left,left_tip,vein,tint,n)
    _triangle(st,left_tip,end,vein,tint,n)
    _triangle(st,start,vein,right,tint,n)
    _triangle(st,right,vein,right_tip,tint.lightened(0.035),n)
    _triangle(st,right_tip,vein,end,tint.lightened(0.055),n)

func _orchards() -> void:
    var crown := LIVING_TREES.crown("broadleaf")
    var distance_crown := LIVING_TREES.crown("broadleaf",true)
    var plots := get_node_or_null("../HomesteadBoundaries/Homesteads")
    if plots == null:
        return
    for plot in plots.get_children():
        for item in plot.get_children():
            var tree := item as Node3D
            if tree==null or not str(tree.name).begins_with("OldYardTree"):
                continue
            LIVING_TREES.ground_roots(tree,land)
            if (orchard_canopies+1)%5==0 and str(tree.name).ends_with("1"):
                # Leave occasional naturally bare trees, not an entire dead orchard.
                continue
            var foliage := MeshInstance3D.new()
            foliage.name = "SummerCrown"
            foliage.mesh = crown
            foliage.scale = Vector3(0.85+float(orchard_canopies%3)*0.07,0.94,0.85+float(orchard_canopies%3)*0.07)
            foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            foliage.visibility_range_end = 185.0
            tree.add_child(foliage)
            LIVING_TREES.add_distance_tier(tree,foliage,distance_crown,68.0)
            orchard_canopies += 1

func _cabbage_mesh() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(leaf_material)
    # Layered, folded rosette leaves with paler inner growth and darker outer leaves.
    for i in range(17):
        var angle := float(i)*2.399963
        var ring := 0 if i<9 else 1
        var outward := Vector3(cos(angle),0,sin(angle))
        var axis := (outward+Vector3.UP*(0.34 if ring==0 else 0.85)).normalized()
        var side := Vector3(-outward.z,0,outward.x)
        var center := outward*(0.13 if ring==0 else 0.07)+Vector3.UP*(0.09 if ring==0 else 0.17)
        var tint := Color(0.21,0.29,0.17).lerp(Color(0.37,0.45,0.28),float(ring)*0.65+rng.randf()*0.25)
        _leaf(st,center,axis,side,0.29 if ring==0 else 0.20,0.20 if ring==0 else 0.13,tint)
    return st.commit()

func _garden(parent: Node3D,site: Dictionary,plant: ArrayMesh) -> void:
    var center := _garden_center(site)
    var root := Node3D.new()
    root.name = str(site["name"])+"_KitchenGarden"
    parent.add_child(root)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var soil_finish := garden_soil.duplicate() as StandardMaterial3D
    var purpose := str(site["garden"])
    if purpose=="chicken-yard":
        soil_finish.albedo_color = Color(0.57,0.48,0.35)
    elif purpose=="garden":
        soil_finish.albedo_color = Color(0.52,0.41,0.29)
    st.set_material(soil_finish)
    # Small raised, terrain-following cultivated strips separated by earthen paths.
    var plants: Array[Transform3D] = []
    var row_count := 2 if purpose=="small-vegetable" else 3
    var row_spacing := 0.89 if purpose=="chicken-yard" else 0.96
    for row in range(row_count):
        var x := center.x-(float(row_count)-1.0)*row_spacing*0.5+float(row)*row_spacing
        for seg in range(8):
            var z := center.y-1.8+float(seg)*0.45
            var points := [Vector2(x-0.32,z),Vector2(x+0.32,z),Vector2(x-0.32,z+0.45),Vector2(x+0.32,z+0.45)]
            for index in [0,1,2,1,3,2]:
                var p: Vector2 = points[index]
                st.set_uv(p*0.70)
                st.set_normal(Vector3.UP)
                st.add_vertex(_ground(p)+Vector3.UP*0.045)
        for col in range(6):
            var missing_stride := 4 if purpose=="chicken-yard" else (5 if purpose=="garden" else 7)
            if (row+col+int(site["z"]))%missing_stride==0:
                continue
            var p := Vector2(x+rng.randf_range(-0.07,0.07),center.y-1.55+float(col)*0.59)
            plants.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3.ONE*rng.randf_range(0.8,1.1)),_ground(p)+Vector3.UP*0.045))
    var soil := MeshInstance3D.new()
    soil.name = "CultivatedRows"
    soil.mesh = st.commit()
    root.add_child(soil)
    _batch(root,"VegetableRosettes",plant,plants,65.0)
    vegetable_gardens += 1

func _wood_store(parent: Node3D,site: Dictionary) -> void:
    var root := StaticBody3D.new()
    root.name = str(site["name"])+"_SeasonedFirewood"
    var center := _yard_point(site,9.0,-10.0)
    root.position = _ground(center)
    # Keep the stack level and above the highest sampled ground under
    # its footprint. Individual timber bearers extend to the low ground.
    var highest := root.position.y
    for u in [-0.82,0.0,0.82]:
        for v in [-0.585,0.0,0.585]:
            highest = maxf(highest,land.surface_height_at(center.x+float(u),center.y+float(v)))
    root.position.y = highest
    root.set_meta("support_datum",highest)
    root.collision_layer = 1
    root.collision_mask = 0
    parent.add_child(root)
    var wood := WOOD.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.72,0.58,0.39)
    var cut := CylinderMesh.new()
    cut.top_radius = 0.13
    cut.bottom_radius = 0.145
    cut.height = 0.94
    cut.radial_segments = 12
    cut.rings = 1
    cut.material = BARK
    if endgrain==null:
        var shader := Shader.new()
        shader.code = "shader_type spatial; varying vec3 p; void vertex(){p=VERTEX;} void fragment(){float r=length(p.xz*vec2(1.0,1.12)); float grain=sin(r*175.0+sin(p.x*40.0)*0.7+sin(p.z*31.0)*0.7); ALBEDO=mix(vec3(0.36,0.23,0.12),vec3(0.70,0.51,0.28),smoothstep(-0.65,0.85,grain)); ROUGHNESS=0.94;}"
        endgrain = ShaderMaterial.new()
        endgrain.shader = shader
    var cap := CylinderMesh.new()
    cap.top_radius = 0.124
    cap.bottom_radius = 0.124
    cap.height = 0.009
    cap.radial_segments = 12
    cap.material = endgrain
    var logs: Array[Transform3D] = []
    var caps: Array[Transform3D] = []
    var align := Basis(Vector3.RIGHT,PI*0.5)
    for row in range(3):
        for col in range(6-row):
            var log_center := Vector3((float(col)-float(5-row)*0.5)*0.27,0.21+float(row)*0.235,rng.randf_range(-0.075,0.075))
            logs.append(Transform3D(align,log_center))
            for side in [-1.0,1.0]:
                caps.append(Transform3D(align,log_center+Vector3(0,0,float(side)*0.474)))
    _batch(root,"StackedLogs",cut,logs,85.0)
    _batch(root,"CutEndGrain",cap,caps,85.0)
    for x in [-0.53,0.53]:
        var bearer := MeshInstance3D.new()
        bearer.name = "RaisedTimberBearer"
        var box := BoxMesh.new()
        box.size = Vector3(0.17,0.10,1.18)
        box.material = wood
        bearer.mesh = box
        bearer.position = Vector3(x,0.05,0)
        root.add_child(bearer)
        for z in [-0.48,0.48]:
            var ground: float = land.surface_height_at(center.x+float(x),center.y+float(z))
            var gap := maxf(0.05,highest-ground+0.05)
            var foot := MeshInstance3D.new()
            foot.name = "GroundedBearerFoot"
            var support := BoxMesh.new()
            support.size = Vector3(0.22,gap,0.25)
            support.material = wood
            foot.mesh = support
            foot.position = Vector3(x,-gap*0.5,z)
            root.add_child(foot)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.64,0.85,1.17)
    hit.shape = shape
    hit.position.y = 0.425
    root.add_child(hit)
    wood_stores += 1

func _yards() -> void:
    var root := Node3D.new()
    root.name = "HomesteadLife"
    add_child(root)
    var plant := _cabbage_mesh()
    for site in PROFILE.HOMES:
        if _garden_site(site):
            _garden(root,site,plant)
        elif _wood_site(site):
            _wood_store(root,site)

func _verge() -> void:
    # Sparse, irregular aggregate at the existing asphalt/soil transition.
    # One shared low-poly mesh, batched in local cells; no new colliders.
    var root := Node3D.new()
    root.name = "RoadVergeAggregate"
    add_child(root)
    var stone := SphereMesh.new()
    stone.radius = 0.5
    stone.height = 1.0
    stone.radial_segments = 5
    stone.rings = 2
    var stone_mat := StandardMaterial3D.new()
    stone_mat.albedo_color = Color(0.40,0.38,0.32)
    stone_mat.roughness = 0.98
    stone.material = stone_mat
    var random := RandomNumberGenerator.new()
    random.seed = 73172
    var cells: Dictionary = {}
    for i in range(1100):
        var z := random.randf_range(-190.0,190.0)
        var side := -1.0 if i%2==0 else 1.0
        var x: float = land.main_road_x(z)+side*random.randf_range(3.08,4.05)
        var at := Vector2(x,z)
        if PROFILE.police_station_excludes_planting(at,0.15) or DESTINATIONS.blocks_planting(at) or SERVICES.blocks_planting(land,at):
            continue
        var on_approach := false
        for site in PROFILE.HOMES:
            if land.distance_to_line(at,[land.approach_start(site),land.door_approach(site)])<0.85:
                on_approach = true
                break
        if on_approach:
            continue
        var cell := floori(z/28.0)
        if not cells.has(cell):
            var group: Array[Transform3D] = []
            cells[cell] = group
        var transforms: Array[Transform3D] = cells[cell]
        var span := random.randf_range(0.035,0.12)
        var scale_vec := Vector3(span,span*random.randf_range(0.28,0.55),span*random.randf_range(0.60,1.10))
        var point := _ground(at)+Vector3.UP*0.046
        transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(scale_vec),point))
        verge_stones += 1
    for key in cells:
        var transforms: Array[Transform3D] = cells[key]
        _batch(root,"Aggregate_%d" % int(key),stone,transforms,54.0)
        verge_batches += 1

func _herb_mesh() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(leaf_material)
    # Low mixed clover-like leaves with tiny ivory flower heads. Muted,
    # not a bright decorative flowerbed; geometry is close-range only.
    for i in range(14):
        var angle := float(i)*2.399963
        var radial := Vector3(cos(angle),0,sin(angle))
        var center := radial*(0.11+float(i%4)*0.085)
        for j in range(3):
            var theta := angle+float(j)*TAU/3.0
            var axis := Vector3(cos(theta),0.28,sin(theta)).normalized()
            var side := axis.cross(Vector3.UP).normalized()
            var tint := Color(0.24,0.36,0.19).lerp(Color(0.37,0.45,0.25),float((i+j)%5)/4.0)
            _leaf(st,center+axis*0.07+Vector3.UP*(0.035+float(i%3)*0.024),axis,side,0.16,0.105,tint)
        if i%5==0:
            var top := center+Vector3.UP*0.18
            var n := Vector3.UP
            _triangle(st,center+Vector3(0.012,0,0),top,center-Vector3(0.012,0,0),Color(0.29,0.37,0.19),Vector3.FORWARD)
            for j in range(5):
                var a := TAU*float(j)/5.0
                var dir := Vector3(cos(a),0,sin(a))
                var tangent := Vector3(-dir.z,0,dir.x)
                _triangle(st,top,top+dir*0.026+tangent*0.014,top+dir*0.038,Color(0.78,0.77,0.64),n)
                _triangle(st,top,top+dir*0.038,top+dir*0.026-tangent*0.014,Color(0.78,0.77,0.64),n)
    return st.commit()

func _understory() -> void:
    var root := Node3D.new()
    root.name = "LivingUnderstory"
    add_child(root)
    var random := RandomNumberGenerator.new()
    random.seed = 841532
    var props := {"Mushroom":MUSHROOMS,"Stone":STONE_SCATTER}
    var cell_placements: Dictionary = {}
    # Choose habitat patches then scatter neighbors within each patch. Ferns
    # and fungi favor woodland edges; low herbs and grasses favor verges.
    for i in range(310):
        var side := -1.0 if i%2==0 else 1.0
        var z := random.randf_range(-195.0,195.0)
        var x: float = land.main_road_x(z)+side*random.randf_range(7.2,21.0)
        var kind := "Herb"
        if i%4==0:
            x = side*random.randf_range(52.0,82.0)
            kind = "Mushroom" if i%12==0 else "Fern"
        elif i%7==0:
            x = land.main_road_x(z)+side*random.randf_range(6.7,9.0)
            kind = "Reed"
        elif i%9==0:
            kind = "Stone"
        var center := Vector2(x,z)
        for j in range(5 if kind=="Herb" else 3):
            var angle := random.randf_range(0.0,TAU)
            var p := center+Vector2(cos(angle),sin(angle))*random.randf_range(0.0,1.9)
            if not _grass_clear(p) or land.is_thoroughfare(p.x,p.y,0.3):
                continue
            # Keep the lane and drainage lines readable; no tall foliage
            # near the field board, shop entrances or door approaches.
            if kind=="Reed" and absf(p.x-land.main_road_x(p.y))<6.7:
                continue
            if not PROFILE.LOW_VEGETATION and not props.has(kind):
                continue
            var key := "%s|%d|%d" % [kind,floori(p.x/42.0),floori(p.y/42.0)]
            if not cell_placements.has(key):
                var list: Array[Transform3D] = []
                cell_placements[key] = list
            var transforms: Array[Transform3D] = cell_placements[key]
            var scale_factor := random.randf_range(0.65,1.20)
            if kind=="Reed":
                scale_factor *= 0.60
            transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3.ONE*scale_factor),_ground(p)-Vector3.UP*0.016))
            understory_count += 1
            match kind:
                "Herb": wildflower_patches += 1
                "Fern": fern_patches += 1
                "Mushroom": mushroom_patches += 1
                "Reed": reed_patches += 1
                "Stone": moss_stone_patches += 1
    var herbs := _herb_mesh()
    for key in cell_placements:
        var kind := str(key).get_slice("|",0)
        var transforms: Array[Transform3D] = cell_placements[key]
        var label := str(key).replace("|","_")
        var variant := posmod(str(key).hash(),2)
        match kind:
            "Herb":
                _batch(root,"Herb_"+label,herbs,transforms,66.0)
            "Fern":
                _batch(root,label+"_0",UNDERSTORY.fern(variant),transforms,74.0)
            "Reed":
                _batch(root,label+"_0",UNDERSTORY.sedge(variant),transforms,74.0)
            _:
                continue
        understory_batches += 1
    for kind in props:
        var packed: PackedScene = props[kind]
        var sample := packed.instantiate() as Node3D
        var visuals := sample.find_children("*","MeshInstance3D",true,false)
        for key in cell_placements:
            if not str(key).begins_with(str(kind)+"|"):
                continue
            var transforms: Array[Transform3D] = cell_placements[key]
            for i in range(visuals.size()):
                var source := visuals[i] as MeshInstance3D
                if source.mesh==null:
                    continue
                var local := source.transform
                var ancestor := source.get_parent()
                while ancestor is Node3D and ancestor!=sample:
                    local = (ancestor as Node3D).transform*local
                    ancestor = ancestor.get_parent()
                var placements: Array[Transform3D] = []
                for placement in transforms:
                    placements.append(placement*local)
                var batch := _batch(root,str(key).replace("|","_")+"_%d" % i,source.mesh,placements,74.0)
                batch.material_override = STYLE.material_for(source.material_override)
                understory_batches += 1
        sample.free()
    print("CROSSROADS_UNDERSTORY: herbs=",wildflower_patches," ferns=",fern_patches," fungi=",mushroom_patches," reeds=",reed_patches," stones=",moss_stone_patches," batches=",understory_batches)
