extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT = "user://af04_road_inventory"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var land = PROFILE.new()
    var routes: Dictionary = {
        "main_road": PROFILE.MAIN_ROAD,
        "west_track": PROFILE.WEST_CART_TRACK,
        "east_lane": PROFILE.EAST_FARM_LANE,
        "sidewalk_reference": land.village_sidewalk_path(),
        "creek_approach": PROFILE.CREEK_TRAIL,
        "creek_overlook": PROFILE.CREEK_OVERLOOK,
        "bank_trail": land.creek_bank_trail(),
        "farm_crossing": land.farm_crossing_path(),
        "farm_service": PROFILE.FARM_SERVICE_LINK,
        "farm_turnout": PROFILE.FARM_TURNOUT
    }
    for i in range(PROFILE.DISTRICT_LANES.size()):
        routes["lane_"+str(i)] = land.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        routes["walk_"+str(i)] = land.district_walk_path(i)
    for site in PROFILE.BUILD_PLOTS:
        routes["reserved_plot_"+str(site["id"])] = land.plot_access_path(site)
    var samples = FileAccess.open(OUT+"/road_samples.csv",FileAccess.WRITE)
    var ledger = FileAccess.open(OUT+"/road_ledger.csv",FileAccess.WRITE)
    var defects = FileAccess.open(OUT+"/road_review_flags.csv",FileAccess.WRITE)
    var junctions = FileAccess.open(OUT+"/endpoint_connections.csv",FileAccess.WRITE)
    var svg = FileAccess.open(OUT+"/road_network.svg",FileAccess.WRITE)
    if samples == null or ledger == null or defects == null or junctions == null or svg == null:
        quit(1)
        return
    samples.store_line("route,x_m,z_m,terrain_y_m,grade_pct")
    ledger.store_line("route,length_m,max_terrain_grade_pct,authored_width_m,surface_status")
    defects.store_line("route,x_m,z_m,grade_pct,flag")
    junctions.store_line("route,end,x_m,z_m,nearest_other_route,distance_m,flag")
    svg.store_line('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-700 -750 1400 1500"><rect x="-700" y="-750" width="1400" height="1500" fill="#e9e7dc"/>')
    for key in routes:
        var path: Array = routes[key]
        if path.size()<2:
            defects.store_line("%s,0,0,0,missing_path" % key)
            continue
        var length = 0.0
        var max_grade = 0.0
        var points = PackedStringArray()
        for p in path:
            points.append("%.3f,%.3f" % [p.x,p.y])
        var color = "#304b65" if key=="main_road" else ("#a87842" if key.begins_with("reserved_plot") else "#557b54")
        svg.store_line('<polyline points="%s" fill="none" stroke="%s" stroke-width="2"><title>%s</title></polyline>' % [" ".join(points),color,key])
        for i in range(1,path.size()):
            var a: Vector2 = path[i-1]
            var b: Vector2 = path[i]
            var span = a.distance_to(b)
            if span < 0.001:
                continue
            length += span
            var count = maxi(1,ceili(span))
            var last: float = land.surface_height_at(a.x,a.y)
            for j in range(1,count+1):
                var p = a.lerp(b,float(j)/count)
                var h: float = land.surface_height_at(p.x,p.y)
                var grade = absf(h-last)/(span/count)*100.0
                max_grade = maxf(max_grade,grade)
                samples.store_line("%s,%.3f,%.3f,%.4f,%.3f" % [key,p.x,p.y,h,grade])
                if grade > (8.0 if key=="main_road" else 12.0):
                    defects.store_line("%s,%.3f,%.3f,%.3f,terrain_grade_review" % [key,p.x,p.y,grade])
                last = h
        var width = "unknown"
        if key=="main_road":
            width = str(PROFILE.MAIN_WIDTH)
        elif key in ["west_track","east_lane"]:
            width = str(PROFILE.TRACK_WIDTH)
        ledger.store_line("%s,%.3f,%.3f,%s,live_material_unverified" % [key,length,max_grade,width])
        for end in [0,path.size()-1]:
            var p: Vector2 = path[end]
            var nearest = ""
            var distance = INF
            for other in routes:
                if other==key or routes[other].size()<2:
                    continue
                var d: float = land.distance_to_line(p,routes[other])
                if d<distance:
                    distance = d
                    nearest = other
            junctions.store_line("%s,%d,%.3f,%.3f,%s,%.3f,%s" % [key,end,p.x,p.y,nearest,distance,"review_endpoint" if distance>3.0 else "nearby_only"])
    svg.store_line('<path d="M -650 -650 v 100 h 100" fill="none" stroke="#222" stroke-width="3"/><text x="-650" y="-670" font-size="18">N up / 100 m scale</text></svg>')
    for f in [samples,ledger,defects,junctions,svg]:
        f.close()
    var meta = FileAccess.open(OUT+"/road_summary.json",FileAccess.WRITE)
    if meta == null:
        quit(1)
        return
    meta.store_string(JSON.stringify({"schema":"af04-road-v1","routes":routes.size(),"profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"status":"authored centerlines and terrain only; live connectivity, materials, sidewalk offset and deck grades unverified"}, "\t"))
    meta.close()
    quit(0)
