extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var directory := "user://masterplan_survey"
    var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
    if error!=OK:
        push_error("Cannot create survey directory")
        quit(1)
        return
    var file := FileAccess.open(directory+"/elevation_grid.csv",FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_line("x_m,z_m,physical_y_m")
    var minimum := INF
    var maximum := -INF
    var heights := PackedFloat32Array()
    const COLS := 151
    const ROWS := 201
    for z in range(-500,501,5):
        for x in range(-375,376,5):
            var y := land.surface_height_at(x,z)
            heights.append(y)
            minimum = minf(minimum,y)
            maximum = maxf(maximum,y)
            file.store_line("%d,%d,%.4f" % [x,z,y])
    file.close()
    if not _terrain_review(directory,heights,COLS,ROWS,minimum,maximum):
        quit(1)
        return
    var sections := FileAccess.open(directory+"/sections.csv",FileAccess.WRITE)
    if sections==null:
        quit(1)
        return
    sections.store_line("section,x_m,z_m,physical_y_m")
    for z in [-160,-20,48,122,181]:
        for x in range(-375,376,2):
            sections.store_line("west_east_%d,%d,%d,%.4f" % [z,x,z,land.surface_height_at(x,z)])
    for z in range(-500,501,2):
        var x := land.main_road_x(z)
        sections.store_line("main_road,%.4f,%d,%.4f" % [x,z,land.surface_height_at(x,z)])
    sections.close()
    var basin := FileAccess.open(directory+"/creek_basin_sections.csv",FileAccess.WRITE)
    if basin==null:
        quit(1)
        return
    basin.store_line("z_m,x_m,offset_m,physical_y_m,water_y_m,bank_width_m,flood_width_m")
    for z in range(-180,181,20):
        var center := land.creek_x(z)
        for offset in range(-20,21):
            var side := -1.0 if offset<0 else 1.0
            var x := center+offset
            basin.store_line("%d,%.4f,%d,%.4f,%.4f,%.4f,%.4f" % [z,x,offset,land.surface_height_at(x,z),land.creek_water_y(z),land.creek_bank_width(z,side),land.creek_flood_width(z,side)])
    basin.close()
    var gardens := FileAccess.open(directory+"/residential_terraces.csv",FileAccess.WRITE)
    if gardens==null:
        quit(1)
        return
    gardens.store_line("site,x_m,z_m,physical_y_m,analytic_before_y_m,analytic_after_y_m,analytic_delta_m,mask")
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = PROFILE.HOMES[index]
        for rear in range(0,23,2):
            for along in range(-12,13,2):
                var x := float(site["x"])+float(site["side"])*float(rear)
                var z := float(site["z"])+float(along)
                var before := land.height_at(x,z,false)
                var after := land.height_at(x,z)
                gardens.store_line("%s,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f" % [site["name"],x,z,land.surface_height_at(x,z),before,after,after-before,land.residential_terrace_weight(index,x,z)])
    gardens.close()
    if not _spatial_evidence(directory,land,minimum,maximum):
        quit(1)
        return
    print("MP00_SURVEY: min_y=",minimum," max_y=",maximum," output=",ProjectSettings.globalize_path(directory))
    quit(0)

# North-up physical height atlas, not a rendered scene or concept art.
func _terrain_review(directory: String,heights: PackedFloat32Array,cols: int,rows: int,minimum: float,maximum: float) -> bool:
    var map := Image.create(cols,rows,false,Image.FORMAT_RGB8)
    var relief := maxf(maximum-minimum,0.01)
    var light := Vector3(-0.55,0.82,-0.45).normalized()
    var land := PROFILE.new()
    for row in range(rows):
        for col in range(cols):
            var i := row*cols+col
            var y := heights[i]
            var l := heights[row*cols+maxi(0,col-1)]
            var r := heights[row*cols+mini(cols-1,col+1)]
            var n := heights[maxi(0,row-1)*cols+col]
            var south := heights[mini(rows-1,row+1)*cols+col]
            var normal := Vector3((l-r)/10.0,1.0,(n-south)/10.0).normalized()
            var shade := clampf(normal.dot(light),0.0,1.0)
            var normalized := clampf((y-minimum)/relief,0.0,1.0)
            var tint := Color(0.27,0.39,0.30).lerp(Color(0.66,0.61,0.44),normalized)
            tint = tint*lerpf(0.62,1.21,shade)
            if floori(y/5.0)!=floori(r/5.0) or floori(y/5.0)!=floori(south/5.0):
                tint = tint.lerp(Color(0.77,0.73,0.61),0.40)
            var x := -375.0+col*5.0
            var z := -500.0+row*5.0
            if absf(x-land.main_road_x(z))<=3.0:
                tint = Color(0.73,0.70,0.63)
            if absf(z)<PROFILE.CREEK_REACH_FULL and absf(x-land.creek_x(z))<=3.5:
                tint = Color(0.27,0.48,0.58)
            map.set_pixel(col,row,tint)
    map.resize(cols*4,rows*4,Image.INTERPOLATE_NEAREST)
    if map.save_png(directory+"/terrain_review.png")!=OK:
        push_error("Cannot write terrain review PNG")
        return false
    var meta := FileAccess.open(directory+"/terrain_review.txt",FileAccess.WRITE)
    if meta==null:
        return false
    meta.store_line("Physical-height samples, north up, 5 m spacing, 5 m contours.")
    meta.store_line("Local elevation range: %.3f to %.3f m; relief %.3f m." % [minimum,maximum,maximum-minimum])
    meta.store_line("Pale: main road center; blue: candidate creek center. Approximate overlays.")
    meta.store_line("Not a camera render or visual acceptance.")
    meta.close()
    return true

# Runtime-derived spatial evidence. Profile values are sampled from the
# same triangle formula as the terrain; collision is checked separately.
func _spatial_evidence(directory: String,land,minimum: float,maximum: float) -> bool:
    var routes := {
        "main_road": PROFILE.MAIN_ROAD, "west_track": PROFILE.WEST_CART_TRACK,
        "east_lane": PROFILE.EAST_FARM_LANE, "creek_trail": PROFILE.CREEK_TRAIL,
        "creek_overlook": PROFILE.CREEK_OVERLOOK, "hill_yard": PROFILE.HILL_YARD_WALK,
        "hill_rear": PROFILE.HILL_REAR_WALK, "farm_service": PROFILE.FARM_SERVICE_LINK,
        "farm_turnout": PROFILE.FARM_TURNOUT, "east_bank_trail": land.creek_bank_trail(),
        "farm_crossing": land.farm_crossing_path()
    }
    var lengths: Dictionary = {}
    for label in routes:
        var path: Array = routes[label]
        var distance := 0.0
        for i in range(1,path.size()):
            var a: Vector2 = path[i-1]
            var b: Vector2 = path[i]
            distance += a.distance_to(b)
        lengths[label] = distance
    var anchors: Array[Dictionary] = []
    for site in PROFILE.HOMES:
        var x: float = site["x"]
        var z: float = site["z"]
        anchors.append({"id":site["name"],"x_m":x,"z_m":z,"physical_y_m":land.surface_height_at(x,z),"floor_datum_m":land.site_floor_height(site)})
    var station := PROFILE.POLICE_STATION_CENTER
    anchors.append({"id":"PoliceStation","x_m":station.x,"z_m":station.y,"physical_y_m":land.surface_height_at(station.x,station.y),"floor_datum_m":land.police_station_pad_height()})
    var creek := FileAccess.open(directory+"/creek_longitudinal.csv",FileAccess.WRITE)
    if creek==null:
        return false
    creek.store_line("z_m,center_x_m,water_y_m,bed_y_m,center_depth_m,strength")
    var dry_samples := 0
    var min_depth := INF
    for z in range(-int(PROFILE.CREEK_REACH_FULL),int(PROFILE.CREEK_REACH_FULL)+1,2):
        var x: float = land.creek_x(z)
        var water: float = land.creek_water_y(z)
        var bed: float = land.surface_height_at(x,z)
        var depth := water-bed
        min_depth = minf(min_depth,depth)
        if depth<=0.0:
            dry_samples += 1
        creek.store_line("%d,%.4f,%.4f,%.4f,%.4f,%.4f" % [z,x,water,bed,depth,land.creek_strength(z)])
    creek.close()
    var terminal := FileAccess.open(directory+"/creek_terminals.csv",FileAccess.WRITE)
    if terminal==null:
        return false
    terminal.store_line("z_m,x_m,physical_y_m,water_y_m,depth_m,offset_m")
    for side in [-1.0,1.0]:
        for i in range(51):
            var z := float(side)*(320.0+float(i))
            var center: float = land.creek_x(z)
            var water: float = land.creek_water_y(z)
            for offset in [-6.0,-3.0,0.0,3.0,6.0]:
                var x := center+float(offset)
                var h: float = land.surface_height_at(x,z)
                terminal.store_line("%.3f,%.3f,%.4f,%.4f,%.4f,%.3f" % [z,x,h,water,water-h,float(offset)])
    terminal.close()
    var trail := FileAccess.open(directory+"/creek_bank_trail.csv",FileAccess.WRITE)
    if trail==null:
        return false
    trail.store_line("x_m,z_m,physical_y_m,water_y_m,clearance_m,step_grade_pct")
    var path: Array[Vector2] = land.creek_bank_trail()
    var previous := path[0]
    var previous_h: float = land.surface_height_at(previous.x,previous.y)
    for i in range(path.size()-1):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i+1]
        var steps := maxi(1,ceili(a.distance_to(b)))
        for j in range(1,steps+1):
            var at := a.lerp(b,float(j)/float(steps))
            var h: float = land.surface_height_at(at.x,at.y)
            var water: float = land.creek_water_y(at.y)
            var grade := (h-previous_h)/maxf(0.001,previous.distance_to(at))*100.0
            trail.store_line("%.4f,%.4f,%.4f,%.4f,%.4f,%.3f" % [at.x,at.y,h,water,h-water,grade])
            previous = at
            previous_h = h
    trail.close()
    var crossing := FileAccess.open(directory+"/farm_crossing.csv",FileAccess.WRITE)
    if crossing==null:
        return false
    crossing.store_line("x_m,z_m,terrain_y_m,proposed_surface_y_m,water_y_m,center_grade_pct,deck")
    var farm_path: Array[Vector2] = land.farm_crossing_path()
    var farm_deck_y: float = land.farm_crossing_deck_y()
    var farm_length := farm_path[0].distance_to(farm_path[-1])
    var steps := maxi(1,ceili(farm_length/0.25))
    var last := 0.0
    for i in range(steps+1):
        var at := farm_path[0].lerp(farm_path[-1],float(i)/float(steps))
        var terrain_y: float = land.surface_height_at(at.x,at.y)
        var on_deck: bool = land.farm_crossing_deck(at)
        var surface_y: float = land.farm_crossing_surface_y(at,farm_deck_y) if on_deck else terrain_y+0.043
        var grade := 0.0 if i==0 else (surface_y-last)/(farm_length/float(steps))*100.0
        crossing.store_line("%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%d" % [at.x,at.y,terrain_y,surface_y,land.creek_water_y(at.y),grade,int(on_deck)])
        last = surface_y
    crossing.close()
    var bridge := FileAccess.open(directory+"/crossing_clearance.csv",FileAccess.WRITE)
    if bridge==null:
        return false
    bridge.store_line("z_m,deck_top_m,slab_underside_m,ordinary_water_y_m,underdeck_clearance_m")
    for dz in [-PROFILE.FARM_CROSSING_HALF_WIDTH,0.0,PROFILE.FARM_CROSSING_HALF_WIDTH]:
        var z := PROFILE.FARM_CROSSING_Z+float(dz)
        var water: float = land.creek_water_y(z)
        bridge.store_line("%.3f,%.4f,%.4f,%.4f,%.4f" % [z,farm_deck_y,farm_deck_y-0.37,water,farm_deck_y-0.37-water])
    bridge.close()
    var report := FileAccess.open(directory+"/spatial_evidence.json",FileAccess.WRITE)
    if report==null:
        return false
    report.store_string(JSON.stringify({"schema":"crossroads-mp01.6-v1","sample_spacing_m":5,"height_range_m":[minimum,maximum],"relative_relief_m":maximum-minimum,"route_plan_lengths_m":lengths,"home_count":PROFILE.HOMES.size(),"anchors":anchors,"creek_center_min_depth_m":min_depth,"creek_center_dry_samples":dry_samples,"creek_center_samples":int(PROFILE.CREEK_REACH_FULL)+1,"acceptance":"unreviewed; source/profile-derived only, not camera or traversal evidence"}, "\t"))
    report.close()
    return true
