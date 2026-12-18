extends SceneTree

const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    var land = PROFILE.new()
    var routes := {}
    routes["main_road"] = PROFILE.MAIN_ROAD
    routes["west_track"] = PROFILE.WEST_CART_TRACK
    routes["east_lane"] = PROFILE.EAST_FARM_LANE
    for i in range(PROFILE.DISTRICT_LANES.size()):
        routes[PROFILE.DISTRICT_LANES[i]["id"]] = land.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        routes[PROFILE.DISTRICT_WALKS[i]["id"]] = land.district_walk_path(i)
    routes["creek_bank"] = land.creek_bank_trail()
    routes["creek_trail"] = PROFILE.CREEK_TRAIL
    routes["creek_overlook"] = PROFILE.CREEK_OVERLOOK
    routes["farm_crossing"] = land.farm_crossing_path()
    var creek: Array[Vector2] = []
    for z in range(-350,351,5):
        creek.append(Vector2(land.creek_x(float(z)),float(z)))
    routes["creek_center"] = creek
    var out := {"routes": {}, "plots": [], "police_station": [PROFILE.POLICE_STATION_CENTER.x, PROFILE.POLICE_STATION_CENTER.y]}
    for name in routes:
        var pts := []
        for p in routes[name]:
            pts.append([p.x, p.y, land.surface_height_at(p.x,p.y)])
        out.routes[name] = pts
    for plot in PROFILE.BUILD_PLOTS:
        var center: Vector2 = plot.at
        var road: Vector2 = plot.road
        var start: Vector2 = plot.start
        var length := center.distance_to(start)
        var n := maxi(1, ceili(length / 0.5))
        var first: float = land.surface_height_at(start.x,start.y)
        var last := first
        var max_grade := 0.0
        for i in range(1,n+1):
            var point := start.lerp(center,float(i)/n)
            var h: float = land.surface_height_at(point.x,point.y)
            max_grade = maxf(max_grade,absf(h-last)/maxf(length/n,0.001)*100.0)
            last = h
        var access: Array[Vector2] = [road]
        access.append_array(land.plot_access_path(plot))
        var access_length := 0.0
        var access_peak := 0.0
        var access_points: Array[Vector2] = [access[0]]
        for segment in range(access.size()-1):
            var a: Vector2 = access[segment]
            var b: Vector2 = access[segment+1]
            var segment_length := a.distance_to(b)
            var steps := maxi(1,ceili(segment_length/0.5))
            var previous: float = land.surface_height_at(a.x,a.y)
            for i in range(1,steps+1):
                var point := a.lerp(b,float(i)/steps)
                var height: float = land.surface_height_at(point.x,point.y)
                access_peak = maxf(access_peak,absf(height-previous)/maxf(segment_length/steps,0.001)*100.0)
                previous = height
                access_points.append(point)
            access_length += segment_length
        var peak_three_m := 0.0
        for i in range(access_points.size()):
            var distance := 0.0
            for j in range(i+1,access_points.size()):
                distance += access_points[j-1].distance_to(access_points[j])
                if distance >= 3.0:
                    var a: Vector2 = access_points[i]
                    var b: Vector2 = access_points[j]
                    peak_three_m = maxf(peak_three_m,absf(land.surface_height_at(b.x,b.y)-land.surface_height_at(a.x,a.y))/distance*100.0)
                    break
        out.plots.append({"id":plot.id,"center":[center.x,center.y],"road":[road.x,road.y],"start":[start.x,start.y],"half":[plot.half.x,plot.half.y],"approach_length_m":length,"center_height_m":last,"approach_grade_pct":(last-first)/maxf(length,0.001)*100.0,"max_half_meter_grade_pct":max_grade,"recorded_access_length_m":access_length,"recorded_access_peak_grade_pct":access_peak,"recorded_access_peak_3m_grade_pct":peak_three_m})
    var f := FileAccess.open("res://docs/production/af04_profile_survey.json",FileAccess.WRITE)
    if f == null:
        push_error("Unable to create survey output")
        quit(1)
        return
    f.store_string(JSON.stringify(out,"  "))
    f.close()
    print("AF04 profile survey: %d routes, %d plots" % [routes.size(),out.plots.size()])
    quit(0)
