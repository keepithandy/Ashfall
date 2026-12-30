extends SceneTree
const FENCES = preload("res://scripts/levels/crossroads_homesteads.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
func _initialize() -> void:
    call_deferred("_check")
func _check() -> void:
    var land := PROFILE.new()
    var audio := AUDIO.new()
    var ok := _check_layout() and PROFILE.RESIDENTIAL_TERRACES.is_empty() and PROFILE.BUILD_PLOTS.size()==30
    ok = ok and SITES.RESIDENTIAL_KINDS.is_empty() and SITES.SHED_KINDS.is_empty() and SITES.SOURCES.is_empty()
    ok = _check_junctions(land) and ok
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
        if not PROFILE.plot_occupied(id):
            ok = ok and land.plot_access_reserved(path[0].lerp(path[1],0.5)) and audio.outdoor_surface(at)=="gravel"
        ok = _check_grade(land,site) and ok
        if not _check_gate(land,site):
            push_error("Misaligned gate on "+id)
            ok = false
    ok = ok and counts=={"N":8,"C":8,"S":5,"W":4,"E":5}
    ok = ok and land.junction_crossing_weight(PROFILE.NORTH_TRACK_JOIN)==0.0
    audio.free()
    print("CROSSROADS_MP04_SOURCE_CHECK: ",ok)
    quit(0 if ok else 1)

# Measure the same road-to-front polyline as the AF04 survey, including
# the unpaved mouth. Check both gravel edges on the four corrected sites.
func _check_grade(land: PROFILE,plot: Dictionary) -> bool:
    var path: Array[Vector2] = [plot.road]
    path.append_array(land.plot_access_path(plot))
    var peak := 0.0
    for side in [-1.15,0.0,1.15] if plot.id in ["S03","S04","E02","E03"] else [0.0]:
        for j in range(1,path.size()):
            var a := path[j-1]
            var b := path[j]
            var shift := (b-a).normalized().orthogonal()*float(side)
            peak = maxf(peak,_segment_grade(land,a+shift,b+shift))
    if not is_finite(peak) or peak>0.12:
        push_error("%s approach grade %.2f%%" % [plot.id,peak*100.0])
        return false
    return true

func _segment_grade(land: PROFILE,a: Vector2,b: Vector2) -> float:
    var length := a.distance_to(b)
    if length<=0.0:
        return INF
    var steps := maxi(1,ceili(length/0.25))
    var prev := land.surface_height_at(a.x,a.y)
    var peak := 0.0
    for i in range(1,steps+1):
        var p := a.lerp(b,float(i)/steps)
        var h := land.surface_height_at(p.x,p.y)
        peak = maxf(peak,absf(h-prev)*steps/length)
        prev = h
    return peak

# The last segment of each lane contains its junction with a graded
# approach. Keep the pre-change peak (rounded up to 0.1 percentage point).
func _check_junctions(land: PROFILE) -> bool:
    var limits := {"SouthEntranceBranch":0.233,"EastHillsideSpur":0.323,"SoutheastOrchardLane":0.201}
    var ok := true
    for i in PROFILE.DISTRICT_LANES.size():
        var id: String = PROFILE.DISTRICT_LANES[i].id
        if limits.has(id):
            var lane := land.district_lane_path(i)
            var peak := _segment_grade(land,lane[-2],lane[-1])
            if not is_finite(peak) or peak>limits[id]:
                push_error("%s junction grade %.2f%%" % [id,peak*100.0])
                ok = false
            limits.erase(id)
    for i in range(1,PROFILE.MAIN_ROAD.size()):
        var a: Vector2 = PROFILE.MAIN_ROAD[i-1]
        var b: Vector2 = PROFILE.MAIN_ROAD[i]
        if a.y>=134.0 and b.y<=149.0 and _segment_grade(land,a,b)>0.071:
            push_error("Main road grade increased near S04")
            ok = false
    return ok and limits.is_empty()

# Only empty test nodes. The live plot and home registries stay untouched.
func _check_layout() -> bool:
    var stakes := Node3D.new()
    var houses := Node3D.new()
    for plot in PROFILE.BUILD_PLOTS:
        var marker := Node3D.new()
        marker.name = plot.id
        stakes.add_child(marker)
    var ok := PROFILE.plot_layout_matches(houses,stakes,[])
    var stand_in := Node3D.new()
    stand_in.name = "Fixture"
    houses.add_child(stand_in)
    var claimed := [{"name":"Fixture","plot_id":"E03"}]
    ok = ok and not PROFILE.plot_layout_matches(houses,stakes,[])
    ok = ok and not PROFILE.plot_layout_matches(houses,stakes,claimed)
    stakes.get_node("N03").free()
    ok = ok and not PROFILE.plot_layout_matches(houses,stakes,claimed)
    claimed[0].plot_id = "N03"
    ok = ok and PROFILE.plot_layout_matches(houses,stakes,claimed)
    var second := Node3D.new()
    second.name = "Other"
    houses.add_child(second)
    stakes.get_node("E03").free()
    claimed.append({"name":"Other","plot_id":"N03"})
    ok = ok and not PROFILE.plot_layout_matches(houses,stakes,claimed)
    claimed[1].plot_id = "E03"
    ok = ok and PROFILE.plot_layout_matches(houses,stakes,claimed)
    houses.free()
    stakes.free()
    return ok

func _check_gate(land: PROFILE,plot: Dictionary) -> bool:
    var forward: Vector2 = (plot.road-plot.at).normalized()
    # An offset entrance must turn after the gate, even on an oblique lane.
    var fixture := {"name":"Fixture","plot_id":plot.id,"x":plot.at.x,"z":plot.at.y,
        "kind":"lane_brick","yaw":atan2(forward.x,forward.y)}
    var path := land.site_approach_path(fixture,0)
    var yard := land.yard_layout(fixture,0)
    if path.size()!=3 or path[0]!=plot.start or path[1]!=yard.gate or path[-1]!=land.door_approach(fixture):
        return false
    var gate: Vector2 = yard.gate
    var span: Vector2 = yard.across
    if absf(span.dot(forward))>=0.001 or land.distance_to_line(gate,land.plot_access_path(plot))>=0.001:
        return false
    if (path[0]-gate).dot(forward)<=0.0 or (path[2]-gate).dot(forward)>=0.0 or (yard.rear-plot.at).dot(forward)>=0.0:
        return false
    # The door offset is relative to the plot centre. The recorded street
    # point is rounded to millimetres and need not lie on that exact axis.
    if not is_equal_approx(absf(span.dot(path[-1]-plot.at)),2.0):
        return false
    var fences := FENCES.new()
    fences._plot(fences,fixture,0)
    var boundary := fences.get_node("Fixture")
    var entry: Vector3 = boundary.get_meta("front_gate")
    var body := boundary.get_node("FenceCollision")
    var clear := Vector2(entry.x,entry.z).is_equal_approx(gate) and body.get_child_count()>=6
    for hit: CollisionShape3D in body.get_children():
        var box := hit.shape as BoxShape3D
        var end := hit.transform.basis.x*box.size.x*0.5
        var a := hit.position-end
        var b := hit.position+end
        for j in range(1,path.size()):
            var pair := Geometry2D.get_closest_points_between_segments(path[j-1],path[j],Vector2(a.x,a.z),Vector2(b.x,b.z))
            clear = clear and pair[0].distance_to(pair[1])>0.4+box.size.z*0.5
    fences.free()
    return clear
