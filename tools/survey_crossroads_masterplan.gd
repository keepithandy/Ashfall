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
    for z in range(-500,501,5):
        for x in range(-375,376,5):
            var y := land.surface_height_at(x,z)
            minimum = minf(minimum,y)
            maximum = maxf(maximum,y)
            file.store_line("%d,%d,%.4f" % [x,z,y])
    file.close()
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
    print("MP00_SURVEY: min_y=",minimum," max_y=",maximum," output=",ProjectSettings.globalize_path(directory))
    quit(0)
