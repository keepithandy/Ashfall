extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_building_inventory"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var grass := level.get_node_or_null("AshfallGrassCoverage")
    if grass != null: grass.set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play or not bool(level.get_meta("construction_ready",false)):
        push_error("World initialization timed out")
        quit(1)
        return
    for i in range(5): await physics_frame
    var candidates: Array = []
    var groups: Array = []
    for root_name in ["Houses","VillageDestinations"]:
        var group := level.get_node_or_null(root_name)
        groups.append({"root":root_name,"present":group != null})
        if group == null: continue
        for child in group.get_children():
            if not child is Node3D: continue
            var node := child as Node3D
            var pos := node.global_position
            candidates.append({"path":str(node.get_path()),"source_scene":node.scene_file_path,"group":root_name,"position":[pos.x,pos.y,pos.z],"yaw_rad":node.global_rotation.y,"district":_district(Vector2(pos.x,pos.z)),"bounds":_bounds(node),"classification":"instance candidate"})
    var station_report := _station_assessment(field)
    var plot_report := _reserved_plots()
    var district_report := _district_connectivity(plot_report)
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var f := FileAccess.open(OUT+"/building_inventory.json",FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    f.store_string(JSON.stringify({"schema":"af04-buildings-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"groups":groups,"instance_candidates":candidates,"police_station":station_report,"reserved_plots":plot_report,"district_connectivity":district_report,"status":"Building candidates and police station structural assessment; traversal and functional acceptance pending"},"  "))
    f.close()
    print("AF04_BUILDING_INVENTORY: candidates=",candidates.size())
    quit(0 if station_report.get("present", false) and station_report.get("reception_present", false) and plot_report.get("valid", false) else 1)

func _district(at: Vector2) -> String:
    if at.x < -100.0: return "west / creek"
    if at.x > 50.0: return "east"
    if at.y < -100.0: return "north"
    if at.y > 130.0: return "south"
    return "centre"

func _bounds(node: Node3D) -> Variant:
    var bounds := AABB()
    var found := false
    var meshes: Array[Node] = node.find_children("*","MeshInstance3D",true,false)
    if node is MeshInstance3D: meshes.append(node)
    for item in meshes:
        var mesh := item as MeshInstance3D
        if mesh.mesh == null: continue
        var box: AABB = mesh.global_transform * mesh.get_aabb()
        bounds = bounds.merge(box) if found else box
        found = true
    if not found: return null
    return {"min":[bounds.position.x,bounds.position.y,bounds.position.z],"size":[bounds.size.x,bounds.size.y,bounds.size.z]}

func _station_assessment(field: Node) -> Dictionary:
    var props = field.get("props")
    if props == null or props.safehouse == null:
        return {"present":false,"reason":"Safehouse provider missing"}
    var station := props.safehouse.station as Node3D
    var desk := props.safehouse.desk as Node3D
    if not is_instance_valid(station):
        return {"present":false,"reason":"Station missing"}
    var doors: Array = []
    var colliders: Array = []
    for item in station.find_children("*","CollisionObject3D",true,false):
        var body := item as CollisionObject3D
        var record := {"path":str(body.get_path()),"layer":body.collision_layer,"mask":body.collision_mask,"position":[body.global_position.x,body.global_position.y,body.global_position.z]}
        colliders.append(record)
        if "door" in str(body.name).to_lower() or "door" in str(body.get_path()).to_lower():
            doors.append(record)
    var reception: Dictionary = {}
    if is_instance_valid(desk):
        reception = {"path":str(desk.get_path()),"position":[desk.global_position.x,desk.global_position.y,desk.global_position.z],"inside_station_tree":station.is_ancestor_of(desk)}
    var expected := Vector2(PROFILE.POLICE_STATION_CENTER)
    var actual := Vector2(station.global_position.x,station.global_position.z)
    return {"present":true,"path":str(station.get_path()),"bounds":_bounds(station),"center_offset_m":actual.distance_to(expected),"reception_present":is_instance_valid(desk),"reception":reception,"facility_services_present":station.has_node("FacilityServices"),"infrastructure_present":station.has_node("Infrastructure"),"collision_objects":colliders,"door_candidates":doors,"limitations":"Structural evidence only; door operation, approach clearance, extraction, services and safehouse protection require runtime player tests."}

# Reservation geometry is not proof of vacancy or buildability.
func _reserved_plots() -> Dictionary:
    var land = PROFILE.new()
    var records: Array = []
    var ids: Dictionary = {}
    var counts: Dictionary = {}
    var issues: Array = []
    var district_names := {"N":"north","C":"centre","S":"south","W":"west","E":"east"}
    for site in PROFILE.BUILD_PLOTS:
        var id := str(site["id"])
        var center: Vector2 = site["at"]
        var road: Vector2 = site["road"]
        var half: Vector2 = site["half"]
        var district := str(district_names.get(id.left(1),"unknown"))
        if ids.has(id): issues.append("Duplicate ID: "+id)
        ids[id] = true
        counts[district] = int(counts.get(district,0))+1
        if district == "unknown" or half.x <= 0.0 or half.y <= 0.0 or center.distance_to(road) < 0.01:
            issues.append("Invalid reservation: "+id)
            continue
        var forward := (road-center).normalized()
        var across := Vector2(-forward.y,forward.x)
        var corners: Array = []
        var low := INF
        var high := -INF
        for x in [-1.0,1.0]:
            for z in [-1.0,1.0]:
                var point := center+across*half.x*x+forward*half.y*z
                corners.append([point.x,point.y])
        for x in range(5):
            for z in range(5):
                var point := center+across*half.x*(float(x)*0.5-1.0)+forward*half.y*(float(z)*0.5-1.0)
                var elevation: float = land.surface_height_at(point.x,point.y)
                low = minf(low,elevation)
                high = maxf(high,elevation)
        var front: Vector2 = land.plot_front(site)
        var start: Vector2 = site["start"]
        records.append({"id":id,"district":district,"status":"authored_reservation","center_xz":[center.x,center.y],"width_m":half.x*2.0,"depth_m":half.y*2.0,"area_m2":4.0*half.x*half.y,"forward_xz":[forward.x,forward.y],"corners_xz":corners,"road_xz":[road.x,road.y],"access_start_xz":[start.x,start.y],"front_xz":[front.x,front.y],"access_length_m":start.distance_to(front),"sampled_elevation_range_m":[low,high],"sampled_relief_m":high-low})
    if counts != {"north":8,"centre":8,"south":5,"west":4,"east":5}:
        issues.append("District counts differ from 30-plot baseline")
    return {"valid":issues.is_empty(),"count":records.size(),"district_counts":counts,"issues":issues,"records":records,"limitations":"Authored oriented footprints and 25-point terrain sampling; occupancy, overlap, collision, access traversal and construction suitability not verified."}

func _district_connectivity(plot_report: Dictionary) -> Dictionary:
    var land = PROFILE.new()
    var routes: Dictionary = {"MainRoad":PROFILE.MAIN_ROAD,"WestCartTrack":PROFILE.WEST_CART_TRACK,"EastFarmLane":PROFILE.EAST_FARM_LANE,"EastBankTrail":land.creek_bank_trail()}
    for i in range(PROFILE.DISTRICT_LANES.size()):
        routes[PROFILE.DISTRICT_LANES[i]["id"]] = land.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        routes[PROFILE.DISTRICT_WALKS[i]["id"]] = land.district_walk_path(i)
    var districts: Dictionary = {}
    var links: Array = []
    for plot in plot_report["records"]:
        var name: String = plot["district"]
        var bounds: Array = districts.get(name,[])
        for corner in plot["corners_xz"]:
            if bounds.is_empty():
                bounds = [corner[0],corner[1],corner[0],corner[1]]
            else:
                bounds = [minf(bounds[0],corner[0]),minf(bounds[1],corner[1]),maxf(bounds[2],corner[0]),maxf(bounds[3],corner[1])]
        districts[name] = bounds
        var anchor := Vector2(plot["road_xz"][0],plot["road_xz"][1])
        var nearest := _nearest_route(anchor,routes)
        links.append({"plot_id":plot["id"],"district":name,"road_anchor":plot["road_xz"],"nearest_route":nearest})
    var junctions: Array = []
    for id in routes:
        var path: Array = routes[id]
        if path.size()<2: continue
        var others := routes.duplicate()
        others.erase(id)
        for endpoint in [0,path.size()-1]:
            var at: Vector2 = path[endpoint]
            junctions.append({"route":id,"endpoint_xz":[at.x,at.y],"nearest_other_route":_nearest_route(at,others)})
    return {"district_plot_envelopes_minmax_xz":districts,"plot_route_links":links,"route_endpoint_links":junctions,"limitations":"Envelopes are reservation extents, not official district polygons. Nearest centerline distances are geometric screening only; no graph reachability, physical junction or traversal acceptance inferred."}

func _nearest_route(at: Vector2,routes: Dictionary) -> Dictionary:
    var best := INF
    var best_id := ""
    for id in routes:
        var path: Array = routes[id]
        for i in range(path.size()-1):
            var nearest := Geometry2D.get_closest_point_to_segment(at,path[i],path[i+1])
            var distance := at.distance_to(nearest)
            if distance < best:
                best = distance
                best_id = str(id)
    if best_id.is_empty(): return {"status":"unknown"}
    return {"id":best_id,"distance_m":best}
