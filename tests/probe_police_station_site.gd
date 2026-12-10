extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const BUILDING = preload("res://scenes/buildings/crossroads_police_station.tscn")
const CENTER := PROFILE.POLICE_STATION_CENTER
const YAW := PROFILE.POLICE_STATION_YAW
func _initialize() -> void:
    var land = PROFILE.new()
    var low := INF
    var high := -INF
    var min_road_clearance := INF
    var min_lane_clearance := INF
    for x in range(-8,9):
        for z in range(-6,7):
            var local := Vector2(float(x),float(z))
            var world := CENTER+Vector2(cos(YAW)*local.x+sin(YAW)*local.y,-sin(YAW)*local.x+cos(YAW)*local.y)
            var h: float = land.surface_height_at(world.x,world.y)
            low = minf(low,h)
            high = maxf(high,h)
            min_road_clearance = minf(min_road_clearance,land.distance_to_line(world,PROFILE.MAIN_ROAD))
            min_lane_clearance = minf(min_lane_clearance,land.distance_to_line(world,PROFILE.EAST_FARM_LANE))
    var front := CENTER+Vector2(-7.5,0)
    var road := Vector2(land.main_road_x(front.y),front.y)
    print("PS_SITE_PROBE: center=",CENTER," yaw=",YAW," sample_height_min=",low," max=",high," span=",high-low," min_road_center_distance=",min_road_clearance," min_east_lane_center_distance=",min_lane_clearance," front_to_road_center=",front.distance_to(road))
    for i in range(11):
        var p := front.lerp(road,float(i)/10.0)
        print("PS_SITE_APPROACH: ",p," surface=",land.surface_height_at(p.x,p.y))
    var errors := 0
    for x in range(-7,8):
        for z in range(-5,6):
            var offset := Vector2(float(x),float(z))
            var world := CENTER+Vector2(cos(YAW)*offset.x+sin(YAW)*offset.y,-sin(YAW)*offset.x+cos(YAW)*offset.y)
            if absf(land.surface_height_at(world.x,world.y)-land.police_station_pad_height())>0.005:
                errors += 1
            if not PROFILE.police_station_excludes_planting(world):
                errors += 1
    for z in range(168,195):
        var center_x: float = land.main_road_x(float(z))
        for offset in [-PROFILE.MAIN_WIDTH*0.5,0.0,PROFILE.MAIN_WIDTH*0.5]:
            if land.police_station_grade_weight(center_x+float(offset),float(z))!=0.0:
                errors += 1
    print("PS_SITE_PAD_RECEIPT: ", "PASS" if errors==0 else "FAIL", " errors=",errors)
    quit(0 if errors==0 else 1)
