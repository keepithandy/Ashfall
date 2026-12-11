extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
func _initialize() -> void:
    call_deferred("_check")
func _check() -> void:
    var land := PROFILE.new()
    var audio := AUDIO.new()
    var ok := PROFILE.HOMES.is_empty() and PROFILE.RESIDENTIAL_TERRACES.is_empty() and PROFILE.BUILD_PLOTS.size()==30
    ok = ok and SITES.RESIDENTIAL_KINDS.is_empty() and SITES.SHED_KINDS.is_empty() and SITES.SOURCES.size()==6
    var counts := {"N":0,"C":0,"S":0,"W":0,"E":0}
    var ids := {}
    for site in PROFILE.BUILD_PLOTS:
        var id := str(site["id"])
        var at: Vector2 = site["at"]
        var path := land.plot_access_path(site)
        var grade := land.surface_height_at(at.x,at.y)
        ok = ok and not ids.has(id) and is_finite(grade)
        ids[id] = true
        counts[id.left(1)] += 1
        ok = ok and land.plot_reserved(at) and not land.agriculture_reserved(at) and not PROFILE.police_station_excludes_planting(at)
        ok = ok and land.plot_access_reserved(path[0].lerp(path[1],0.5)) and audio.outdoor_surface(at)=="gravel"
    ok = ok and counts=={"N":8,"C":8,"S":5,"W":4,"E":5}
    ok = ok and land.junction_crossing_weight(PROFILE.NORTH_TRACK_JOIN)==0.0
    audio.free()
    print("CROSSROADS_MP04_SOURCE_CHECK: ",ok)
    quit(0 if ok else 1)
