extends RefCounted
## Site-specific finishing only; preserves shared house prefabs and all mission IDs.
const NAME := "SouthWhiteYard"
const DOOR = preload("res://scripts/levels/crossroads_benchmark_door.gd")
const PHOTO_WOOD = preload("res://assets/materials/wood_peeling_paint_weathered/albedo.jpg")
const PLASTER = preload("res://assets/materials/crossroads/grey_plaster.tres")
const ROOF = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const FIXTURES = preload("res://scripts/architecture/production_household_fixtures.gd")
var fixtures = FIXTURES.new()
var mesh_cache: Dictionary = {}
var wood: StandardMaterial3D
var trim: StandardMaterial3D
var plaster: StandardMaterial3D
var roof: StandardMaterial3D
var cement: StandardMaterial3D
var ceramic: StandardMaterial3D
var metal: StandardMaterial3D
var glass: StandardMaterial3D
var fabric: StandardMaterial3D
var paper: StandardMaterial3D
var pieces := 0

func _mat(color: Color,roughness: float=0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic_specular = 0.12
    return m

func _init() -> void:
    wood = WOOD.duplicate() as StandardMaterial3D
    wood.albedo_texture = PHOTO_WOOD
    wood.albedo_color = Color(0.86,0.78,0.66)
    wood.uv1_world_triplanar = false
    wood.normal_scale = 0.22
    wood.ao_light_affect = 0.12
    trim = wood.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.56,0.59,0.50)
    plaster = PLASTER.duplicate() as StandardMaterial3D
    roof = ROOF.duplicate() as StandardMaterial3D
    cement = CONCRETE.duplicate() as StandardMaterial3D
    cement.normal_scale = 0.24
    cement.ao_light_affect = 0.12
    cement.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    ceramic = _mat(Color(0.78,0.77,0.69),0.52)
    metal = _mat(Color(0.35,0.38,0.35),0.73)
    glass = _mat(Color(0.66,0.72,0.70,0.19),0.45)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    fabric = _mat(Color(0.38,0.42,0.36),1.0)
    paper = _mat(Color(0.74,0.71,0.62),0.97)

func _mesh(root: Node3D,label: String,m: Mesh,material: Material,at: Vector3,rotation_value: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = m
    v.material_override = material
    v.position = at
    v.rotation = rotation_value
    root.add_child(v)
    pieces += 1
    return v

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,material: Material,solid: bool=false,rotation_value: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var key := str(size)
    if not mesh_cache.has(key):
        var m := BoxMesh.new()
        m.size = size
        mesh_cache[key] = m
    if solid:
        var body := StaticBody3D.new()
        body.name = label+"Body"
        body.position = at
        body.rotation = rotation_value
        body.collision_layer = 1
        body.collision_mask = 0
        root.add_child(body)
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        body.add_child(hit)
        return _mesh(body,label,mesh_cache[key] as Mesh,material,Vector3.ZERO)
    return _mesh(root,label,mesh_cache[key] as Mesh,material,at,rotation_value)

func _tube(root: Node3D,label: String,a: Vector3,b: Vector3,r0: float,r1: float,material: Material) -> void:
    var m := CylinderMesh.new()
    m.height = a.distance_to(b)
    m.bottom_radius = r0
    m.top_radius = r1
    m.radial_segments = 16
    m.rings = 1
    var visual := _mesh(root,label,m,material,(a+b)*0.5)
    visual.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func _architecture(home: Node3D,root: Node3D) -> int:
    # Original house has inverted left/right roof pitch despite high ridge cap.
    # Correct the actual two roof surfaces in this benchmark instance.
    var roof_count := 0
    for node in home.get_children():
        var part := node as Node3D
        if part==null or absf(absf(part.position.x)-2.45)>0.02 or absf(part.position.y-4.0)>0.02:
            continue
        var visual := part.get_node_or_null("Surface") as MeshInstance3D
        if visual==null:
            continue
        part.rotation.z = -signf(part.position.x)*atan2(0.80,2.45)
        visual.material_override = roof
        roof_count += 1
    var old := home.get_node_or_null("ArchitecturalWeathering") as Node3D
    if old!=null:
        old.hide()
    # Eaves match the actual 9 m shell and corrected 10.8 m roof.
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(root,"EaveFascia",Vector3(s*4.91,3.20,0),Vector3(0.11,0.18,10.80),trim)
        _box(root,"GutterBack",Vector3(s*5.005,3.13,0),Vector3(0.038,0.14,10.78),metal)
        _box(root,"GutterBottom",Vector3(s*5.08,3.065,0),Vector3(0.18,0.045,10.78),metal)
        _box(root,"GutterLip",Vector3(s*5.16,3.13,0),Vector3(0.035,0.14,10.78),metal)
        for i in range(8):
            _box(root,"GutterBracket",Vector3(s*5.06,3.038,-4.9+float(i)*1.4),Vector3(0.21,0.035,0.065),metal)
        _tube(root,"Downpipe",Vector3(s*4.61,0.38,-4.77),Vector3(s*4.61,2.98,-4.77),0.042,0.042,metal)
        _tube(root,"GutterOffset",Vector3(s*4.61,2.98,-4.77),Vector3(s*5.08,3.08,-4.77),0.042,0.042,metal)
        _tube(root,"DrainElbow",Vector3(s*4.61,0.38,-4.77),Vector3(s*4.87,0.20,-4.77),0.042,0.042,metal)
        _box(root,"PlinthSide",Vector3(s*4.50,0.32,0),Vector3(0.36,0.32,9.94),cement)
        for z in [-5.38,5.38]:
            _box(root,"RakeBoard",Vector3(s*2.45,4.02,z),Vector3(5.15,0.13,0.10),trim,false,Vector3(0,0,-s*atan2(0.80,2.45)))
    _box(root,"RidgeFlashing",Vector3(0,4.83,0),Vector3(0.28,0.11,10.86),roof)
    _box(root,"ChimneyFlashing",Vector3(-3.5,3.69,-2.5),Vector3(0.88,0.075,0.90),metal,false,Vector3(0,0,atan2(0.80,2.45)))
    for x in [-3.05,3.05]:
        for z in [-5.11,5.11]:
            _box(root,"PlinthEnd",Vector3(x,0.32,z),Vector3(2.9,0.32,0.13),cement)
    _box(root,"PorchCeilingBoard",Vector3(0,2.69,5.99),Vector3(3.78,0.055,1.92),wood)
    for x in [-1.85,1.85]:
        _box(root,"PostFooting",Vector3(x,0.15,6.9),Vector3(0.25,0.28,0.25),cement)
    return roof_count

func _windows(home: Node3D) -> int:
    var count := 0
    # Four original window assemblies have identical jamb/rail dimensions.
    for node in home.find_children("*","Node3D",true,false):
        var window := node as Node3D
        if window==null or not window.has_node("WindowJamb") or not window.has_node("FrameRail"):
            continue
        for child in window.get_children():
            if str(child.name).begins_with("BrokenGlass") or str(child.name)=="IntactUpperPane":
                if child is Node3D:
                    (child as Node3D).hide()
        var detail := Node3D.new()
        detail.name = "RestoredWindow"
        window.add_child(detail)
        for x in [-0.35,0.35]:
            for y in [-0.26,0.40]:
                _box(detail,"ClearPane",Vector3(x,y,0.052),Vector3(0.64,0.57,0.018),glass)
        for x in [-0.79,0.79]:
            _box(detail,"PaintedCasing",Vector3(x,0,0.22),Vector3(0.10,1.57,0.07),trim)
        for y in [-0.75,0.75]:
            _box(detail,"PaintedHeadSill",Vector3(0,y,0.22),Vector3(1.68,0.10,0.07),trim)
        _box(detail,"SillDrip",Vector3(0,-0.81,0.28),Vector3(1.66,0.055,0.32),cement)
        count += 1
    return count

func _door(root: Node3D,side: float) -> void:
    # Default open, with real hinge motion and collision on the leaf.
    var door := DOOR.new()
    door.name = "ProppedFrontDoor" if side>0 else "ProppedRearDoor"
    door.position = Vector3(0.88,0.17,side*5.16)
    root.add_child(door)
    # Animatable collision moves with the pivot without applying forces to
    # nearby characters; character occupancy checked before each increment.
    var body := AnimatableBody3D.new()
    body.name = "TimberLeafBody"
    body.position = Vector3(0,1.15,side*0.76)
    body.sync_to_physics = false
    body.collision_layer = 1
    body.collision_mask = 0
    door.add_child(body)
    var leaf_mesh := BoxMesh.new()
    leaf_mesh.size = Vector3(0.065,2.25,1.50)
    _mesh(body,"TimberLeaf",leaf_mesh,trim,Vector3.ZERO)
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = leaf_mesh.size
    hit.shape = shape
    body.add_child(hit)
    for i in range(5):
        _box(door,"RecessedPanel",Vector3(0.041,1.17,side*(0.18+float(i)*0.29)),Vector3(0.024,1.82,0.24),wood)
    for y in [0.22,2.05]:
        _box(door,"DoorRail",Vector3(0.045,y,side*0.76),Vector3(0.027,0.11,1.48),wood)
        _tube(door,"Hinge",Vector3(-0.035,y-0.07,0),Vector3(-0.035,y+0.07,0),0.022,0.022,metal)
    _box(door,"LockPlate",Vector3(-0.044,1.0,side*1.36),Vector3(0.023,0.14,0.075),metal)
    _tube(door,"LeverHandle",Vector3(-0.05,1.03,side*1.34),Vector3(-0.125,1.03,side*1.34),0.016,0.016,metal)
    _tube(door,"LeverGrip",Vector3(-0.125,1.03,side*1.34),Vector3(-0.125,1.03,side*1.21),0.016,0.016,metal)
    door.configure(side)

func _interior(root: Node3D) -> void:
    # Furniture remains within side rooms; central hall and 1.5m room openings
    # are preserved. The wash corner is not a fully plumbed bathroom.
    var wash := Node3D.new()
    wash.name = "WashCorner"
    root.add_child(wash)
    _box(wash,"Washstand",Vector3(-4.02,0.53,-1.42),Vector3(0.48,0.74,0.65),wood,true)
    _box(wash,"CeramicTop",Vector3(-4.02,0.93,-1.42),Vector3(0.53,0.06,0.72),ceramic)
    fixtures.bowl(wash,Vector3(-4.02,0.965,-1.42),0.19,0.12)
    _box(wash,"SoapDish",Vector3(-4.02,0.975,-1.68),Vector3(0.105,0.026,0.068),ceramic)
    _box(wash,"Soap",Vector3(-4.02,0.996,-1.68),Vector3(0.065,0.025,0.045),paper)
    _box(wash,"MirrorFrame",Vector3(-4.27,1.77,-1.42),Vector3(0.045,0.57,0.42),wood)
    _box(wash,"Mirror",Vector3(-4.238,1.77,-1.42),Vector3(0.018,0.48,0.34),_mat(Color(0.40,0.46,0.46),0.32))
    _tube(wash,"TowelRail",Vector3(-4.20,1.19,-0.89),Vector3(-4.20,1.19,-0.53),0.018,0.018,metal)
    fixtures.tea_towel(wash,Vector3(-4.187,1.20,-0.71),-PI*0.5,Color(0.52,0.57,0.51))
    # Small wall-backed kitchen cupboard; no blocked aisle or new loot.
    _box(root,"KitchenSideboard",Vector3(-4.04,0.57,2.20),Vector3(0.48,0.82,1.15),wood,true)
    _box(root,"Worktop",Vector3(-4.04,1.01,2.20),Vector3(0.54,0.065,1.20),ceramic)
    for z in [1.93,2.47]:
        _box(root,"CupboardPanel",Vector3(-3.785,0.58,z),Vector3(0.035,0.66,0.49),trim)
        _box(root,"CupboardPull",Vector3(-3.75,0.72,z),Vector3(0.035,0.045,0.12),metal)
    fixtures.bowl(root,Vector3(-4.04,1.045,2.42),0.14,0.055)
    _tube(root,"UtensilJar",Vector3(-4.07,1.045,1.87),Vector3(-4.07,1.20,1.87),0.061,0.070,ceramic)
    for i in range(3):
        _tube(root,"Utensil",Vector3(-4.07,1.12,1.84+float(i)*0.025),Vector3(-4.10+float(i)*0.025,1.38,1.84+float(i)*0.025),0.008,0.008,wood)
    _box(root,"WovenRunner",Vector3(0,0.169,0.4),Vector3(0.76,0.012,2.5),fabric)
    for i in range(11):
        _box(root,"RunnerStripe",Vector3(0,0.177,-0.70+float(i)*0.22),Vector3(0.74,0.004,0.035),paper)
    for x in [-0.55,0.55]:
        _box(root,"HallCoatPeg",Vector3(x,1.72,4.78),Vector3(0.07,0.12,0.10),wood)
    _box(root,"HallKeyRail",Vector3(-0.54,1.88,4.78),Vector3(0.30,0.10,0.045),wood)

func _yard(root: Node3D,home: Node3D,land) -> void:
    # The pad is outside the main doorway and existing fence gate. It follows
    # the actual terrain without changing terrain collision.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(cement)
    for i in range(12):
        var z0 := 147.3+float(i)*0.56
        var z1 := z0+0.56
        for x in [-22.6,-20.7]:
            var a := Vector2(x-0.46,z0)
            var b := Vector2(x+0.46,z0)
            var c := Vector2(x-0.46,z1)
            var d := Vector2(x+0.46,z1)
            for p in [a,b,c,b,d,c]:
                var v := Vector3(p.x,land.surface_height_at(p.x,p.y)+0.034,p.y)
                st.set_normal(Vector3.UP)
                st.set_uv(Vector2(v.x,v.z)/3.0)
                st.add_vertex(home.to_local(v))
    _mesh(root,"ConcreteWheelTracks",st.commit(),cement,Vector3.ZERO)
    # Recessed doormat and small domestic planter outside the walking line.
    _box(root,"PorchMat",Vector3(0,0.172,5.24),Vector3(0.76,0.022,0.43),fabric)
    var at := home.to_global(Vector3(-1.55,0,6.23))
    at.y = land.surface_height_at(at.x,at.z)
    var pot := home.to_local(at)
    _tube(root,"TerracottaPlanter",pot,pot+Vector3.UP*0.33,0.16,0.23,_mat(Color(0.46,0.29,0.19)))
    _tube(root,"PlanterSoil",pot+Vector3.UP*0.31,pot+Vector3.UP*0.325,0.215,0.215,_mat(Color(0.22,0.19,0.12)))
    var plant := preload("res://scripts/environment/ashfall_grass_library.gd").build(2,true)
    var sprout := _mesh(root,"PlanterGrass",plant,plant.surface_get_material(0),pot+Vector3.UP*0.32)
    sprout.scale = Vector3(0.42,0.65,0.42)

func build(home: Node3D,land) -> void:
    if home.has_node("BenchmarkPolish"):
        return
    var root := Node3D.new()
    root.name = "BenchmarkPolish"
    home.add_child(root)
    var surfaces := _finish_surfaces(home)
    var roofs := _architecture(home,root)
    var windows := _windows(home)
    _door(root,1.0)
    _door(root,-1.0)
    _interior(root)
    _domestic_details(root,home)
    _bathroom(root,home)
    _living_and_bedroom_details(root)
    _yard(root,home,land)
    _rainwater(root,home,land)
    _garden_workstation(root,home,land)
    root.set_meta("plaster_surfaces",surfaces)
    root.set_meta("roof_slopes",roofs)
    root.set_meta("windows",windows)
    root.set_meta("pieces",pieces)
    root.set_meta("reference_status","candidate")
    print("CROSSROADS_BENCHMARK: site=",home.name," roof_slopes=",roofs," windows=",windows," pieces=",pieces)

func _finish_surfaces(home: Node3D) -> int:
    # Reuse the full credited grey plaster set instead of leaving the
    # underlying weathered brick exposed everywhere. Keep shell geometry.
    var changed := 0
    for node in home.find_children("*","MeshInstance3D",true,false):
        var visual := node as MeshInstance3D
        if home.get_node("InteriorFinish").is_ancestor_of(visual):
            continue
        var original := visual.get_active_material(0) as StandardMaterial3D
        if original==null or original.albedo_texture==null:
            continue
        var path := original.albedo_texture.resource_path
        if "rough_plaster_brick_02/" in path or "grey_plaster/" in path:
            visual.material_override = plaster
            changed += 1
        elif "reclaimed_wood.res" in path:
            visual.material_override = wood
    return changed

func _domestic_details(root: Node3D,home: Node3D) -> void:
    # Finish existing surfaces rather than occupying more walkable floor.
    var table := home.get_node("InteriorFinish/Furnishings/WorkTable") as Node3D
    var top := table.position+Vector3.UP*0.82
    # HouseholdDetails now supplies the folded kitchen linen. Do not stack
    # a second overlapping cloth on the same table.
    _box(root,"LetterEnvelope",top+Vector3(-0.30,0.006,0.22),Vector3(0.18,0.008,0.11),paper,false,Vector3(0,0.22,0))
    _box(root,"EnvelopeFlap",top+Vector3(-0.30,0.013,0.22),Vector3(0.17,0.004,0.045),paper,false,Vector3(0,0.22,0))
    # Wall-backed shelf above the existing kitchen sideboard.
    _box(root,"KitchenShelf",Vector3(-4.11,1.65,2.20),Vector3(0.36,0.055,1.04),wood)
    for z in [1.80,2.60]:
        _box(root,"ShelfSupport",Vector3(-4.22,1.53,z),Vector3(0.15,0.23,0.045),trim)
    for i in range(3):
        var at := Vector3(-4.10,1.683,1.88+float(i)*0.30)
        fixtures.bowl(root,at,0.082,0.085)
    var frame := _mat(Color(0.32,0.30,0.26),0.90)
    _box(root,"FamilyNoticeFrame",Vector3(1.31,1.80,2.25),Vector3(0.045,0.36,0.27),wood)
    _box(root,"NoticeBacking",Vector3(1.28,1.80,2.25),Vector3(0.019,0.31,0.22),paper)
    for i in range(4):
        _box(root,"NoticeRule",Vector3(1.266,1.89-float(i)*0.055,2.25),Vector3(0.005,0.009,0.16),frame)
    # Practical maintenance: small switch cover and cable conduit at the
    # entrance, no simulated electricity or new loot.
    _tube(root,"HallConduit",Vector3(-1.27,1.28,4.66),Vector3(-1.27,2.72,4.66),0.012,0.012,ceramic)
    _box(root,"JunctionBox",Vector3(-1.27,2.76,4.66),Vector3(0.08,0.08,0.07),ceramic)
    _box(root,"SwitchPlate",Vector3(-1.27,1.24,4.66),Vector3(0.08,0.12,0.035),ceramic)
    _box(root,"SwitchToggle",Vector3(-1.27,1.24,4.685),Vector3(0.025,0.042,0.015),metal)

func _rainwater(root: Node3D,home: Node3D,land) -> void:
    # Water butt beside the east local downpipe. Ground-height sampling,
    # closed lid, diverter, overflow and tap give the object a real purpose.
    var at := home.to_global(Vector3(5.30,0,-4.77))
    at.y = land.surface_height_at(at.x,at.z)
    var base := home.to_local(at)
    var tank := Node3D.new()
    tank.name = "RainwaterCollection"
    tank.position = base
    root.add_child(tank)
    var plastic := _mat(Color(0.24,0.30,0.24),0.94)
    var dark := _mat(Color(0.17,0.21,0.17),0.96)
    _box(tank,"SupportSlab",Vector3(0,0.055,0),Vector3(0.81,0.14,0.81),cement,true)
    _box(tank,"RaisedStand",Vector3(0,0.205,0),Vector3(0.64,0.16,0.64),cement,true)
    _tube(tank,"Tank",Vector3(0,0.285,0),Vector3(0,1.155,0),0.30,0.34,plastic)
    for y in [0.39,0.64,0.89,1.10]:
        _tube(tank,"MouldedReinforcement",Vector3(0,y-0.015,0),Vector3(0,y+0.015,0),0.35,0.35,dark)
    _tube(tank,"ClosedLid",Vector3(0,1.15,0),Vector3(0,1.21,0),0.365,0.35,dark)
    _box(tank,"LidGrip",Vector3(0,1.235,0),Vector3(0.15,0.045,0.055),dark)
    _tube(tank,"Tap",Vector3(0.29,0.43,0),Vector3(0.44,0.43,0),0.019,0.019,metal)
    _tube(tank,"TapSpout",Vector3(0.44,0.43,0),Vector3(0.44,0.36,0),0.022,0.017,metal)
    _box(tank,"TapLever",Vector3(0.40,0.47,0),Vector3(0.11,0.027,0.035),metal)
    var body := StaticBody3D.new()
    body.name = "TankCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    tank.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.35
    shape.height = 0.93
    hit.shape = shape
    hit.position.y = 0.75
    body.add_child(hit)
    var diverter := Vector3(4.61,base.y+1.05,-4.77)
    _tube(root,"DownpipeDiverter",diverter-Vector3.UP*0.075,diverter+Vector3.UP*0.075,0.055,0.055,dark)
    _tube(root,"CollectionHose",diverter+Vector3.RIGHT*0.04,base+Vector3(-0.325,1.07,0),0.021,0.021,dark)
    _tube(tank,"OverflowStub",Vector3(0,1.08,-0.32),Vector3(0,1.08,-0.45),0.025,0.025,dark)
    _tube(tank,"OverflowPipe",Vector3(0,1.08,-0.45),Vector3(0,0.16,-0.45),0.025,0.025,dark)
    _tube(tank,"OverflowOutlet",Vector3(0,0.16,-0.45),Vector3(0.32,0.10,-0.45),0.025,0.025,dark)
    tank.set_meta("static_rainwater",true)

func _fixture_collision(root: Node3D,label: String,at: Vector3,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)

# Fit the existing 0.97 m opening. The leaf opens into the bathroom along
# its left jamb, leaving the original entry centre and fixture aisle clear.
func _bathroom_door(bath: Node3D) -> void:
    var pivot := DOOR.new()
    pivot.name = "BathroomDoor"
    pivot.position = Vector3(3.06,0,-1.07)
    bath.add_child(pivot)
    var body := AnimatableBody3D.new()
    body.name = "TimberLeafBody"
    body.position = Vector3(0.455,1.057,0)
    body.sync_to_physics = false
    body.collision_layer = 1
    body.collision_mask = 0
    pivot.add_child(body)
    var size := Vector3(0.91,2.08,0.044)
    _box(body,"PaintedTimberLeaf",Vector3.ZERO,size,trim)
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)
    for face in [-1.0,1.0]:
        var s := float(face)
        for x in [-0.397,0.397]:
            _box(body,"DoorStile",Vector3(x,0,s*0.026),Vector3(0.085,1.99,0.012),wood)
        for y in [-0.91,-0.02,0.91]:
            _box(body,"DoorRail",Vector3(0,y,s*0.026),Vector3(0.73,0.105,0.012),wood)
        for y in [-0.47,0.46]:
            _box(body,"PanelField",Vector3(0,y,s*0.023),Vector3(0.64,0.72,0.009),trim)
        _box(body,"HandleBackplate",Vector3(0.335,-0.04,s*0.028),Vector3(0.065,0.135,0.014),metal)
        _tube(body,"HandleSpindle",Vector3(0.335,-0.04,s*0.030),Vector3(0.335,-0.04,s*0.069),0.014,0.014,metal)
        _tube(body,"LeverGrip",Vector3(0.335,-0.04,s*0.069),Vector3(0.248,-0.04,s*0.069),0.014,0.012,metal)
    for y in [-0.77,0.75]:
        _tube(body,"HingeBarrel",Vector3(-0.453,y-0.045,0),Vector3(-0.453,y+0.045,0),0.012,0.012,metal)
    pivot.configure_leaf(body,hit,"door_south_bathroom",PI*0.5,0.0)

# Wall-backed furnishings and a domestic narrative; no simulated mains power
# or new stock. The radio and bedside lamp remain silent and unpowered.
func _living_and_bedroom_details(root: Node3D) -> void:
    var living := Node3D.new()
    living.name = "LivingRoomDetails"
    root.add_child(living)
    # A shallow shelf against the right outside wall, clear of the hall,
    # table/chair and bathroom entrance.
    _box(living,"RadioShelf",Vector3(4.12,1.35,1.65),Vector3(0.39,0.055,0.76),wood)
    for z in [1.38,1.92]:
        _box(living,"ShelfBracket",Vector3(4.24,1.24,z),Vector3(0.11,0.19,0.04),metal)
    var radio := Node3D.new()
    radio.name = "DeadRadio"
    radio.position = Vector3(4.13,1.38,1.65)
    radio.rotation.y = -PI*0.5
    living.add_child(radio)
    var bakelite := _mat(Color(0.24,0.16,0.105),0.62)
    var dial := _mat(Color(0.63,0.58,0.43),0.85)
    _box(radio,"BakeliteCabinet",Vector3(0,0.115,0),Vector3(0.32,0.23,0.155),bakelite)
    _box(radio,"SpeakerCloth",Vector3(0,0.15,0.081),Vector3(0.28,0.105,0.008),fabric)
    for i in range(12):
        _box(radio,"SpeakerGrille",Vector3(-0.125+float(i)*0.023,0.15,0.087),Vector3(0.005,0.103,0.008),metal)
    _box(radio,"TuningScale",Vector3(0,0.061,0.081),Vector3(0.19,0.033,0.008),dial)
    for i in range(9):
        _box(radio,"ScaleTick",Vector3(-0.08+float(i)*0.02,0.064,0.087),Vector3(0.0018,0.014,0.002),bakelite)
    for x in [-0.125,0.125]:
        _tube(radio,"Knob",Vector3(x,0.06,0.08),Vector3(x,0.06,0.097),0.015,0.015,metal)
    _tube(radio,"BentAerial",Vector3(0.12,0.23,-0.05),Vector3(0.05,0.37,-0.05),0.004,0.004,metal)
    _tube(radio,"AerialTip",Vector3(0.05,0.37,-0.05),Vector3(-0.07,0.40,-0.05),0.003,0.003,metal)
    radio.set_meta("unpowered",true)
    # Written warning rests on the shelf, lit only by available scene light.
    var warning := _box(living,"RadioWarning",Vector3(4.11,1.385,1.89),Vector3(0.16,0.007,0.12),paper)
    var writing := Label3D.new()
    writing.name = "HandwrittenWarning"
    writing.text = "NO REPLY\nDo not answer knocking."
    writing.font_size = 36
    writing.pixel_size = 0.00020
    writing.modulate = Color(0.13,0.10,0.08)
    writing.outline_size = 0
    writing.shaded = true
    writing.rotation.x = -PI*0.5
    writing.position.y = 0.005
    warning.add_child(writing)
    var bedroom := Node3D.new()
    bedroom.name = "BedroomDetails"
    root.add_child(bedroom)
    # Unpowered wall lamp above the bedside, out of the bed's collision.
    var lamp := Node3D.new()
    lamp.name = "BedsideWallLamp"
    lamp.position = Vector3(-4.23,1.82,-3.52)
    bedroom.add_child(lamp)
    _box(lamp,"Mount",Vector3.ZERO,Vector3(0.07,0.19,0.14),wood)
    _tube(lamp,"Arm",Vector3(0.03,0,0),Vector3(0.18,0.08,0),0.012,0.012,metal)
    _tube(lamp,"EnamelShade",Vector3(0.18,0.035,0),Vector3(0.18,0.19,0),0.105,0.045,ceramic)
    _tube(lamp,"Bulb",Vector3(0.18,0.018,0),Vector3(0.18,0.059,0),0.026,0.026,ceramic)
    lamp.set_meta("unpowered",true)

func _bathroom(root: Node3D,home: Node3D) -> void:
    var bath := Node3D.new()
    bath.name = "CompactBathroom"
    root.add_child(bath)
    var y: float = float(home.get_meta("interior_floor_y",0.16))
    bath.position = Vector3(0,y,0)
    bath.set_meta("entry_local",Vector3(3.52,y,-1.05))
    # The rear right room retains its original cabinet against the rear
    # wall. Leave a side aisle from x=1.48 to x=2.65 and an 0.92m doorway.
    _box(bath,"PrivacySideWall",Vector3(2.72,1.40,-2.06),Vector3(0.13,2.80,2.10),plaster,true)
    _box(bath,"PrivacyRearWall",Vector3(3.53,1.40,-3.045),Vector3(1.62,2.80,0.13),plaster,true)
    _box(bath,"FrontLeftJamb",Vector3(2.88,1.40,-1.07),Vector3(0.30,2.80,0.13),plaster,true)
    _box(bath,"FrontRightJamb",Vector3(4.15,1.40,-1.07),Vector3(0.30,2.80,0.13),plaster,true)
    _box(bath,"DoorLintel",Vector3(3.515,2.46,-1.07),Vector3(0.97,0.68,0.13),plaster,true)
    for x in [3.04,3.99]:
        _box(bath,"DoorCasing",Vector3(x,1.06,-0.978),Vector3(0.065,2.12,0.042),trim)
    _box(bath,"DoorHeadCasing",Vector3(3.515,2.12,-0.978),Vector3(1.01,0.065,0.042),trim)
    fixtures.washroom_surfaces(bath)
    _bathroom_door(bath)
    var wc := Node3D.new()
    wc.name = "CloseCoupledToilet"
    wc.position = Vector3(3.52,0.016,-2.69)
    bath.add_child(wc)
    fixtures.toilet(wc)
    _fixture_collision(wc,"PanCollision",Vector3(0,0.23,0.04),Vector3(0.37,0.46,0.50))
    _fixture_collision(wc,"CisternCollision",Vector3(0,0.64,-0.145),Vector3(0.36,0.40,0.18))
    # Basin fixed to the outer wall, clear of the doorway and WC.
    var basin := Node3D.new()
    basin.name = "CompactBasin"
    basin.position = Vector3(4.105,0,-1.82)
    bath.add_child(basin)
    fixtures.basin(basin)
    _fixture_collision(basin,"BasinCollision",Vector3(0,0.80,0),Vector3(0.36,0.15,0.46))
    _box(bath,"MirrorFrame",Vector3(4.28,1.56,-1.82),Vector3(0.055,0.56,0.44),trim)
    _box(bath,"Mirror",Vector3(4.244,1.56,-1.82),Vector3(0.02,0.48,0.36),_mat(Color(0.45,0.51,0.50),0.25))
    _tube(bath,"PaperHolder",Vector3(2.81,0.66,-2.53),Vector3(2.81,0.66,-2.36),0.016,0.016,metal)
    _tube(bath,"PaperRoll",Vector3(2.85,0.66,-2.50),Vector3(2.85,0.66,-2.38),0.052,0.052,paper)
    _box(bath,"VentGrille",Vector3(3.53,2.35,-2.966),Vector3(0.24,0.18,0.035),metal)
    for i in range(5):
        _box(bath,"VentSlot",Vector3(3.53,2.285+float(i)*0.032,-2.944),Vector3(0.19,0.012,0.008),fabric)
    # Wall-mounted wash linen, above the existing side-wall envelope.
    # Keep the entrance and floor clear; no new collision or interactable.
    var linen_mount := Node3D.new()
    linen_mount.name = "BathroomHandTowel"
    bath.add_child(linen_mount)
    _tube(linen_mount,"Rail",Vector3(2.84,1.29,-1.96),Vector3(2.84,1.29,-1.56),0.012,0.012,metal)
    for z in [-1.96,-1.56]:
        _tube(linen_mount,"RailBracket",Vector3(2.79,1.29,z),Vector3(2.84,1.29,z),0.013,0.013,metal)
    fixtures.tea_towel(linen_mount,Vector3(2.85,1.29,-1.76),-PI*0.5,Color(0.49,0.53,0.47))
    bath.set_meta("sanitary_fixtures",2)

func _garden_workstation(root: Node3D,home: Node3D,land) -> void:
    # Rear garden edge, outside cultivated strips, the rear doorway and
    # the existing yard tree. All dimensions in metres.
    var world := Vector3(-36.85,0,151.75)
    world.y = land.surface_height_at(world.x,world.z)
    var station := Node3D.new()
    station.name = "GardenWorkstation"
    station.position = home.to_local(world)
    root.add_child(station)
    var zinc := _mat(Color(0.46,0.48,0.43),0.87)
    var clay := _mat(Color(0.49,0.32,0.24),0.95)
    var soil := _mat(Color(0.19,0.16,0.11),0.99)
    var bench_y := 0.80
    # Individually sample footing heights; shelf and top stay level.
    for x in [-0.48,0.48]:
        for z in [-0.19,0.19]:
            var foot := station.to_global(Vector3(x,0,z))
            foot.y = land.surface_height_at(foot.x,foot.z)
            var y := station.to_local(foot).y
            _box(station,"BenchLeg",Vector3(x,(y+bench_y)*0.5,z),Vector3(0.065,bench_y-y,0.065),wood)
    for i in range(4):
        _box(station,"PottingBenchBoard",Vector3(0,bench_y+0.025,-0.19+float(i)*0.126),Vector3(1.13,0.05,0.121),wood)
    _box(station,"LowerShelf",Vector3(0,0.26,0),Vector3(1.05,0.045,0.43),wood)
    _box(station,"RearApron",Vector3(0,0.72,-0.21),Vector3(1.10,0.12,0.055),trim)
    _box(station,"RaisedBack",Vector3(0,0.94,-0.22),Vector3(1.13,0.20,0.035),wood)
    _fixture_collision(station,"BenchCollision",Vector3(0,0.43,0),Vector3(1.13,0.86,0.52))
    # Nested pots with real interior profiles rather than capped cylinders.
    for i in range(3):
        var at := Vector3(-0.35+float(i)*0.25,0.85,-0.015)
        var radius := 0.09+float(i)*0.013
        fixtures.planter(station,at,radius,clay)
        if i==1:
            _tube(station,"PottingSoil",at+Vector3.UP*0.11,at+Vector3.UP*0.118,radius*0.82,radius*0.82,soil)
    var can := Node3D.new()
    can.name = "GalvanizedWateringCan"
    can.position = Vector3(0.30,0.85,0.08)
    station.add_child(can)
    _tube(can,"CanBody",Vector3(0,0,0),Vector3(0,0.22,0),0.10,0.10,zinc)
    _tube(can,"FillNeck",Vector3(0,0.22,0),Vector3(0,0.255,0),0.043,0.043,zinc)
    _tube(can,"Spout",Vector3(0.075,0.065,0),Vector3(0.25,0.21,0),0.025,0.013,zinc)
    _tube(can,"SprinklerRose",Vector3(0.25,0.21,0),Vector3(0.28,0.23,0),0.027,0.041,zinc)
    var ring := TorusMesh.new()
    ring.inner_radius = 0.075
    ring.outer_radius = 0.092
    ring.rings = 20
    ring.ring_segments = 8
    _mesh(can,"CarryingHandle",ring,zinc,Vector3(-0.04,0.23,0),Vector3(PI*0.5,0,0))
    var trowel := Node3D.new()
    trowel.name = "HandTrowel"
    trowel.position = Vector3(-0.29,0.86,0.20)
    trowel.rotation.y = 0.44
    station.add_child(trowel)
    _tube(trowel,"Handle",Vector3(0,0.02,-0.08),Vector3(0,0.02,0.04),0.018,0.022,wood)
    _tube(trowel,"Tang",Vector3(0,0.02,0.04),Vector3(0,0.018,0.09),0.008,0.009,metal)
    var blade := SurfaceTool.new()
    blade.begin(Mesh.PRIMITIVE_TRIANGLES)
    blade.set_material(zinc)
    for v in [Vector3(-0.042,0.005,0.08),Vector3(0,0.022,0.22),Vector3(0.042,0.005,0.08)]:
        blade.set_normal(Vector3.UP)
        blade.add_vertex(v)
    _mesh(trowel,"Blade",blade.commit(),zinc,Vector3.ZERO)
    for x in [-0.28,0.18]:
        _box(station,"SeedTray",Vector3(x,0.305,0),Vector3(0.32,0.08,0.28),trim)
        _box(station,"TraySoil",Vector3(x,0.352,0),Vector3(0.29,0.014,0.25),soil)
    station.set_meta("grounded_garden_workstation",true)
