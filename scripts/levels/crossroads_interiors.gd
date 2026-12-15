extends Node3D
## Architectural interior finishing and threshold collision, placed at runtime on the existing houses.
const DOOR_MOTION = preload("res://scripts/levels/crossroads_benchmark_door.gd")
const DRAWER_MOTION = preload("res://scripts/levels/crossroads_drawer_motion.gd")
const BENCHMARK = preload("res://scripts/levels/crossroads_benchmark_homestead.gd")
const DETAILS = preload("res://scripts/levels/crossroads_household_details.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const VILLAGE_FURNISHINGS = preload("res://scripts/levels/crossroads_village_furnishings.gd")
const REALISM = preload("res://scripts/levels/crossroads_realism_finish.gd")
const PRODUCTION = preload("res://scripts/architecture/production_house_finish.gd")
const FLOOR = preload("res://assets/materials/production/wood_floor.tres")
const TABLE_FINISH = preload("res://scripts/architecture/production_table_finish.gd")
const BED_FINISH = preload("res://scripts/architecture/production_bedroom_finish.gd")
const ROOM_FINISH = preload("res://scripts/architecture/production_room_surfaces.gd")
const PHOTO_WOOD = preload("res://assets/materials/wood_peeling_paint_weathered/albedo.jpg")
const WOOD_NORMAL = preload("res://assets/materials/wood_peeling_paint_weathered/normal.jpg")
const WOOD_ROUGH = preload("res://assets/materials/wood_peeling_paint_weathered/roughness.jpg")
const WOOD_AO = preload("res://assets/materials/wood_peeling_paint_weathered/ao.jpg")
const PLASTER_ROUGH = preload("res://assets/materials/grey_plaster/roughness.jpg")
const PLASTER_AO = preload("res://assets/materials/grey_plaster/ao.jpg")
const BRICK_NORMAL = preload("res://assets/materials/rough_plaster_brick_02/normal.jpg")
const BRICK_ROUGH = preload("res://assets/materials/rough_plaster_brick_02/roughness.jpg")
const BRICK_AO = preload("res://assets/materials/rough_plaster_brick_02/ao.jpg")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const PLASTER = preload("res://assets/materials/grey_plaster/albedo.jpg")
const PLASTER_NORMAL = preload("res://assets/materials/grey_plaster/normal.jpg")
const IRON = preload("res://assets/materials/shared/iron.tres")
const CONCRETE = preload("res://assets/crossroads_kit/materials/concrete.tres")
var land = PROFILE.new()
var houses_finished := 0
var residential_v2_active := false
var ramps := 0
var modular_ceilings := 0
var furniture_count := 0
var electrical_fixtures := 0
var operable_cabinets: Dictionary = {}
var compartment_mechanisms: Dictionary = {}
var unpowered_switches: Dictionary = {}
var operable_entry_doors: Dictionary = {}
var operable_furniture_doors: Dictionary = {}
var village_furnishings = VILLAGE_FURNISHINGS.new()
var village_furniture_count := 0
var household_count := 0
var chairs := 0
var cooking_ranges := 0
var curtained_windows := 0
var details = DETAILS.new()
var furniture_materials: Dictionary = {}
var softened_surfaces := 0
var bed_textiles := 0
var porch_lights := 0
var abandoned_rooms := 0
var realistic_houses := 0
var drainage_runs := 0
var aged_wall_faces := 0
var window_repairs := 0
var rounded_textiles := 0
var draft_houses := 0
var complete_pbr_assignments := 0
var realism = REALISM.new()
var textile_meshes: Dictionary = {}

func _ready() -> void:
    call_deferred("_finish_all")

func _finish_all() -> void:
    var houses := get_node("../Houses")
    for site in PROFILE.HOMES:
        var home := houses.get_node_or_null(str(site["name"])) as Node3D
        if home != null:
            if str(site["name"])=="WornWhiteHouse" and not (OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1" and OS.get_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST")=="1"):
                if _install_v2(home):
                    continue
                push_warning("Worn White V2 installation rejected; keeping legacy residence.")
            _finish(home,site)

# Runtime load avoids a cyclic preload: the candidate uses the legacy drawer
# and threshold builders. The replacement is now the default live house.
func _install_v2(original: Node3D) -> bool:
    var packed := load("res://scenes/houses/worn_white_house_v2_candidate.tscn") as PackedScene
    if packed==null:
        return false
    var candidate := packed.instantiate() as Node3D
    if candidate==null:
        return false
    var parent := original.get_parent()
    var original_index := original.get_index()
    candidate.name = "WornWhiteHouseReplacement"
    candidate.transform = original.transform
    parent.add_child(candidate)
    if not candidate.has_method("prepare_site_thresholds") or not bool(candidate.call("prepare_site_thresholds")):
        parent.remove_child(candidate)
        candidate.queue_free()
        return false
    var registry: Dictionary = candidate.call("interaction_registry")
    var valid: bool = registry.get("doors",{}).size()==6 and registry.get("cabinets",{}).has("cabinet_WornWhiteHouse") and registry.get("compartments",{}).size()==2 and registry.get("switches",{}).has("switch_WornWhiteHouse") and registry.get("furniture_doors",{}).size()==2
    var targets := {"doors":operable_entry_doors,"cabinets":operable_cabinets,"compartments":compartment_mechanisms,"switches":unpowered_switches,"furniture_doors":operable_furniture_doors}
    for key in targets:
        for id in registry.get(key,{}):
            var node = registry[key][id]
            if not is_instance_valid(node) or not candidate.is_ancestor_of(node) or targets[key].has(id):
                valid = false
    if not valid:
        parent.remove_child(candidate)
        candidate.queue_free()
        return false
    # Swap only after the new fit and interaction registry are present.
    # Removed original cannot leave hidden colliders or duplicate ray targets.
    parent.remove_child(original)
    original.queue_free()
    candidate.name = "WornWhiteHouse"
    parent.move_child(candidate,original_index)
    for key in targets:
        targets[key].merge(registry[key])
    candidate.set_meta("candidate_only",false)
    candidate.set_meta("residential_v2_active",true)
    residential_v2_active = true
    houses_finished += 1
    household_count += 1
    ramps += 2
    # Legacy finish counters describe only houses actually using that pass.
    print("ASHFALL_RESIDENTIAL_V2: WornWhiteHouse installed; legacy house removed")
    return true

func _finish(home: Node3D,site: Dictionary) -> void:
    var kind := str(site["kind"])
    var dimensions: Vector2 = land.house_dimensions(kind)
    var modular := kind in ["blue_sill","lane_brick"]
    var floor_y := 0.01 if modular else 0.16
    var entry_x := -2.0 if kind == "lane_brick" else 0.0
    _soften_house_finish(home)
    var root := Node3D.new()
    root.name = "InteriorFinish"
    home.add_child(root)
    var trim := WOOD.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.47,0.41,0.34)
    var width := dimensions.x
    var depth := dimensions.y
    # Skirting sits against the wall, leaving the original entrances untouched.
    for side in [-1.0,1.0]:
        _box(root,"SideSkirting",Vector3(float(side)*(width*0.5-0.19),floor_y+0.065,0),Vector3(0.055,0.13,depth-0.36),trim)
    _end_trim(root,width,depth*0.5-0.19,entry_x,1.0,floor_y,trim)
    if modular:
        _box(root,"RearSkirting",Vector3(0,floor_y+0.065,-depth*0.5+0.19),Vector3(width-0.38,0.13,0.055),trim)
        var ceiling := StandardMaterial3D.new()
        ceiling.albedo_texture = PLASTER
        ceiling.albedo_color = Color(0.67,0.65,0.59)
        ceiling.normal_enabled = true
        ceiling.normal_texture = PLASTER_NORMAL
        ceiling.normal_scale = 0.25
        ceiling.roughness = 0.94
        ceiling.roughness_texture = PLASTER_ROUGH
        ceiling.ao_enabled = true
        ceiling.ao_texture = PLASTER_AO
        ceiling.ao_light_affect = 0.12
        ceiling.uv1_triplanar = true
        ceiling.uv1_scale = Vector3(0.65,0.65,0.65)
        _box(root,"OldPlasterCeiling",Vector3(0,3.05,0),Vector3(width-0.16,0.12,depth-0.16),ceiling)
        for j in range(3):
            _box(root,"CeilingJoist",Vector3(0,2.94,-depth*0.3+float(j)*depth*0.3),Vector3(width-0.32,0.14,0.11),trim)
        modular_ceilings += 1
    else:
        _end_trim(root,width,-depth*0.5+0.19,0.0,1.0,floor_y,trim)
    _ramp(root,home,entry_x,depth*0.5,floor_y,1.0)
    if not modular:
        _ramp(root,home,0.0,depth*0.5,floor_y,-1.0)
    home.set_meta("interior_floor_y",floor_y)
    home.set_meta("entry_local",Vector3(entry_x,floor_y,depth*0.5))
    _furnish(root,kind,dimensions,floor_y,str(site["name"]))
    _electrical_details(root,kind,dimensions,floor_y,entry_x,str(site["name"]))
    var room := root.get_node("Furnishings") as Node3D
    var receipt: Dictionary = details.dress(root,room,kind,dimensions,floor_y,site)
    household_count += 1
    chairs += int(receipt["chairs"])
    cooking_ranges += int(receipt["ranges"])
    curtained_windows += int(receipt["curtains"])
    abandoned_rooms += int(receipt.get("abandoned",0))
    if bool(root.get_node("HouseholdDetails").get_meta("draft_curtains",false)):
        draft_houses += 1
    if str(home.name) in ["SouthWhiteYard","GreenWellsYard","BluePorchNorth"]:
        _porch_lamp(root,entry_x,depth*0.5,floor_y)
        porch_lights += 1
    if str(home.name)==BENCHMARK.NAME:
        BENCHMARK.new().build(home,land)
    else:
        var expansion: Dictionary = village_furnishings.dress(home,root,kind,dimensions,floor_y,site,str(receipt["identity"]),(furniture_materials["linen"] as StandardMaterial3D).albedo_texture)
        village_furniture_count += int(expansion["count"])
        operable_furniture_doors.merge(expansion["doors"])
    var finish: Dictionary = realism.finish(home,kind,dimensions)
    drainage_runs += int(finish["drainage_runs"])
    aged_wall_faces += int(finish["aged_wall_faces"])
    window_repairs += int(finish["window_repairs"])
    PRODUCTION.new().finish(home,kind,dimensions)
    if not modular:
        ROOM_FINISH.new().finish_legacy(home,root,floor_y)
    if modular:
        _install_modular_entry(home)
    realistic_houses += 1
    houses_finished += 1

func _end_trim(root: Node3D,width: float,z: float,door_x: float,half_gap: float,y: float,mat: Material) -> void:
    var left := -width*0.5+0.20
    var right := width*0.5-0.20
    for pair in [Vector2(left,door_x-half_gap),Vector2(door_x+half_gap,right)]:
        var length: float = pair.y-pair.x
        if length > 0.05:
            _box(root,"EndSkirting",Vector3((pair.x+pair.y)*0.5,y+0.065,z),Vector3(length,0.13,0.055),mat)

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = mat
    part.mesh = mesh
    part.position = at
    root.add_child(part)

func _ramp(root: Node3D,home: Node3D,x: float,edge: float,y: float,side: float) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(CONCRETE)
    # A short collision-matched sill transition, with the far edge sampled from
    # the same world-space triangles that carry the player.
    var inner_left := Vector3(x-0.67,y+0.008,side*(edge-0.18))
    var inner_right := Vector3(x+0.67,y+0.008,side*(edge-0.18))
    var outer_left := Vector3(x-0.67,0,side*(edge+1.05))
    var outer_right := Vector3(x+0.67,0,side*(edge+1.05))
    for point in [0,1]:
        var local: Vector3 = outer_left if point==0 else outer_right
        var world: Vector3 = home.to_global(local)
        world.y = land.surface_height_at(world.x,world.z)+0.025
        if point==0:
            outer_left = home.to_local(world)
        else:
            outer_right = home.to_local(world)
    var verts := [inner_left,inner_right,outer_left,inner_right,outer_right,outer_left]
    if side < 0.0:
        verts = [inner_left,outer_left,inner_right,inner_right,outer_left,outer_right]
    for v in verts:
        st.set_uv(Vector2(v.x,v.z))
        st.add_vertex(v)
    st.generate_normals()
    st.generate_tangents()
    var mesh := st.commit()
    var body := StaticBody3D.new()
    body.name = "EntranceSill" if side>0 else "RearSill"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    body.add_child(visual)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
    ramps += 1

# New furnishings are built from dimensioned parts and the retained material
# library, not the excluded legacy props. All placements are house-local.
func _furnish(root: Node3D, kind: String, dimensions: Vector2, floor_y: float, site_name: String) -> void:
    if furniture_materials.is_empty():
        var timber := WOOD.duplicate() as StandardMaterial3D
        timber.albedo_color = Color(0.58,0.48,0.36)
        timber.roughness = 0.91
        var dark := WOOD.duplicate() as StandardMaterial3D
        dark.albedo_color = Color(0.36,0.30,0.24)
        dark.roughness = 0.93
        timber.albedo_texture = PHOTO_WOOD
        dark.albedo_texture = PHOTO_WOOD
        timber.ao_light_affect = 0.12
        dark.ao_light_affect = 0.12
        var weave := _textile_texture()
        var linen := StandardMaterial3D.new()
        linen.albedo_color = Color(0.53,0.50,0.44)
        linen.roughness = 1.0
        linen.albedo_texture = weave
        linen.uv1_scale = Vector3(5,5,5)
        var blanket := StandardMaterial3D.new()
        blanket.albedo_color = Color(0.32,0.36,0.32)
        blanket.roughness = 1.0
        blanket.albedo_texture = weave
        blanket.uv1_scale = Vector3(7,7,7)
        furniture_materials = {"timber":timber,"dark":dark,"linen":linen,"blanket":blanket}
    var room := Node3D.new()
    room.name = "Furnishings"
    root.add_child(room)
    var half := dimensions * 0.5
    # The original houses have a central 2.65 m hall and side-room doorways
    # at local z=0. Keep that hall, side-room access and both entrances open.
    var side_x := (half.x+1.4)*0.5
    var bed_at := Vector2(-side_x,-half.y+1.48)
    var cabinet_at := Vector2(side_x,-half.y+0.65)
    var table_at := Vector2(side_x,half.y-1.40)
    if kind == "blue_sill":
        bed_at = Vector2(-half.x+1.15,-half.y+1.48)
        cabinet_at = Vector2(half.x-1.10,-half.y+0.65)
        table_at = Vector2(half.x-1.55,half.y-1.40)
    elif kind == "lane_brick":
        # Front entry x=-2, centre passage x=0, rear utility wing to the right.
        bed_at = Vector2(2.45,-3.65)
        cabinet_at = Vector2(-2.45,-half.y+0.65)
        table_at = Vector2(2.35,3.50)
    # A deterministic visual variation only; keep collision dimensions stable.
    var cover := (furniture_materials["blanket"] as StandardMaterial3D).duplicate() as StandardMaterial3D
    var shades := [Color(0.31,0.35,0.30),Color(0.39,0.34,0.29),Color(0.33,0.36,0.39)]
    cover.albedo_color = shades[posmod(site_name.hash(),shades.size())]
    _bed(room,bed_at,floor_y,cover)
    BED_FINISH.finish_legacy(room.get_node("TimberBed"),posmod(site_name.hash(),3))
    _cabinet(room,cabinet_at,floor_y,site_name)
    _table(room,table_at,floor_y)
    root.set_meta("furniture_count",room.get_child_count())

func _furniture_body(root: Node3D,label: String,at: Vector2,y: float,size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = Vector3(at.x,y,at.y)
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position.y = size.y*0.5
    body.add_child(hit)
    furniture_count += 1
    return body

func _textile_texture() -> ImageTexture:
    # Deterministic woven fibre pattern, shared by all the bed materials.
    var image := Image.create(64,64,false,Image.FORMAT_RGB8)
    for y in range(64):
        for x in range(64):
            var weave := 0.92 if (x+y)%2==0 else 0.78
            var fleck := float(posmod(x*37+y*53+x*y*7,17))/170.0
            var value := clampf(weave-fleck,0.0,1.0)
            image.set_pixel(x,y,Color(value,value,value))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func _rounded_point(axis: Vector3,u: Vector3,v: Vector3,half: Vector3,radius: float,s: float,t: float) -> Array[Vector3]:
    var outer := (axis+u*s+v*t)*half
    var inner := half-Vector3.ONE*radius
    var core := outer.clamp(-inner,inner)
    var normal := (outer-core).normalized()
    return [core+normal*radius,normal]

func _soft_box(parent: Node3D,label: String,at: Vector3,size: Vector3,radius: float,material: Material) -> void:
    # Rounded textile form, not a rigid rectangular pillow. Cache geometry
    # per size; collision remains the original furniture body.
    var key := str(size)+":"+str(radius)
    if not textile_meshes.has(key):
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var half := size*0.5
        var steps := [-1.0,-0.80,0.0,0.80,1.0]
        for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
            var n: Vector3 = axis
            var u := Vector3.RIGHT if absf(n.x)<0.5 else Vector3.BACK
            var v := n.cross(u).normalized()
            for row in range(4):
                for col in range(4):
                    var coords: Array[Vector2] = [Vector2(steps[col],steps[row]),Vector2(steps[col+1],steps[row]),Vector2(steps[col],steps[row+1]),Vector2(steps[col+1],steps[row+1])]
                    # Clockwise winding as viewed from the outside.
                    for i in [0,2,1,1,2,3]:
                        var uv: Vector2 = coords[i]
                        var point := _rounded_point(n,u,v,half,radius,uv.x,uv.y)
                        st.set_uv((uv+Vector2.ONE)*0.5)
                        st.set_normal(point[1])
                        st.add_vertex(point[0])
        textile_meshes[key] = st.commit()
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = textile_meshes[key] as Mesh
    visual.material_override = material
    visual.position = at
    parent.add_child(visual)
    rounded_textiles += 1

func _bed(root: Node3D,at: Vector2,y: float,cover: Material) -> void:
    var body := _furniture_body(root,"TimberBed",at,y,Vector3(1.06,1.02,2.02))
    var wood: Material = furniture_materials["timber"]
    var dark: Material = furniture_materials["dark"]
    var linen: Material = furniture_materials["linen"]
    for x in [-0.46,0.46]:
        for z in [-0.94,0.94]:
            _box(body,"BedPost",Vector3(x,0.19,z),Vector3(0.10,0.38,0.10),dark)
        _box(body,"SideRail",Vector3(x,0.31,0),Vector3(0.10,0.16,1.93),wood)
    for z in [-0.94,0.94]:
        _box(body,"EndRail",Vector3(0,0.31,z),Vector3(0.94,0.16,0.10),wood)
    _box(body,"Headboard",Vector3(0,0.72,-0.95),Vector3(1.02,0.60,0.10),wood)
    for i in range(4):
        _box(body,"HeadboardSlat",Vector3(-0.39+float(i)*0.26,0.72,-0.89),Vector3(0.19,0.48,0.025),dark)
    _soft_box(body,"Mattress",Vector3(0,0.44,0),Vector3(0.93,0.18,1.82),0.065,linen)
    _soft_box(body,"FoldedCover",Vector3(0,0.545,0.23),Vector3(0.95,0.045,1.30),0.018,cover)
    _soft_box(body,"Pillow",Vector3(0,0.58,-0.61),Vector3(0.66,0.11,0.36),0.049,linen)
    _soft_box(body,"FoldedLinen",Vector3(0.23,0.59,0.73),Vector3(0.39,0.055,0.26),0.022,linen)
    _soft_box(body,"LinenFold",Vector3(0.23,0.625,0.73),Vector3(0.37,0.025,0.24),0.009,cover)
    for side in [-1.0,1.0]:
        _box(body,"MattressPiping",Vector3(float(side)*0.457,0.476,0),Vector3(0.014,0.012,1.69),linen)
    bed_textiles += 1

func _cabinet(root: Node3D,at: Vector2,y: float,site_name: String) -> void:
    var body := _furniture_body(root,"StorageCabinet",at,y,Vector3(1.05,1.52,0.55))
    var wood: Material = furniture_materials["timber"]
    var dark: Material = furniture_materials["dark"]
    _box(body,"BackPanel",Vector3(0,0.80,-0.24),Vector3(0.97,1.34,0.035),dark)
    for side in [-1.0,1.0]:
        _box(body,"SidePanel",Vector3(float(side)*0.475,0.80,0),Vector3(0.045,1.34,0.50),dark)
    _box(body,"BottomPanel",Vector3(0,0.17,0),Vector3(0.92,0.055,0.49),dark)
    for x in [-0.45,0.45]:
        for z in [-0.19,0.19]:
            _box(body,"Foot",Vector3(x,0.08,z),Vector3(0.08,0.16,0.08),wood)
    _box(body,"Top",Vector3(0,1.485,0),Vector3(1.05,0.07,0.53),wood)
    for i in range(3):
        var h := 0.32+float(i)*0.42
        var drawer := Node3D.new()
        drawer.name = "Drawer%d" % i
        drawer.position.y = h
        body.add_child(drawer)
        _box(drawer,"DrawerFront",Vector3(0,0,0.224),Vector3(0.91,0.37,0.045),wood)
        _box(drawer,"IronPull",Vector3(0,0,0.260),Vector3(0.18,0.035,0.03),IRON)
        for side in [-1.0,1.0]:
            _box(drawer,"PullBackplate",Vector3(float(side)*0.083,0,0.251),Vector3(0.032,0.048,0.012),dark)
            _box(drawer,"PullFastener",Vector3(float(side)*0.083,0.016,0.260),Vector3(0.011,0.011,0.009),IRON)
        _box(drawer,"DrawerBottom",Vector3(0,-0.15,-0.01),Vector3(0.85,0.035,0.42),dark)
        for side in [-1.0,1.0]:
            _box(drawer,"DrawerSide",Vector3(float(side)*0.41,-0.075,-0.01),Vector3(0.035,0.15,0.42),wood)
        _box(drawer,"DrawerBack",Vector3(0,-0.075,-0.215),Vector3(0.85,0.15,0.035),wood)
    var id := "cabinet_"+site_name
    METADATA.set_target(body,id)
    body.set_meta(METADATA.DRAWER_OPEN,false)
    body.set_meta(METADATA.DRAWER_MOVING,false)
    for i in range(3):
        var extension := CollisionShape3D.new()
        extension.name = "OpenDrawerCollision" if i==2 else "OpenDrawerCollision%d"%i
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.91,0.37,0.23)
        extension.shape = shape
        extension.position = Vector3(0,0.32+float(i)*0.42,0.365)
        extension.disabled = true
        body.add_child(extension)
        var mechanism := DRAWER_MOTION.new()
        mechanism.drawer_index = i
        mechanism.name = "DrawerMotion" if i==2 else "DrawerMotion%d"%i
        body.add_child(mechanism)
        if i!=2:
            compartment_mechanisms["drawer_"+id+"_"+str(i)] = mechanism
    operable_cabinets[id] = body

func _table(root: Node3D,at: Vector2,y: float) -> void:
    var body := _furniture_body(root,"WorkTable",at,y,Vector3(1.30,0.82,0.72))
    TABLE_FINISH.new().build(body,1.30,0.72,0.82)

func toggle_cabinet(id: String) -> String:
    var body := operable_cabinets.get(id) as StaticBody3D
    if body==null:
        return ""
    return str(body.get_node("DrawerMotion").call("request_toggle"))

func compartment_prompt(id: String) -> String:
    var mechanism = compartment_mechanisms.get(id)
    if mechanism==null:
        return ""
    var label := "lower drawer" if mechanism.drawer_index==0 else "middle drawer"
    return "[E]  "+("Close " if mechanism.desired_open else "Open ")+label

func toggle_compartment(id: String) -> String:
    var mechanism = compartment_mechanisms.get(id)
    if mechanism==null:
        return ""
    var message: String = mechanism.request_toggle()
    if message=="Drawer open.":
        return "Drawer open. Empty."
    return message

func toggle_unpowered_switch(id: String) -> String:
    var body := unpowered_switches.get(id) as StaticBody3D
    if body==null:
        return ""
    var switched := not bool(body.get_meta(METADATA.SWITCH_ON,false))
    body.set_meta(METADATA.SWITCH_ON,switched)
    var lever := body.get_node("Toggle") as Node3D
    lever.rotation.x = 0.35 if switched else -0.35
    return "Switch clicked. No power."

func _porch_lamp(root: Node3D,entry_x: float,front: float,floor_y: float) -> void:
    # Only three occupied-looking pools of light; the other homes stay dark.
    # Downward, short-range fixture outside the wall, away from the doorway.
    var lamp := Node3D.new()
    lamp.name = "NightPorchLamp"
    lamp.position = Vector3(entry_x+0.92,floor_y+2.18,front+0.14)
    root.add_child(lamp)
    var housing := IRON.duplicate() as StandardMaterial3D
    housing.albedo_color = Color(0.28,0.26,0.23)
    var lens := StandardMaterial3D.new()
    lens.albedo_color = Color(0.68,0.48,0.28)
    lens.emission_enabled = true
    lens.emission = Color(0.85,0.56,0.30)
    lens.emission_energy_multiplier = 0.10
    _box(lamp,"WallPlate",Vector3(0,0,-0.05),Vector3(0.14,0.20,0.07),housing)
    _box(lamp,"RainHood",Vector3(0,0.08,0.04),Vector3(0.23,0.05,0.24),housing)
    _box(lamp,"FrostedLens",Vector3(0,0,0.04),Vector3(0.16,0.11,0.16),lens)
    var light := SpotLight3D.new()
    light.name = "PorchPool"
    light.position = Vector3(0,-0.07,0.11)
    light.rotation_degrees = Vector3(-72,180,0)
    light.light_color = Color(1.0,0.72,0.43)
    light.light_energy = 0.12
    light.spot_range = 2.4
    light.spot_angle = 48.0
    light.spot_attenuation = 1.65
    light.spot_angle_attenuation = 1.8
    light.shadow_enabled = true
    lamp.add_child(light)

func _electrical_details(root: Node3D,_kind: String,size: Vector2,floor_y: float,entry_x: float,site_name: String) -> void:
    var cream := StandardMaterial3D.new()
    cream.albedo_color = Color(0.74,0.71,0.62)
    cream.roughness = 0.65
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.17,0.18,0.16)
    dark.roughness = 0.84
    # Backplates and recessed sockets remain on walls, away from doors.
    # Houses remain unpowered; the existing switch has a physical ray target.
    var wall_x := size.x*0.5-0.245
    for side in [-1.0,1.0]:
        var mount := Node3D.new()
        mount.name = "WallOutlet"
        mount.position = Vector3(float(side)*wall_x,floor_y+0.38,-size.y*0.20)
        mount.rotation.y = -float(side)*PI*0.5
        root.add_child(mount)
        _box(mount,"PorcelainFace",Vector3.ZERO,Vector3(0.12,0.078,0.025),cream)
        for x in [-0.026,0.026]:
            _box(mount,"RecessedSocket",Vector3(x,0,0.014),Vector3(0.009,0.021,0.004),dark)
        electrical_fixtures += 1
    var switch := StaticBody3D.new()
    switch.collision_layer = 1
    switch.collision_mask = 0
    switch.name = "EntryLightSwitch"
    switch.position = Vector3(entry_x+1.05,floor_y+1.22,size.y*0.5-0.245)
    switch.rotation.y = PI
    root.add_child(switch)
    _box(switch,"BakelitePlate",Vector3.ZERO,Vector3(0.075,0.11,0.024),cream)
    _box(switch,"Toggle",Vector3(0,0,0.019),Vector3(0.025,0.036,0.023),dark)
    var lever := switch.get_node("Toggle") as Node3D
    lever.rotation.x = -0.35
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.075,0.11,0.032)
    hit.shape = shape
    hit.position.z = 0.014
    switch.add_child(hit)
    var id := "switch_"+site_name
    METADATA.set_target(switch,id)
    switch.set_meta(METADATA.SWITCH_ON,false)
    unpowered_switches[id] = switch
    electrical_fixtures += 1

func _soften_house_finish(home: Node3D) -> void:
    # Local copies only: tame exaggerated bump/occlusion and reflective
    # glazing on the existing houses; preserve authored texture identity.
    var replacements: Dictionary = {}
    for node in home.find_children("*","MeshInstance3D",true,false):
        var visual := node as MeshInstance3D
        var original := visual.get_active_material(0) as StandardMaterial3D
        if original==null:
            continue
        var texture := original.albedo_texture
        var path := texture.resource_path if texture!=null else ""
        var plaster := "rough_plaster_brick_02/" in path or "grey_plaster/" in path
        var glazing := original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and original.albedo_color.a<0.5
        var wood_surface := "wood_peeling_paint_weathered/" in path or "reclaimed_wood.res" in path
        # Painted, flaking joinery is suitable for frames, not an entire
        # floor. Classify actual horizontal panels, including modular slabs.
        var extent := visual.mesh.get_aabb().size if visual.mesh!=null else Vector3.ZERO
        if extent.y<0.19 and extent.x>1.8 and extent.z>1.8 and wood_surface:
            visual.material_override = FLOOR
            complete_pbr_assignments += 1
            softened_surfaces += 1
            continue
        if not plaster and not glazing and not wood_surface:
            continue
        var key := original.get_instance_id()
        if not replacements.has(key):
            var material := original.duplicate() as StandardMaterial3D
            if plaster:
                var age := float(posmod(str(home.name).hash(),7))/6.0
                material.albedo_color = original.albedo_color.lerp(Color(0.65,0.64,0.59),0.13+age*0.16)
                var brick := "rough_plaster_brick_02/" in path
                material.normal_enabled = true
                material.normal_texture = BRICK_NORMAL if brick else PLASTER_NORMAL
                material.roughness_texture = BRICK_ROUGH if brick else PLASTER_ROUGH
                material.ao_enabled = true
                material.ao_texture = BRICK_AO if brick else PLASTER_AO
                material.normal_scale = minf(original.normal_scale,0.24)
                material.ao_light_affect = 0.12
                material.roughness = 0.94
                material.metallic_specular = 0.12
            elif wood_surface and not glazing:
                material.albedo_texture = PHOTO_WOOD
                material.normal_enabled = true
                material.normal_texture = WOOD_NORMAL
                material.roughness_texture = WOOD_ROUGH
                material.ao_enabled = true
                material.ao_texture = WOOD_AO
                material.albedo_color = original.albedo_color.lerp(Color(0.54,0.51,0.45),0.20)
                material.normal_scale = minf(original.normal_scale,0.32)
                material.ao_light_affect = minf(original.ao_light_affect,0.14)
                material.roughness = 0.92
            else:
                material.roughness = 0.40
                material.metallic = 0.0
                material.metallic_specular = 0.16
            replacements[key] = material
        var assigned := replacements[key] as StandardMaterial3D
        visual.material_override = assigned
        if assigned.albedo_texture!=null and assigned.normal_enabled and assigned.normal_texture!=null and assigned.roughness_texture!=null and assigned.ao_enabled and assigned.ao_texture!=null:
            complete_pbr_assignments += 1
        softened_surfaces += 1

# Convert the existing metal door only after static architectural finishing.
# Preserve its authored open pose and actual kit visual; replace its disabled
# static collider with an animatable leaf, not a second door mesh.
func _install_modular_entry(home: Node3D) -> void:
    var source := home.get_node_or_null("BuiltHouse/ExteriorDetails/WeatheredOpenDoor") as Node3D
    if source==null:
        push_error("Missing authored modular door: "+str(home.name))
        return
    var old_body := source.get_node_or_null("Collision") as StaticBody3D
    if old_body==null:
        push_error("Missing authored modular door collision: "+str(home.name))
        return
    var old_hit := old_body.get_node_or_null("Shape0") as CollisionShape3D
    if old_hit==null or old_hit.shape==null or old_body.collision_layer!=0:
        push_error("Unexpected authored modular door collider: "+str(home.name))
        return
    var pivot := DOOR_MOTION.new()
    pivot.name = "OperableEntryDoor"
    pivot.transform = source.transform
    source.get_parent().add_child(pivot)
    var open_yaw := pivot.rotation.y
    source.reparent(pivot,true)
    source.transform = Transform3D.IDENTITY
    var body := AnimatableBody3D.new()
    body.name = "MetalLeafBody"
    body.sync_to_physics = false
    body.collision_layer = 1
    body.collision_mask = 0
    body.transform = old_body.transform
    pivot.add_child(body)
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    hit.shape = old_hit.shape.duplicate() as Shape3D
    hit.transform = old_hit.transform
    body.add_child(hit)
    source.remove_child(old_body)
    old_body.queue_free()
    var id := "door_entry_"+str(home.name)
    pivot.configure_leaf(body,hit,id,open_yaw,0.0)
    operable_entry_doors[id] = pivot

func toggle_entry_door(id: String) -> String:
    if id.begins_with("door_south_"):
        return toggle_benchmark_door(id)
    var door = operable_entry_doors.get(id,operable_furniture_doors.get(id))
    return str(door.request_toggle()) if is_instance_valid(door) else ""

func toggle_benchmark_door(id: String) -> String:
    var paths := {"door_south_front":"ProppedFrontDoor","door_south_rear":"ProppedRearDoor","door_south_bathroom":"CompactBathroom/BathroomDoor","door_south_cupboard_left":"KitchenSideboard/LeftLeaf","door_south_cupboard_right":"KitchenSideboard/RightLeaf","door_south_fridge":"ProductionFurnishings/EnamelRefrigerator/FridgeDoor","door_south_freezer":"ProductionFurnishings/EnamelRefrigerator/FreezerDoor","door_south_wardrobe_left":"ProductionFurnishings/BedroomWardrobe/LeftDoor","door_south_wardrobe_right":"ProductionFurnishings/BedroomWardrobe/RightDoor"}
    if not paths.has(id):
        return ""
    var name_value := str(paths[id])
    var door := get_node_or_null("../Houses/SouthWhiteYard/BenchmarkPolish/"+name_value)
    if door==null:
        return ""
    return str(door.call("request_toggle"))
