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
            if absf(z)<188.0 and absf(x-land.creek_x(z))<=3.5:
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
