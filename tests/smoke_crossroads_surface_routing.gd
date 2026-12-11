extends SceneTree
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    call_deferred("_check")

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
    for site in PROFILE.HOMES:
        var z: float = land.door_approach(site).y
        var road_x: float = land.main_road_x(z)
        ok = ok and land.road_civil_drain_weight(Vector2(road_x+float(site["side"])*8.0,z),road_x)==0.0
    # MP-01.5.3: approach geometry, surface classification and grading masks.
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var path: Array[Vector2] = land.residential_approach_path(i)
        ok = ok and path[0].is_equal_approx(land.approach_start(site))
        ok = ok and path[-1].is_equal_approx(land.door_approach(site))
        var z: float = path[0].y
        var road_x: float = land.main_road_x(z)
        var crossing := Vector2(road_x+float(site["side"])*4.65,z)
        ok = ok and land.frontage_crossing_weight(crossing)>0.90
        ok = ok and router.outdoor_surface(crossing)=="gravel"
        ok = ok and absf(land.frontage_grade_delta(crossing,100.0,0.0,road_x))<=0.1201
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
