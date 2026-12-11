extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var land := PROFILE.new()

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var directory := "user://masterplan_survey"
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
        quit(1)
        return
    var file := FileAccess.open(directory+"/road_stations.csv",FileAccess.WRITE)
    var summary := FileAccess.open(directory+"/road_grade_summary.csv",FileAccess.WRITE)
    if file==null or summary==null:
        quit(1)
        return
    file.store_line("route,station_m,x_m,z_m,center_y_m,left_y_m,right_y_m,step_grade_pct,ten_m_grade_pct,crossfall_pct,target_pct")
    summary.store_line("route,length_m,samples,max_step_pct,max_10m_pct,max_crossfall_pct,target_pct,over_target_10m_samples")
    _survey("main_road",PROFILE.MAIN_ROAD,PROFILE.MAIN_WIDTH*0.5,8.0,file,summary)
    _survey("west_track",PROFILE.WEST_CART_TRACK,PROFILE.TRACK_WIDTH*0.5,12.0,file,summary)
    _survey("east_lane",PROFILE.EAST_FARM_LANE,PROFILE.TRACK_WIDTH*0.5,12.0,file,summary)
    for i in range(3):
        _survey("farm_gate_%d"%i,land.farm_access_path(i),PROFILE.FARM_GATE_HALF_WIDTH,12.0,file,summary)
    _survey("farm_service",PROFILE.FARM_SERVICE_LINK,1.45,12.0,file,summary)
    _survey("farm_turnout",PROFILE.FARM_TURNOUT,PROFILE.FARM_TURNOUT_HALF_WIDTH,12.0,file,summary)
    for i in range(PROFILE.DISTRICT_LANES.size()):
        var spec: Dictionary = PROFILE.DISTRICT_LANES[i]
        _survey(str(spec["id"]),land.district_lane_path(i),float(spec["width"])*0.5,12.0,file,summary)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        var spec: Dictionary = PROFILE.DISTRICT_WALKS[i]
        _survey(str(spec["id"]),land.district_walk_path(i),float(spec["width"])*0.5,15.0,file,summary)
    file.close()
    summary.close()
    if not _cross_sections(directory) or not _frontage_sections(directory) or not _district_frontage_review(directory):
        quit(1)
        return
    print("MP01_5_ROAD_SURVEY: ",ProjectSettings.globalize_path(directory))
    quit(0)

func _survey(label: String,path: Array,half_width: float,target: float,file: FileAccess,summary: FileAccess) -> void:
    var lengths: Array[float] = [0.0]
    for i in range(1,path.size()):
        var a: Vector2 = path[i-1]
        var b: Vector2 = path[i]
        lengths.append(lengths[-1]+a.distance_to(b))
    var total: float = lengths[-1]
    var count := ceili(total)
    var positions: Array[Vector2] = []
    var heights: Array[float] = []
    var chain: Array[float] = []
    var segment := 0
    for i in range(count+1):
        var station := minf(float(i),total)
        while segment<path.size()-2 and station>lengths[segment+1]:
            segment += 1
        var a: Vector2 = path[segment]
        var b: Vector2 = path[segment+1]
        var at := a.lerp(b,inverse_lerp(lengths[segment],lengths[segment+1],station))
        positions.append(at)
        heights.append(land.surface_height_at(at.x,at.y))
        chain.append(station)
    var max_step := 0.0
    var max_sustained := 0.0
    var max_cross := 0.0
    var exceed := 0
    for i in range(positions.size()):
        var at := positions[i]
        var tangent := (positions[mini(i+1,count)]-positions[maxi(i-1,0)]).normalized()
        var side := Vector2(-tangent.y,tangent.x)
        var width := half_width
        if label in ["west_track","east_lane"]:
            width += land.junction_flare(at)
        else:
            for lane in range(PROFILE.DISTRICT_LANES.size()):
                if label==str(PROFILE.DISTRICT_LANES[lane]["id"]):
                    width = land.district_lane_half_width(lane,at)
                    break
        var left := at+side*width
        var right := at-side*width
        var ly := land.surface_height_at(left.x,left.y)
        var ry := land.surface_height_at(right.x,right.y)
        var cross := (ry-ly)/(2.0*width)*100.0
        var grade := 0.0
        if i>0:
            grade = (heights[i]-heights[i-1])/maxf(0.001,chain[i]-chain[i-1])*100.0
        var sustained := 0.0
        if i>=10:
            sustained = (heights[i]-heights[i-10])/maxf(0.001,chain[i]-chain[i-10])*100.0
            if absf(sustained)>target:
                exceed += 1
        max_step = maxf(max_step,absf(grade))
        max_sustained = maxf(max_sustained,absf(sustained))
        max_cross = maxf(max_cross,absf(cross))
        file.store_line("%s,%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.3f,%.3f,%.3f,%.1f" % [label,chain[i],at.x,at.y,heights[i],ly,ry,grade,sustained,cross,target])
    summary.store_line("%s,%.3f,%d,%.3f,%.3f,%.3f,%.1f,%d" % [label,total,positions.size(),max_step,max_sustained,max_cross,target,exceed])

# Separate center/edge/shoulder/walk/verge elevations expose the crown
# that a single edge-to-edge crossfall can conceal. X offsets, not
# perpendicular offsets, so the results match the terrain profile mask.
func _cross_sections(directory: String) -> bool:
    var file := FileAccess.open(directory+"/road_cross_sections.csv",FileAccess.WRITE)
    if file==null:
        return false
    file.store_line("z_m,x_m,offset_x_m,surface_y_m,center_y_m,relative_y_m,candidate_delta_m,drain_weight")
    for i in range(201):
        var z := -200.0+float(i)*2.0
        var x: float = land.main_road_x(z)
        var center: float = land.surface_height_at(x,z)
        for offset in [-12.0,-10.0,-8.0,-5.15,-4.65,-4.13,-2.9,0.0,2.9,4.13,4.65,5.15,8.0,10.0,12.0]:
            var at := Vector2(x+float(offset),z)
            var h: float = land.surface_height_at(at.x,at.y)
            file.store_line("%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f" % [z,at.x,float(offset),h,center,h-center,land.road_civil_delta(at,x),land.road_civil_drain_weight(at,x)])
    file.close()
    return true

# Record actual terrain samples along every existing residential approach.
# This is a survey, not a traversal or building-floor acceptance test.
func _frontage_sections(directory: String) -> bool:
    var file := FileAccess.open(directory+"/residential_approaches.csv",FileAccess.WRITE)
    if file==null:
        return false
    file.store_line("home,station_m,x_m,z_m,physical_y_m,step_grade_pct,frontage_weight")
    for index in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[index]
        var path: Array[Vector2] = land.residential_approach_path(index)
        var station := 0.0
        var previous := path[0]
        var previous_y: float = land.surface_height_at(previous.x,previous.y)
        file.store_line("%s,0,%.3f,%.3f,%.4f,0,%.4f" % [site["name"],previous.x,previous.y,previous_y,land.frontage_crossing_weight(previous)])
        for segment in range(1,path.size()):
            var a: Vector2 = path[segment-1]
            var b: Vector2 = path[segment]
            var count := maxi(1,ceili(a.distance_to(b)/0.5))
            for i in range(1,count+1):
                var at := a.lerp(b,float(i)/float(count))
                var h: float = land.surface_height_at(at.x,at.y)
                var step := at.distance_to(previous)
                station += step
                var grade := (h-previous_y)/maxf(0.001,step)*100.0
                file.store_line("%s,%.3f,%.3f,%.3f,%.4f,%.3f,%.4f" % [site["name"],station,at.x,at.y,h,grade,land.frontage_crossing_weight(at)])
                previous = at
                previous_y = h
    file.close()
    return true

# Export actual profile heights and approach grades for the 16 study
# centers. Read the checked-in source registry, never silently accept it.
func _district_frontage_review(directory: String) -> bool:
    var input := FileAccess.open("res://docs/masterplan/residential_frontage_candidate.json",FileAccess.READ)
    if input==null:
        return false
    var data = JSON.parse_string(input.get_as_text())
    input.close()
    if not data is Dictionary or not data.has("lots"):
        return false
    var file := FileAccess.open(directory+"/district_frontage_review.csv",FileAccess.WRITE)
    if file==null:
        return false
    file.store_line("id,center_x_m,center_z_m,road_x_m,road_z_m,center_y_m,road_y_m,straight_grade_pct,maximum_step_grade_pct")
    for lot in data["lots"]:
        var center := Vector2(float(lot["center_m"][0]),float(lot["center_m"][1]))
        var road := Vector2(float(lot["provisional_road_center_m"][0]),float(lot["provisional_road_center_m"][1]))
        var length := center.distance_to(road)
        var start: float = land.surface_height_at(road.x,road.y)
        var end: float = land.surface_height_at(center.x,center.y)
        var steps := maxi(1,ceili(length/0.5))
        var last := start
        var peak := 0.0
        for i in range(1,steps+1):
            var at := road.lerp(center,float(i)/float(steps))
            var y: float = land.surface_height_at(at.x,at.y)
            peak = maxf(peak,absf(y-last)/maxf(0.001,length/float(steps))*100.0)
            last = y
        file.store_line("%s,%.3f,%.3f,%.3f,%.3f,%.4f,%.4f,%.3f,%.3f" % [lot["id"],center.x,center.y,road.x,road.y,end,start,(end-start)/maxf(length,0.001)*100.0,peak])
    file.close()
    return true
