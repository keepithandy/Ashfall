extends RefCounted
## Shared map geometry and homestead dimensions for Crossroads 2.3.
## North=-Z, east=+X. All coordinates are metres.
## Hand-set occupancy and road points, not random city generation.

# Temporary Crossroads playtest switches. Keep the authored placements for later.
const PARKED_VEHICLES := false
const LOW_VEGETATION := false

const WIDTH := 360.0
const DEPTH := 420.0
const SPACING := 2.0
const COLUMNS := 180
const ROWS := 210
# MP-01: refine the existing physical fields, not an overlapping world.
const MASTERPLAN_HALF_EXTENT := Vector2(375.0,500.0)
const MASTERPLAN_GRID_MAX := 5.0
# Center X/Z, horizontal radii, height, yaw; outside locked core.
const MASTERPLAN_SPURS := [
    [Vector4(-222,-272,68,112),9.0,-0.28],
    [Vector4(-251,128,82,119),12.0,0.32],
    [Vector4(-227,361,67,111),7.0,-0.39],
    [Vector4(226,-312,77,126),11.0,0.32],
    [Vector4(244,18,86,145),15.0,-0.34],
    [Vector4(228,333,79,122),10.0,0.29]
]
# MP-01.3: first residential garden terraces. Existing house indices,
# metre-scale preferred rear bench offsets relative to original pad,
# east/west garden pitch and longitudinal pitch. No new building sites.
const RESIDENTIAL_TERRACES: Array = []
# S05 is a reserved future plot on the former Blue Sill hillside, not a house.
# A level-ish bench and softly feathered shoulders share the physical terrain.
const S05_BENCH_CENTER := Vector2(32.0,122.0)
const S05_BENCH_HEIGHT := 6.95
const LEGACY_RESIDENTIAL_TERRACES := [
    [0,-0.26,0.035,-0.015],
    [2,-0.12,0.018,0.009], # firewood: modest working shelf
    [3,0.22,0.045,-0.020], # orchard: pitched shoulder
    [4,-0.08,0.014,0.008], # workyard: gentle bench
    [5,-0.16,0.022,-0.012], # well: shallow drainage away from dwelling
    [9,0.10,0.016,0.010], # equipment: low working shelf
    [6,-0.18,0.025,0.012],
    [7,0.34,0.030,-0.018],
    [8,-0.30,0.030,0.020],
    [10,-0.22,0.025,-0.012],
    [11,0.38,0.035,0.016]
]
# Per-lot wall length, rear offset, walk half-width and swale depth.
# Blue Sill retains its bespoke hillside system.
const GARDEN_CHARACTER := {
    2: Vector4(3.8,15.3,0.55,0.06),
    3: Vector4(5.6,15.6,0.43,0.12),
    4: Vector4(3.6,15.1,0.62,0.05),
    5: Vector4(4.2,15.4,0.49,0.12),
    9: Vector4(3.9,15.2,0.59,0.07)
}
func garden_character(index: int) -> Vector4:
    return GARDEN_CHARACTER.get(index,Vector4(4.7+float(index%3)*0.5,15.0,0.48,0.10))

# MP-01.4 candidate parcels within the original physical settlement grid.
# Keep the existing farm tracks, houses, creek and destination access intact.
const CROP_FIELD := Rect2(-82.0,-164.0,20.0,46.0)
const PASTURE := Rect2(-82.0,118.0,21.0,49.0)
const ORCHARD := Rect2(65.0,-94.0,20.0,44.0)

func agriculture_reserved(at: Vector2,margin: float=0.0) -> bool:
    return CROP_FIELD.grow(margin).has_point(at) or PASTURE.grow(margin).has_point(at) or ORCHARD.grow(margin).has_point(at)

# Gateways are perpendicular to the existing tracks, with a 4.4 m
# usable entrance. Keep the existing road geometry and all mission anchors.
const FARM_GATE_HALF_WIDTH := 2.2

func farm_access_path(index: int) -> Array[Vector2]:
    match index:
        0:
            return [Vector2(_route_x(WEST_CART_TRACK,-142.0,false),-142.0),Vector2(-80.8,-142.0)]
        1:
            return [Vector2(_route_x(WEST_CART_TRACK,143.0,false),143.0),Vector2(-79.5,143.0)]
        _:
            return [Vector2(east_lane_x(-79.0),-79.0),Vector2(67.8,-79.0)]

func farm_access_reserved(at: Vector2,margin: float=0.0) -> bool:
    # Cheap broad phase for grass placement and frequent footstep queries.
    if absf(at.x)<60.0-margin or absf(at.x)>103.0+margin:
        return false
    if minf(absf(at.y+142.0),minf(absf(at.y-143.0),absf(at.y+79.0)))>FARM_GATE_HALF_WIDTH+margin:
        return false
    for i in range(3):
        if distance_to_line(at,farm_access_path(i))<FARM_GATE_HALF_WIDTH+margin:
            return true
    return false

func farm_gate_center(index: int) -> Vector2:
    match index:
        0: return Vector2(CROP_FIELD.position.x,-142.0)
        1: return Vector2(PASTURE.position.x,143.0)
        _: return Vector2(ORCHARD.end.x,-79.0)

# Link existing depot/shed approaches without moving buildings or cases.
const FARM_SERVICE_LINK = [Vector2(-82.0,65.0),Vector2(-81.5,75.0),Vector2(-81.8,83.0),Vector2(-82.0,92.0)]
# A small loading turnout joins the existing service link between the
# depot and equipment shed. No new destination, inventory or mission.
const FARM_TURNOUT = [Vector2(-81.6,79.0),Vector2(-74.8,79.0)]
const FARM_TURNOUT_HALF_WIDTH := 2.3
const FARM_PALLET_PAD := Rect2(-76.4,82.1,3.0,2.4)
const PASTURE_TROUGH_AT := Vector2(-64.0,158.5)

func farm_turnout_reserved(at: Vector2,margin: float=0.0) -> bool:
    if at.x<-84.0-margin or at.x>-72.0+margin or absf(at.y-79.0)>FARM_TURNOUT_HALF_WIDTH+margin:
        return false
    return distance_to_line(at,FARM_TURNOUT)<FARM_TURNOUT_HALF_WIDTH+margin

func farm_fixture_reserved(at: Vector2,margin: float=0.0) -> bool:
    return FARM_PALLET_PAD.grow(margin).has_point(at) or at.distance_to(PASTURE_TROUGH_AT)<1.8+margin

const CROP_DRAIN = [Vector2(-64.0,-154.0),Vector2(-63.7,-145.0),Vector2(-64.0,-137.0),Vector2(-64.1,-129.0)]

func farm_service_reserved(at: Vector2,margin: float=0.0) -> bool:
    if at.x<-84.0-margin or at.x>-79.5+margin or at.y<63.0-margin or at.y>94.0+margin:
        return false
    return distance_to_line(at,FARM_SERVICE_LINK)<1.45+margin

func crop_drain_weight(at: Vector2) -> float:
    if at.x<-67.0 or at.x>-62.0 or at.y<-154.0 or at.y>-129.0:
        return 0.0
    var end := _smooth(-154.0,-150.0,at.y)*(1.0-_smooth(-133.0,-129.0,at.y))
    return end*(1.0-_smooth(0.25,2.0,distance_to_line(at,CROP_DRAIN)))

# One measured parcel-scale cross-row axis. Avoid per-pixel direction
# discontinuities; flat ground retains the previous working direction.
func crop_row_axis() -> Vector2:
    var c := CROP_FIELD.get_center()
    var dx := _height_before_agriculture(c.x+6.0,c.y,true)-_height_before_agriculture(c.x-6.0,c.y,true)
    var dz := _height_before_agriculture(c.x,c.y+6.0,true)-_height_before_agriculture(c.x,c.y-6.0,true)
    var gradient := Vector2(dx,dz)
    if gradient.length()<0.045:
        return Vector2.RIGHT
    return gradient.normalized()

# Match the shader's irregular edge and preserve 3 m grass headlands.
func cultivated_soil(at: Vector2,margin: float=0.0) -> bool:
    var center := CROP_FIELD.get_center()
    var local := at-center
    local.x -= 0.65*sin(local.y*0.21)
    var half := CROP_FIELD.size*0.5-Vector2(1.7,3.0)+Vector2.ONE*margin
    return absf(local.x)<half.x and absf(local.y)<half.y and crop_drain_weight(at)<0.35

const MAIN_WIDTH := 5.8
const TRACK_WIDTH := 3.25
const BLUE_SILL := 1
const HILL_REAR_GATE := Vector2(46.5,120.4)
const HILL_LANE_JUNCTION := Vector2(57.0,137.0)
const SOUTH_STOP_Z := 158.0
const SOUTH_STOP_OFFSET := 10.8
const POLICE_STATION_CENTER := Vector2(12.0,181.0)
const POLICE_STATION_YAW := -PI*0.5
const POLICE_SIGN_Z := 172.0
# Western drainage corridor: no occupied plot, mission case or main road is moved.
# MP-02.1: continue the watercourse into both promoted outer fields.
# Shared with streamed grass; these are grove envelopes, not individual crowns.
const BACKGROUND_WOODLAND_CENTERS := [
    Vector2(-353,-185),Vector2(360,194),Vector2(-347,188),Vector2(357,-192),
    Vector2(-435,-474),Vector2(431,479),Vector2(-403,463),Vector2(417,-460),
    Vector2(-153,-489),Vector2(170,473)
]
const CREEK_REACH_END := 750.0
const CREEK_REACH_FULL := CREEK_REACH_END
const CREEK_BANK_TRAIL_END := 300.0
# Small irregular dry bank pockets, not new destinations or loot zones.
# Z station, east/west offset from creek center, transverse/along radii.
const CREEK_CLEARINGS := [Vector4(-258.0,17.0,3.5,6.5),Vector4(-112.0,17.0,4.0,7.0),Vector4(151.0,17.0,4.5,6.0)]
const CREEK_BRIDGE_Z := -20.0
const CREEK_BRIDGE_HALF_SPAN := 8.0
# MP-02.2 farm crossing near the existing depot/shed service reach.
const FARM_CROSSING_Z := 79.0
const FARM_CROSSING_HALF_DECK := 7.5
const FARM_CROSSING_HALF_RAMP := 14.0
const FARM_CROSSING_HALF_WIDTH := 1.8
const CREEK_TRAIL = [Vector2(-94,-20),Vector2(-101,-21),Vector2(-109,-24),Vector2(-117,-23),Vector2(-127.8033,-20)]
const CREEK_OVERLOOK = [Vector2(-143.8033,-20),Vector2(-148,-22),Vector2(-154,-28),Vector2(-157,-36)]
const LOCAL_RIDGES = [
    Vector4(-158,112,19,65),Vector4(-156,-79,19,61),
    Vector4(145,62,32,43),Vector4(148,-89,29,53),
    Vector4(143,-157,24,30),Vector4(-151,166,23,24)]
const LOCAL_RIDGE_HEIGHTS = [5.0,6.5,5.8,7.2,3.8,2.8]

# Keep the road/sidewalk vertices outside the municipal grading mask.
static func police_station_excludes_planting(at: Vector2,margin: float=0.0) -> bool:
    var building := at.x>=5.2-margin and at.x<=18.7+margin and absf(at.y-POLICE_STATION_CENTER.y)<=7.8+margin
    var access := at.x>=1.8-margin and at.x<=7.5+margin and absf(at.y-POLICE_STATION_CENTER.y)<=1.35+margin
    return building or access

func police_station_pad_height() -> float:
    return _base(main_road_x(POLICE_STATION_CENTER.y),POLICE_STATION_CENTER.y)+0.040

func police_station_grade_weight(x: float,z: float) -> float:
    if x<=3.0 or x>=22.0 or absf(z-POLICE_STATION_CENTER.y)>=13.0:
        return 0.0
    return _smooth(3.0,4.0,x)*(1.0-_smooth(18.0,22.0,x))*(1.0-_smooth(9.0,13.0,absf(z-POLICE_STATION_CENTER.y)))
# Wooded rise behind the western homesteads, inside the cart track.
const WESTERN_RISE_CENTER := Vector2(-70.0,-44.0)
const WESTERN_RISE_EXTENT := Vector2(16.0,26.0)
const WESTERN_RISE_HEIGHT := 3.2
# Original mountain-valley terrain, inspired by wooded Central European
# uplands. Each entry has center X/Z, horizontal radii, relief and yaw.
# Long overlapping spurs form connected ridges instead of round mounds.
const BACKGROUND_HILLS := [
    [Vector4(-272,-124,82,145),27.0,0.2],
    [Vector4(-393,38,115,208),49.0,-0.34],
    [Vector4(-529,-221,143,201),72.0,0.48],
    [Vector4(-355,301,135,176),45.0,-0.35],
    [Vector4(-192,-408,129,174),39.0,-0.46],
    [Vector4(175,-405,129,180),43.0,0.48],
    [Vector4(385,-490,156,218),68.0,-0.39],
    [Vector4(278,-82,89,146),30.0,-0.32],
    [Vector4(424,94,125,211),58.0,0.3],
    [Vector4(532,316,133,201),74.0,-0.35],
    [Vector4(204,382,138,167),36.0,0.44],
    [Vector4(-216,483,157,178),57.0,-0.3],
    [Vector4(-290,-285,85,134),22.0,0.67],
    [Vector4(-450,207,100,140),26.0,-0.48],
    [Vector4(310,243,95,138),24.0,0.66],
    [Vector4(312,-265,96,140),26.0,-0.48],
    [Vector4(-362,530,108,148),32.0,0.4],
    [Vector4(391,524,116,163),40.0,-0.55]
]

# The registry describes wall centres. Each model starts at its inside
# rear-left corner. AF06 gate_v and rear_u are measured from the plot axes.
const HOMES: Array[Dictionary] = [
    {"name":"C07", "plot_id":"C07", "kind":"dawn_kitchen", "x":29.42479269, "z":-47.01327277,
        "yaw":-1.5395612004, "floor_y":-0.22, "side":1, "garden":"washstand",
        "entry_offset":2.41, "access_width":2.30},
    {"name":"S04", "plot_id":"S04", "kind":"sunday_bowls", "x":-31.435, "z":141.0,
        "yaw":1.5707963268, "floor_y":0.94, "side":-1, "garden":"wild-hop",
        "entry_offset":-0.79, "access_width":2.30, "gate_v":7.55, "rear_u":0.0, "private_fence":true},
    {"name":"C05", "plot_id":"C05", "kind":"clamped_chair", "x":32.01185015, "z":8.55015606,
        "yaw":-0.0263367447, "floor_y":0.03, "side":1, "garden":"fireweed",
        "entry_offset":-2.41, "access_width":2.30, "gate_v":6.20, "rear_u":0.74, "private_fence":true},
    {"name":"N04", "plot_id":"N04", "kind":"brick_dust", "x":-64.94767019, "z":-200.49725405,
        "yaw":-0.1048516155, "floor_y":-1.06, "side":-1, "garden":"aspen",
        "entry_offset":-2.595, "access_width":2.30, "gate_v":8.50, "rear_u":0.80, "private_fence":true},
    {"name":"N01", "plot_id":"N01", "kind":"af06_n01", "x":71.46456048, "z":-150.97978721,
        "yaw":-1.6142784275, "floor_y":-0.44, "side":1, "garden":"pear_1",
        "entry_offset":2.55, "access_width":2.30, "gate_v":8.5, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N02", "plot_id":"N02", "kind":"af06_n02", "x":72.43459002, "z":-172.98111846,
        "yaw":-1.6142157693, "floor_y":-0.42, "side":1, "garden":"fireweed",
        "entry_offset":0.8, "access_width":2.30, "gate_v":8.5, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N03", "plot_id":"N03", "kind":"af06_n03", "x":41.58000201, "z":-178.82499516,
        "yaw":1.9655989465, "floor_y":-0.45, "side":1, "garden":"ivy",
        "entry_offset":-0.695, "access_width":2.30, "gate_v":7, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N05", "plot_id":"N05", "kind":"af06_n05", "x":-44.75560989, "z":-168.59269364,
        "yaw":-2.6011618001, "floor_y":-0.45, "side":-1, "garden":"ivy",
        "entry_offset":-2.61, "access_width":2.30, "gate_v":7.9, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N06", "plot_id":"N06", "kind":"af06_n06", "x":28.44928055, "z":-105.02543597,
        "yaw":-1.5142417831, "floor_y":-0.68, "side":1, "garden":"rye",
        "entry_offset":-0.72, "access_width":2.30, "gate_v":8, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N07", "plot_id":"N07", "kind":"af06_n07", "x":-31.4342779, "z":-129.97494591,
        "yaw":1.6284238174, "floor_y":-0.36, "side":-1, "garden":"burdock",
        "entry_offset":-0.72, "access_width":2.30, "gate_v":8.3, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"N08", "plot_id":"N08", "kind":"af06_n08", "x":31.96437789, "z":-158.49872945,
        "yaw":0.0713046078, "floor_y":-0.47, "side":1, "garden":"pear_2",
        "entry_offset":-2.73, "access_width":2.30, "gate_v":8.3, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"C01", "plot_id":"C01", "kind":"af06_c01", "x":-61.05318693, "z":-39.55315422,
        "yaw":3.0231225211, "floor_y":1.4, "side":-1, "garden":"clover",
        "entry_offset":-2.41, "access_width":2.30, "gate_v":7.5672, "rear_u":0, "rear_v":-7.5, "private_fence":true},
    {"name":"C02", "plot_id":"C02", "kind":"af06_c02", "x":-31.42353527, "z":91.96474563,
        "yaw":1.4877494014, "floor_y":0.76, "side":-1, "garden":"ivy",
        "entry_offset":2.41, "access_width":2.30, "gate_v":8, "rear_u":0, "rear_v":-7.5, "private_fence":true},
    {"name":"C03", "plot_id":"C03", "kind":"af06_c03", "x":29.43474146, "z":66.01499555,
        "yaw":-1.6052756596, "floor_y":1.04, "side":1, "garden":"hop",
        "entry_offset":2.41, "access_width":2.30, "gate_v":6.5, "rear_u":0, "rear_v":-7.5, "private_fence":true},
    {"name":"C04", "plot_id":"C04", "kind":"af06_c04", "x":-28.4247477, "z":39.98535781,
        "yaw":1.536337306, "floor_y":0.36, "side":-1, "garden":"hop",
        "entry_offset":2.51, "access_width":2.30, "gate_v":7.5, "rear_u":-0.6, "rear_v":-7.5, "private_fence":true},
    {"name":"C06", "plot_id":"C06", "kind":"af06_c06", "x":-26.42479272, "z":-15.98672795,
        "yaw":1.602029804, "floor_y":0.45, "side":-1, "garden":"hop",
        "entry_offset":-2.41, "access_width":2.30, "gate_v":7.35, "rear_u":0, "rear_v":-7.5, "private_fence":true},
    {"name":"C08", "plot_id":"C08", "kind":"af06_c08", "x":-30.42432081, "z":-72.97598234,
        "yaw":1.6273385506, "floor_y":-0.06, "side":-1, "garden":"ivy",
        "entry_offset":2.41, "access_width":2.30, "gate_v":8, "rear_u":0, "rear_v":-7.5, "private_fence":true},
    {"name":"S01", "plot_id":"S01", "kind":"af06_s01", "x":-47.97589028, "z":173.52561227,
        "yaw":-0.0507791206, "floor_y":0.87, "side":-1, "garden":"ivy",
        "entry_offset":2.67, "access_width":2.30, "gate_v":8.5, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"S02", "plot_id":"S02", "kind":"af06_s02", "x":-65.97459927, "z":179.50064561,
        "yaw":-0.0508233753, "floor_y":0.64, "side":-1, "garden":"nettles",
        "entry_offset":0.65, "access_width":2.30, "gate_v":6.9, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"S03", "plot_id":"S03", "kind":"af06_s03", "x":62.61589406, "z":186.32009784,
        "yaw":2.2655492888, "floor_y":2.35, "side":1, "garden":"wild_carrot",
        "entry_offset":-2.69, "access_width":2.30, "gate_v":6.45, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"S05", "plot_id":"S05", "kind":"af06_s05", "x":31.51740609, "z":121.9517494,
        "yaw":1.4711456845, "floor_y":7.8, "side":1, "garden":"rye",
        "entry_offset":-0.68, "access_width":2.30, "gate_v":8, "rear_u":-0.9, "rear_v":-9.5, "private_fence":true},
    {"name":"W01", "plot_id":"W01", "kind":"af06_w01", "x":-75.47760627, "z":-104.94775264,
        "yaw":-1.6704801337, "floor_y":0.11, "side":-1, "garden":"burdock",
        "entry_offset":0.6, "access_width":2.30, "gate_v":8.3, "rear_u":0, "rear_v":-8.5, "private_fence":true},
    {"name":"W02", "plot_id":"W02", "kind":"af06_w02", "x":-75.45037708, "z":14.97963709,
        "yaw":-1.5337643635, "floor_y":0.31, "side":-1, "garden":"ivy",
        "entry_offset":2.78, "access_width":2.30, "gate_v":8.3, "rear_u":0, "rear_v":-8.5, "private_fence":true},
    {"name":"W03", "plot_id":"W03", "kind":"af06_w03", "x":-76.45150373, "z":-16.04064281,
        "yaw":-1.4968329115, "floor_y":0.58, "side":-1, "garden":"aspen_2",
        "entry_offset":-2.67, "access_width":2.30, "gate_v":8.3, "rear_u":0, "rear_v":-8.5, "private_fence":true},
    {"name":"W04", "plot_id":"W04", "kind":"af06_w04", "x":-75.47394514, "z":-77.90257678,
        "yaw":-1.7539175596, "floor_y":0.22, "side":-1, "garden":"hop",
        "entry_offset":0.0, "access_width":2.30, "gate_v":9, "rear_u":0, "rear_v":-8.5, "private_fence":true},
    {"name":"E01", "plot_id":"E01", "kind":"af06_e01", "x":119.1275451, "z":19.52171426,
        "yaw":-0.2606067913, "floor_y":0.81, "side":1, "garden":"ivy",
        "entry_offset":2.615, "access_width":2.30, "gate_v":8.5, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"E02", "plot_id":"E02", "kind":"af06_e02", "x":135.96840347, "z":60.47394795,
        "yaw":3.0750245031, "floor_y":6.34, "side":1, "garden":"birch_2",
        "entry_offset":2.3, "access_width":2.30, "gate_v":8.14, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"E03", "plot_id":"E03", "kind":"af06_e03", "x":113.67826641, "z":126.32173359,
        "yaw":2.3561944902, "floor_y":14.31, "side":1, "garden":"pear_2",
        "entry_offset":-0.72, "access_width":2.30, "gate_v":7.84, "rear_u":0, "rear_v":-8, "private_fence":true},
    {"name":"E04", "plot_id":"E04", "kind":"af06_e04", "x":135.97348923, "z":145.42417235,
        "yaw":3.0791738311, "floor_y":8.65, "side":1, "garden":"ivy",
        "entry_offset":-2.335, "access_width":2.30, "gate_v":8.5, "rear_u":1.6, "rear_v":-8, "private_fence":true},
    {"name":"E05", "plot_id":"E05", "kind":"af06_e05", "x":112.44566881, "z":73.17826752,
        "yaw":-1.9513027225, "floor_y":1.19, "side":1, "garden":"rye",
        "entry_offset":0.705, "access_width":2.30, "gate_v":7.5, "rear_u":0, "rear_v":-8, "private_fence":true}
]
# Archived placement metadata; house assets remain available for isolated reviews.
const LEGACY_HOMES := [
    {"name": "SouthWhiteYard", "x": -31.0, "z": 143.0, "kind": "white", "side": -1, "yaw": 1.57, "garden": "chicken-yard", "front_x": -16.80},
    {"name": "BlueSillSouth", "x": 30.0, "z": 122.0, "kind": "blue_sill", "side": 1, "yaw": -1.57, "garden": "small-vegetable", "front_x": 18.0, "rear_gate": HILL_REAR_GATE, "yard_half": 10.7, "pad_y": 5.66},
    {"name": "LonghouseNorthGarden", "x": -33.0, "z": 92.0, "kind": "green", "side": -1, "yaw": 1.53, "garden": "firewood"},
    {"name": "OchreOrchard", "x": 31.0, "z": 66.0, "kind": "ochre", "side": 1, "yaw": -1.61, "garden": "orchard"},
    {"name": "BrickAndLeanTo", "x": -32.0, "z": 40.0, "kind": "lane_brick", "side": -1, "yaw": 1.62, "garden": "workyard"},
    {"name": "GreenWellsYard", "x": 32.0, "z": 9.0, "kind": "green", "side": 1, "yaw": -1.52, "garden": "well"},
    {"name": "WornWhiteHouse", "x": -30.0, "z": -16.0, "kind": "white", "side": -1, "yaw": 1.48, "garden": "laundry"},
    {"name": "BluePorchNorth", "x": 31.0, "z": -47.0, "kind": "blue_sill", "side": 1, "yaw": -1.64, "garden": "vegetable"},
    {"name": "OchreCollapsedFence", "x": -32.0, "z": -73.0, "kind": "ochre", "side": -1, "yaw": 1.55, "garden": "bramble"},
    {"name": "TheOldBrick", "x": 30.0, "z": -105.0, "kind": "lane_brick", "side": 1, "yaw": -1.50, "garden": "equipment"},
    {"name": "LastGreenCottage", "x": -33.0, "z": -130.0, "kind": "green", "side": -1, "yaw": 1.63, "garden": "garden"},
    {"name": "NorthernWhiteResidence", "x": 32.0, "z": -160.0, "kind": "white", "side": 1, "yaw": -1.53, "garden": "stacked-wood"}
]

# MP-04 candidate building footprints, not finished legal parcels.
const BUILD_PLOTS := [
    {"id":"N01","at":Vector2(71.0,-151.0),"road":Vector2(57.026,-151.608),"start":Vector2(58.375,-151.549),"half":Vector2(4.5,5.5)},
    {"id":"N02","at":Vector2(72.0,-173.0),"road":Vector2(57.983,-173.609),"start":Vector2(59.332,-173.551),"half":Vector2(4.5,5.5)},
    {"id":"N03","at":Vector2(42.0,-179.0),"road":Vector2(53.858,-183.941),"start":Vector2(52.612,-183.422),"half":Vector2(4.5,5.5)},
    {"id":"N04","at":Vector2(-65.0,-200.0),"road":Vector2(-66.742,-183.447),"start":Vector2(-66.606,-184.739),"half":Vector2(4.5,5.5)},
    {"id":"N05","at":Vector2(-45.0,-169.0),"road":Vector2(-52.853,-182.088),"start":Vector2(-52.184,-180.973),"half":Vector2(4.5,5.5)},
    {"id":"N06","at":Vector2(28.0,-105.0),"road":Vector2(-0.738,-103.373),"start":Vector2(2.007,-103.529),"half":Vector2(4.5,5.5)},
    {"id":"N07","at":Vector2(-31.0,-130.0),"road":Vector2(-2.365,-131.652),"start":Vector2(-5.11,-131.494),"half":Vector2(4.5,5.5)},
    {"id":"N08","at":Vector2(32.0,-158.0),"road":Vector2(33.807,-132.701),"start":Vector2(33.704,-134.147),"half":Vector2(4.5,5.5)},
    {"id":"C01","at":Vector2(-61.0,-40.0),"road":Vector2(-59.6,-51.762),"start":Vector2(-59.771,-50.322),"half":Vector2(4.0,5.0)},
    {"id":"C02","at":Vector2(-31.0,92.0),"road":Vector2(-0.293,94.556),"start":Vector2(-3.034,94.328),"half":Vector2(4.0,5.0)},
    {"id":"C03","at":Vector2(29.0,66.0),"road":Vector2(2.067,65.071),"start":Vector2(4.815,65.166),"half":Vector2(4.0,5.0)},
    {"id":"C04","at":Vector2(-28.0,40.0),"road":Vector2(2.894,41.065),"start":Vector2(0.146,40.971),"half":Vector2(4.0,5.0)},
    {"id":"C05","at":Vector2(32.0,9.0),"road":Vector2(31.513,27.487),"start":Vector2(31.552,26.038),"half":Vector2(4.0,5.0)},
    {"id":"C06","at":Vector2(-26.0,-16.0),"road":Vector2(3.19,-16.912),"start":Vector2(0.442,-16.826),"half":Vector2(4.0,5.0)},
    {"id":"C07","at":Vector2(29.0,-47.0),"road":Vector2(2.276,-46.165),"start":Vector2(5.025,-46.251),"half":Vector2(4.0,5.0)},
    {"id":"C08","at":Vector2(-30.0,-73.0),"road":Vector2(0.882,-74.748),"start":Vector2(-1.863,-74.593),"half":Vector2(4.0,5.0)},
    {"id":"S01","at":Vector2(-48.0,174.0),"road":Vector2(-49.013,193.932),"start":Vector2(-48.939,192.458),"half":Vector2(4.5,5.5)},
    {"id":"S02","at":Vector2(-66.0,180.0),"road":Vector2(-66.663,193.034),"start":Vector2(-66.588,191.561),"half":Vector2(4.5,5.5)},
    {"id":"S03","at":Vector2(63.0,186.0),"road":Vector2(76.082,175.098),"start":Vector2(75.006,175.995),"half":Vector2(4.5,5.5)},
    {"id":"S04","at":Vector2(-31.0,141.0),"road":Vector2(-7.0,141.0),"start":Vector2(-9.75,141.0),"half":Vector2(4.5,5.5)},
    {"id":"S05","at":Vector2(32.0,122.0),"road":Vector2(59.525,124.752),"start":Vector2(58.057,124.606),"half":Vector2(4.5,5.5)},
    {"id":"W01","at":Vector2(-76.0,-105.0),"road":Vector2(-89.168,-106.317),"start":Vector2(-87.701,-106.17),"half":Vector2(5.0,6.0)},
    {"id":"W02","at":Vector2(-76.0,15.0),"road":Vector2(-91.682,15.581),"start":Vector2(-90.208,15.526),"half":Vector2(5.0,6.0)},
    {"id":"W03","at":Vector2(-77.0,-16.0),"road":Vector2(-93.613,-14.769),"start":Vector2(-92.142,-14.878),"half":Vector2(5.0,6.0)},
    {"id":"W04","at":Vector2(-76.0,-78.0),"road":Vector2(-93.117,-81.17),"start":Vector2(-91.666,-80.901),"half":Vector2(5.0,6.0)},
    {"id":"E01","at":Vector2(119.0,20.0),"road":Vector2(115.033,34.876),"start":Vector2(115.355,33.668),"half":Vector2(4.5,5.5)},
    {"id":"E02","at":Vector2(136.0,60.0),"road":Vector2(137.0,45.0),"start":Vector2(136.917,46.247),"half":Vector2(4.5,5.5)},
    {"id":"E03","at":Vector2(114.0,126.0),"road":Vector2(124.0,116.0),"start":Vector2(123.045,116.955),"half":Vector2(4.5,5.5)},
    {"id":"E04","at":Vector2(136.0,145.0),"road":Vector2(137.0,129.0),"start":Vector2(136.916,130.347),"half":Vector2(4.5,5.5)},
    {"id":"E05","at":Vector2(112.0,73.0),"road":Vector2(94.5,66.0),"start":Vector2(95.87,66.548),"half":Vector2(4.5,5.5)}
]

# AF04 road-to-front grades. The longitudinal section is (starting
# elevation, slope). The cross-section blends the measured lane slope
# into the plot's hillside, with a quadratic correction for its curvature.
# S04 starts three metres from the spine to retain the main road shoulder.
const ACCESS_GRADES := {
    "S03": {"start":0.0,"line":Vector2(3.125,-0.098),"cross":Vector3(0.188,0.075,0.004)},
    "S04": {"start":3.0,"line":Vector2(2.305,-0.104),"cross":Vector3(0.060,-0.010,-0.001)},
    "E02": {"start":0.0,"line":Vector2(5.015,0.105),"cross":Vector3(-0.254,-0.230,-0.005)},
    "E03": {"start":0.0,"line":Vector2(12.070,0.105),"cross":Vector3(0.160,0.112,-0.002)}
}
# Only older non-surveyed homes use a stamped grade. Keep the hot terrain
# sampling loops and foliage clearance tests independent of the floor count.
const VillageGrade = preload("res://scripts/terrain/village_grade.gd")
var _pad_sites: Array[Dictionary] = []
var _approaches: Array[Array] = []
var _graded_plots: Array[Dictionary] = []

func _access_height(at: Vector2, ground: float) -> float:
    for plot in _graded_plots:
        var offset: Vector2 = at-plot.road
        if offset.length_squared()>28.0*28.0:
            continue
        var grade: Dictionary = ACCESS_GRADES[plot.id]
        var axis: Vector2 = plot_front(plot)-plot.road
        var length := axis.length()
        var along := axis.dot(offset)/length
        var across := axis.cross(offset)/length
        var start: float = grade.start
        if start>0.0 and along<=start:
            continue
        var nearest := clampf(along,start,length)
        var distance := Vector2(along-nearest,across).length()
        if distance>=7.5:
            continue
        # Include the triangles under both edges of the 2.3 m strip, then
        # feather back to the unaltered terrain within the same grid.
        var blend := 1.0-_smooth(3.25,7.5,distance)
        # Stop short of the far bank of the lane and the centre of the lot.
        blend *= _smooth(-4.0,-2.0,along)*(1.0-_smooth(length+2.5,length+5.0,along))
        var line: Vector2 = grade.line
        var crossfall: Vector3 = grade.cross
        var slope := lerpf(crossfall.x,crossfall.y,(nearest-start)/(length-start))
        var target := line.x+line.y*(clampf(along,-2.5,length+2.5)-start)
        target += across*(slope+across*crossfall.z)
        return ground+clampf(target-ground,-0.78,0.78)*blend
    return ground

# Each occupied reservation is identified by plot_id. Names identify the
# corresponding scene nodes. Neither ordering nor the side of the spine
# determines which stake is replaced.
static func plot_by_id(id: String) -> Dictionary:
    for plot in BUILD_PLOTS:
        if plot.id==id:
            return plot
    return {}

static func plot_occupied(id: String,sites: Array=HOMES) -> bool:
    for site in sites:
        if site.get("plot_id","")==id:
            return true
    return false

static func houses_match(houses: Node,sites: Array=HOMES) -> bool:
    if houses==null or houses.get_child_count()!=sites.size():
        return false
    var ids := {}
    var names := {}
    for site in sites:
        var id := str(site.get("plot_id",""))
        var label := str(site.get("name",""))
        if ids.has(id) or plot_by_id(id).is_empty() or names.has(label) or label.is_empty():
            return false
        ids[id] = true
        names[label] = true
    for child in houses.get_children():
        if not child is Node3D or not names.has(str(child.name)):
            return false
    return true

static func plot_layout_matches(houses: Node,stakes: Node,sites: Array=HOMES) -> bool:
    if not houses_match(houses,sites) or stakes==null or stakes.get_child_count()+sites.size()!=BUILD_PLOTS.size():
        return false
    for plot in BUILD_PLOTS:
        if stakes.has_node(plot.id)==plot_occupied(plot.id,sites):
            return false
    return true

func plot_front(site: Dictionary) -> Vector2:
    var at: Vector2 = site["at"]
    var road: Vector2 = site["road"]
    var half: Vector2 = site["half"]
    return at+(road-at).normalized()*half.y

func plot_access_path(site: Dictionary) -> Array[Vector2]:
    return [site["start"],plot_front(site)]

func plot_access_reserved(at: Vector2,margin: float=0.0) -> bool:
    for site in BUILD_PLOTS:
        var center: Vector2 = site["at"]
        if absf(at.x-center.x)>36.0+margin or absf(at.y-center.y)>36.0+margin:
            continue
        if not plot_occupied(site.id) and distance_to_line(at,plot_access_path(site))<1.15+margin:
            return true
    return false

func plot_reserved(at: Vector2,margin: float=0.0) -> bool:
    for site in BUILD_PLOTS:
        var center: Vector2 = site["at"]
        if absf(at.x-center.x)>12.0+margin or absf(at.y-center.y)>12.0+margin:
            continue
        var road: Vector2 = site["road"]
        var forward := (road-center).normalized()
        var across := Vector2(-forward.y,forward.x)
        var half: Vector2 = site["half"]
        var delta := at-center
        if absf(delta.dot(forward))<=half.y+margin and absf(delta.dot(across))<=half.x+margin:
            return true
    return plot_access_reserved(at,margin) or residential_approach_reserved(at,margin)

func village_sidewalk_path() -> Array[Vector2]:
    var path: Array[Vector2] = [Vector2(main_road_x(-185.0),-185.0)]
    for point in MAIN_ROAD:
        if point.y> -185.0 and point.y<195.0:
            path.append(point)
    path.append(Vector2(main_road_x(195.0),195.0))
    return path

const MAIN_ROAD = [
    # Uninterrupted country road keeps going beyond the village; avoid a
    # dead-end texture edge in the 650m camera view.
    Vector2(-3.0, -730.0), Vector2(-5.0, -570.0),
    Vector2(-4.0, -390.0), Vector2(-2.0, -206.0),
    Vector2(-4.0, -160.0), Vector2(-1.0, -108.0),
    Vector2(2.0, -55.0), Vector2(4.0, 9.0), Vector2(2.0, 67.0),
    # South Road skirts the low side of the shoulder before turning back uphill.
    Vector2(-0.58, 98.0), Vector2(-0.5, 104.0), Vector2(-0.15, 109.0),
    Vector2(0.4, 114.0), Vector2(0.25, 118.0), Vector2(-0.85, 122.0),
    Vector2(-2.55, 126.0), Vector2(-4.3, 130.0), Vector2(-5.9, 134.0),
    Vector2(-7.0, 139.0), Vector2(-7.0, 144.0), Vector2(-6.1, 149.0),
    Vector2(-4.4, 154.0), Vector2(-2.9, 160.0), Vector2(-2.53164557, 164.0),
    Vector2(-2.0, 206.0),
    Vector2(1.0, 380.0), Vector2(-1.0, 570.0), Vector2(3.0, 730.0)
]
const SOUTH_TRACK_JOIN := Vector2(-2.10126582,198.0)
const NORTH_TRACK_JOIN := Vector2(-2.04347826,-205.0)
const WEST_CART_TRACK = [
    SOUTH_TRACK_JOIN, Vector2(-28.0, 195.0), Vector2(-87.0, 192.0),
    Vector2(-96.0, 128.0), Vector2(-98.0, 99.0), Vector2(-96.0, 76.0), Vector2(-94.0, 59.0), Vector2(-91.0, 34.0), Vector2(-92.0, 7.0), Vector2(-94.0, -20.0),
    Vector2(-97.0, -46.0), Vector2(-95.0, -71.0), Vector2(-90.0, -98.0), Vector2(-87.0, -128.0), Vector2(-91.0, -157.0), Vector2(-89.0, -188.0)
]
const EAST_FARM_LANE = [
    SOUTH_TRACK_JOIN, Vector2(26.0, 194.0), Vector2(28.0, 182.0),
    Vector2(33.0, 170.0), Vector2(42.0, 158.0), Vector2(50.0, 147.0),
    HILL_LANE_JUNCTION, Vector2(59.0, 130.0), Vector2(59.8, 122.0),
    Vector2(61.6, 114.0), Vector2(67.0, 103.0), Vector2(76.0, 92.0),
    Vector2(86.6, 81.0), Vector2(94.5, 66.0), Vector2(99.0, 47.0), Vector2(96.0, -32.0),
    Vector2(94.0, -111.0), Vector2(92.0, -195.0)
]
const HILL_YARD_WALK = [
    Vector2(22.5,122.625), Vector2(22.5,126.2), Vector2(23.1,128.2), Vector2(24.7,129.8),
    Vector2(35.8,129.8), Vector2(37.2,127.4), Vector2(40.8,122.8), HILL_REAR_GATE
]
const HILL_REAR_WALK = [HILL_REAR_GATE, HILL_LANE_JUNCTION]
const HILL_KITCHEN_GARDEN := Vector2(40.6,130.0)

var noise: FastNoiseLite
var _outer_axes: Dictionary = {}
var _bank_trail_cache: Array[Vector2] = []


func _init() -> void:
    noise = FastNoiseLite.new()
    noise.seed = 233742
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 0.010
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 3
    noise.fractal_gain = 0.45
    for i in HOMES.size():
        var site := HOMES[i]
        if not site.has("floor_y"):
            _pad_sites.append(site)
        _approaches.append(site_approach_path(site,i))
    for plot in BUILD_PLOTS:
        if ACCESS_GRADES.has(plot.id):
            _graded_plots.append(plot)


func _smooth(a: float, b: float, value: float) -> float:
    var f := clampf((value - a) / maxf(0.01, b - a), 0.0, 1.0)
    return f * f * (3.0 - 2.0 * f)


func _base(x: float, z: float) -> float:
    var slope := 0.0045 * z + 0.003 * x
    var undulation := 0.65 * sin(x * 0.022 + 0.6) * sin(z * 0.015 - 0.4)
    var low_country := 0.45 * noise.get_noise_2d(x, z)
    var raised_west := 1.8 * exp(-0.00050 * ((x + 138.0) * (x + 138.0) + (z - 95.0) * (z - 95.0)))
    var raised_east := 1.3 * exp(-0.00062 * ((x - 142.0) * (x - 142.0) + (z + 90.0) * (z + 90.0)))
    return slope + undulation + low_country + raised_west + raised_east


func main_road_x(z: float) -> float:
    return _route_x(MAIN_ROAD,z,true)


func east_lane_x(z: float) -> float:
    return _route_x(EAST_FARM_LANE,z,false)


func _route_x(path: Array,z: float,ascending: bool) -> float:
    var lo := 0
    var hi := path.size()-1
    while hi-lo>1:
        var mid := (lo+hi)>>1
        var point: Vector2 = path[mid]
        if (point.y<=z)==ascending:
            lo = mid
        else:
            hi = mid
    var a: Vector2 = path[lo]
    var b: Vector2 = path[hi]
    return lerpf(a.x,b.x,clampf(inverse_lerp(a.y,b.y,z),0.0,1.0))


func south_bus_stop() -> Vector2:
    return Vector2(main_road_x(SOUTH_STOP_Z)+SOUTH_STOP_OFFSET,SOUTH_STOP_Z)


func _hillside_rise(x: float,z: float) -> float:
    if x <= -18.0 or x >= 167.0 or z <= 80.0 or z >= 188.0:
        return 0.0
    # The toe curls west at the southern end. A gentler band between the
    # two rises is where the yard is cut into a bench; the meadow continues up.
    var across := x-(1.5+0.78*(122.0-z))
    var lower_bank := 5.4*_smooth(0.0,40.0,across)
    var upper_meadow := 6.8*_smooth(40.0,97.0,across)
    var apron := 1.10*_smooth(-18.0,5.0,x)*_smooth(92.0,115.0,z)
    var south_limit := lerpf(172.0,188.0,_smooth(23.0,83.0,x))
    var along := _smooth(80.0,111.0,z)*(1.0-_smooth(134.0,south_limit,z))
    return (lower_bank+upper_meadow+apron)*along*(1.0-_smooth(109.0,167.0,x))


func western_rise(x: float,z: float) -> float:
    # An elongated, smoothly feathered landform rather than a separate mesh.
    # Its compact footprint leaves the western track and house pads untouched.
    var delta := (Vector2(x,z)-WESTERN_RISE_CENTER)/WESTERN_RISE_EXTENT
    if absf(delta.x)>=1.0 or absf(delta.y)>=1.0:
        return 0.0
    var radius := delta.length()
    return WESTERN_RISE_HEIGHT*(1.0-_smooth(0.0,1.0,radius))


func _yard_grade(x: float,z: float) -> float:
    # Pitch the working yard toward the low side, away from the uphill bank.
    return float(LEGACY_HOMES[BLUE_SILL]["pad_y"])+0.018*(x-30.0)-0.008*(z-122.0)


func _hill_lane_grade(x: float,z: float) -> float:
    # Two long climbs meet at a short shelf behind the yard. Cut/fill blends
    # into the hill on either side, so the track can climb more gently than the field.
    var from_north := _ease_lane_rise(z-76.0)*0.16
    var from_south := _ease_lane_rise(193.0-z)*0.143
    return _base(x,z)+minf(minf(from_north,from_south),8.1)


func _ease_lane_rise(run: float) -> float:
    # The first six metres of each climb have a gradual transition at the foot.
    var transition := clampf(run,0.0,6.0)
    return maxf(0.0,run-6.0)+transition*transition/12.0


func _grade_hillside(x: float,z: float,ground: float,_road_x: float,_road_grade: float) -> float:
    var base := ground
    # Retain natural hillside and existing public lane grade, not the old house bench.
    var track_offset := INF
    var track_y := ground
    if x>21.0 and x<108.0 and z>75.0 and z<194.0:
        var track_x := east_lane_x(z)
        track_offset = absf(x-track_x)
        var track := (1.0-_smooth(2.65,9.5,track_offset))*_smooth(76.0,82.0,z)*(1.0-_smooth(188.0,194.0,z))
        if track>0.0:
            track_y = _hill_lane_grade(track_x,z)-minf(track_offset,2.3)*0.018
            base = lerpf(base,track_y,track)
    if absf(z-SOUTH_STOP_Z)<5.5:
        var stop := south_bus_stop()
        var bench := (1.0-_smooth(1.6,5.0,absf(x-stop.x)))*(1.0-_smooth(2.3,5.5,absf(z-stop.y)))
        if bench>0.0:
            base = lerpf(base,_base(stop.x,stop.y)+0.40,bench)
    return base


func _site_footprint(site: Dictionary) -> Vector2:
    # Half extents of the actual existing house foundations (or the two
    # Crossroads modular floor plans), including a small earth apron.
    match str(site["kind"]):
        "dawn_kitchen":
            return Vector2(3.75, 4.325)
        "white":
            return Vector2(4.65, 5.15)
        "green":
            return Vector2(6.15, 3.65)
        "ochre":
            return Vector2(4.15, 4.15)
        "blue_sill":
            return Vector2(6.0, 4.0)
        "lane_brick":
            return Vector2(4.0, 6.0)
    return Vector2(6.0, 6.0)


func site_floor_height(site: Dictionary) -> float:
    if site.has("floor_y"):
        return float(site.floor_y)
    # Terrain sits slightly below the prefab's floor/foundation datum.
    # The house itself is placed 4 cm above this pad in crossroads_village.
    if site.has("pad_y"):
        return float(site["pad_y"])
    return _base(float(site["x"]), float(site["z"])) - 0.045


func house_pad_weight(site: Dictionary, x: float, z: float) -> float:
    if site.has("floor_y"):
        return 0.0 # A surveyed plinth fits the ground without modifying the height map.
    var dx := x - float(site["x"])
    var dz := z - float(site["z"])
    var yaw := float(site["yaw"])
    # Inverse of Node3D's yaw: local X / local Z aligned with the real walls.
    var local_x := cos(yaw) * dx - sin(yaw) * dz
    var local_z := sin(yaw) * dx + cos(yaw) * dz
    var extents := _site_footprint(site)
    var outside := maxf(absf(local_x) - extents.x, absf(local_z) - extents.y)
    # Keep the footprint + 1.2 m of surrounding soil level, then feather
    # naturally out over 9 m; no radial mounds beneath wall corners.
    return 1.0 - _smooth(1.2, 10.0, maxf(0.0, outside))


# Height is evaluated on the existing physical 2 m terrain grid.
func local_ridge_relief(x: float,z: float) -> float:
    if absf(x)<112.0 or absf(x)>=180.0 or absf(z)>=210.0:
        return 0.0
    var relief := 0.0
    for i in range(LOCAL_RIDGES.size()):
        var ridge: Vector4 = LOCAL_RIDGES[i]
        var u := (x-ridge.x)/ridge.z
        var v := (z-ridge.y)/ridge.w
        var r := u*u+v*v
        if r<1.0:
            relief += float(LOCAL_RIDGE_HEIGHTS[i])*(1.0-r)*(1.0-r)
    return relief*_smooth(112.0,126.0,absf(x))*(1.0-_smooth(168.0,180.0,absf(x)))*(1.0-_smooth(196.0,210.0,absf(z)))

func creek_x(z: float) -> float:
    return creek_center_x(z)

# Pure shared geometry: editor tool callers must not depend on a static
# RefCounted profile instance being initialized by the game runtime.
static func creek_center_x(z: float) -> float:
    return -130.0+5.0*sin(z*0.032)+3.0*sin(z*0.061)

func creek_water_y(z: float) -> float:
    # Falls northward; shallow drainage rather than a flat decorative pond.
    return -0.65+0.0045*z

func creek_strength(z: float) -> float:
    return 1.0 if absf(z)<=CREEK_REACH_END else 0.0

# Keep the existing crossing and its immediate approaches at the original
# grade. Outside this reach, the channel gains irregular natural banks.
func creek_basin_weight(z: float) -> float:
    return _smooth(8.0,28.0,absf(z-CREEK_BRIDGE_Z))

# Short shallows separated by deeper runs. Preserve bridge reach and
# maintain a submerged center even on the coarse physical triangle grid.
func creek_riffle_weight(z: float) -> float:
    var pulse := pow(0.5+0.5*cos(z*0.105+0.75*sin(z*0.031)),4.0)
    return pulse*creek_basin_weight(z)*creek_strength(z)

func creek_bank_width(z: float,side: float) -> float:
    var natural := 6.0+0.85*sin(z*0.041+0.7)+0.65*side*cos(z*0.032)
    return lerpf(6.0,natural,creek_basin_weight(z))

func creek_flood_width(z: float,side: float) -> float:
    # Broad alluvial pockets alternate along the banks. Keep a minimum
    # transition beyond the bank and stay short of the western cart track.
    var natural := 13.5+2.7*sin(z*0.021+side*1.1)+1.4*side*cos(z*0.035)
    return lerpf(9.0,maxf(creek_bank_width(z,side)+4.0,natural),creek_basin_weight(z))

func creek_excludes_planting(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.y)>CREEK_REACH_END or at.x>=-110.0 or at.x<=-164.0:
        return false
    var offset := at.x-creek_x(at.y)
    var side := -1.0 if offset<0.0 else 1.0
    return absf(offset)<maxf(5.8,creek_bank_width(at.y,side)+0.4)+margin

# Continuous east-bank route with an exact connection to the existing
# bridge approach at (-117,-23). No new collision surface or second bridge.
func creek_bank_trail() -> Array[Vector2]:
    if _bank_trail_cache.is_empty():
        for z in range(-int(CREEK_BANK_TRAIL_END),301,5):
            if z>=-25 and z<=-20:
                if z==-25:
                    _bank_trail_cache.append(Vector2(-117.0,-23.0))
                continue
            var station := float(z)
            # Divert the trail onto the dry east approach rather than
            # intersecting the elevated farm ramp at ground level.
            var at := Vector2(creek_x(station)+12.0+0.7*sin(station*0.047),station)
            # Keep the northern endpoint on the lower bank instead of the
            # steep cross-slope immediately east of it.
            at.x -= 2.5*(1.0-_smooth(-295.0,-275.0,station))
            var junction := Vector2(creek_x(FARM_CROSSING_Z)+15.5,FARM_CROSSING_Z)
            var influence := 1.0-_smooth(5.0,18.0,absf(station-FARM_CROSSING_Z))
            at.x = lerpf(at.x,junction.x,influence)
            if z==80:
                at = junction
            _bank_trail_cache.append(at)
    return _bank_trail_cache

func creek_bank_trail_reserved(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.y)>CREEK_BANK_TRAIL_END+margin+1.0 or at.x<-145.0-margin or at.x>-100.0+margin:
        return false
    # Stations are ordered, so only nearby segments need distance checks.
    var path := creek_bank_trail()
    var index := clampi(floori((at.y+CREEK_BANK_TRAIL_END)/5.0),0,path.size()-2)
    for i in range(maxi(0,index-4),mini(path.size()-1,index+4)):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i+1]
        var segment := b-a
        var along := clampf((at-a).dot(segment)/maxf(segment.length_squared(),0.001),0.0,1.0)
        if at.distance_to(a+segment*along)<0.85+margin:
            return true
    return false

func creek_clearing_weight(at: Vector2,margin: float=0.0) -> float:
    if at.x<-135.0-margin or at.x>-90.0+margin:
        return 0.0
    var result := 0.0
    for spec in CREEK_CLEARINGS:
        if absf(at.y-spec.x)>spec.w+margin:
            continue
        var center := Vector2(creek_x(spec.x)+spec.y,spec.x)
        var radii := Vector2(spec.z+margin,spec.w+margin)
        var radius := ((at-center)/radii).length()
        result = maxf(result,1.0-_smooth(0.65,1.0,radius))
    return result

# A dry bank path is graded with a limited feathered adjustment. Keep
# both existing crossing approaches unchanged. This is a design profile,
# not a claim of a measured accessible grade.
func creek_trail_grade(at: Vector2,ground: float) -> float:
    if absf(at.y)>CREEK_BANK_TRAIL_END+12.0 or at.x<-145.0 or at.x>-100.0:
        return ground
    var crossing_guard := _smooth(10.0,22.0,absf(at.y-CREEK_BRIDGE_Z))*_smooth(7.0,15.0,absf(at.y-FARM_CROSSING_Z))
    if crossing_guard<=0.0 or not creek_bank_trail_reserved(at,1.5):
        return ground
    # Use a continuous feather rather than discrete mask steps. The same
    # short segment search as the reservation avoids a full route scan.
    var path := creek_bank_trail()
    var index := clampi(floori((at.y+CREEK_BANK_TRAIL_END)/5.0),0,path.size()-2)
    var nearest := INF
    for i in range(maxi(0,index-4),mini(path.size()-1,index+4)):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i+1]
        var segment := b-a
        var along := clampf((at-a).dot(segment)/maxf(segment.length_squared(),0.001),0.0,1.0)
        nearest = minf(nearest,at.distance_to(a+segment*along))
    var core := 1.0-_smooth(0.7,2.35,nearest)
    var end_fade := 1.0-_smooth(CREEK_BANK_TRAIL_END-5.0,CREEK_BANK_TRAIL_END+12.0,absf(at.y))
    var target := creek_water_y(at.y)+0.94+0.08*sin(at.y*0.024)
    # The downstream outer field is lower than the channel. The former
    # 0.4 m cap left the end of the authored bank path underwater.
    var lift := lerpf(0.40,1.50,_smooth(245.0,270.0,at.y))
    return ground+clampf(target-ground,-0.40,lift)*core*crossing_guard*end_fade

# Only classify the active, connected channel corridor. This is a sound
# material hint, not a water physics volume or permission to swim.
func creek_surface_kind(at: Vector2) -> String:
    if absf(at.y)>CREEK_REACH_FULL or at.x<=-164.0 or at.x>=-110.0:
        return ""
    var offset := at.x-creek_x(at.y)
    var side := -1.0 if offset<0.0 else 1.0
    if absf(offset)>creek_bank_width(at.y,side)+1.1:
        return ""
    var depth := creek_water_y(at.y)-surface_height_at(at.x,at.y)
    if depth>=0.025 and depth<=0.25:
        return "shallow_water"
    if depth>=-0.22:
        return "wet_soil"
    return ""

func creek_walk(at: Vector2,margin: float=0.0) -> bool:
    if farm_crossing_reserved(at,margin):
        return true
    if creek_bank_trail_reserved(at,margin):
        return true
    if at.x>-90.0+margin or at.x<-160.0-margin or absf(at.y-CREEK_BRIDGE_Z)>20.0+margin:
        return false
    return distance_to_line(at,CREEK_TRAIL)<0.85+margin or distance_to_line(at,CREEK_OVERLOOK)<0.85+margin or creek_bridge(at,margin)

func creek_bridge(at: Vector2,margin: float=0.0) -> bool:
    return absf(at.y-CREEK_BRIDGE_Z)<0.83+margin and absf(at.x-creek_x(CREEK_BRIDGE_Z))<CREEK_BRIDGE_HALF_SPAN+margin

# The farm connection terminates on the existing west cart track, not
# at an invented new road or a relocated farm entrance.
func farm_crossing_path() -> Array[Vector2]:
    var z := FARM_CROSSING_Z
    var center := creek_x(z)
    return [Vector2(center-20.0,z),Vector2(center-FARM_CROSSING_HALF_RAMP,z),
        Vector2(center+FARM_CROSSING_HALF_RAMP,z),Vector2(_route_x(WEST_CART_TRACK,z,false),z)]

func farm_crossing_reserved(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.y-FARM_CROSSING_Z)>FARM_CROSSING_HALF_WIDTH+margin or at.x<-164.0-margin or at.x>-86.0+margin:
        return false
    var path := farm_crossing_path()
    return at.x>=path[0].x-margin and at.x<=path[-1].x+margin

func farm_crossing_deck(at: Vector2,margin: float=0.0) -> bool:
    return absf(at.y-FARM_CROSSING_Z)<=FARM_CROSSING_HALF_WIDTH+margin and absf(at.x-creek_x(FARM_CROSSING_Z))<=FARM_CROSSING_HALF_RAMP+margin

# Keep the river bed, ordinary water level and existing bridge unchanged.
# Shape only the dry approach shoulders. No extra terrain collision mesh.
func farm_crossing_grade(x: float,z: float,ground: float) -> float:
    var along := absf(z-FARM_CROSSING_Z)
    if along>=4.5:
        return ground
    var d := absf(x-creek_x(FARM_CROSSING_Z))
    if d<=FARM_CROSSING_HALF_DECK or d>=19.0:
        return ground
    var mask := _smooth(FARM_CROSSING_HALF_DECK,9.0,d)*(1.0-_smooth(13.0,19.0,d))*(1.0-_smooth(FARM_CROSSING_HALF_WIDTH,4.5,along))
    var target := creek_water_y(FARM_CROSSING_Z)+0.80
    return ground+clampf(target-ground,-0.45,0.45)*mask

# Sample the same physical ground triangles as the renderer. The deck
# clears ordinary water and the entire central span across the road width.
func farm_crossing_deck_y() -> float:
    var z := FARM_CROSSING_Z
    var center := creek_x(z)
    var height := creek_water_y(z)+1.00
    for i in range(61):
        var dx := lerpf(-FARM_CROSSING_HALF_DECK,FARM_CROSSING_HALF_DECK,float(i)/60.0)
        for j in range(5):
            var dz := lerpf(-FARM_CROSSING_HALF_WIDTH,FARM_CROSSING_HALF_WIDTH,float(j)/4.0)
            height = maxf(height,surface_height_at(center+dx,z+dz)+0.12)
    return height

func farm_crossing_surface_y(at: Vector2,deck_y: float) -> float:
    var dx := at.x-creek_x(FARM_CROSSING_Z)
    var distance := absf(dx)
    if distance<=FARM_CROSSING_HALF_DECK:
        return deck_y
    var end_x := creek_x(FARM_CROSSING_Z)+signf(dx)*FARM_CROSSING_HALF_RAMP
    var end_y := surface_height_at(end_x,at.y)+0.04
    var blend := clampf(inverse_lerp(FARM_CROSSING_HALF_DECK,FARM_CROSSING_HALF_RAMP,distance),0.0,1.0)
    # Retain surface clearance on the approach without changing the bed.
    return maxf(lerpf(deck_y,end_y,blend),surface_height_at(at.x,at.y)+0.04)

# Original grade retained around bridge approaches. Outside the crossing,
# cut asymmetric pools, shallows, banks and broad floodplain terraces into
# the same physical heightfield. The distant stream extension is MP-02.
func _creek_grade(x: float,z: float,ground: float) -> float:
    if x>=-110.0 or x<=-164.0 or absf(z)>CREEK_REACH_END:
        return ground
    var offset := x-creek_x(z)
    var d := absf(offset)
    var side := -1.0 if offset<0.0 else 1.0
    var water := creek_water_y(z)
    var strength := creek_strength(z)
    var original := ground
    if x>-150.0 and d<9.0:
        var bank := lerpf(water-0.75,water+0.58,_smooth(2.8,6.0,d))
        original = lerpf(ground,bank,(1.0-_smooth(6.0,9.0,d))*strength)
    var natural_weight := creek_basin_weight(z)
    if natural_weight<=0.0:
        return original
    var bank_width := creek_bank_width(z,side)
    var flood_width := creek_flood_width(z,side)
    if d>=flood_width:
        return original
    # Slow pools occupy the bend's outside; submerged gravel shelves
    # build on the inside. Maintain a broad bed on the 2 m triangle grid.
    var bend := side*sin(z*0.032)
    var bed_width := 2.85+0.15*cos(z*0.047)
    var pool := 0.18*(0.5+0.5*sin(z*0.067-0.9))
    var bar := 0.16*_smooth(0.0,0.75,bend)*_smooth(0.8,2.5,d)
    var bed := water-0.76-pool+bar+0.12*creek_riffle_weight(z)
    var bank_top := water+0.64+0.16*(0.5+0.5*cos(z*0.052+side))
    var natural := lerpf(bed,bank_top,_smooth(bed_width,bank_width,d))
    if d>bank_width:
        # Low, irregular flood terrace. Cut into high ground; no blanket
        # fill outside the immediate stream bank, and preserve old grades
        # beyond the reach. A soft inner lip holds the ordinary channel.
        var terrace := water+0.84+0.28*sin(z*0.029+side*1.4)
        # A connected dry bank lip prevents isolated shallow depressions
        # from reading as a second channel. Limit fill to the terrace.
        var flood := clampf(ground,water+0.22,terrace)
        var lip := lerpf(bank_top,flood,_smooth(bank_width,bank_width+2.4,d))
        natural = lerpf(lip,ground,_smooth(bank_width+2.4,flood_width,d))
    var edge := (1.0-_smooth(-114.0,-110.0,x))*_smooth(-164.0,-160.0,x)
    var revised := lerpf(ground,natural,strength*edge)
    return lerpf(original,revised,natural_weight)

# Outer fields inherit the central rim height. Remove the old channel
# imprint as the outer coordinates diverge, then grade at the real
# meander position. At the exact seam return the original rim unchanged.
func creek_outer_grade(x: float,z: float,ground: float) -> float:
    if absf(z)<=DEPTH*0.5 or x<=-235.0 or x>=-30.0:
        return ground
    var rim_z := signf(z)*DEPTH*0.5
    var raw := _base(x,rim_z)+_hillside_rise(x,rim_z)+western_rise(x,rim_z)+local_ridge_relief(x,rim_z)+valley_formation(x,rim_z)
    var carved := creek_trail_grade(Vector2(x,rim_z),_creek_grade(x,rim_z,raw))
    var seam := _smooth(DEPTH*0.5,DEPTH*0.5+8.0,absf(z))
    var uncarved := ground-(carved-raw)
    # Shape one continuous hillside before cutting the shallow stream.
    # A fixed valley axis keeps the bends from scalloping the slopes.
    var across := absf(x+130.0)
    var floor_y := creek_water_y(z)+0.80
    var hillside := lerpf(floor_y,uncarved,_smooth(18.0,96.0,across))
    var local := creek_trail_grade(Vector2(x,z),_creek_grade(x,z,hillside))
    return lerpf(ground,local,seam)

# MP-01.1: continuous enclosing valley slopes from the approved V3 art.
# This is a shared analytic landform across core and outer field seams,
# not separate circular mesh hills. The west foot stops outside the creek;
# the east slope starts outside the existing farm lane and occupied yards.
# Curving ridge spine, broad saddles and shallow tributary folds.
func valley_crest_x(z: float,west: bool) -> float:
    var crest := (247.0 if west else 232.0)+18.0*sin(z*0.0073+(0.8 if west else -0.55))+9.0*sin(z*0.017)
    return -crest if west else crest

func valley_formation(x: float,z: float) -> float:
    if absf(z)>=560.0 or absf(x)>=435.0:
        return 0.0
    var fade := 1.0-_smooth(440.0,560.0,absf(z))
    var west := x<0.0
    var across := absf(x)
    var foot := (151.0 if west else 111.0)+8.0*(0.5+0.5*sin(z*0.014+(1.2 if west else -0.65)))
    if across<=foot:
        return 0.0
    var crest := absf(valley_crest_x(z,west))
    var rise := (7.8 if west else 12.0)*(0.82+0.18*cos(z*0.008+(0.5 if west else -0.7)))
    var north_lobe := exp(-pow((z+285.0)/155.0,2.0))
    var south_lobe := exp(-pow((z-305.0)/175.0,2.0))
    rise += (2.0 if west else 4.0)*north_lobe+(1.5 if west else 5.0)*south_lobe
    var u := clampf((across-foot)/maxf(crest-foot,1.0),0.0,1.0)
    var climb := _smooth(0.0,1.0,u)
    # Continuously falling outer flank instead of a flat ridge shelf.
    var outer := 1.0-_smooth(crest,435.0,across)
    var fold_axis := z+0.65*(across-crest)+9.0*sin(across*0.037)
    var hollow := pow(0.5+0.5*cos(fold_axis*0.038+(0.8 if west else -0.4)),5.0)
    var hollow_weight := 0.13*_smooth(0.12,0.40,u)*(1.0-_smooth(0.72,1.0,u))
    var crest_texture := 0.95+0.05*cos(z*0.022+across*0.028)
    return rise*climb*outer*fade*crest_texture*(1.0-hollow*hollow_weight)

# Rear garden terraces fit inside the actual homestead fence schedule.
# Keep the rotated foundation apron, front approach and rear opening
# untouched. The 2 m mesh requires a multi-cell feather, not a cliff.
func residential_terrace_weight(site_index: int,x: float,z: float) -> float:
    var site: Dictionary = LEGACY_HOMES[site_index]
    var dx := x-float(site["x"])
    var dz := z-float(site["z"])
    var side := float(site["side"])
    var rear_distance := dx*side
    if rear_distance<5.0 or rear_distance>18.0 or absf(dz)>13.0:
        return 0.0
    var yaw := float(site["yaw"])
    var local_x := cos(yaw)*dx-sin(yaw)*dz
    var local_z := sin(yaw)*dx+cos(yaw)*dz
    var extents := _site_footprint(site)
    var outside := maxf(absf(local_x)-extents.x,absf(local_z)-extents.y)
    # Fully exclude the pad and two metres beyond its normal apron.
    var apron := _smooth(3.2,5.8,outside)
    var rear_gate: Vector2 = site.get("rear_gate",Vector2(float(site["x"])+side*(18.0+float(site_index%4)*0.8),float(site["z"])+2.8))
    var rear_limit := (rear_gate.x-float(site["x"]))*side
    var half := float(site.get("yard_half",12.5+float(site_index%4)*0.55))
    # The original rear opening and the approach across the garden are
    # left at their old elevations. A working garden sits beside that path.
    var passage := _smooth(3.5,6.0,absf(z-rear_gate.y))
    var fence := (1.0-_smooth(rear_limit-5.0,rear_limit-1.2,rear_distance))*(1.0-_smooth(half-5.0,half-1.2,absf(dz)))
    var garden := 1.0-_smooth(3.5,7.0,absf(dz+5.5))
    return apron*passage*fence*garden

# Short, irregular wall runs beside the working garden, never a complete
# enclosure. Their visible/physical heights are derived from the mesh.
func terrace_wall_path(index: int) -> PackedVector2Array:
    var site: Dictionary = LEGACY_HOMES[index]
    var x := float(site["x"])
    var z := float(site["z"])
    var side := float(site["side"])
    var points := PackedVector2Array()
    var length := garden_character(index).x
    for i in range(7):
        var u := float(i)/6.0
        var rear := garden_character(index).y+0.28*sin(u*PI+float(index)*0.7)
        points.append(Vector2(x+side*rear,z-9.5+length*u))
    return points

func terrace_wall_reserved(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.x)<42.0-margin or absf(at.x)>51.0+margin:
        return false
    for spec in RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = HOMES[index]
        if absf(at.y-(float(site["z"])-7.0))>5.0+margin:
            continue
        var path := terrace_wall_path(index)
        for i in range(path.size()-1):
            var a := path[i]
            var axis := path[i+1]-a
            var u := clampf((at-a).dot(axis)/axis.length_squared(),0.0,1.0)
            if at.distance_to(a+axis*u)<0.38+margin:
                return true
    return false

# A narrow working-yard walk from the original rear opening to the
# garden's open end. Keep the gate, trees, wall and building positions.
func terrace_access_path(index: int) -> Array[Vector2]:
    var site: Dictionary = LEGACY_HOMES[index]
    var x := float(site["x"])
    var z := float(site["z"])
    var side := float(site["side"])
    var rear_gate: Vector2 = site.get("rear_gate",Vector2(x+side*(18.0+float(index%4)*0.8),z+2.8))
    return [rear_gate,Vector2(rear_gate.x-side*1.7,z+2.1),Vector2(x+side*15.5,z+0.3),Vector2(x+side*13.0,z-2.5)]

func terrace_access_reserved(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.x)<40.0-margin or absf(at.x)>55.0+margin:
        return false
    for spec in RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = HOMES[index]
        if absf(at.y-float(site["z"]))>4.0+margin:
            continue
        if distance_to_line(at,terrace_access_path(index))<maxf(0.58,garden_character(index).z+0.06)+margin:
            return true
    return false

# Short infiltration reaches inside existing garden grade masks.
func garden_swale_path(index: int) -> Array[Vector2]:
    var site: Dictionary = LEGACY_HOMES[index]
    var x := float(site["x"])
    var z := float(site["z"])
    var side := float(site["side"])
    var reach := 3.0+0.35*float(index%3)
    return [Vector2(x+side*13.65,z-9.0),Vector2(x+side*14.0,z-9.0+reach*0.48),Vector2(x+side*13.85,z-9.0+reach)]

func garden_swale_reserved(at: Vector2,margin: float=0.0) -> bool:
    if absf(at.x)<41.0-margin or absf(at.x)>49.0+margin:
        return false
    for spec in RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = HOMES[index]
        if absf(at.y-(float(site["z"])-7.0))>3.5+margin:
            continue
        if distance_to_line(at,garden_swale_path(index))<0.34+margin:
            return true
    return false

func residential_terrace_grade(x: float,z: float,ground: float) -> float:
    # Broad-phase keeps the extra calculations away from roads,
    # civic buildings, creek and outer countryside.
    if absf(x)<36.0 or absf(x)>53.0 or absf(z)>176.0:
        return ground
    var graded := ground
    for spec in RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = HOMES[index]
        if absf(z-float(site["z"]))>13.0 or (x-float(site["x"]))*float(site["side"])<5.0:
            continue
        var weight := residential_terrace_weight(index,x,z)
        if weight<=0.0:
            continue
        var rear := (x-float(site["x"]))*float(site["side"])
        # Slight pitch toward the lower side of the garden; never make
        # broad perfectly flat platforms or alter the original floor datum.
        # Drain away from the dwelling into a gently depressed garden
        # margin. The bounded blend prevents a cut at the foundation.
        var target := site_floor_height(site)+float(spec[1])-float(spec[2])*(rear-11.0)+float(spec[3])*(z-float(site["z"])+5.5)
        var swale := garden_character(index).w*(1.0-_smooth(0.35,1.8,absf(rear-14.0)))
        target -= swale
        var delta := clampf(target-graded,-0.85,0.65)
        graded += delta*weight
    return graded

# Preserve broad valley grades. Smooth only local roughness inside the
# candidate parcels, with a 4 m feather and a maximum 0.16 m cut/fill.
# No grade alteration at gates, headlands, routes or parcel boundaries.
func farm_grade_weight(at: Vector2) -> float:
    for parcel in [CROP_FIELD,PASTURE,ORCHARD]:
        if not parcel.has_point(at):
            continue
        var edge := minf(minf(at.x-parcel.position.x,parcel.end.x-at.x),minf(at.y-parcel.position.y,parcel.end.y-at.y))
        if edge<=3.0 or farm_access_reserved(at,2.0):
            return 0.0
        return _smooth(3.0,7.0,edge)
    return 0.0

func height_at(x: float, z: float, include_residential_terraces: bool=true,include_agriculture: bool=true) -> float:
    var base := _height_before_agriculture(x,z,include_residential_terraces)
    if not include_agriculture:
        return base
    var weight := farm_grade_weight(Vector2(x,z))
    var drain := crop_drain_weight(Vector2(x,z))*0.10
    if weight<=0.0:
        return base-drain
    var average := (_height_before_agriculture(x-4.0,z,include_residential_terraces)+_height_before_agriculture(x+4.0,z,include_residential_terraces)+_height_before_agriculture(x,z-4.0,include_residential_terraces)+_height_before_agriculture(x,z+4.0,include_residential_terraces))*0.25
    return base+clampf(clampf(average-base,-0.16,0.16)*weight-drain,-0.16,0.16)

func _height_before_agriculture(x: float, z: float, include_residential_terraces: bool) -> float:
    var base := _base(x,z)+_hillside_rise(x,z)+western_rise(x,z)+local_ridge_relief(x,z)+valley_formation(x,z)
    base = _creek_grade(x,z,base)
    base = creek_trail_grade(Vector2(x,z),base)
    base = farm_crossing_grade(x,z,base)
    # Preserve a graded crown and shoulders on the main road. The asphalt
    # uses this same physical height profile, not a raised fake collision.
    var road_x := main_road_x(z)
    var road_grade := _base(road_x, z) + 0.040
    var offset := x-road_x
    var road_blend := _smooth(3.6,11.0,absf(offset))
    if z>93.0 and z<170.0:
        var transition := _smooth(93.0,110.0,z)*(1.0-_smooth(160.0,170.0,z))
        road_grade += 1.85*_smooth(93.0,123.0,z)*(1.0-_smooth(130.0,166.0,z))
        road_blend = lerpf(road_blend,_smooth(5.65,12.25,absf(offset)),transition)
        # Crown falls toward both verges, with the wider swale on the west.
        road_grade -= minf(absf(offset),5.65)*0.018*transition
    base = lerpf(road_grade,base,road_blend)
    base += road_civil_delta(Vector2(x,z),road_x)
    base += frontage_grade_delta(Vector2(x,z),base,road_grade,road_x)
    if z>75.0 and z<192.0 and x>-17.0 and x<108.0:
        # A shallow cut outside the west walk connects to the lower ground
        # south of the bend. The existing lined runoff follows this grade.
        var swale := (1.0-_smooth(0.5,3.0,absf(offset+7.1)))*_smooth(117.0,135.0,z)*(1.0-_smooth(154.0,169.0,z))
        base = _grade_hillside(x,z,base,road_x,road_grade)-0.25*swale
    for site in _pad_sites:
        # Most terrain samples are far from every building. A 24 m world
        # broad-phase covers the largest rotated footprint + 10 m feather;
        # skip expensive per-site rotation math outside that safe boundary.
        if absf(x - float(site["x"])) > 24.0 or absf(z - float(site["z"])) > 24.0:
            continue
        var influence := house_pad_weight(site, x, z)
        if influence > 0.0:
            base = lerpf(base, site_floor_height(site), influence)
    if include_residential_terraces:
        base = residential_terrace_grade(x,z,base)
    base = s05_bench_grade(x,z,base)
    var station_weight := police_station_grade_weight(x,z)
    if station_weight>0.0:
        base = lerpf(base,police_station_pad_height(),station_weight)
    base = base+junction_grade_delta(Vector2(x,z),base,road_grade)+district_lane_grade_delta(Vector2(x,z))
    if z>30.0:
        base = _access_height(Vector2(x,z),base)
    return base-VillageGrade.cut(x,z)

func s05_bench_grade(x: float,z: float,ground: float) -> float:
    var dx := x-S05_BENCH_CENTER.x
    var dz := z-S05_BENCH_CENTER.y
    if absf(dx)>=13.5 or absf(dz)>=13.5:
        return ground
    var weight := (1.0-_smooth(5.5,13.5,absf(dx)))*(1.0-_smooth(4.5,13.5,absf(dz)))
    # Subtle fall toward the low side; no house, wall, or new collision mesh.
    var target := S05_BENCH_HEIGHT+0.025*dx-0.01*dz
    return ground+clampf(target-ground,-0.25,0.25)*weight

func background_relief(x: float,z: float) -> float:
    # Only the outer countryside receives additional relief. Smooth
    # blending keeps both shared mesh borders and distant road grades.
    var outside := maxf(maxf(absf(x)-WIDTH*0.5,0.0),maxf(absf(z)-DEPTH*0.5,0.0))
    if outside<=0.0:
        return 0.0
    var distance_to_road := absf(x-main_road_x(z))
    # Let the background terrain rise gradually away from the road corridor.
    # The wider feather prevents a cut-looking silhouette from the valley.
    var mask := _smooth(0.0,92.0,outside)*_smooth(22.0,135.0,distance_to_road)
    if mask<=0.0:
        return 0.0
    var rise := 0.0
    for hill in BACKGROUND_HILLS:
        var shape: Vector4 = hill[0]
        var delta := Vector2(x-shape.x,z-shape.y).rotated(-float(hill[2]))
        var v := delta.y/(shape.w*1.045)
        # Broad lower shoulders and gently curving spurs, rather than
        # identical elliptical mounds. The center and main ridge are kept.
        var shoulder := 1.0+0.09*clampf(v,-1.0,1.0)
        var u := delta.x/(shape.z*1.07*shoulder)-0.13*v*v*signf(v)
        var radius_squared := u*u+v*v
        if radius_squared>=1.0:
            continue
        # Squared compact falloff yields a continuous slope at the edge.
        var falloff := 1.0-radius_squared
        rise += float(hill[1])*falloff*falloff
    # Low-frequency asymmetric contours break the perfect ellipse without
    # adding jagged noise to the coarse physical mesh.
    var contour := 1.0+0.10*noise.get_noise_2d(x*1.6,z*1.6)
    # Shallow drainage folds running down the hillsides, at scales the
    # existing 13–15 m outer mesh can actually resolve.
    var folds := noise.get_noise_2d(x*3.1+314.0,z*2.4-178.0)
    var drainage := 1.0-0.085*pow(1.0-absf(folds),2.0)*_smooth(8.0,32.0,rise)
    # Slightly lower, broader highlands work better without the tree cover.
    # Keep the original ridge centers, hill order and deterministic noise.
    return rise*0.82*mask*contour*drainage


# Asymmetric valley shoulders with continuous fade at seams and road.
func masterplan_relief(x: float,z: float) -> float:
    var outside := maxf(maxf(absf(x)-WIDTH*0.5,0.0),maxf(absf(z)-DEPTH*0.5,0.0))
    if outside<=0.0 or absf(x)>415.0 or absf(z)>540.0:
        return 0.0
    var mask := _smooth(0.0,38.0,outside)*_smooth(32.0,95.0,absf(x-main_road_x(z)))
    mask *= (1.0-_smooth(350.0,415.0,absf(x)))*(1.0-_smooth(470.0,540.0,absf(z)))
    if mask<=0.0:
        return 0.0
    var relief := 0.0
    for spur in MASTERPLAN_SPURS:
        var shape: Vector4 = spur[0]
        var delta := Vector2(x-shape.x,z-shape.y).rotated(-float(spur[2]))
        var along := delta.y/shape.w
        var across := delta.x/shape.z-0.14*along*along*signf(along)
        var r2 := across*across+along*along
        if r2<1.0:
            relief += float(spur[1])*(1.0-r2)*(1.0-r2)
    var folds := noise.get_noise_2d(x*2.1+217.0,z*1.8-143.0)
    return relief*mask*(0.91+0.16*folds)

func outer_height_at(x: float, z: float) -> float:
    # Distant open farmland connects exactly to the walkable village rim,
    # without a cliff or black void. Physical outer-country mesh uses this
    # same function; the main 2m settlement heightfield is unchanged.
    var rim_x := clampf(x, -WIDTH * 0.5, WIDTH * 0.5)
    var rim_z := clampf(z, -DEPTH * 0.5, DEPTH * 0.5)
    var outside := maxf(
        maxf(absf(x) - WIDTH * 0.5, 0.0),
        maxf(absf(z) - DEPTH * 0.5, 0.0)
    )
    var fade := _smooth(0.0, 140.0, outside)
    var country_roll := 3.1 * sin(x * 0.009 + 0.6) * sin(z * 0.011 - 0.3)
    var farmland_rise := 4.5 * noise.get_noise_2d(x * 0.7, z * 0.7)
    # Very distant low ridges, not dramatic mountains. They lift the sky
    # silhouette behind the agricultural windbreaks. All additions fade in
    # outside the original village and preserve the four mesh joins.
    var west_rise := 4.8 * exp(-0.000015 * ((x + 525.0) * (x + 525.0) + (z + 130.0) * (z + 130.0)))
    var east_rise := 5.3 * exp(-0.000014 * ((x - 545.0) * (x - 545.0) + (z - 180.0) * (z - 180.0)))
    var northern_rise := 3.3 * exp(-0.000014 * ((x + 220.0) * (x + 220.0) + (z + 640.0) * (z + 640.0)))
    # height_at(rim) already includes the shared valley component. Replace
    # that contribution with the actual outer-coordinate value, otherwise
    # rim relief would incorrectly extend as a flat shelf across the world.
    var shared_valley := valley_formation(x,z)-valley_formation(rim_x,rim_z)
    var ground := height_at(rim_x, rim_z) + fade * (country_roll + farmland_rise + west_rise + east_rise + northern_rise) + background_relief(x,z) + masterplan_relief(x,z)+shared_valley
    return creek_outer_grade(x,z,ground)


# Water construction samples each triangle many times. Only retain
# heights for that build, never across terrain changes.
var water_height_cache: Dictionary = {}
var cache_water_vertices := false

func _sample_vertex(x: float,z: float,outer: bool) -> float:
    if not cache_water_vertices:
        return outer_height_at(x,z) if outer else height_at(x,z)
    var key := Vector2(x,z)
    if not water_height_cache.has(key):
        water_height_cache[key] = outer_height_at(x,z) if outer else height_at(x,z)
    return water_height_cache[key]

func surface_height_at(x: float, z: float) -> float:
    if absf(x) > WIDTH * 0.5 or absf(z) > DEPTH * 0.5:
        return outer_surface_height_at(x, z)
    # The same two triangle halves used by CrossroadsGround.
    var dx := WIDTH / float(COLUMNS)
    var dz := DEPTH / float(ROWS)
    var gx := clampf((x + WIDTH * 0.5) / dx, 0.0, float(COLUMNS) - 0.000001)
    var gz := clampf((z + DEPTH * 0.5) / dz, 0.0, float(ROWS) - 0.000001)
    var ix := int(floor(gx))
    var iz := int(floor(gz))
    var tx := gx - float(ix)
    var tz := gz - float(iz)
    var x0 := -WIDTH * 0.5 + float(ix) * dx
    var z0 := -DEPTH * 0.5 + float(iz) * dz
    var h00 := _sample_vertex(x0, z0,false)
    var h10 := _sample_vertex(x0 + dx, z0,false)
    var h01 := _sample_vertex(x0, z0 + dz,false)
    var h11 := _sample_vertex(x0 + dx, z0 + dz,false)
    if tx + tz <= 1.0:
        return h00 + (h10 - h00) * tx + (h01 - h00) * tz
    return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)


func distance_to_line(point: Vector2, route: Array) -> float:
    var closest := INF
    for i in range(route.size() - 1):
        var a: Vector2 = route[i]
        var b: Vector2 = route[i + 1]
        var v := b - a
        var t := clampf((point - a).dot(v) / maxf(v.length_squared(), 0.01), 0, 1)
        closest = minf(closest, point.distance_squared_to(a + v * t))
    return sqrt(closest)


# MP-03.1: additive district access. Keep both legacy back tracks
# until actual traversal and mission acceptance justify removing links.
const DISTRICT_LANES := [
    {"id":"WestResidentialLane","z":-50.0,"side":-1.0,"width":3.2},
    {"id":"NorthHamletLane","z":-132.0,"side":1.0,"width":3.2},
    {"id":"CentreEastLane","z":27.0,"side":1.0,"width":3.2},
    {"id":"EastHillsideSpur","z":27.0,"side":1.0,"width":2.8},
    {"id":"WestFarmHeadland","z":-177.0,"side":-1.0,"width":3.0},
    {"id":"HamletBackStreet","z":-134.0,"side":1.0,"width":3.0,"reach":56.0},
    {"id":"NorthWestCottageLane","z":-184.0,"side":-1.0,"width":2.9},
    {"id":"SouthEntranceBranch","z":158.0,"side":1.0,"width":3.1,"reach":32.0},
    {"id":"SoutheastOrchardLane","z":92.0,"side":1.0,"width":3.0,"reach":48.0}
]

const DISTRICT_WALKS := [
    {"id":"WestLaneCreekLink","width":1.4},
    {"id":"HamletFootLink","width":1.3}
]

func district_lane_path(index: int) -> Array[Vector2]:
    var spec: Dictionary = DISTRICT_LANES[index]
    var z: float = spec["z"]
    var start := Vector2(main_road_x(z),z)
    match index:
        0:
            return [start,Vector2(-12.0,z),Vector2(-27.0,-49.5),Vector2(-49.0,-50.5),Vector2(-70.0,-53.0),Vector2(_route_x(WEST_CART_TRACK,-55.0,false),-55.0)]
        1:
            return [start,Vector2(13.0,z),Vector2(31.0,-132.5),Vector2(52.0,-134.0),Vector2(74.0,-136.0),Vector2(east_lane_x(-138.0),-138.0)]
        2:
            return [start,Vector2(13.0,z),Vector2(32.0,27.5),Vector2(56.0,29.0),Vector2(78.0,30.0),Vector2(east_lane_x(31.0),31.0)]
        3:
            return [Vector2(east_lane_x(31.0),31.0),Vector2(108.0,33.0),Vector2(123.0,37.0),Vector2(137.0,45.0)]
        4:
            return [Vector2(_route_x(WEST_CART_TRACK,-177.0,false),-177.0),Vector2(-99.0,-177.5),Vector2(-108.0,-180.0)]
        5:
            return [Vector2(52.0,-134.0),Vector2(57.0,-151.0),Vector2(58.0,-174.0),Vector2(53.0,-186.0)]
        6:
            return [Vector2(_route_x(WEST_CART_TRACK,-184.0,false),-184.0),Vector2(-72.0,-184.0),Vector2(-53.0,-182.0),Vector2(-43.0,-188.0)]
        7:
            return [Vector2(east_lane_x(158.0),158.0),Vector2(57.0,160.0),Vector2(71.0,169.0),Vector2(81.0,181.0)]
        _:
            return [Vector2(east_lane_x(92.0),92.0),Vector2(97.0,97.0),Vector2(117.0,109.0),Vector2(137.0,129.0)]

func district_walk_path(index: int) -> Array[Vector2]:
    if index==0:
        # Link to the exact existing bank-trail station, not the water.
        var end := Vector2(creek_x(-55.0)+12.0+0.7*sin(-55.0*0.047),-55.0)
        return [district_lane_path(0)[-1],Vector2(-105.0,-56.5),Vector2(-113.0,-55.5),end]
    return [district_lane_path(5)[-1],Vector2(69.0,-189.0),Vector2(80.0,-188.5),Vector2(east_lane_x(-188.0),-188.0)]

func district_walk_reserved(at: Vector2,margin: float=0.0) -> bool:
    if not ((at.x>=-132.0-margin and at.x<=-90.0+margin and absf(at.y+55.0)<5.0+margin) or (at.x>=49.0-margin and at.x<=98.0+margin and absf(at.y+188.0)<5.0+margin)):
        return false
    for i in range(DISTRICT_WALKS.size()):
        if distance_to_line(at,district_walk_path(i))<float(DISTRICT_WALKS[i]["width"])*0.5+margin:
            return true
    return false

# Half-width profile shared by mesh, material routing and survey.
# Local flares broaden junctions; two terminal pockets provide extra
# maneuvering space without implying a verified vehicle turning radius.
func district_lane_half_width(index: int,at: Vector2) -> float:
    var spec: Dictionary = DISTRICT_LANES[index]
    var path := district_lane_path(index)
    var width := float(spec["width"])*0.5
    var start := 0.85*(1.0-_smooth(1.5,9.0,at.distance_to(path[0])))
    var end := 0.0
    if index<3:
        end = 0.85*(1.0-_smooth(1.5,9.0,at.distance_to(path[-1])))
    else:
        var distance := at.distance_to(path[-1])
        # Broader near the end, taper at the terminal edge to avoid a
        # large flat rectangular pad and retain a narrow trail entrance.
        end = (2.1 if index==3 else 1.2)*_smooth(0.0,2.5,distance)*(1.0-_smooth(4.5,9.0,distance))
    return width+maxf(start,end)

func district_lane_reserved(at: Vector2,margin: float=0.0) -> bool:
    if at.x<-115.0-margin or at.x>146.0+margin:
        return false
    for i in range(DISTRICT_LANES.size()):
        var spec: Dictionary = DISTRICT_LANES[i]
        if absf(at.y-float(spec["z"]))>float(spec.get("reach",23.0))+4.0+margin:
            continue
        var path := district_lane_path(i)
        for j in range(path.size()-1):
            var a: Vector2 = path[j]
            var b: Vector2 = path[j+1]
            var ab := b-a
            var along := (at-a).dot(ab)/maxf(ab.length_squared(),0.001)
            # Do not reserve a fictitious rounded cap beyond terminal
            # mesh endpoints; permit a clearance margin for vegetation.
            if (j==0 and along< -margin/maxf(ab.length(),0.001)) or (j==path.size()-2 and along>1.0+margin/maxf(ab.length(),0.001)):
                continue
            var nearest := a+ab*clampf(along,0.0,1.0)
            if at.distance_to(nearest)<district_lane_half_width(i,nearest)+margin:
                return true
    return false

func district_lane_mouth_weight(at: Vector2) -> float:
    var dx := at.x-main_road_x(at.y)
    if absf(dx)<2.7 or absf(dx)>12.0:
        return 0.0
    var result := 0.0
    for i in range(3):
        var spec: Dictionary = DISTRICT_LANES[i]
        if dx*float(spec["side"])<=0.0 or absf(at.y-float(spec["z"]))>5.0:
            continue
        var distance := distance_to_line(at,district_lane_path(i))
        var width := district_lane_half_width(i,Vector2(at.x,float(spec["z"])))
        result = maxf(result,1.0-_smooth(width,width+1.6,distance))
    return result*(1.0-_smooth(9.0,12.0,absf(dx)))

# Modest crossfall correction of base-profile irregularity. Exclude the
# existing road/track mouths, farm parcels and occupied plot envelopes.
# Final sustained grades are measured by the route survey, not assumed.
func district_lane_grade_delta(at: Vector2) -> float:
    if absf(at.x)<12.0 or not district_lane_reserved(at,2.0) or agriculture_reserved(at,2.0):
        return 0.0
    if distance_to_line(at,MAIN_ROAD)<12.0 or distance_to_line(at,WEST_CART_TRACK)<5.0 or distance_to_line(at,EAST_FARM_LANE)<5.0:
        return 0.0
    for site in _pad_sites:
        if absf(at.x-float(site["x"]))<24.0 and absf(at.y-float(site["z"]))<15.0:
            return 0.0
    var best := INF
    var nearest := at
    var width := 1.6
    for i in range(DISTRICT_LANES.size()):
        var spec: Dictionary = DISTRICT_LANES[i]
        if absf(at.y-float(spec["z"]))>float(spec.get("reach",23.0))+4.0:
            continue
        var path := district_lane_path(i)
        for j in range(path.size()-1):
            var a: Vector2 = path[j]
            var b: Vector2 = path[j+1]
            var ab := b-a
            var point := a+ab*clampf((at-a).dot(ab)/maxf(ab.length_squared(),0.001),0.0,1.0)
            var distance := at.distance_to(point)
            if distance<best:
                best = distance
                nearest = point
                width = district_lane_half_width(i,nearest)
    var mask := 1.0-_smooth(width,width+1.8,best)
    return clampf(_base(nearest.x,nearest.y)-_base(at.x,at.y),-0.18,0.18)*mask

func is_thoroughfare(x: float, z: float, margin: float = 0.0) -> bool:
    var at := Vector2(x, z)
    if creek_walk(at,margin) or district_lane_reserved(at,margin) or district_walk_reserved(at,margin):
        return true
    if distance_to_line(at, MAIN_ROAD) < MAIN_WIDTH * 0.5 + 2.6 + margin:
        return true
    if distance_to_line(at, WEST_CART_TRACK) < TRACK_WIDTH * 0.5 + 2.0 + margin:
        return true
    return on_blue_sill_walk(at,margin) or distance_to_line(at,EAST_FARM_LANE)<TRACK_WIDTH*0.5+2.0+margin


# MP-01.5.2: conservative physical cross-section pilot on the existing
# northern/central spine. No changes to route knots, south hill, safehouse,
# track mouths or the outer terrain seams. Heights feed the same terrain
# triangles used by the road, sidewalk and player collision.
func road_civil_weight(z: float) -> float:
    return _smooth(-190.0,-174.0,z)*(1.0-_smooth(58.0,75.0,z))

# Short, separated verge depressions in gaps between known entrances.
# Coordinates are provisional until the actual road cross-section survey
# and physical traversal are reviewed. No claim of hydraulic connectivity.
const ROAD_DRAIN_WEST: Array[Vector2] = [Vector2(-118.0,-94.0),Vector2(-56.0,-34.0),Vector2(0.0,25.0)]
const ROAD_DRAIN_EAST: Array[Vector2] = [Vector2(-145.0,-121.0)]

func road_civil_drain_weight(at: Vector2,road_x: float) -> float:
    var offset := at.x-road_x
    var d := absf(offset)
    if d<=5.7 or d>=11.0 or at.y<=-190.0 or at.y>=75.0:
        return 0.0
    var reach := 0.0
    # Use typed constants rather than a conditional array literal: Godot
    # evaluates the latter as an untyped Array during terrain rebuild.
    var reaches: Array[Vector2] = ROAD_DRAIN_WEST if offset<0.0 else ROAD_DRAIN_EAST
    for segment in reaches:
        reach = maxf(reach,_smooth(segment.x,segment.x+6.0,at.y)*(1.0-_smooth(segment.y-6.0,segment.y,at.y)))
    if reach<=0.0:
        return 0.0
    # Feather around all existing private approaches, on the affected side.
    for site in _pad_sites:
        if site.has("plot_id"):
            reach *= _smooth(1.5,4.0,at.distance_to(approach_start(site)))
        elif float(site["side"])*offset>0.0:
            reach *= _smooth(5.0,10.0,absf(at.y-door_approach(site).y))
    return reach*_smooth(5.7,7.5,d)*(1.0-_smooth(8.4,11.0,d))*road_civil_weight(at.y)*(1.0-maxf(frontage_crossing_weight(at),district_lane_mouth_weight(at)))

func road_civil_delta(at: Vector2,road_x: float) -> float:
    var d := absf(at.x-road_x)
    var weight := road_civil_weight(at.y)
    if weight<=0.0 or d>=11.0:
        return 0.0
    # Remove only small short-wavelength variations in the existing datum.
    var z := at.y
    var datum := _base(road_x,z)
    var average := (_base(main_road_x(z-8.0),z-8.0)+_base(main_road_x(z+8.0),z+8.0))*0.5
    var correction := clampf((average-datum)*0.5,-0.06,0.06)
    var longitudinal := correction*(1.0-_smooth(3.0,5.2,d))
    # A 50 mm center-to-edge crown at the nominal 2.9 m half-width,
    # then a further 35 mm drop through the shoulder. Keep the existing
    # sidewalk geometry on the shared terrain and feather into the verge.
    var crown := -0.05*minf(d/(MAIN_WIDTH*0.5),1.0)
    var shoulder := -0.035*_smooth(MAIN_WIDTH*0.5,4.13,d)
    var cross_section := (crown+shoulder)*(1.0-_smooth(5.2,10.5,d))
    var drainage := -0.14*road_civil_drain_weight(at,road_x)
    return clampf((longitudinal+cross_section)*weight+drainage,-0.22,0.22)

# Existing public frontage coordinates: Z, road side, paved half-width.
# Commercial values match crossroads_destinations.gd opening+0.28 m.
# Public footpaths match crossroads_everyday_world.gd. Farm entrances
# remain on their existing tracks and are outside this spine-only pass.
const CIVIC_GRAVEL_FRONTAGES := [Vector3(-83.0,1.0,0.915),Vector3(-20.0,1.0,1.94),Vector3(95.0,1.0,1.04)]
const PUBLIC_PAVED_FRONTAGES := [Vector3(42.0,1.0,0.825),Vector3(-163.0,-1.0,0.725)]

# A plot gate lies on the surveyed access, with space to turn toward
# an offset entrance. The span axis is perpendicular to the actual lane
# approach, which may face any direction in the village.
func yard_layout(site: Dictionary,index: int) -> Dictionary:
    var center := Vector2(site.x,site.z)
    if site.has("plot_id"):
        var plot := plot_by_id(site.plot_id)
        if plot.is_empty():
            return {}
        var forward: Vector2 = (plot.road-plot.at).normalized()
        var across := Vector2(-forward.y,forward.x)
        var street: Vector2 = plot.start
        var front := plot_front(plot)
        var gate := front.lerp(street,minf(0.55,3.0/front.distance_to(street)))
        var rear: Vector2 = plot.at+forward*float(site.get("rear_v",-plot.half.y-2.5))
        if site.has("gate_v"):
            gate = plot.at + forward * float(site.gate_v)
        var exit_at := rear - across * float(site.get("rear_u",0.0))
        return {"front":gate,"gate":gate,"rear":rear,"rear_gate":exit_at,
            "across":across,"half":float(site.get("yard_half",plot.half.x+1.5))}
    # Historical fixtures have independently measured gates and yard spans.
    var side := float(site.side)
    var front := Vector2(plot_front_x(site,index),center.y)
    var rear_gate: Vector2 = site.get("rear_gate",center+Vector2(side*(18.0+float(index%4)*0.8),2.8))
    return {"front":front,"gate":Vector2(front.x,door_approach(site).y),
        "rear":Vector2(rear_gate.x,center.y),"rear_gate":rear_gate,"across":Vector2.DOWN,
        "half":float(site.get("yard_half",12.5+float(index%4)*0.55))}

func site_approach_path(site: Dictionary,index: int) -> Array[Vector2]:
    var start := approach_start(site)
    var door := door_approach(site)
    if site.has("plot_id"):
        var yard := yard_layout(site,index)
        if yard.is_empty():
            return []
        if site.has("floor_y"):
            # Private stairs and level turns take over from the grit at the gate.
            return [start,yard.gate]
        return [start,yard.gate,door]
    if index==BLUE_SILL:
        return [start,door]
    return [start,start.lerp(door,0.55)+Vector2(0.0,0.35*sin(float(index))),door]

func residential_approach_path(index: int) -> Array[Vector2]:
    return _approaches[index]

func residential_approach_reserved(at: Vector2,margin: float=0.0) -> bool:
    for i in range(HOMES.size()):
        if absf(at.y-float(HOMES[i].z))>32.0+margin or absf(at.x-float(HOMES[i].x))>32.0+margin:
            continue
        var half_width := 0.5*float(HOMES[i].get("access_width",1.25))
        if distance_to_line(at,residential_approach_path(i))<half_width+margin:
            return true
    return false

func _frontage_strip_weight(at: Vector2,spec: Vector3,offset: float) -> float:
    if offset*spec.y<=0.0:
        return 0.0
    return 1.0-_smooth(spec.z,spec.z+1.45,absf(at.y-spec.x))

# One mask for walk/shoulder transitions, drainage exclusions and audio.
# Only the immediate road frontage is modified; it does not mark entire lots.
func frontage_crossing_weight(at: Vector2) -> float:
    if absf(at.x)>24.0 or at.y< -185.0 or at.y>170.0:
        return 0.0
    var offset := at.x-main_road_x(at.y)
    var d := absf(offset)
    if d<2.7 or d>12.0:
        return 0.0
    var result := 1.0 if plot_access_reserved(at) else 0.0
    for i in range(HOMES.size()):
        var distance := distance_to_line(at,residential_approach_path(i))
        if HOMES[i].has("floor_y"):
            # Keep the surveyed frontage and drainage cross-section at the road.
            if distance<0.5*float(HOMES[i].access_width):
                result = 1.0
        else:
            result = maxf(result,1.0-_smooth(0.625,2.075,distance))
    for spec in CIVIC_GRAVEL_FRONTAGES:
        result = maxf(result,_frontage_strip_weight(at,spec,offset))
    for spec in PUBLIC_PAVED_FRONTAGES:
        result = maxf(result,_frontage_strip_weight(at,spec,offset))
    return result*(1.0-_smooth(9.0,12.0,d))

func paved_frontage(at: Vector2) -> bool:
    var offset := at.x-main_road_x(at.y)
    if absf(offset)<2.7 or absf(offset)>9.0:
        return false
    for spec in PUBLIC_PAVED_FRONTAGES:
        if offset*spec.y>0.0 and absf(at.y-spec.x)<spec.z:
            return true
    return false

func gravel_frontage(at: Vector2) -> bool:
    var offset := at.x-main_road_x(at.y)
    if absf(offset)<2.7 or absf(offset)>9.0:
        return false
    for spec in CIVIC_GRAVEL_FRONTAGES:
        if offset*spec.y>0.0 and absf(at.y-spec.x)<spec.z:
            return true
    return residential_approach_reserved(at)

# Small physical cut/fill on the existing north/central shoulder only.
# Preserve the established southern hill, station, building pads and junctions.
func frontage_grade_delta(at: Vector2,original: float,road_grade: float,road_x: float) -> float:
    var weight := road_civil_weight(at.y)
    var d := absf(at.x-road_x)
    if weight<=0.0 or d<=3.6 or d>=8.5:
        return 0.0
    var crossing := maxf(frontage_crossing_weight(at),district_lane_mouth_weight(at))
    if crossing<=0.0:
        return 0.0
    var mask := weight*crossing*_smooth(3.6,4.6,d)*(1.0-_smooth(6.5,8.5,d))
    var target := road_grade-0.05-maxf(0.0,d-2.9)*0.025
    return clampf(target-original,-0.12,0.12)*mask

# Local flares and cut/fill at the four existing gravel mouths.
func junction_flare(at: Vector2) -> float:
    var distance := at.distance_to(SOUTH_TRACK_JOIN)
    return 0.70*(1.0-_smooth(2.0,11.0,distance))

func junction_crossing_weight(at: Vector2) -> float:
    if absf(at.y-SOUTH_TRACK_JOIN.y)>13.0 or absf(at.x-main_road_x(at.y))>14.0:
        return 0.0
    var d := minf(distance_to_line(at,WEST_CART_TRACK),distance_to_line(at,EAST_FARM_LANE))
    var half_width := TRACK_WIDTH*0.5+junction_flare(at)
    return 1.0-_smooth(half_width,half_width+1.6,d)

func junction_grade_delta(at: Vector2,original: float,road_grade: float) -> float:
    var crossing := junction_crossing_weight(at)
    if crossing<=0.0:
        return 0.0
    var offset := absf(at.x-main_road_x(at.y))
    var mask := crossing*_smooth(3.6,5.0,offset)*(1.0-_smooth(8.0,12.0,offset))
    var target := road_grade-maxf(0.0,offset-3.6)*0.018
    return clampf(target-original,-0.18,0.18)*mask

func on_blue_sill_walk(_at: Vector2,_margin: float=0.0) -> bool:
    return false # Legacy private yard walks retired in MP-04.

# Shared approach point for road meshes, plot gates and navigation tests.
func door_approach(site: Dictionary) -> Vector2:
    var x := float(site["x"])
    var z := float(site["z"])
    var yaw := float(site["yaw"])
    var depth: float = house_dimensions(str(site["kind"])).y
    var entry := float(site.get("entry_offset",-2.0 if site["kind"] == "lane_brick" else 0.0))
    return Vector2(x + sin(yaw) * (depth * 0.5 + 1.2) + cos(yaw) * entry,
        z + cos(yaw) * (depth * 0.5 + 1.2) - sin(yaw) * entry)

func approach_start(site: Dictionary) -> Vector2:
    if site.has("plot_id"):
        var plot := plot_by_id(site.plot_id)
        return plot.get("start",Vector2.INF)
    var door := door_approach(site)
    return Vector2(main_road_x(door.y) + float(site["side"]) * MAIN_WIDTH * 0.49, door.y)


func plot_front_x(site: Dictionary,index: int) -> float:
    if site.has("front_x"):
        return float(site["front_x"])
    return main_road_x(float(site["z"]))+float(site["side"])*(14.0+float(index%3)*0.6)

# Measured from the existing scene floors, not inferred from the old approach.
func house_dimensions(kind: String) -> Vector2:
    match kind:
        "dawn_kitchen": return Vector2(7.5,8.65)
        "sunday_bowls": return Vector2(8.5,9.6)
        "clamped_chair": return Vector2(7.5,8.6)
        "brick_dust": return Vector2(8.13,9.1)
        "af06_n01": return Vector2(7.88,9.28)
        "af06_n02": return Vector2(8.48,9.6)
        "af06_n03": return Vector2(8.45,9.55)
        "af06_n05": return Vector2(8.0,9.15)
        "af06_n06": return Vector2(8.44,9.6)
        "af06_n07": return Vector2(8.48,9.6)
        "af06_n08": return Vector2(8.24,9.35)
        "af06_c01": return Vector2(7.5,8.6)
        "af06_c02": return Vector2(7.5,8.65)
        "af06_c03": return Vector2(7.5,8.62)
        "af06_c04": return Vector2(7.5,8.65)
        "af06_c06": return Vector2(7.5,8.64)
        "af06_c08": return Vector2(7.5,8.65)
        "af06_s01": return Vector2(8.14,9.36)
        "af06_s02": return Vector2(8.4,9.5)
        "af06_s03": return Vector2(8.28,9.4)
        "af06_s05": return Vector2(8.42,9.53)
        "af06_w01": return Vector2(9.26,10.38)
        "af06_w02": return Vector2(8.38,9.65)
        "af06_w03": return Vector2(8.12,9.4)
        "af06_w04": return Vector2(9.4,10.4)
        "af06_e01": return Vector2(8.05,9.3)
        "af06_e02": return Vector2(7.5,9.44)
        "af06_e03": return Vector2(8.5,9.57)
        "af06_e04": return Vector2(7.39,9.11)
        "af06_e05": return Vector2(8.45,9.54)
        "white": return Vector2(9.0,10.0)
        "green": return Vector2(12.0,7.0)
        "ochre": return Vector2(8.0,8.0)
        "blue_sill": return Vector2(12.0,8.0)
        "lane_brick": return Vector2(8.0,12.0)
    return Vector2(8.0,8.0)

func _grid(a: float,b: float,segments: int) -> PackedFloat32Array:
    var values := PackedFloat32Array()
    for i in range(segments+1):
        values.append(lerpf(a,b,float(i)/float(segments)))
    return values

# Subdivide whole original intervals inside the proposed envelope; retain
# original knots and matching corner axes, avoiding short sliver cells.
func _promote_axis(original: PackedFloat32Array,inner_limit: float) -> PackedFloat32Array:
    var promoted := PackedFloat32Array()
    promoted.append(original[0])
    for i in range(original.size()-1):
        var a := original[i]
        var b := original[i+1]
        var n := 1
        if a<inner_limit and b> -inner_limit:
            n = maxi(1,ceili((b-a)/MASTERPLAN_GRID_MAX))
        for j in range(1,n+1):
            promoted.append(b if j==n else lerpf(a,b,float(j)/float(n)))
    return promoted

# Central-border coordinates are exactly the 2 m central mesh coordinates.
# Four outer fields share corner axes with promoted intervals.
func field_axes(label: String) -> Array:
    if _outer_axes.is_empty():
        var west := _promote_axis(_grid(-700.0,-180.0,40),MASTERPLAN_HALF_EXTENT.x)
        var core_x := _grid(-180.0,180.0,180)
        var east := _promote_axis(_grid(180.0,700.0,40),MASTERPLAN_HALF_EXTENT.x)
        var full_x := west.duplicate()
        full_x.append_array(core_x.slice(1))
        full_x.append_array(east.slice(1))
        var core_z := _grid(-210.0,210.0,210)
        _outer_axes = {
            "NorthernFields":[full_x,_promote_axis(_grid(-CREEK_REACH_END,-210.0,36),MASTERPLAN_HALF_EXTENT.y)],
            "SouthernFields":[full_x,_promote_axis(_grid(210.0,CREEK_REACH_END,36),MASTERPLAN_HALF_EXTENT.y)],
            "WesternFields":[west,core_z],
            "EasternFields":[east,core_z]
        }
    return _outer_axes[label]

func _grid_cell(axis: PackedFloat32Array, value: float) -> int:
    var lo := 0
    var hi := axis.size()-1
    while hi-lo > 1:
        var mid := lo + ((hi-lo) >> 1)
        if axis[mid] <= value:
            lo = mid
        else:
            hi = mid
    return lo

func outer_surface_height_at(x: float,z: float) -> float:
    var label := "WesternFields" if x < -180.0 else "EasternFields"
    if z < -210.0:
        label = "NorthernFields"
    elif z > 210.0:
        label = "SouthernFields"
    var axes := field_axes(label)
    var xs: PackedFloat32Array = axes[0]
    var zs: PackedFloat32Array = axes[1]
    var col := _grid_cell(xs,x)
    var row := _grid_cell(zs,z)
    var tx := clampf((x-xs[col])/(xs[col+1]-xs[col]),0.0,1.0)
    var tz := clampf((z-zs[row])/(zs[row+1]-zs[row]),0.0,1.0)
    var a := _sample_vertex(xs[col],zs[row],true)
    var b := _sample_vertex(xs[col+1],zs[row],true)
    var c := _sample_vertex(xs[col],zs[row+1],true)
    var d := _sample_vertex(xs[col+1],zs[row+1],true)
    if tx+tz <= 1.0:
        return a*(1.0-tx-tz)+b*tx+c*tz
    return d*(tx+tz-1.0)+b*(1.0-tz)+c*(1.0-tx)
