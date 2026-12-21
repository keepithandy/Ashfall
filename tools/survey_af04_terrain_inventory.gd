extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT = "user://af04_terrain_inventory"
const STEP = 5
const COLS = 281
const ROWS = 301

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var land = PROFILE.new()
    var grid = PackedFloat64Array()
    var low = INF
    var high = -INF
    var low_at = Vector2.ZERO
    var high_at = Vector2.ZERO
    for row in range(ROWS):
        for col in range(COLS):
            var at = Vector2(-700 + col * STEP, -750 + row * STEP)
            var h: float = land.surface_height_at(at.x, at.y)
            if not is_finite(h):
                quit(1)
                return
            grid.append(h)
            if h < low:
                low = h
                low_at = at
            if h > high:
                high = h
                high_at = at
    var csv = FileAccess.open(OUT + "/elevation_grid.csv", FileAccess.WRITE)
    var defects = FileAccess.open(OUT + "/terrain_depressions.csv", FileAccess.WRITE)
    if csv == null or defects == null:
        quit(1)
        return
    csv.store_line("x_m,z_m,y_m,slope_pct")
    defects.store_line("x_m,z_m,y_m,slope_pct,local_pit_depth_m,flag")
    var elevation = Image.create(COLS, ROWS, false, Image.FORMAT_RGB8)
    var slope = Image.create(COLS, ROWS, false, Image.FORMAT_RGB8)
    for row in range(ROWS):
        for col in range(COLS):
            var h = grid[row * COLS + col]
            var l = grid[row * COLS + maxi(0,col-1)]
            var r = grid[row * COLS + mini(COLS-1,col+1)]
            var n = grid[maxi(0,row-1)*COLS+col]
            var s = grid[mini(ROWS-1,row+1)*COLS+col]
            var dx = float(mini(COLS-1,col+1)-maxi(0,col-1))*STEP
            var dz = float(mini(ROWS-1,row+1)-maxi(0,row-1))*STEP
            var grade = Vector2((r-l)/dx,(s-n)/dz).length()*100.0
            var pit = minf(minf(l,r),minf(n,s))-h
            var x = -700+col*STEP
            var z = -750+row*STEP
            csv.store_line("%d,%d,%.4f,%.3f" % [x,z,h,grade])
            if grade > 30.0 or pit > 0.5:
                defects.store_line("%d,%d,%.4f,%.3f,%.3f,%s" % [x,z,h,grade,pit,"review"])
            var tint = Color(0.12,0.25,0.38).lerp(Color(0.95,0.87,0.63),clampf((h-low)/maxf(high-low,0.01),0,1))
            if floori(h/5.0)!=floori(r/5.0) or floori(h/5.0)!=floori(s/5.0):
                tint = tint.darkened(0.25)
            elevation.set_pixel(col,row,tint)
            slope.set_pixel(col,row,Color(0.15,0.55,0.25).lerp(Color(0.85,0.12,0.08),clampf(grade/30.0,0,1)))
    csv.close()
    defects.close()
    if elevation.save_png(OUT+"/terrain_elevation.png") != OK or slope.save_png(OUT+"/terrain_slope.png") != OK:
        quit(1)
        return
    var plots = FileAccess.open(OUT+"/residential_suitability.csv",FileAccess.WRITE)
    if plots == null:
        quit(1)
        return
    plots.store_line("id,x_m,z_m,footprint_relief_m,max_approach_grade_pct,screening")
    for site in PROFILE.BUILD_PLOTS:
        var at: Vector2 = site["at"]
        var half: Vector2 = site["half"]
        var forward: Vector2 = (site["road"]-at).normalized()
        var across = Vector2(-forward.y,forward.x)
        var lo = INF
        var hi = -INF
        for i in range(11):
            for j in range(11):
                var p = at + across*lerpf(-half.x,half.x,i/10.0)+forward*lerpf(-half.y,half.y,j/10.0)
                var h: float = land.surface_height_at(p.x,p.y)
                lo = minf(lo,h)
                hi = maxf(hi,h)
        var path: Array[Vector2] = land.plot_access_path(site)
        var length = path[0].distance_to(path[1])
        var steps = maxi(1,ceili(length))
        var max_grade = 0.0
        var last: float = land.surface_height_at(path[0].x,path[0].y)
        for i in range(1,steps+1):
            var p = path[0].lerp(path[1],float(i)/steps)
            var h: float = land.surface_height_at(p.x,p.y)
            max_grade = maxf(max_grade,absf(h-last)/maxf(length/steps,0.001)*100.0)
            last = h
        plots.store_line("%s,%.3f,%.3f,%.3f,%.3f,%s" % [site["id"],at.x,at.y,hi-lo,max_grade,"review" if hi-lo>1.0 or max_grade>12.0 else "screened_only"])
    plots.close()
    var terminals: Array = []
    for side in [-1,1]:
        for distance in range(730,751):
            var z = float(side*distance)
            var x: float = land.creek_x(z)
            var bed: float = land.surface_height_at(x,z)
            var water: float = land.creek_water_y(z)
            terminals.append({"x":x,"z":z,"bed":bed,"water":water,"depth":water-bed,"strength":land.creek_strength(z)})
    var boundary = FileAccess.open(OUT+"/creek_boundary_audit.json",FileAccess.WRITE)
    var report = FileAccess.open(OUT+"/terrain_summary.json",FileAccess.WRITE)
    if boundary == null or report == null:
        quit(1)
        return
    boundary.store_string(JSON.stringify({"samples":terminals,"status":"profile only; live mesh termination unverified"}, "\t"))
    boundary.close()
    report.store_string(JSON.stringify({"schema":"af04-terrain-v1","spacing_m":STEP,"samples":grid.size(),"bounds":[-700,-750,700,750],"minimum_y":low,"maximum_y":high,"minimum_xz":[low_at.x,low_at.y],"maximum_xz":[high_at.x,high_at.y],"profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"engine":Engine.get_version_info(),"status":"sampled profile only; not collision or acceptance"}, "\t"))
    report.close()
    print("AF04 terrain inventory: ",ProjectSettings.globalize_path(OUT))
    quit(0)
