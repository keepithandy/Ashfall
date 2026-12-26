@tool
extends Node3D
## Terrain-sampled western drainage, pedestrian bridge and banks.
## No new inventory or gameplay state. All coordinates are world metres.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const GEO = preload("res://scripts/architecture/production_geometry.gd")
const GRAVEL = preload("res://scripts/terrain/crossroads_gravel.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const GRASS = preload("res://scripts/environment/ashfall_grass_library.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const WATER = preload("res://assets/shaders/crossroads_creek_water.gdshader")
const BOULDER = preload("res://scenes/nature/mossy_boulder.tscn")
const GRAVEL_CLUSTER = preload("res://scenes/nature/extra/stone_scatter.tscn")
const WATER_COLUMNS := 8
var land = PROFILE.new()
var water_segments := 0
var bank_clumps := 0
var creek_stones := 0
var shoreline_rejected_rows := 0
var core_water_missing_rows := 0
var extended_water_missing_rows := 0
var bridge_center := Vector3.ZERO
var bridge_surface_y := 0.0
var farm_bridge_center := Vector3.ZERO
var farm_bridge_max_grade := 0.0
var farm_bridge_min_underdeck_clearance := INF
var stabilization_stones := 0
var rooted_sedges := 0

func _ready() -> void:
    if has_node("Water"):
        return
    _water()
    _trail(PROFILE.CREEK_TRAIL,"EastBankTrail",0.68,true,true)
    _trail(PROFILE.CREEK_OVERLOOK,"OverlookTrail",0.68,true,false)
    _trail(land.creek_bank_trail(),"ContinuousEastBankTrail")
    _trail_junction(Vector2(-117.0,-23.0),1.12,"FootbridgeTrailJunction")
    _trail_junction(Vector2(land.creek_x(PROFILE.FARM_CROSSING_Z)+15.5,PROFILE.FARM_CROSSING_Z),1.45,"FarmTrailJunction")
    _bridge()
    _farm_bridge()
    if PROFILE.LOW_VEGETATION:
        _banks()
    _stone_bars()
    _bank_finishing()
    print("CROSSROADS_CREEK: segments=",water_segments," bank_clumps=",bank_clumps," stones=",creek_stones," rejected_shore_rows=",shoreline_rejected_rows," core_missing_rows=",core_water_missing_rows," extended_missing_rows=",extended_water_missing_rows," stabilization_stones=",stabilization_stones," rooted_sedges=",rooted_sedges)

func _ground(x: float,z: float) -> float:
    return land.surface_height_at(x,z)

func _water_edge(x: float,z: float,direction: float,y: float) -> float:
    # Find the actual terrain/water intersection, not an idealized bank.
    # Bracket the first dry point from the channel, rather than assume
    # that a distant terrace is above water. This avoids spanning a dry
    # bank or disconnected floodplain depression at irregular bends.
    var low := 0.0
    var high := 0.5
    while high<10.0 and _ground(x+direction*high,z)<y:
        low = high
        high += 0.5
    if _ground(x+direction*high,z)<y:
        return INF
    for i in range(9):
        var mid := (low+high)*0.5
        if _ground(x+direction*mid,z)<y:
            low = mid
        else:
            high = mid
    return x+direction*low

func _water() -> void:
    var material := ShaderMaterial.new()
    material.shader = WATER
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var previous := PackedVector3Array()
    var previous_colors := PackedColorArray()
    # Sample depth across the full physical cross section, not only at
    # the two shore edges. Each row is evaluated once and reused.
    # Keep half-metre shoreline detail near the village. Beyond the
    # trail the field mesh has 5–15 m rows, so sample every two metres.
    land.cache_water_vertices = true
    var edge := int(PROFILE.CREEK_REACH_END)
    for i in range(-edge*2,edge*2+1):
        if absi(i)>640 and i%4!=0:
            continue
        var z := float(i)*0.5
        var x: float = land.creek_x(z)
        var y: float = land.creek_water_y(z)
        if _ground(x,z)>=y-0.012:
            if absf(z)<=180.0:
                core_water_missing_rows += 1
            if absf(z)<=PROFILE.CREEK_REACH_FULL:
                extended_water_missing_rows += 1
            previous.clear()
            previous_colors.clear()
            continue
        var left := _water_edge(x,z,-1.0,y)
        var right := _water_edge(x,z,1.0,y)
        if not is_finite(left) or not is_finite(right) or right-left<0.10:
            shoreline_rejected_rows += 1
            if absf(z)<=180.0:
                core_water_missing_rows += 1
            if absf(z)<=PROFILE.CREEK_REACH_FULL:
                extended_water_missing_rows += 1
            previous.clear()
            previous_colors.clear()
            continue
        var row := PackedVector3Array()
        var colors := PackedColorArray()
        var riffle: float = land.creek_riffle_weight(z)
        for j in range(WATER_COLUMNS+1):
            var u := float(j)/float(WATER_COLUMNS)
            var at_x := lerpf(left,right,u)
            var depth := clampf((y-_ground(at_x,z))/1.0,0.0,1.0)
            var shore := 1.0-smoothstep(0.0,0.20,minf(u,1.0-u))
            row.append(Vector3(at_x,y,z))
            colors.append(Color(depth,riffle,shore,1.0))
        if z==-PROFILE.CREEK_REACH_END:
            _outlet(st,row,colors)
        if previous.size()==WATER_COLUMNS+1:
            for j in range(WATER_COLUMNS):
                _water_vertex(st,previous[j],previous_colors[j])
                _water_vertex(st,previous[j+1],previous_colors[j+1])
                _water_vertex(st,row[j],colors[j])
                _water_vertex(st,previous[j+1],previous_colors[j+1])
                _water_vertex(st,row[j+1],colors[j+1])
                _water_vertex(st,row[j],colors[j])
            water_segments += 1
        previous = row
        previous_colors = colors
    land.cache_water_vertices = false
    land.water_height_cache.clear()
    if water_segments>0:
        st.generate_tangents()
        var water := MeshInstance3D.new()
        water.name = "Water"
        water.mesh = st.commit()
        water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(water)

# The creek flows north. Share its last shoreline row exactly, then
# bend the sheet outside the collision mesh and down below the map.
func _outlet(st: SurfaceTool,row: PackedVector3Array,colors: PackedColorArray) -> void:
    var previous := Vector3.ZERO
    for offset in [Vector3(0,-0.12,-0.50),Vector3(0,-0.65,-0.90),Vector3(0,-2,-1.20),Vector3(0,-60,-1.20)]:
        for j in range(WATER_COLUMNS):
            _water_vertex(st,row[j],colors[j],offset)
            _water_vertex(st,row[j+1],colors[j+1],offset)
            _water_vertex(st,row[j],colors[j],previous)
            _water_vertex(st,row[j+1],colors[j+1],offset)
            _water_vertex(st,row[j+1],colors[j+1],previous)
            _water_vertex(st,row[j],colors[j],previous)
        previous = offset
        water_segments += 1

func _water_vertex(st: SurfaceTool,point: Vector3,info: Color,offset: Vector3=Vector3.ZERO) -> void:
    var normal := Vector3(0.0,1.0,-0.0045).normalized()
    st.set_normal(normal.slerp(Vector3.FORWARD,clampf(-offset.y,0.0,1.0)))
    st.set_uv(Vector2(point.x,point.z-offset.length()))
    st.set_color(info)
    st.add_vertex(point+offset)

# Round the visual centreline locally, without moving bridge endpoints or
# changing the authoritative route/terrain used by gameplay.
func _append_trail_segment(points: Array[Vector2],finish: Vector2) -> void:
    var start: Vector2 = points[-1]
    var distance := start.distance_to(finish)
    if distance<0.0001:
        return
    var count := maxi(1,ceili(distance/0.5))
    for i in range(1,count+1):
        points.append(start.lerp(finish,float(i)/float(count)))

func _trail_points(path: Array,half_width: float) -> Array[Vector2]:
    var points: Array[Vector2] = []
    if path.is_empty():
        return points
    points.append(path[0])
    for i in range(1,path.size()-1):
        var corner: Vector2 = path[i]
        var previous: Vector2 = path[i-1]
        var following: Vector2 = path[i+1]
        var incoming := corner-previous
        var outgoing := following-corner
        if incoming.length_squared()<0.000001 or outgoing.length_squared()<0.000001:
            _append_trail_segment(points,corner)
            continue
        # Limit the cut to the existing corridor and never consume a short leg.
        var trim := minf(minf(half_width*1.4,0.95),minf(incoming.length(),outgoing.length())*0.30)
        var enter := corner-incoming.normalized()*trim
        var exit := corner+outgoing.normalized()*trim
        _append_trail_segment(points,enter)
        for j in range(1,5):
            var t := float(j)/4.0
            _append_trail_segment(points,enter.lerp(corner,t).lerp(corner.lerp(exit,t),t))
    if path.size()>1:
        _append_trail_segment(points,path[-1])
    return points

func _trail_material() -> ShaderMaterial:
    var material := GRAVEL.material_for(GRAVEL.Surface.YARD_WALK)
    material.set_shader_parameter("edge_softness",1.55)
    return material

func _trail(path: Array,label: String,half_width: float=0.68,join_start: bool=false,join_end: bool=false) -> void:
    var points := _trail_points(path,half_width)
    if points.size()<2:
        return
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(_trail_material())
    # Multiple cross-section samples follow the physical terrain rather
    # than bridging uneven banks with a single wide quad.
    var bands := maxi(4,ceili(half_width*4.0)*2)
    var distances := PackedFloat32Array()
    distances.resize(points.size())
    for i in range(1,points.size()):
        distances[i] = distances[i-1]+points[i-1].distance_to(points[i])
    var total := distances[-1]
    for i in range(points.size()):
        # A shared tangent at each station prevents the twisted wedges
        # created when each original segment supplies its own side vector.
        var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
        var side := Vector2(-tangent.y,tangent.x)
        var to_start := 1.0 if join_start else distances[i]
        var to_end := 1.0 if join_end else total-distances[i]
        for j in range(bands+1):
            var across := float(j)/float(bands)*2.0-1.0
            var at := points[i]+side*half_width*across
            st.set_uv(at/4.0)
            st.set_uv2(Vector2(across,minf(to_start,to_end)))
            st.add_vertex(Vector3(at.x,_ground(at.x,at.y)+0.043,at.y))
    var stride := bands+1
    for i in range(points.size()-1):
        for j in range(bands):
            var a := i*stride+j
            var b := a+stride
            for index in [a,b,a+1,a+1,b,b+1]:
                st.add_index(index)
    st.generate_normals()
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mesh)

# Small, terrain-conforming gravel fans unite the intersecting ribbons.
# Radial UV2 uses the same world-space gravel and irregular feather as
# the trail, instead of leaving a hard polygon or adding a collision slab.
func _trail_junction(at: Vector2,radius: float,label: String) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(_trail_material())
    var segments := 24
    var rings := 4
    st.set_uv(at/4.0)
    st.set_uv2(Vector2(0.0,1.0))
    st.add_vertex(Vector3(at.x,_ground(at.x,at.y)+0.056,at.y))
    for ring in range(1,rings+1):
        var fraction := float(ring)/float(rings)
        for i in range(segments):
            var angle := TAU*float(i)/float(segments)
            var point := at+Vector2(cos(angle),sin(angle))*radius*fraction
            st.set_uv(point/4.0)
            st.set_uv2(Vector2(fraction,1.0))
            st.add_vertex(Vector3(point.x,_ground(point.x,point.y)+0.056,point.y))
    for i in range(segments):
        var next := (i+1)%segments
        for index in [0,1+i,1+next]:
            st.add_index(index)
        for ring in range(rings-1):
            var a := 1+ring*segments+i
            var b := 1+ring*segments+next
            var c := a+segments
            var d := b+segments
            for index in [a,c,b,b,c,d]:
                st.add_index(index)
    st.generate_normals()
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mesh)

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,solid: bool=false) -> void:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = GEO.bevelled_box(size,0.006)
    visual.material_override = mat
    visual.position = at
    parent.add_child(visual)
    if solid:
        var body := StaticBody3D.new()
        body.collision_layer = 1
        body.collision_mask = 0
        body.position = at
        parent.add_child(body)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)

func _bridge() -> void:
    var z: float = PROFILE.CREEK_BRIDGE_Z
    var x: float = land.creek_x(z)
    var span: float = PROFILE.CREEK_BRIDGE_HALF_SPAN
    var bridge := Node3D.new()
    bridge.name = "TimberFootbridge"
    add_child(bridge)
    var left_y := _ground(x-span,z)+0.07
    var right_y := _ground(x+span,z)+0.07
    var deck_y: float = land.creek_water_y(z)+0.65
    for i in range(23):
        var dx := -5.5+float(i)*0.5
        for offset in [-0.76,0.0,0.76]:
            deck_y = maxf(deck_y,_ground(x+dx,z+float(offset))+0.12)
    deck_y += 0.04
    bridge_center = Vector3(x,deck_y,z)
    bridge_surface_y = deck_y
    var deck := SurfaceTool.new()
    deck.begin(Mesh.PRIMITIVE_TRIANGLES)
    deck.set_material(WOOD)
    var previous := PackedVector3Array()
    # Continuous physical ramp surface. The boards below are visual only,
    # so no repeated plank seams snag the movement capsule.
    for i in range(81):
        var dx := lerpf(-span,span,float(i)/80.0)
        var y := deck_y
        if dx< -5.5:
            y = lerpf(left_y,deck_y,inverse_lerp(-span,-5.5,dx))
        elif dx>5.5:
            y = lerpf(deck_y,right_y,inverse_lerp(5.5,span,dx))
        var row := PackedVector3Array([Vector3(x+dx,y,z+0.76),Vector3(x+dx,y,z-0.76)])
        if previous.size()==2:
            for v in [previous[0],previous[1],row[0],previous[1],row[1],row[0]]:
                deck.set_normal(Vector3.UP)
                deck.set_uv(Vector2(v.x,v.z))
                deck.add_vertex(v)
        previous = row
    var surface := MeshInstance3D.new()
    surface.name = "WalkableDeck"
    surface.mesh = deck.commit()
    bridge.add_child(surface)
    surface.create_trimesh_collision()
    for i in range(45):
        var dx := -5.4+float(i)*0.245
        _box(bridge,"DeckBoard",Vector3(x+dx,deck_y-0.035,z),Vector3(0.237,0.09,1.52),WOOD)
    for side in [-1.0,1.0]:
        var edge := z+float(side)*0.75
        _box(bridge,"Stringer",Vector3(x,deck_y-0.19,edge),Vector3(11.1,0.20,0.14),WOOD)
        _box(bridge,"Handrail",Vector3(x,deck_y+0.89,edge),Vector3(11.1,0.11,0.10),WOOD,true)
        for i in range(6):
            var dx := -5.5+float(i)*2.2
            _box(bridge,"RailPost",Vector3(x+dx,deck_y+0.44,edge),Vector3(0.11,0.98,0.11),WOOD,true)
        # Low continuous edge collision prevents walking through gaps below rail.
        _box(bridge,"ToeRail",Vector3(x,deck_y+0.13,edge),Vector3(11.1,0.20,0.09),WOOD,true)
    GEO.merge_direct(bridge,"BridgeTimber")

# Single-lane farm crossing: concrete slab, abutments and timber rails.
# Continuous walk collision, independent from the existing footbridge.
func _farm_bridge() -> void:
    var z := PROFILE.FARM_CROSSING_Z
    var x: float = land.creek_x(z)
    var span := PROFILE.FARM_CROSSING_HALF_RAMP
    var half_width := PROFILE.FARM_CROSSING_HALF_WIDTH
    var deck_y: float = land.farm_crossing_deck_y()
    farm_bridge_center = Vector3(x,deck_y,z)
    var root := Node3D.new()
    root.name = "AgriculturalCreekCrossing"
    add_child(root)
    var finish := CONCRETE.duplicate() as StandardMaterial3D
    finish.albedo_color = Color(0.64,0.62,0.57)
    finish.roughness = 0.98
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(finish)
    var previous := PackedVector3Array()
    var last_y := 0.0
    var stations := maxi(1,ceili(span*2.0/0.25))
    for i in range(stations+1):
        var dx := lerpf(-span,span,float(i)/float(stations))
        var row := PackedVector3Array()
        for j in range(5):
            var dz := lerpf(-half_width,half_width,float(j)/4.0)
            var at := Vector2(x+dx,z+dz)
            row.append(Vector3(at.x,land.farm_crossing_surface_y(at,deck_y),at.y))
        if previous.size()==5:
            farm_bridge_max_grade = maxf(farm_bridge_max_grade,absf(row[2].y-last_y)/(span*2.0/float(stations)))
            for j in range(4):
                for v in [previous[j],row[j],previous[j+1],previous[j+1],row[j],row[j+1]]:
                    st.set_uv(Vector2(v.x,v.z)*0.5)
                    st.add_vertex(v)
        previous = row
        last_y = row[2].y
    st.generate_normals()
    st.generate_tangents()
    var surface := MeshInstance3D.new()
    surface.name = "FarmCrossingDeckAndRamps"
    surface.mesh = st.commit()
    root.add_child(surface)
    var body := StaticBody3D.new()
    body.name = "FarmCrossingCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := surface.mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
    # A continuous structural slab and end abutments, not piers in the
    # ordinary channel. Decorative support geometry has no snag colliders.
    var deck_half := PROFILE.FARM_CROSSING_HALF_DECK
    # Check the slab underside against the actual ordinary water slope
    # over the crossing width, not merely the top deck at its center.
    for dz in [-half_width,0.0,half_width]:
        farm_bridge_min_underdeck_clearance = minf(farm_bridge_min_underdeck_clearance,deck_y-0.37-land.creek_water_y(z+float(dz)))
    _box(root,"ConcreteSlab",Vector3(x,deck_y-0.19,z),Vector3(deck_half*2.0,0.36,half_width*2.0),finish)
    for side in [-1.0,1.0]:
        var abut_x := x+float(side)*(deck_half-0.15)
        var bottom := _ground(abut_x,z)-0.10
        var top := deck_y-0.36
        var height := maxf(0.08,top-bottom)
        _box(root,"Abutment",Vector3(abut_x,top-height*0.5,z),Vector3(0.65,height,half_width*2.0+0.20),finish)
        var rail_z := z+float(side)*(half_width-0.10)
        _box(root,"FarmGuardRail",Vector3(x,deck_y+0.78,rail_z),Vector3(deck_half*2.0,0.14,0.12),WOOD,true)
        _box(root,"FarmWheelStop",Vector3(x,deck_y+0.12,rail_z),Vector3(deck_half*2.0,0.18,0.13),WOOD,true)
        for i in range(6):
            var dx := lerpf(-deck_half+0.20,deck_half-0.20,float(i)/5.0)
            _box(root,"FarmRailPost",Vector3(x+dx,deck_y+0.42,rail_z),Vector3(0.14,0.90,0.14),WOOD,true)
    # Wider gravel access from the existing cart track; the west side
    # terminates in a short headland until future agricultural parcels.
    var route: Array[Vector2] = land.farm_crossing_path()
    _trail([route[0],route[1]],"WestFarmCrossingApproach",half_width,false,true)
    _trail([route[2],route[3]],"EastFarmCrossingApproach",half_width,true,true)
    print("CROSSROADS_FARM_CROSSING: deck_y=",deck_y," maximum_center_grade=",farm_bridge_max_grade," min_underdeck_clearance=",farm_bridge_min_underdeck_clearance)

func _banks() -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 875321
    var cells: Dictionary = {}
    var reed_mesh: Mesh = GRASS.build(2)
    for i in range(2440):
        var z := random.randf_range(-PROFILE.CREEK_REACH_FULL,PROFILE.CREEK_REACH_FULL)
        var side := -1.0 if i%2==0 else 1.0
        var bank: float = land.creek_bank_width(z,side)
        var flood: float = land.creek_flood_width(z,side)
        var x: float = land.creek_x(z)+side*random.randf_range(bank+0.15,maxf(bank+0.5,flood-0.8))
        var at := Vector2(x,z)
        if x>=-111.0 or x<=-163.0 or land.creek_walk(at,0.55) or land.is_thoroughfare(x,z,0.45) or _ground(x,z)<land.creek_water_y(z)+0.12:
            continue
        var key := floori(z/24.0)
        if land.creek_clearing_weight(at)>0.25:
            continue
        if not cells.has(key):
            cells[key] = []
        var size := random.randf_range(0.70,1.28)
        var stone_basis := Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3(size,random.randf_range(0.88,1.45),size))
        cells[key].append(Transform3D(stone_basis,Vector3(x,_ground(x,z)-0.02,z)))
        bank_clumps += 1
    for key in cells:
        var transforms: Array = cells[key]
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = reed_mesh
        mm.instance_count = transforms.size()
        for i in range(transforms.size()):
            mm.set_instance_transform(i,transforms[i])
        var instance := MultiMeshInstance3D.new()
        instance.name = "BankGrowth_%d" % key
        instance.multimesh = mm
        instance.visibility_range_end = 85.0
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(instance)

# Small decorative cobbles and gravel patches at sheltered point bars
# and shallows. Reuse existing authored meshes/materials; no new
# physics bodies, no obstacles on trails or crossing approaches.
func _stone_bars() -> void:
    var stone_source := BOULDER.instantiate()
    var gravel_source := GRAVEL_CLUSTER.instantiate()
    var stone_visual := stone_source.get_node("NaturalSurface") as MeshInstance3D
    var gravel_visual := gravel_source.get_node("Surface_0") as MeshInstance3D
    var meshes: Array[Mesh] = [stone_visual.mesh,gravel_visual.mesh]
    var materials: Array[Material] = [stone_visual.material_override,gravel_visual.material_override]
    stone_source.free()
    gravel_source.free()
    var random := RandomNumberGenerator.new()
    random.seed = 512883
    var cells: Dictionary = {}
    # Cluster around a series of irregular depositional bars, rather
    # than distribute identical rocks at even intervals.
    for i in range(980):
        var reach := i%27
        var z := -312.0+float(reach)*24.0+random.randf_range(-7.5,7.5)
        if absf(z)>PROFILE.CREEK_REACH_FULL or absf(z-PROFILE.CREEK_BRIDGE_Z)<30.0:
            continue
        var side := 1.0 if sin(z*0.032)>0.0 else -1.0
        if random.randf()<0.22:
            side = -side
        var bank: float = land.creek_bank_width(z,side)
        var x: float = land.creek_x(z)+side*random.randf_range(3.0,bank+2.0)
        var at := Vector2(x,z)
        if x>=-111.0 or land.is_thoroughfare(x,z,1.25) or land.creek_walk(at,1.25):
            continue
        var h := _ground(x,z)
        var water_y: float = land.creek_water_y(z)
        if h<water_y-0.16 or h>water_y+1.4:
            continue
        var kind := 0 if random.randf()<0.28 else 1
        var scale_factor := random.randf_range(0.24,0.65) if kind==0 else random.randf_range(0.58,1.15)
        var vertical := scale_factor*random.randf_range(0.45,0.78)
        var pose := Transform3D(Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3(scale_factor,vertical,scale_factor*random.randf_range(0.78,1.30))),Vector3(x,h-0.025,z))
        var key := Vector2i(floori(z/24.0),kind)
        if not cells.has(key):
            cells[key] = []
        cells[key].append(pose)
        creek_stones += 1
    for key in cells:
        var poses: Array = cells[key]
        var kind: int = key.y
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = meshes[kind]
        multi.instance_count = poses.size()
        for i in range(poses.size()):
            multi.set_instance_transform(i,poses[i])
        var node := MultiMeshInstance3D.new()
        node.name = "CreekStone_%d_%d" % [key.x,key.y]
        node.multimesh = multi
        node.material_override = materials[kind]
        node.visibility_range_end = 110.0
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)

# Patchy erosion protection around the farm abutments and along the
# outer banks. Reuse authored stone/sedge meshes; decorative only.
func _bank_finishing() -> void:
    var source := BOULDER.instantiate()
    var visual := source.get_node("NaturalSurface") as MeshInstance3D
    var stone_mesh: Mesh = visual.mesh
    var stone_material: Material = visual.material_override
    source.free()
    var random := RandomNumberGenerator.new()
    random.seed = 43023
    var stones: Dictionary = {}
    var sedges: Dictionary = {}
    var center: float = land.creek_x(PROFILE.FARM_CROSSING_Z)
    var z0 := PROFILE.FARM_CROSSING_Z
    for i in range(144):
        var side := -1.0 if i%2==0 else 1.0
        var bank_side := -1.0 if (i%4)<2 else 1.0
        var at := Vector2(center+side*random.randf_range(6.4,9.3),z0+bank_side*random.randf_range(2.9,6.5))
        if land.creek_walk(at,0.8) or land.is_thoroughfare(at.x,at.y,0.8):
            continue
        var h := _ground(at.x,at.y)
        var water: float = land.creek_water_y(at.y)
        if h<water+0.04 or h>water+1.5:
            continue
        var scale_factor := random.randf_range(0.32,0.58)
        var stabilizer_basis := Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3(scale_factor,scale_factor*0.60,scale_factor*1.15))
        _finish_batch_add(stones,at,Transform3D(stabilizer_basis,Vector3(at.x,h-0.06,at.y)))
        stabilization_stones += 1
    _finish_batches(stones,stone_mesh,stone_material,"BankProtectionStone")
    if not PROFILE.LOW_VEGETATION:
        return
    for i in range(620):
        var z := random.randf_range(-340.0,340.0)
        var side := -1.0 if i%2==0 else 1.0
        var bank: float = land.creek_bank_width(z,side)
        var at := Vector2(land.creek_x(z)+side*(bank+random.randf_range(0.45,2.5)),z)
        if land.creek_walk(at,0.60) or land.is_thoroughfare(at.x,at.y,0.60) or land.creek_clearing_weight(at)>0.2:
            continue
        var h := _ground(at.x,z)
        if h<land.creek_water_y(z)+0.18:
            continue
        var scale_factor := random.randf_range(0.70,1.12)
        var sedge_basis := Basis(Vector3.UP,random.randf_range(0.0,TAU)).scaled(Vector3(scale_factor,scale_factor,scale_factor))
        _finish_batch_add(sedges,at,Transform3D(sedge_basis,Vector3(at.x,h-0.015,z)))
        rooted_sedges += 1
    _finish_batches(sedges,UNDERSTORY.sedge(1),null,"RootedBankSedge")

func _finish_batch_add(cells: Dictionary,at: Vector2,pose: Transform3D) -> void:
    var key := floori(at.y/24.0)
    if not cells.has(key):
        cells[key] = []
    cells[key].append(pose)

func _finish_batches(cells: Dictionary,mesh: Mesh,material: Material,label: String) -> void:
    for key in cells:
        var poses: Array = cells[key]
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh
        multi.instance_count = poses.size()
        for i in range(poses.size()):
            multi.set_instance_transform(i,poses[i])
        var node := MultiMeshInstance3D.new()
        node.name = "%s_%d" % [label,key]
        node.multimesh = multi
        node.material_override = material
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.visibility_range_end = 90.0
        add_child(node)
