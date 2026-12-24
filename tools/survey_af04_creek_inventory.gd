extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT = "user://af04_creek_inventory"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var land = PROFILE.new()
    var longitudinal = FileAccess.open(OUT+"/creek_longitudinal.csv",FileAccess.WRITE)
    var sections = FileAccess.open(OUT+"/creek_sections.csv",FileAccess.WRITE)
    var summary = FileAccess.open(OUT+"/creek_summary.json",FileAccess.WRITE)
    if longitudinal == null or sections == null or summary == null:
        quit(1)
        return
    longitudinal.store_line("z_m,x_m,water_y_m,bed_y_m,signed_depth_m,strength")
    sections.store_line("z_m,x_m,offset_m,terrain_y_m,water_y_m,signed_depth_m,bank_width_m,flood_width_m")
    var reach = int(PROFILE.CREEK_REACH_FULL)
    var low = INF
    var high = -INF
    var min_depth = INF
    var max_depth = -INF
    var dry = 0
    var length = 0.0
    var previous = Vector2.ZERO
    for z in range(-reach,reach+1):
        var x: float = land.creek_x(z)
        var water: float = land.creek_water_y(z)
        var bed: float = land.surface_height_at(x,z)
        if not is_finite(x) or not is_finite(water) or not is_finite(bed):
            quit(1)
            return
        var depth = water-bed
        var at = Vector2(x,z)
        if z > -reach:
            length += previous.distance_to(at)
        previous = at
        low = minf(low,water)
        high = maxf(high,water)
        min_depth = minf(min_depth,depth)
        max_depth = maxf(max_depth,depth)
        if depth <= 0.0:
            dry += 1
        longitudinal.store_line("%d,%.4f,%.4f,%.4f,%.4f,%.4f" % [z,x,water,bed,depth,land.creek_strength(z)])
        if (z+reach)%10 != 0 and z != reach:
            continue
        for offset in range(-30,31):
            var sx = x+offset
            var h: float = land.surface_height_at(sx,z)
            var side = -1.0 if offset<0 else 1.0
            sections.store_line("%d,%.4f,%d,%.4f,%.4f,%.4f,%.4f,%.4f" % [z,sx,offset,h,water,water-h,land.creek_bank_width(z,side),land.creek_flood_width(z,side)])
    longitudinal.close()
    sections.close()
    summary.store_string(JSON.stringify({"schema":"af04-creek-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"longitudinal_spacing_m":1,"section_spacing_m":10,"section_offset_spacing_m":1,"section_half_width_m":30,"centerline_samples":2*reach+1,"centerline_length_m":length,"water_elevation_range_m":[low,high],"signed_center_depth_range_m":[min_depth,max_depth],"nonpositive_center_depth_samples":dry,"status":"authored profile only; water mesh, collision and actual wet extent unverified"}, "\t"))
    summary.close()
    if not _boundary_inventory(land,reach):
        quit(1)
        return
    if not _bank_inventory(land, reach):
        quit(1)
        return
    print("AF04 creek inventory: ",ProjectSettings.globalize_path(OUT))
    quit(0)

func _boundary_inventory(land, reach: int) -> bool:
    var csv = FileAccess.open(OUT+"/creek_boundary_sections.csv",FileAccess.WRITE)
    var report = FileAccess.open(OUT+"/creek_boundary_summary.json",FileAccess.WRITE)
    if csv == null or report == null:
        return false
    csv.store_line("end,z_m,x_m,offset_m,terrain_y_m,water_y_m,signed_depth_m,strength")
    var ends: Array = []
    for side in [-1,1]:
        var label = "north" if side<0 else "south"
        var dry = 0
        var minimum = INF
        var maximum = -INF
        var edge: Dictionary = {}
        for distance in range(reach-30,reach+1):
            var z = float(side*distance)
            var center: float = land.creek_x(z)
            var water: float = land.creek_water_y(z)
            for offset in range(-20,21):
                var x = center+offset
                var bed: float = land.surface_height_at(x,z)
                if not is_finite(bed) or not is_finite(water):
                    return false
                var depth = water-bed
                csv.store_line("%s,%.3f,%.3f,%d,%.4f,%.4f,%.4f,%.4f" % [label,z,x,offset,bed,water,depth,land.creek_strength(z)])
                if offset==0:
                    minimum = minf(minimum,depth)
                    maximum = maxf(maximum,depth)
                    if depth<=0:
                        dry += 1
                    if distance==reach:
                        edge = {"x_m":x,"z_m":z,"terrain_y_m":bed,"water_y_m":water,"signed_depth_m":depth,"strength":land.creek_strength(z)}
        ends.append({"end":label,"edge":edge,"center_depth_range_m":[minimum,maximum],"nonpositive_center_samples":dry,"outside_profile_strength":land.creek_strength(float(side*(reach+1))),"live_mesh_edge":"unverified"})
    csv.close()
    report.store_string(JSON.stringify({"schema":"af04-creek-boundary-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"inward_window_m":30,"offset_half_width_m":20,"ends":ends,"status":"profile screening only; actual mesh bounds, exposed edges and visual continuity require live inspection"}, "\t"))
    report.close()
    return true

# Geometric screening, not a hydraulic or soil erosion simulation.
func _bank_inventory(land, reach: int) -> bool:
    var csv = FileAccess.open(OUT+"/creek_bank_gradients.csv", FileAccess.WRITE)
    var report = FileAccess.open(OUT+"/creek_bank_summary.json", FileAccess.WRITE)
    if csv == null or report == null:
        return false
    csv.store_line("z_m,side,x_m,offset_m,terrain_y_m,outward_grade_pct,along_grade_pct,curvature_proxy_per_m,flag")
    var count = 0
    var flagged = 0
    var max_grade = 0.0
    for z in range(-reach+1, reach):
        if (z+reach-1)%5 != 0:
            continue
        var center: float = land.creek_x(z)
        for side in [-1.0, 1.0]:
            var bank: float = land.creek_bank_width(z, side)
            var flood: float = land.creek_flood_width(z, side)
            if not is_finite(bank) or not is_finite(flood) or bank < 0.0 or flood < 0.0:
                return false
            for offset in range(1, ceili(maxf(bank,flood))+6):
                var x: float = center+side*offset
                var h: float = land.surface_height_at(x,z)
                var inner: float = land.surface_height_at(x-side,z)
                var outer: float = land.surface_height_at(x+side,z)
                var north: float = land.surface_height_at(land.creek_x(z-1)+side*offset,z-1)
                var south: float = land.surface_height_at(land.creek_x(z+1)+side*offset,z+1)
                if not is_finite(h) or not is_finite(inner) or not is_finite(outer) or not is_finite(north) or not is_finite(south):
                    return false
                var grade: float = (outer-inner)*50.0
                var along_distance: float = Vector2(land.creek_x(z+1)-land.creek_x(z-1),2.0).length()
                var along: float = (south-north)*100.0/along_distance
                var curvature: float = outer-2.0*h+inner
                var flag = "review" if absf(grade)>=50.0 or absf(along)>=30.0 or absf(curvature)>=0.5 else "none"
                count += 1
                if flag == "review":
                    flagged += 1
                max_grade = maxf(max_grade,absf(grade))
                csv.store_line("%d,%s,%.3f,%d,%.4f,%.4f,%.4f,%.4f,%s" % [z,"west" if side<0 else "east",x,offset,h,grade,along,curvature,flag])
    csv.close()
    report.store_string(JSON.stringify({"schema":"af04-creek-bank-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"station_spacing_m":5,"offset_spacing_m":1,"samples":count,"review_samples":flagged,"maximum_absolute_outward_grade_pct":max_grade,"screening_thresholds":{"outward_grade_pct":50,"along_grade_pct":30,"height_second_difference_m":0.5},"status":"profile geometry screening only; erosion, soil stability, mesh and collision unverified"}, "\t"))
    report.close()
    return true
