extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
const TERRACE = preload("res://scripts/architecture/residential_terrace.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var terrain := TERRAIN.new()
    root.add_child(terrain)
    # MP04 retired the generic terraces. The current houses carry their own
    # supports. Check the real scene against terrain at each broad tread,
    # landing and ramp without starting a field expedition.
    if PROFILE.RESIDENTIAL_TERRACES.is_empty() and not PROFILE.HOMES.is_empty():
        await _private_access(terrain)
        return
    var gardens: Array[Node3D] = []
    var ok := true
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = PROFILE.HOMES[index]
        var plot := Node3D.new()
        root.add_child(plot)
        TERRACE.build(plot,land,index)
        var garden := plot.get_node("GardenTerrace") as Node3D
        gardens.append(garden)
        var path := land.terrace_wall_path(index)
        var gate: Vector2 = site.get("rear_gate",Vector2(float(site["x"])+float(site["side"])*(18.0+float(index%4)*0.8),float(site["z"])+2.8))
        for at in path:
            ok = ok and land.terrace_wall_reserved(at)
            ok = ok and at.distance_to(gate)>5.0
            ok = ok and not land.is_thoroughfare(at.x,at.y,1.0)
        ok = ok and not land.terrace_wall_reserved(gate,1.0)
        var drainage: Array[Vector2] = land.garden_swale_path(index)
        for at in drainage:
            ok = ok and land.garden_swale_reserved(at)
            ok = ok and not land.terrace_access_reserved(at,0.35)
        var segments := int(garden.get_meta("swale_segments"))
        if segments>0:
            var swale := garden.get_node_or_null("ShallowInfiltrationSwale") as MeshInstance3D
            if swale==null:
                ok = false
            else:
                var data := swale.mesh.surface_get_arrays(0)
                var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
                ok = ok and vertices.size()==segments*6
                for v in vertices:
                    ok = ok and absf(v.y-land.surface_height_at(v.x,v.z)-0.027)<0.005
                    var at := Vector2(v.x,v.z)
                    ok = ok and not land.terrace_wall_reserved(at,0.18)
                    ok = ok and not land.terrace_access_reserved(at,0.25)
                    ok = ok and not land.is_thoroughfare(at.x,at.y,0.45)
        var access := garden.get_node("GardenAccess") as Node3D
        var walk: Array[Vector2] = land.terrace_access_path(index)
        ok = ok and walk[0].distance_to(gate)<0.001
        ok = ok and float(access.get_meta("path_length_m"))>4.0
        var audio := AUDIO.new()
        for i in range(walk.size()-1):
            for j in range(11):
                var at := walk[i].lerp(walk[i+1],float(j)/10.0)
                ok = ok and land.terrace_access_reserved(at)
                ok = ok and not land.terrace_wall_reserved(at,0.56)
                ok = ok and audio.outdoor_surface(at)=="gravel"
        audio.free()
        ok = ok and int(garden.get_meta("retaining_sections"))+int(garden.get_meta("edging_sections"))+int(garden.get_meta("skipped_sections"))==6
    await physics_frame
    await physics_frame
    var total := 0
    var retaining := 0
    for garden in gardens:
        for child in garden.get_children():
            if not child is StaticBody3D:
                continue
            var body := child as StaticBody3D
            var top: float = body.get_meta("wall_top")
            var at := body.global_position
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,top+2.0,at.z),Vector3(at.x,top-2.0,at.z),1))
            if hit.is_empty():
                ok = false
            else:
                var point: Vector3 = hit["position"]
                ok = ok and hit["collider"]==body and absf(point.y-top)<0.03
            if bool(body.get_meta("retaining")):
                retaining += 1
                ok = ok and float(body.get_meta("cross_grade"))>=0.14
            total += 1
    var treads := 0
    for garden in gardens:
        var access := garden.get_node("GardenAccess")
        var count := 0
        for child in access.get_children():
            if not child is StaticBody3D:
                continue
            var body := child as StaticBody3D
            var top: float = body.get_meta("tread_top")
            var at := body.global_position
            ok = ok and float(body.get_meta("max_sampled_lip"))<=0.1851
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,top+1.0,at.z),Vector3(at.x,top-1.0,at.z),1))
            if hit.is_empty():
                ok = false
            else:
                var point: Vector3 = hit["position"]
                ok = ok and hit["collider"]==body and absf(point.y-top)<0.03
            count += 1
        ok = ok and count==int(access.get_meta("stone_treads"))
        treads += count
    print("MP01_3_1_ACCESS_SMOKE: treads=",treads," gardens=",gardens.size())
    ok = ok and total>0
    print("MP01_3_WALLS: ","PASS" if ok else "FAIL"," sections=",total," retaining=",retaining)
    quit(0 if ok else 1)

func _private_access(terrain: Node3D) -> void:
    var level := preload("res://scenes/levels/crossroads.tscn").instantiate()
    var houses := level.get_node("Houses")
    level.remove_child(houses)
    level.free()
    root.add_child(houses)
    await physics_frame
    await physics_frame
    var ok := PROFILE.houses_match(houses)
    var checks := 0
    var joins := 0
    var sites := preload("res://tools/art/reclamation/village/plans.gd").load_sites()
    var world := terrain.get_world_3d().direct_space_state
    for site in PROFILE.HOMES:
        var home := houses.get_node(site.name) as Node3D
        ok = ok and site.has("plot_id") and is_equal_approx(home.position.y,site.floor_y)
        var structure := home.get_node("Structure") as StaticBody3D
        var count := 0
        # The surveyed sites include low cellar walls and raised returns
        # outside the four pilots' shared bounding box. Check the named
        # paving schedule directly, including short links and lower flights.
        var parts := []
        var surveyed := sites.has(site.name)
        if surveyed:
            for pad: Array in sites[site.name].paving:
                var label: String = pad[0].to_pascal_case()
                var part := structure.get_node_or_null(label) as CollisionShape3D
                if not part and _on_flight(world,structure,pad):
                    count += 1
                    continue
                if not part:
                    push_error("Missing paving %s %s"%[site.name,label])
                    ok = false
                    continue
                parts.append(part)
            for key in ["Apron","Apron2"]:
                var slope := structure.get_node_or_null(key) as CollisionShape3D
                if not slope or not _soil_join(world,terrain,structure,slope):
                    push_error("Bad soil transition %s %s"%[site.name,key])
                    ok = false
                else:
                    joins += 1
        else:
            parts = structure.get_children()
        for part: CollisionShape3D in parts:
            var size := (part.shape as BoxShape3D).size
            var top := part.to_global(Vector3.UP*size.y*.5)
            var local := home.to_local(top)
            if not surveyed:
                if size.x<.36 or size.z<.36 or absf(part.position.z-4.0)<4.03:
                    continue
                if local.y>.006 or local.y<-.66 or local.x<.7 or local.x>6.33:
                    continue
                if part.name.contains("Rail") or part.name.contains("Stake") or part.name.contains("Fallen"):
                    continue
            var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(top+Vector3.UP*.128,top-Vector3.UP*.128,1))
            if hit.is_empty() or hit.collider!=structure or top.distance_to(hit.position)>.022:
                push_error("Unseated private paving %s %s at %s"%[site.name,part.name,local])
                ok = false
            count += 1
        ok = ok and count>=4
        checks += count
        print("PRIVATE_ACCESS ",site.name," samples=",count)
    ok = ok and sites.size()==26 and joins==2*sites.size()
    print("CROSSROADS_PRIVATE_SUPPORT: ","PASS" if ok else "FAIL"," checks=",checks," soil transitions=",joins)
    quit(0 if ok else 1)

# The soil apron starts flush with the stone and finishes 4 cm below the
# terrain at its centre. Check the upper surface of the two across three
# lines and require a clear transition at both ends of the middle line.
func _soil_join(world: PhysicsDirectSpaceState3D,terrain: Node3D,body: StaticBody3D,part: CollisionShape3D) -> bool:
    var size := (part.shape as BoxShape3D).size
    var outward := signf(part.position.z)
    for x: float in [-.47,0.,.47]:
        for step in 11:
            var z := outward*size.z*(step*.0998-.499)
            var p := part.to_global(Vector3(x,.5*size.y,z))
            var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*.6,1)
            var hit := world.intersect_ray(query)
            query.exclude = [body.get_rid()]
            var soil := world.intersect_ray(query)
            if hit.is_empty() or soil.is_empty() or soil.collider!=terrain:
                return false
            if hit.collider!=body and hit.collider!=terrain:
                return false
            if absf(hit.position.y-maxf(p.y,soil.position.y))>.003:
                return false
            if step==0 and hit.collider!=body:
                return false
            if x==0 and step==10 and (hit.collider!=terrain or absf(soil.position.y-p.y-.04)>.003):
                return false
    return true

# The sloped collision extends into its landings. A stone strip shorter
# than the overlap can be carried entirely by the neighbouring flight.
func _on_flight(world: PhysicsDirectSpaceState3D,body: StaticBody3D,pad: Array) -> bool:
    const Access = preload("res://tools/art/reclamation/village/access.gd")
    var r: Rect2 = pad[1]
    if pad.size()!=3 or minf(r.size.x,r.size.y)>Access.FOOT:
        return false
    for x: float in [.1,.5,.9]:
        for z: float in [.1,.5,.9]:
            var p := r.position+r.size*Vector2(x,z)
            var at := body.to_global(Vector3(p.x,pad[2],p.y))
            var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.1,at-Vector3.UP*.1,1)
            var hit := world.intersect_ray(ray)
            if hit.is_empty() or hit.collider!=body or hit.normal.y<.707 or hit.normal.y>=1.:
                return false
    return true
