@tool
extends Node3D
const CARDBOARD = preload("res://scripts/architecture/cardboard_box.gd")
## Recently abandoned everyday rural life. Low foliage is decorative.
## Sheds use real solid walls and an open entrance; preserve existing routes.
const PUBLIC_FINISH = preload("res://scripts/architecture/production_public_finish.gd")
const SAFEHOUSE = preload("res://scripts/levels/crossroads_safehouse.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const GAP_GRASS = preload("res://scripts/environment/ashfall_grass_library.gd")
const GAP_UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const ROOF = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const PLASTER = preload("res://assets/materials/crossroads/grey_plaster.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const SHEDS := [
    {"name":"GardenToolShelter","at":Vector2(-21.5,135.0),"yaw":PI*0.5},
    {"name":"WoodcuttersStore","at":Vector2(-23.0,99.5),"yaw":PI*0.5},
    {"name":"NorthernGardenStore","at":Vector2(22.0,-168.5),"yaw":-PI*0.5}
]
const HALL_AT := Vector2(27,42)
const GREEN_AT := Vector2(17,48)
const NORTH_STOP_AT := Vector2(-16,-163)
var land = PROFILE.new()
var public_buildings := 0
var public_spaces := 0
var public_paths := 0
var public_benches := 0
var sheds := 0
var hedges := 0
var leaf_patches := 0
var bicycles := 0
var bins := 0
var abandoned_yards := 0
var public_story_scenes := 0
var shaped_bins := 0
var bin_mesh: ArrayMesh
var debris_pieces := 0
var gap_shrubs := 0
var gap_grass := 0
var gap_ferns := 0
var gap_sedges := 0
var gap_sites := 0
var shed_searchables: Dictionary = {}
var waste_paper: StandardMaterial3D
var rusted_iron: StandardMaterial3D
var mesh_cache: Dictionary = {}
var timber: StandardMaterial3D
var roof: StandardMaterial3D
var iron: StandardMaterial3D
var rubber: StandardMaterial3D
var paint: StandardMaterial3D
var cement: StandardMaterial3D

static func blocks_planting(at: Vector2,margin: float=0.0) -> bool:
    if SAFEHOUSE.blocks_planting(at,margin):
        return true
    # Potting station outside the benchmark cultivated strips.
    if at.distance_to(Vector2(-36.85,151.75))<0.83+margin:
        return true
    # Rainwater collection beside the benchmark downpipe; keep grass out.
    if at.distance_to(Vector2(-35.77,137.70))<0.73+margin:
        return true
    # Concrete wheel tracks at the benchmark property.
    if at.x>-23.1-margin and at.x<-20.2+margin and at.y>147.2-margin and at.y<154.1+margin:
        return true
    if absf(at.x-HALL_AT.x)<4.0+margin and absf(at.y-HALL_AT.y)<4.8+margin:
        return true
    if absf(at.x-GREEN_AT.x)<3.4+margin and absf(at.y-GREEN_AT.y)<2.8+margin:
        return true
    if at.x>6.0-margin and at.x<24.5+margin and absf(at.y-42.0)<0.95+margin:
        return true
    if at.x>16.0-margin and at.x<18.0+margin and at.y>42.0-margin and at.y<48.0+margin:
        return true
    if absf(at.y-NORTH_STOP_AT.y)<1.25+margin and at.x>-18.8-margin and at.x<-7.4+margin:
        return true
    if at.distance_to(NORTH_STOP_AT)<2.5+margin:
        return true
    for site in SHEDS:
        var center: Vector2 = site["at"]
        if absf(at.x-center.x)<3.55+margin and absf(at.y-center.y)<1.7+margin:
            return true
    return false

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _mat(tint: Color,roughness: float=0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.roughness = roughness
    m.metallic_specular = 0.12
    return m

func _ground(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false,angle: Vector3=Vector3.ZERO) -> void:
    var parent := root
    if solid:
        var body := StaticBody3D.new()
        body.name = label+"Collision"
        if label in PUBLIC_FINISH.WALL_PARTS:
            body.set_meta("public_wall",label)
        body.position = at
        body.rotation = angle
        body.collision_layer = 1
        body.collision_mask = 0
        root.add_child(body)
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        body.add_child(hit)
        parent = body
    var key := str(size)
    if not mesh_cache.has(key):
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh_cache[key] = mesh
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh_cache[key] as Mesh
    part.material_override = material
    if label == "ShelfBox" and not solid:
        CARDBOARD.apply_to(part,size)
    if not solid:
        part.position = at
        part.rotation = angle
    parent.add_child(part)

func _tube(root: Node3D,label: String,a: Vector3,b: Vector3,radius: float,mat: Material) -> void:
    var mesh := CylinderMesh.new()
    mesh.height = a.distance_to(b)
    mesh.bottom_radius = radius
    mesh.top_radius = radius
    mesh.radial_segments = 10
    mesh.rings = 1
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.material_override = mat
    part.position = (a+b)*0.5
    part.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
    root.add_child(part)

func _shed(site: Dictionary) -> void:
    var at: Vector2 = site["at"]
    var root := Node3D.new()
    root.name = str(site["name"])
    var high := -INF
    var low := INF
    for x in [-1.7,0.0,1.7]:
        for z in [-1.35,0.0,1.35]:
            var h: float = land.surface_height_at(at.x+x,at.y+z)
            high = maxf(high,h)
            low = minf(low,h)
    root.position = Vector3(at.x,high+0.04,at.y)
    root.rotation.y = float(site["yaw"])
    add_child(root)
    var depth := maxf(0.12,high-low+0.12)
    _box(root,"GroundedSlab",Vector3(0,-depth*0.5,0),Vector3(2.7,depth,3.4),cement,true)
    _box(root,"RearWall",Vector3(0,1.10,-1.62),Vector3(2.7,2.20,0.16),timber,true)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(root,"SideWall",Vector3(s*1.27,1.10,0),Vector3(0.16,2.20,3.4),timber,true)
        _box(root,"DoorJamb",Vector3(s*1.04,1.10,1.62),Vector3(0.62,2.20,0.16),timber,true)
        for i in range(9):
            _box(root,"WallBatten",Vector3(s*1.366,1.07,-1.48+float(i)*0.36),Vector3(0.045,2.12,0.048),timber)
    _box(root,"DoorHeader",Vector3(0,2.10,1.62),Vector3(1.48,0.20,0.16),timber,true)
    root.set_meta("interior_size",Vector2(2.7,3.4))
    root.set_meta("tool_shelter",true)
    root.set_meta("entry_edge",1.70)
    _entry_ramp(root,1.68,3.35,0.70,cement)
    for side in [-1.0,1.0]:
        _box(root,"EaveClosure",Vector3(float(side)*1.27,2.23,0),Vector3(0.16,0.12,3.4),timber)
    _box(root,"FrontFascia",Vector3(0,2.24,1.68),Vector3(2.7,0.15,0.12),timber)
    _box(root,"LeanToRoof",Vector3(0,2.26,0),Vector3(3.02,0.12,3.80),roof,false,Vector3(-0.045,0,0))
    _box(root,"RearShelf",Vector3(0,0.78,-1.27),Vector3(2.28,0.09,0.43),timber,true)
    for x in [-1.0,1.0]:
        _box(root,"ShelfLeg",Vector3(x,0.37,-1.27),Vector3(0.075,0.74,0.075),timber)
    # Tools leaning against rear wall, not scattered in the entrance.
    for i in range(3):
        var x := -0.85+float(i)*0.32
        _tube(root,"ToolHandle",Vector3(x,0.09,-1.47),Vector3(x+0.10,1.64,-1.55),0.024,timber)
        _box(root,"ToolBlade",Vector3(x,0.14,-1.44),Vector3(0.16,0.22,0.035),iron)
    for i in range(2):
        _box(root,"ShelfBox",Vector3(0.42+float(i)*0.38,0.935,-1.29),Vector3(0.32,0.22,0.31),timber,i==0)
    var storage := root.get_node("ShelfBoxCollision") as StaticBody3D
    var id := "shed_"+str(root.name)
    storage.set_meta("expedition_target",id)
    shed_searchables[id] = storage
    _box(storage,"BoxLid",Vector3(0,0.115,0),Vector3(0.35,0.035,0.33),timber)
    _box(storage,"BoxPull",Vector3(0,0.015,0.17),Vector3(0.11,0.025,0.025),iron)
    sheds += 1

func _bike(root: Node3D,at: Vector2,yaw: float) -> void:
    var cycle := Node3D.new()
    cycle.name = "ParkedBicycle"
    cycle.position = _ground(at)+Vector3.UP*0.006
    cycle.rotation.y = yaw
    root.add_child(cycle)
    for z in [-0.57,0.57]:
        var wheel_at := Vector3(0,0.34,float(z))
        var tyre := TorusMesh.new()
        tyre.inner_radius = 0.295
        tyre.outer_radius = 0.34
        tyre.rings = 24
        tyre.ring_segments = 8
        var part := MeshInstance3D.new()
        part.name = "BicycleTyre"
        part.mesh = tyre
        part.material_override = rubber
        part.rotation.z = PI*0.5
        part.position = wheel_at
        cycle.add_child(part)
        for i in range(12):
            var a := float(i)*TAU/12.0
            _tube(cycle,"Spoke",wheel_at,wheel_at+Vector3(0,cos(a)*0.295,sin(a)*0.295),0.004,iron)
    var crank := Vector3(0,0.39,0)
    var seat := Vector3(0,0.87,-0.20)
    var head := Vector3(0,0.83,0.43)
    for pair in [[crank,seat],[seat,head],[head,crank],[seat,Vector3(0,0.34,-0.57)],[crank,Vector3(0,0.34,-0.57)],[head,Vector3(0,0.34,0.57)]]:
        _tube(cycle,"FrameTube",pair[0],pair[1],0.022,paint)
    _tube(cycle,"SeatPost",seat,seat+Vector3.UP*0.11,0.018,iron)
    _box(cycle,"Saddle",seat+Vector3.UP*0.12,Vector3(0.17,0.055,0.25),rubber)
    _tube(cycle,"Handlebar",head+Vector3.UP*0.14+Vector3.LEFT*0.29,head+Vector3.UP*0.14+Vector3.RIGHT*0.29,0.018,iron)
    _tube(cycle,"Stand",Vector3(0,0.40,-0.24),Vector3(-0.22,0.01,-0.30),0.012,iron)
    bicycles += 1

func _bin_shell() -> ArrayMesh:
    # Slightly tapered moulded waste-bin body with softened corner profile.
    # Existing footprint and absence of additional obstruction are preserved.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings: Array[PackedVector3Array] = []
    for section in [Vector3(0.19,0.035,0.185),Vector3(0.205,0.12,0.20),Vector3(0.238,0.79,0.23),Vector3(0.24,0.835,0.235)]:
        var corners := PackedVector3Array()
        var x: float = section.x
        var z: float = section.z
        var y: float = section.y
        var bevel := 0.032
        for q in [Vector2(-x+bevel,-z),Vector2(x-bevel,-z),Vector2(x,-z+bevel),Vector2(x,z-bevel),Vector2(x-bevel,z),Vector2(-x+bevel,z),Vector2(-x,z-bevel),Vector2(-x,-z+bevel)]:
            corners.append(Vector3(q.x,y,q.y))
        rings.append(corners)
    for row in range(rings.size()-1):
        for i in range(8):
            var j := (i+1)%8
            var a: Vector3 = rings[row][i]
            var b: Vector3 = rings[row][j]
            var c: Vector3 = rings[row+1][i]
            var d: Vector3 = rings[row+1][j]
            var normal := (c-a).cross(b-a).normalized()
            # Godot front faces are clockwise; this is the outward face.
            var vertices: Array[Vector3] = [a,b,c,b,d,c]
            var us := [float(i)/8.0,float(i+1)/8.0,float(i)/8.0,float(i+1)/8.0,float(i+1)/8.0,float(i)/8.0]
            for k in range(vertices.size()):
                st.set_normal(normal)
                st.set_uv(Vector2(us[k],vertices[k].y))
                st.add_vertex(vertices[k])
    # Body is capped by the existing separate lid.
    return st.commit()

func _bin(root: Node3D,at: Vector2) -> void:
    var bin := Node3D.new()
    bin.name = "HouseholdWasteBin"
    bin.position = _ground(at)
    root.add_child(bin)
    if bin_mesh==null:
        bin_mesh = _bin_shell()
    var shell := MeshInstance3D.new()
    shell.name = "MouldedBinBody"
    shell.mesh = bin_mesh
    var plastic := paint.duplicate() as StandardMaterial3D
    plastic.albedo_color = Color(0.26,0.31,0.25)
    plastic.roughness = 0.94
    shell.material_override = plastic
    bin.add_child(shell)
    _box(bin,"LidRim",Vector3(0,0.818,0),Vector3(0.50,0.028,0.49),plastic)
    for side in [-1.0,1.0]:
        _box(bin,"Hinge",Vector3(float(side)*0.16,0.85,-0.245),Vector3(0.065,0.047,0.07),iron)
        _box(bin,"MouldedGrip",Vector3(float(side)*0.222,0.65,0),Vector3(0.018,0.045,0.16),plastic)
    shaped_bins += 1
    _box(bin,"HingedLid",Vector3(0,0.865,0),Vector3(0.52,0.065,0.51),paint)
    _tube(bin,"Handle",Vector3(-0.20,0.78,-0.26),Vector3(0.20,0.78,-0.26),0.025,iron)
    for x in [-0.24,0.24]:
        _tube(bin,"BinWheel",Vector3(x-0.035,0.075,-0.17),Vector3(x+0.035,0.075,-0.17),0.075,rubber)
    bins += 1

func _batch(root: Node3D,label: String,mesh: Mesh,placements: Array[Transform3D],distance: float) -> void:
    if placements.is_empty():
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = placements.size()
    for i in range(placements.size()):
        multi.set_instance_transform(i,placements[i])
    var visual := MultiMeshInstance3D.new()
    visual.name = label
    visual.multimesh = multi
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visual.visibility_range_end = distance
    root.add_child(visual)

func _leaf_litter() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := _mat(Color.WHITE)
    material.vertex_color_use_as_albedo = true
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(material)
    var random := RandomNumberGenerator.new()
    random.seed = 58272
    for i in range(22):
        var center := Vector3(random.randf_range(-0.42,0.42),random.randf_range(0.014,0.026),random.randf_range(-0.42,0.42))
        var a := random.randf_range(0.0,TAU)
        var axis := Vector3(cos(a),0,sin(a))
        var side := Vector3(-axis.z,0,axis.x)
        var length := random.randf_range(0.035,0.08)
        var tint := Color(0.28,0.23,0.13).lerp(Color(0.48,0.43,0.24),random.randf())
        for p in [center-axis*length,center+side*length*0.45,center+axis*length,center-axis*length,center+axis*length,center-side*length*0.45]:
            st.set_color(tint)
            st.set_normal(Vector3.UP)
            st.add_vertex(p)
    return st.commit()

func _yards() -> void:
    var bush := TREES.crown("shrub")
    var irregular_bush := TREES.crown("shrub",false,false,1)
    var litter := _leaf_litter()
    var random := RandomNumberGenerator.new()
    random.seed = 48291
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var root := Node3D.new()
        root.name = str(site["name"])+"EverydayYard"
        add_child(root)
        var side := float(site["side"])
        var z: float = site["z"]
        var x: float = site["x"]
        var front: float = land.plot_front_x(site,i)
        var gate: Vector2 = land.door_approach(site)
        var shrub_transforms: Array[Transform3D] = []
        var litter_transforms: Array[Transform3D] = []
        for j in range(14):
            var dz := -11.2+float(j)*1.66
            var at := Vector2(front+side*1.1,z+dz)
            if absf(dz)>float(site.get("yard_half",13.0)) or absf(at.y-gate.y)<3.8 or blocks_planting(at,0.65) or SERVICES.blocks_planting(land,at):
                continue
            if j%4!=0:
                var scale_factor := random.randf_range(0.70,1.15)
                shrub_transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(-PI,PI)).scaled(Vector3.ONE*scale_factor),_ground(at)))
                hedges += 1
        for j in range(18):
            var at := Vector2(x+side*random.randf_range(9.8,15.0),z+random.randf_range(-10.0,10.0))
            if blocks_planting(at) or SERVICES.blocks_planting(land,at) or land.terrace_access_reserved(at,0.20) or land.terrace_wall_reserved(at,0.20) or land.garden_swale_reserved(at,0.20):
                continue
            litter_transforms.append(Transform3D(Basis(Vector3.UP,random.randf_range(-PI,PI)),_ground(at)))
            leaf_patches += 1
        _batch(root,"LivingHedgerow",irregular_bush if i%2==1 else bush,shrub_transforms,95.0)
        _batch(root,"OrchardLeafLitter",litter,litter_transforms,42.0)
        _abandoned_yard(root,site,front,gate,i)
        var at := Vector2(front+side*2.0,z-7.0)
        if i%3==1 and not blocks_planting(at,0.8) and not SERVICES.blocks_planting(land,at):
            _bike(root,at,PI*0.5)
        var bin_at := Vector2(front+side*0.8,gate.y-3.5)
        if i%2==0 and not blocks_planting(bin_at,0.5) and not SERVICES.blocks_planting(land,bin_at):
            _bin(root,bin_at)

func _abandoned_yard(root: Node3D,site: Dictionary,front: float,gate: Vector2,index: int) -> void:
    # Low-profile ground-sampled litter outside the gate and entrance corridor.
    # Each property has a distinct composition; no new blocking collision.
    var side := float(site["side"])
    var random := RandomNumberGenerator.new()
    random.seed = 871201+index*137
    var placed := 0
    for i in range(9):
        var offset := random.randf_range(4.8,9.3)*(1.0 if i%2==0 else -1.0)
        var at := Vector2(front+side*random.randf_range(0.65,1.35),gate.y+offset)
        if blocks_planting(at,0.4) or SERVICES.blocks_planting(land,at) or VEHICLES.blocks_planting(land,at) or DESTINATIONS.blocks_planting(at,0.4):
            continue
        var center := _ground(at)
        var turn := Vector3(0,random.randf_range(-PI,PI),0)
        match (index+i)%4:
            0:
                _box(root,"DiscardedNewspaper",center+Vector3.UP*0.025,Vector3(0.25,0.008,0.19),waste_paper,false,turn)
                _box(root,"FoldedPaperEdge",center+Vector3.UP*0.032,Vector3(0.18,0.008,0.08),waste_paper,false,turn)
            1:
                _box(root,"WeatheredFenceOffcut",center+Vector3.UP*0.065,Vector3(0.64,0.035,0.12),timber,false,turn)
            2:
                _tube(root,"DiscardedTin",center+Vector3(0,0.075,-0.06),center+Vector3(0,0.075,0.06),0.045,rusted_iron)
            3:
                _box(root,"DiscardedCloth",center+Vector3.UP*0.035,Vector3(0.24,0.025,0.30),rubber,false,turn)
        placed += 1
        debris_pieces += 1
    if placed>0:
        abandoned_yards += 1

# Pass 1: measured fence boundaries, clear routes and irregular habitat patches.
func _gap_half(site: Dictionary,index: int) -> float:
    # Match crossroads_homesteads.gd exactly, including the hillside yard.
    return float(site.get("yard_half",12.5+float(index%4)*0.55))

func _gap_clear(at: Vector2,margin: float) -> bool:
    if land.is_thoroughfare(at.x,at.y,margin) or blocks_planting(at,margin) or VEHICLES.blocks_planting(land,at,margin) or DESTINATIONS.blocks_planting(at,margin):
        return false
    for offset in [Vector2.ZERO,Vector2(margin,margin),Vector2(-margin,margin),Vector2(margin,-margin),Vector2(-margin,-margin)]:
        if SERVICES.blocks_planting(land,at+offset):
            return false
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        if at.x*float(site["side"])<=0.0:
            continue
        if absf(at.y-float(site["z"]))<_gap_half(site,i)+margin+0.45:
            return false
    return true

func _gap_transform(at: Vector2,random: RandomNumberGenerator,horizontal: float,height: float) -> Transform3D:
    var basis := Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3(horizontal,height,horizontal))
    return Transform3D(basis,_ground(at)-Vector3.UP*0.018)

func _gap_separated(at: Vector2,placed: Array[Vector2],spacing: float) -> bool:
    for other in placed:
        if at.distance_squared_to(other)<spacing*spacing:
            return false
    return true

# Pass 2: layered native vegetation, patchy density and different silhouettes.
# Keep batches local to each gap; no new colliders, trees or fabricated clutter.
func _between_houses() -> void:
    var root := Node3D.new()
    root.name = "InterPropertyNature"
    add_child(root)
    var random := RandomNumberGenerator.new()
    random.seed = 902441
    for i in range(PROFILE.HOMES.size()-2):
        var a: Dictionary = PROFILE.HOMES[i]
        var b: Dictionary = PROFILE.HOMES[i+2]
        if a["side"]!=b["side"]:
            continue
        var side := float(a["side"])
        var low := float(b["z"])+_gap_half(b,i+2)
        var high := float(a["z"])-_gap_half(a,i)
        if high-low<6.0:
            continue
        var mid := (low+high)*0.5
        var x := (float(a["x"])+float(b["x"]))*0.5
        var gap := Node3D.new()
        gap.name = "Gap_"+str(a["name"])+"_"+str(b["name"])
        root.add_child(gap)
        var shrubs: Array[Transform3D] = []
        var small_shrubs: Array[Transform3D] = []
        var ferns: Array[Transform3D] = []
        var sedges: Array[Transform3D] = []
        var meadow: Array[Transform3D] = []
        var dry: Array[Transform3D] = []
        var woody_positions: Array[Vector2] = []
        var ground_positions: Array[Vector2] = []
        # Keep a continuous 3m-wide cross-property passage along the gap center.
        # The vegetated shoulders grow toward the fences, not into their gates.
        for patch in range(6):
            var edge := -1.0 if patch%2==0 else 1.0
            var band := (high-low)*0.5-1.1
            var center := Vector2(x+side*(float(floori(float(patch)/2.0))-1.0)*7.5+random.randf_range(-1.4,1.4),mid+edge*lerpf(2.5,maxf(2.5,band),random.randf()))
            if not _gap_clear(center,0.8):
                continue
            for j in range(6):
                var angle := random.randf_range(0.0,TAU)
                var p := center+Vector2(cos(angle),sin(angle))*random.randf_range(0.3,2.7)
                if absf(p.y-mid)<3.0 or not _gap_clear(p,1.45) or not _gap_separated(p,woody_positions,1.6):
                    continue
                woody_positions.append(p)
                var width := random.randf_range(0.60,1.10)
                var height := random.randf_range(0.65,1.12)
                if (j+patch)%3==0:
                    small_shrubs.append(_gap_transform(p,random,width*0.70,height*0.64))
                else:
                    shrubs.append(_gap_transform(p,random,width,height))
            for j in range(24):
                var angle := random.randf_range(0.0,TAU)
                var p := center+Vector2(cos(angle),sin(angle))*sqrt(random.randf())*3.6
                if absf(p.y-mid)<2.6 or not _gap_clear(p,0.9) or not _gap_separated(p,ground_positions,0.65):
                    continue
                ground_positions.append(p)
                var width := random.randf_range(0.82,1.15)
                var height := random.randf_range(0.70,1.15)
                match (j+patch+i)%8:
                    0,1:
                        ferns.append(_gap_transform(p,random,width,height))
                    2:
                        sedges.append(_gap_transform(p,random,width*0.8,height*0.75))
                    3:
                        dry.append(_gap_transform(p,random,width,height))
                    _:
                        meadow.append(_gap_transform(p,random,width,height))
        _batch(gap,"MatureShrubs",TREES.crown("shrub",false,false,i%2),shrubs,95.0)
        _batch(gap,"YoungShrubs",TREES.crown("shrub",false,false,(i+1)%2),small_shrubs,80.0)
        _batch(gap,"Ferns",GAP_UNDERSTORY.fern(i%2),ferns,58.0)
        _batch(gap,"Sedges",GAP_UNDERSTORY.sedge(i%2),sedges,58.0)
        _batch(gap,"MeadowGrass",GAP_GRASS.build(2),meadow,48.0)
        _batch(gap,"DryGrass",GAP_GRASS.build(4),dry,48.0)
        var count := shrubs.size()+small_shrubs.size()+ferns.size()+sedges.size()+meadow.size()+dry.size()
        if count>0:
            gap_sites += 1
        gap.set_meta("clear_passage_z",mid)
        gap_shrubs += shrubs.size()+small_shrubs.size()
        gap_ferns += ferns.size()
        gap_sedges += sedges.size()
        gap_grass += meadow.size()+dry.size()
    root.set_meta("shrubs",gap_shrubs)
    root.set_meta("grass",gap_grass)
    root.set_meta("ferns",gap_ferns)
    root.set_meta("sedges",gap_sedges)
    root.set_meta("populated_gaps",gap_sites)
    print("CROSSROADS_GAP_NATURE: gaps=",gap_sites," shrubs=",gap_shrubs," grass=",gap_grass," ferns=",gap_ferns," sedges=",gap_sedges)

func _build() -> void:
    if get_child_count()>0:
        return
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.70,0.66,0.55)
    roof = ROOF.duplicate() as StandardMaterial3D
    iron = _mat(Color(0.30,0.32,0.29))
    rubber = _mat(Color(0.10,0.11,0.10))
    paint = _mat(Color(0.34,0.44,0.33))
    cement = CONCRETE.duplicate() as StandardMaterial3D
    cement.albedo_color = Color(0.83,0.80,0.73)
    cement.normal_scale = 0.28
    cement.ao_light_affect = 0.12
    cement.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    waste_paper = _mat(Color(0.51,0.46,0.36))
    rusted_iron = preload("res://assets/materials/shared/rust.tres").duplicate() as StandardMaterial3D
    for site in SHEDS:
        _shed(site)
    _yards()
    _public_places()
    _between_houses()
    print("CROSSROADS_EVERYDAY_WORLD: sheds=",sheds," hedges=",hedges," leaf_patches=",leaf_patches," bicycles=",bicycles," bins=",bins)

func _public_sign(root: Node3D,words: String,at: Vector3,pixel: float) -> void:
    _box(root,"SignBacking",at-Vector3.BACK*0.022,Vector3(2.2,0.32,0.045),paint)
    var label := Label3D.new()
    label.text = words
    label.font_size = 64
    label.pixel_size = pixel
    label.outline_size = 0
    label.modulate = Color(0.90,0.89,0.79)
    label.position = at+Vector3.BACK*0.006
    root.add_child(label)

func _public_bench(root: Node3D,at: Vector3,yaw: float) -> void:
    var bench := Node3D.new()
    bench.name = "PublicBench"
    bench.position = at
    bench.rotation.y = yaw
    root.add_child(bench)
    for x in [-0.58,0.58]:
        _box(bench,"Leg",Vector3(x,0.20,0),Vector3(0.11,0.40,0.40),iron)
        _box(bench,"BackUpright",Vector3(x,0.67,-0.20),Vector3(0.055,0.62,0.055),iron)
    for z in [-0.14,0.0,0.14]:
        _box(bench,"SeatBoard",Vector3(0,0.44,z),Vector3(1.55,0.07,0.13),timber)
    for y in [0.67,0.83]:
        _box(bench,"BackBoard",Vector3(0,y,-0.22),Vector3(1.55,0.13,0.06),timber)
    var collider := StaticBody3D.new()
    collider.collision_layer = 1
    collider.collision_mask = 0
    bench.add_child(collider)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.55,0.46,0.45)
    hit.shape = shape
    hit.position.y = 0.23
    collider.add_child(hit)
    public_benches += 1

func _path_strip(root: Node3D,a: Vector2,b: Vector2,width: float,material: Material) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var across := (b-a).normalized().orthogonal()*width*0.5
    var steps := maxi(1,ceili(a.distance_to(b)/0.45))
    for i in range(steps):
        var p := a.lerp(b,float(i)/float(steps))
        var q := a.lerp(b,float(i+1)/float(steps))
        var points: Array[Vector3] = [_ground(p-across),_ground(p+across),_ground(q-across),_ground(q+across)]
        for index in [0,1,2,1,3,2]:
            var v := points[index]+Vector3.UP*0.038
            st.set_normal(Vector3.UP)
            st.set_uv(Vector2(v.x,v.z)*0.45)
            st.add_vertex(v)
    var visual := MeshInstance3D.new()
    visual.name = "GroundedPublicFootpath"
    visual.mesh = st.commit()
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(visual)
    public_paths += 1

func _public_places() -> void:
    var paving := cement.duplicate() as StandardMaterial3D
    paving.cull_mode = BaseMaterial3D.CULL_DISABLED
    var wall := PLASTER.duplicate() as StandardMaterial3D
    var window := _mat(Color(0.40,0.48,0.45),0.62)
    window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    window.albedo_color.a = 0.24
    var hall := Node3D.new()
    hall.name = "VillageCommunityHall"
    var high := -INF
    var low := INF
    for x in [-3.0,0.0,3.0]:
        for z in [-4.0,0.0,4.0]:
            var h: float = land.surface_height_at(HALL_AT.x+x,HALL_AT.y+z)
            high = maxf(high,h)
            low = minf(low,h)
    hall.position = Vector3(HALL_AT.x,high+0.04,HALL_AT.y)
    hall.rotation.y = -PI*0.5
    hall.set_meta("interior_size",Vector2(8,6))
    hall.set_meta("entry_edge",3.0)
    add_child(hall)
    var foundation := maxf(0.20,high-low+0.12)
    _box(hall,"HallFoundation",Vector3(0,-foundation*0.5,0),Vector3(8,foundation,6),cement,true)
    _box(hall,"RearWall",Vector3(0,1.45,-2.88),Vector3(8,2.9,0.24),wall,true)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(hall,"SideWall",Vector3(s*3.88,1.45,0),Vector3(0.24,2.9,6),wall,true)
        # Front: two windows and a generous central open entrance.
        var x := s*2.55
        _box(hall,"WindowSillWall",Vector3(x,0.48,2.88),Vector3(2.90,0.96,0.24),wall,true)
        _box(hall,"WindowHeader",Vector3(x,2.57,2.88),Vector3(2.90,0.66,0.24),wall,true)
        for edge in [-1.0,1.0]:
            _box(hall,"WindowJamb",Vector3(x+float(edge)*1.06,1.60,2.88),Vector3(0.78,1.28,0.24),wall,true)
        _box(hall,"Glazing",Vector3(x,1.60,2.88),Vector3(1.34,1.28,0.045),window,true)
        _public_bench(hall,Vector3(s*2.72,0,-2.0),0)
    _box(hall,"EntranceLintel",Vector3(0,2.56,2.88),Vector3(2.22,0.68,0.24),wall,true)
    _box(hall,"Ceiling",Vector3(0,2.88,0),Vector3(8,0.15,6),PUBLIC_FINISH.PLASTER)
    PUBLIC_FINISH.new().install(hall,Vector2(8,6),2.9,0.98,2.22,2.22)
    _public_sign(hall,"COMMUNITY HALL",Vector3(0,2.56,3.05),0.0028)
    _box(hall,"MeetingTable",Vector3(0,0.79,-1.65),Vector3(1.6,0.10,0.72),timber,true)
    for x in [-0.64,0.64]:
        for z in [-1.88,-1.42]:
            _box(hall,"TableLeg",Vector3(x,0.37,z),Vector3(0.075,0.74,0.075),timber)
    _box(hall,"CommunityNoticeboard",Vector3(0,1.68,-2.73),Vector3(1.85,0.95,0.09),timber)
    for i in range(4):
        _box(hall,"PinnedNotice",Vector3(-0.62+float(i)*0.40,1.70,-2.67),Vector3(0.27,0.39,0.012),cement)
    _abandoned_meeting(hall)
    # Collision-matched short sill ramp, then a sampled pedestrian route.
    var ramp := SurfaceTool.new()
    ramp.begin(Mesh.PRIMITIVE_TRIANGLES)
    ramp.set_material(paving)
    var corners: Array[Vector3] = [hall.to_global(Vector3(-0.95,0.008,2.95)),hall.to_global(Vector3(0.95,0.008,2.95)),hall.to_global(Vector3(-0.95,0,4.6)),hall.to_global(Vector3(0.95,0,4.6))]
    for i in [2,3]:
        corners[i].y = land.surface_height_at(corners[i].x,corners[i].z)+0.025
    for index in [0,1,2,1,3,2]:
        var p := corners[index]
        ramp.set_uv(Vector2(p.x,p.z))
        ramp.set_normal(Vector3.UP)
        ramp.add_vertex(p)
    var ramp_mesh := ramp.commit()
    var body := StaticBody3D.new()
    body.name = "HallEntranceRamp"
    body.collision_layer = 1
    body.collision_mask = 0
    add_child(body)
    var visual := MeshInstance3D.new()
    visual.mesh = ramp_mesh
    body.add_child(visual)
    var hit := CollisionShape3D.new()
    var shape := ramp_mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
    public_buildings += 1
    _path_strip(self,Vector2(land.main_road_x(42.0)+3.1,42),Vector2(22.4,42),1.65,paving)
    _path_strip(self,Vector2(17,42),GREEN_AT,1.35,paving)
    var green := Node3D.new()
    green.name = "VillageMeetingGreen"
    green.position = _ground(GREEN_AT)
    add_child(green)
    # Benches face inward; central footpath and seating area remain open.
    _public_bench(green,Vector3(-2.1,land.surface_height_at(14.9,48)-green.position.y,0),PI*0.5)
    _public_bench(green,Vector3(2.1,land.surface_height_at(19.1,48)-green.position.y,0),-PI*0.5)
    _path_strip(self,GREEN_AT+Vector2(-0.5,-1.8),GREEN_AT+Vector2(-0.5,1.8),3.4,paving)
    public_spaces += 1
    var stop := Node3D.new()
    stop.name = "NorthBusStop"
    stop.position = _ground(NORTH_STOP_AT)
    stop.rotation.y = PI*0.5
    add_child(stop)
    _box(stop,"ShelterPad",Vector3(0,0.01,0),Vector3(3.6,0.12,1.7),cement,true)
    _box(stop,"ShelterRear",Vector3(0,1.05,-0.73),Vector3(3.5,2.1,0.12),timber,true)
    for x in [-1.68,1.68]:
        _box(stop,"ShelterSide",Vector3(x,1.05,-0.26),Vector3(0.11,2.1,1.05),timber,true)
        _box(stop,"RoofPost",Vector3(x,1.05,0.68),Vector3(0.10,2.1,0.10),iron,true)
    _box(stop,"ShelterRoof",Vector3(0,2.17,0),Vector3(3.8,0.13,2.05),roof)
    _public_bench(stop,Vector3(0,0.07,-0.40),0)
    _public_sign(stop,"CROSSROADS NORTH",Vector3(0,1.83,-0.65),0.0026)
    _north_waiting_area(stop)
    _path_strip(self,NORTH_STOP_AT+Vector2(0.8,0),Vector2(land.main_road_x(-163.0)-3.1,-163),1.45,paving)
    public_spaces += 1
    print("CROSSROADS_PUBLIC_SPACES: buildings=",public_buildings," spaces=",public_spaces," paths=",public_paths," benches=",public_benches)

func _story_text(parent: Node3D,label: String,words: String,at: Vector3,pixel: float) -> void:
    var text := Label3D.new()
    text.name = label
    text.text = words
    text.font_size = 48
    text.pixel_size = pixel
    text.outline_size = 0
    text.modulate = Color(0.18,0.15,0.12)
    text.position = at
    text.hide()
    parent.add_child(text)

func _abandoned_meeting(hall: Node3D) -> void:
    # Physical documents and belongings form a deliberate scene around the
    # existing meeting table. No new furniture across the hall walkway.
    var scene := Node3D.new()
    scene.name = "InterruptedVillageMeeting"
    hall.add_child(scene)
    _box(scene,"AttendanceSheet",Vector3(-0.43,0.846,-1.64),Vector3(0.30,0.009,0.22),waste_paper,false,Vector3(0,-0.23,0))
    for i in range(6):
        _box(scene,"LedgerPage",Vector3(0.32+float(i%2)*0.09,0.847+float(i)*0.002,-1.60+float(i%3)*0.05),Vector3(0.21,0.004,0.29),waste_paper,false,Vector3(0,float(i)*0.17,0))
    _box(scene,"ClosedRecordsFolder",Vector3(0.59,0.856,-1.83),Vector3(0.27,0.03,0.22),paint)
    _tube(scene,"UnfinishedTea",Vector3(-0.64,0.85,-1.87),Vector3(-0.64,0.95,-1.87),0.044,iron)
    # Grounded sign mounted on the existing wall board.
    _box(scene,"MeetingNotice",Vector3(0,1.75,-2.642),Vector3(0.70,0.44,0.016),waste_paper)
    (scene.get_node("MeetingNotice") as Node3D).hide()
    _story_text(scene,"MeetingTitle","RESIDENT ROLL CALL",Vector3(0,1.88,-2.630),0.0022)
    _story_text(scene,"MeetingBody","REPORT MISSING HOUSEHOLDS\nDO NOT WAIT ALONE",Vector3(0,1.72,-2.630),0.0016)
    scene.set_meta("story","Interrupted village meeting")
    public_story_scenes += 1

func _north_waiting_area(stop: Node3D) -> void:
    var scene := Node3D.new()
    scene.name = "LastWaitingPassenger"
    stop.add_child(scene)
    # Bag on the existing bench at seat height, not in the access lane.
    _box(scene,"TravelBag",Vector3(-0.43,0.65,-0.40),Vector3(0.46,0.22,0.26),rubber)
    _tube(scene,"BagHandle",Vector3(-0.53,0.79,-0.40),Vector3(-0.33,0.79,-0.40),0.018,iron)
    _box(scene,"DiscardedTicket",Vector3(0.31,0.551,-0.37),Vector3(0.12,0.006,0.07),waste_paper)
    _box(scene,"WaitingNotice",Vector3(0.54,1.36,-0.662),Vector3(0.58,0.32,0.015),waste_paper)
    (scene.get_node("WaitingNotice") as Node3D).hide()
    _story_text(scene,"WaitingNoticeText","NO SERVICE NORTH\nRETURN TO VILLAGE",Vector3(0.54,1.36,-0.650),0.00155)
    scene.set_meta("story","Last waiting passenger")
    public_story_scenes += 1

func _entry_ramp(building: Node3D,edge: float,outer: float,half_width: float,material: Material) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ramp_material := material.duplicate() as StandardMaterial3D
    ramp_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(ramp_material)
    var corners: Array[Vector3] = [Vector3(-half_width,0.008,edge),Vector3(half_width,0.008,edge),Vector3(-half_width,0,outer),Vector3(half_width,0,outer)]
    for i in [2,3]:
        var world := building.to_global(corners[i])
        corners[i].y = land.surface_height_at(world.x,world.z)-building.global_position.y+0.022
    for index in [0,1,2,1,3,2]:
        var p := corners[index]
        st.set_normal(Vector3.UP)
        st.set_uv(Vector2(p.x,p.z))
        st.add_vertex(p)
    var mesh := st.commit()
    var body := StaticBody3D.new()
    body.name = "EntryRamp"
    body.collision_layer = 1
    body.collision_mask = 0
    building.add_child(body)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    body.add_child(visual)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
