extends SceneTree
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

# The recorded road anchors are rounded to millimetres. Keep the expected
# connection independent of the approach being tested, including side tracks.
const MAIN := ["C07","S04","N06","N07","C02","C03","C04","C06","C08"]
const WEST := ["S01","S02","W01","W02","W03","W04"]
const EAST := ["S05","E05"]
const DISTRICT := {
    "C05":"CentreEastLane","N04":"NorthWestCottageLane","N05":"NorthWestCottageLane",
    "N01":"HamletBackStreet","N02":"HamletBackStreet","N03":"HamletBackStreet",
    "N08":"NorthHamletLane","C01":"WestResidentialLane","S03":"SouthEntranceBranch",
    "E01":"EastHillsideSpur","E02":"EastHillsideSpur",
    "E03":"SoutheastOrchardLane","E04":"SoutheastOrchardLane"
}

func _initialize() -> void:
    call_deferred("_check")

func _road_matches(land: PROFILE,plot: Dictionary) -> bool:
    if plot.id in MAIN:
        return land.distance_to_line(plot.road,PROFILE.MAIN_ROAD)<0.001
    if plot.id in WEST:
        return land.distance_to_line(plot.road,PROFILE.WEST_CART_TRACK)<0.001
    if plot.id in EAST:
        return land.distance_to_line(plot.road,PROFILE.EAST_FARM_LANE)<0.001
    if not DISTRICT.has(plot.id) or not land.district_lane_reserved(plot.road,1.5):
        return false
    for i in PROFILE.DISTRICT_LANES.size():
        if PROFILE.DISTRICT_LANES[i].id==DISTRICT[plot.id]:
            return land.distance_to_line(plot.road,land.district_lane_path(i))<0.001
    return false

func _approach(land: PROFILE,router: AUDIO,i: int) -> bool:
    var site := PROFILE.HOMES[i]
    if not site.has("floor_y") or not site.has("plot_id"):
        return false
    var plot := PROFILE.plot_by_id(site.plot_id)
    if plot.is_empty() or not _road_matches(land,plot):
        return false
    var path := land.residential_approach_path(i)
    var yard := land.yard_layout(site,i)
    if path.size()!=2 or not path[0].is_equal_approx(land.approach_start(site)) or not path[-1].is_equal_approx(yard.gate):
        return false
    if land.distance_to_line(yard.gate,land.plot_access_path(plot))>=.002 or land.door_approach(site).distance_to(yard.gate)>=5.5:
        return false
    for fraction in [.11,.5,.9]:
        var point := path[0].lerp(path[1],fraction)
        if not land.residential_approach_reserved(point) or router.outdoor_surface(point)!="gravel":
            return false
    # A distant door can share a Z station with a valid main-road drain.
    # Sample the actual public approach at intervals of at most 25 cm.
    var steps := maxi(1,ceili(path[0].distance_to(path[1])/0.25))
    for j in range(steps+1):
        var at := path[0].lerp(path[1],float(j)/steps)
        if land.road_civil_drain_weight(at,land.main_road_x(at.y))!=0.0:
            return false
    if plot.id not in MAIN:
        return router.outdoor_surface(plot.road)=="gravel"
    var door_z := land.door_approach(site).y
    var drain_x := land.main_road_x(door_z)
    var side := float(site.side)
    if land.road_civil_drain_weight(Vector2(drain_x+side*8.0,door_z),drain_x)!=0.0:
        return false
    var road_x := land.main_road_x(path[0].y)
    var crossing := Vector2(road_x+side*4.65,path[0].y)
    return router.outdoor_surface(plot.road)=="asphalt" and land.frontage_crossing_weight(crossing)>0.90 \
        and router.outdoor_surface(crossing)=="gravel" and absf(land.frontage_grade_delta(crossing,100.0,0.0,road_x))<=0.1201

func _check() -> void:
    var router := AUDIO.new()
    var land := PROFILE.new()
    var road := Vector2(land.main_road_x(9.0),9.0)
    var ok: bool = router.outdoor_surface(road)=="asphalt"
    ok = ok and router.outdoor_surface(Vector2(-94.0,59.0))=="gravel"
    ok = ok and router._recording_group("wood","L")=="stone_L"
    ok = ok and router._recording_group("grass","R")=="soil_R"
    for join in [PROFILE.SOUTH_TRACK_JOIN]:
        ok = ok and absf(join.x-land.main_road_x(join.y))<0.001
        ok = ok and land.junction_flare(join)>0.69
        ok = ok and router.outdoor_surface(join)=="asphalt"
        for route in [PROFILE.WEST_CART_TRACK,PROFILE.EAST_FARM_LANE]:
            var adjacent: Vector2 = route[1] if join==PROFILE.SOUTH_TRACK_JOIN else route[-2]
            var mouth: Vector2 = join+(adjacent-join).normalized()*4.65
            ok = ok and land.junction_crossing_weight(mouth)>0.99
            ok = ok and router.outdoor_surface(mouth)=="gravel"
            ok = ok and absf(land.junction_grade_delta(mouth,100.0,0.0))<=0.1801
    ok = ok and land.junction_crossing_weight(PROFILE.NORTH_TRACK_JOIN)==0.0
    ok = ok and land.junction_crossing_weight(PROFILE.POLICE_STATION_CENTER)==0.0
    # MP-01.5.2: source contract for the bounded north/central grade pilot.
    # These assertions do not substitute for physics or visual acceptance.
    for z in [-170.0,-100.0,-40.0,20.0,50.0]:
        var road_x: float = land.main_road_x(z)
        var center := Vector2(road_x,z)
        var crown: float = land.road_civil_delta(center,road_x)
        for side in [-1.0,1.0]:
            var edge := center+Vector2(float(side)*PROFILE.MAIN_WIDTH*0.5,0.0)
            var shoulder := center+Vector2(float(side)*4.13,0.0)
            ok = ok and absf(land.road_civil_delta(edge,road_x)-crown+0.05)<0.0001
            ok = ok and absf(land.road_civil_delta(shoulder,road_x))<=0.22
            ok = ok and land.road_civil_delta(center+Vector2(float(side)*12.0,0.0),road_x)==0.0
    for z in [-210.0,-205.0,75.0,122.0,181.0,198.0,210.0]:
        var road_x: float = land.main_road_x(z)
        for dx in [-8.0,0.0,8.0]:
            ok = ok and land.road_civil_delta(Vector2(road_x+float(dx),z),road_x)==0.0
    var drain_z := -106.0
    var drain_x: float = land.main_road_x(drain_z)
    ok = ok and land.road_civil_drain_weight(Vector2(drain_x-8.0,drain_z),drain_x)>0.95
    ok = ok and land.road_civil_drain_weight(Vector2(drain_x-4.65,drain_z),drain_x)==0.0
    ok = ok and land.road_civil_drain_weight(Vector2(drain_x+8.0,drain_z),drain_x)==0.0
    # Regression: evaluate both typed drainage branches across their
    # full station ranges. Evaluate independently of accumulated ok so
    # a previous failed assertion cannot skip the runtime regression.
    for station in [-150.0,-135.0,-106.0,-45.0,12.0,65.0]:
        var x: float = land.main_road_x(float(station))
        var west: float = land.road_civil_drain_weight(Vector2(x-8.0,float(station)),x)
        var east: float = land.road_civil_drain_weight(Vector2(x+8.0,float(station)),x)
        ok = ok and is_finite(west) and west>=0.0 and west<=1.0
        ok = ok and is_finite(east) and east>=0.0 and east<=1.0
        var physical: float = land.surface_height_at(x-8.0,float(station))
        ok = ok and is_finite(physical)
    # MP-01.5.3: approach geometry, surface classification and grading masks.
    var checked := {}
    for i in range(PROFILE.HOMES.size()):
        var id := str(PROFILE.HOMES[i].get("plot_id",""))
        if not _approach(land,router,i) or checked.has(id):
            push_error("Invalid or duplicate approach: "+id)
            ok = false
        checked[id] = true
    ok = ok and checked.size()==30 and checked.size()==PROFILE.BUILD_PLOTS.size()
    for spec in PROFILE.CIVIC_GRAVEL_FRONTAGES:
        var road_x: float = land.main_road_x(spec.x)
        var at := Vector2(road_x+spec.y*4.65,spec.x)
        ok = ok and land.frontage_crossing_weight(at)>0.99
        ok = ok and router.outdoor_surface(at)=="gravel"
    for spec in PROFILE.PUBLIC_PAVED_FRONTAGES:
        var road_x: float = land.main_road_x(spec.x)
        var at := Vector2(road_x+spec.y*4.65,spec.x)
        ok = ok and land.frontage_crossing_weight(at)>0.99
        ok = ok and router.outdoor_surface(at)=="concrete"
    ok = ok and land.frontage_crossing_weight(PROFILE.POLICE_STATION_CENTER)==0.0
    ok = ok and land.frontage_grade_delta(PROFILE.POLICE_STATION_CENTER,100.0,0.0,land.main_road_x(PROFILE.POLICE_STATION_CENTER.y))==0.0
    # MP-03.1 source topology, protected sites and surface priority.
    for i in range(PROFILE.DISTRICT_LANES.size()):
        var spec: Dictionary = PROFILE.DISTRICT_LANES[i]
        var path: Array[Vector2] = land.district_lane_path(i)
        if i<3:
            ok = ok and land.distance_to_line(path[0],PROFILE.MAIN_ROAD)<0.001
            var target: Array = PROFILE.WEST_CART_TRACK if i==0 else PROFILE.EAST_FARM_LANE
            ok = ok and land.distance_to_line(path[-1],target)<0.001
            var z: float = spec["z"]
            var crossing := Vector2(land.main_road_x(z)+float(spec["side"])*4.65,z)
            ok = ok and land.district_lane_mouth_weight(crossing)>0.95
            ok = ok and router.outdoor_surface(crossing)=="gravel"
        elif i==3:
            ok = ok and path[0].is_equal_approx(land.district_lane_path(2)[-1])
        elif i in [4,6]:
            ok = ok and land.distance_to_line(path[0],PROFILE.WEST_CART_TRACK)<0.001
        elif i==5:
            ok = ok and land.distance_to_line(path[0],land.district_lane_path(1))<0.001
        else:
            ok = ok and land.distance_to_line(path[0],PROFILE.EAST_FARM_LANE)<0.001
        ok = ok and land.district_lane_half_width(i,path[0])>float(spec["width"])*0.5
        if i>=3:
            var pocket := path[-1].move_toward(path[-2],3.5)
            ok = ok and land.district_lane_half_width(i,pocket)>float(spec["width"])*0.5+0.9
        for j in range(path.size()-1):
            var at := path[j].lerp(path[j+1],0.5)
            ok = ok and land.district_lane_reserved(at)
            ok = ok and absf(land.district_lane_grade_delta(at))<=0.1801
            ok = ok and land.is_thoroughfare(at.x,at.y)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        var walk: Array[Vector2] = land.district_walk_path(i)
        ok = ok and land.district_lane_reserved(walk[0],0.01)
        if i==0:
            ok = ok and land.creek_bank_trail_reserved(walk[-1])
        else:
            ok = ok and land.distance_to_line(walk[-1],PROFILE.EAST_FARM_LANE)<0.001
        for k in range(walk.size()-1):
            var at := walk[k].lerp(walk[k+1],0.5)
            ok = ok and land.district_walk_reserved(at)
            ok = ok and land.is_thoroughfare(at.x,at.y)
            ok = ok and router.outdoor_surface(at)=="gravel"
    for site in PROFILE.HOMES:
        var center := Vector2(float(site["x"]),float(site["z"]))
        ok = ok and not land.district_lane_reserved(center,10.0)
        ok = ok and is_zero_approx(land.district_lane_grade_delta(center))
    ok = ok and not land.district_lane_reserved(PROFILE.POLICE_STATION_CENTER,10.0)
    router.free()
    print("CROSSROADS_SURFACE_ROUTING: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
