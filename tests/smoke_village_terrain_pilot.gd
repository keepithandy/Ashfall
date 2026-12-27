extends SceneTree
## S05 terrain-screening fixture; not a controller or rendered acceptance test.

const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    var land = PROFILE.new()
    var failures: Array[String] = []
    var site: Dictionary = {}
    for candidate in PROFILE.BUILD_PLOTS:
        if candidate["id"] == "S05":
            site = candidate
            break
    if site.is_empty():
        failures.append("S05 reservation missing")
    else:
        var path: Array[Vector2] = land.plot_access_path(site)
        var length := path[0].distance_to(path[1])
        var previous: float = land.surface_height_at(path[0].x,path[0].y)
        var access_peak := 0.0
        for i in range(1,101):
            var point: Vector2 = path[0].lerp(path[1],float(i)/100.0)
            var h: float = land.surface_height_at(point.x,point.y)
            access_peak = maxf(access_peak,absf(h-previous)/(length/100.0))
            previous = h
        if access_peak > 0.11:
            failures.append("S05 access exceeds 11% sampled grade: %.2f%%" % (100.0*access_peak))
        print("S05 access peak, 100 segments: %.2f%%" % (100.0*access_peak))

    # Screen 1 m axis-aligned changes across the pilot and its feather.
    var peak := 0.0
    for z in range(106,139):
        for x in range(16,49):
            var h: float = land.surface_height_at(x,z)
            var hx: float = land.surface_height_at(x+1,z)
            var hz: float = land.surface_height_at(x,z+1)
            if not is_finite(h):
                failures.append("Non-finite terrain")
            peak = maxf(peak,maxf(absf(hx-h),absf(hz-h)))
    if peak > 0.31:
        failures.append("Pilot region exceeds 31% sampled cardinal grade: %.2f%%" % (100.0*peak))
    # The middle of the reserved plot is softened relative to the original
    # 15.4% cross-plot average; the pilot does not claim a flat foundation.
    var cross_grade: float = absf(land.surface_height_at(36,122)-land.surface_height_at(28,122))/8.0
    if cross_grade > 0.10:
        failures.append("S05 cross-plot grade exceeds 10%: %.2f%%" % (100.0*cross_grade))
    # Surface sampler must agree with the actual triangulated terrain at a
    # grid vertex and at the midpoint of one triangle.
    var h00: float = land.height_at(32,122)
    var hx: float = land.height_at(34,122)
    var hz: float = land.height_at(32,124)
    if absf(land.surface_height_at(32,122)-h00)>0.0001 or absf(land.surface_height_at(32.5,122.5)-(h00+0.25*(hx-h00)+0.25*(hz-h00)))>0.0001:
        failures.append("Surface sampler does not match terrain triangles")
    if not PROFILE.HOMES.is_empty():
        failures.append("Terrain pilot must not restore archived homes")
    print("S05 region 1 m cardinal peak: %.2f%%; cross-plot average: %.2f%%" % [100.0*peak,100.0*cross_grade])
    for failure in failures:
        printerr("S05_TERRAIN_PILOT: ",failure)
    print("S05_TERRAIN_PILOT: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
