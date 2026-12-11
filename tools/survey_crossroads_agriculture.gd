extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var directory := "user://masterplan_survey"
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
        quit(1)
        return
    var file := FileAccess.open(directory+"/agricultural_slopes.csv",FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_line("parcel,x_m,z_m,physical_y_m,analytic_delta_m,grade_x,grade_z,grade_percent")
    for i in range(3):
        var parcel: Rect2 = [PROFILE.CROP_FIELD,PROFILE.PASTURE,PROFILE.ORCHARD][i]
        var name: String = ["cultivated_field","pasture","orchard"][i]
        var max_grade := 0.0
        for x in range(int(parcel.position.x),int(parcel.end.x)+1):
            for z in range(int(parcel.position.y),int(parcel.end.y)+1):
                var at := Vector2(x,z)
                var h := land.surface_height_at(x,z)
                var delta := land.height_at(x,z)-land.height_at(x,z,true,false)
                var dx := (land.surface_height_at(x+0.5,z)-land.surface_height_at(x-0.5,z))
                var dz := (land.surface_height_at(x,z+0.5)-land.surface_height_at(x,z-0.5))
                var grade := Vector2(dx,dz).length()*100.0
                max_grade = maxf(max_grade,grade)
                file.store_line("%s,%d,%d,%.4f,%.4f,%.4f,%.4f,%.2f" % [name,x,z,h,delta,dx,dz,grade])
        print("MP01_4_SURVEY: ",name," max_sampled_grade_percent=",max_grade)
    file.close()
    var access := FileAccess.open(directory+"/agricultural_access.csv",FileAccess.WRITE)
    if access==null:
        quit(1)
        return
    access.store_line("gate,station_m,x_m,z_m,physical_y_m")
    for i in range(3):
        var path := land.farm_access_path(i)
        var length := path[0].distance_to(path[1])
        var count := maxi(1,ceili(length/0.25))
        for j in range(count+1):
            var t := float(j)/float(count)
            var at := path[0].lerp(path[1],t)
            access.store_line("%d,%.3f,%.3f,%.3f,%.4f" % [i,t*length,at.x,at.y,land.surface_height_at(at.x,at.y)])
    access.close()
    print("MP01_4_SURVEY: coverage complete; inspect measured gradients, no automatic slope acceptance")
    quit(0)
