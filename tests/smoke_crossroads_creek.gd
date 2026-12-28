extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
const COUNTRY = preload("res://scripts/terrain/crossroads_countryside.gd")
const CREEK = preload("res://scripts/levels/crossroads_creek.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const CREEK_AUDIO = preload("res://scripts/levels/crossroads_creek_audio.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var ok := true
    for z in range(-180,181,10):
        var x := land.creek_x(float(z))
        var water := land.creek_water_y(float(z))
        ok = (land.surface_height_at(x,float(z))<water-0.35) and ok
        ok = (land.creek_excludes_planting(Vector2(x,float(z)))) and ok
        ok = (land.creek_water_y(float(z)+1.0)>water) and ok
    var smallest := INF
    var largest := 0.0
    for z in range(-180,181,5):
        var station := float(z)
        var x := land.creek_x(station)
        var water := land.creek_water_y(station)
        for side in [-1.0,1.0]:
            var bank := land.creek_bank_width(station,side)
            var flood := land.creek_flood_width(station,side)
            smallest = minf(smallest,flood)
            largest = maxf(largest,flood)
            ok = (bank>=4.49 and bank<=7.51) and ok
            ok = (flood>=bank+2.99) and ok
            ok = (land.creek_excludes_planting(Vector2(x+side*(bank-0.2),station))) and ok
            # Compare actual sampled terrain, not ideal channel formula.
            ok = (land.surface_height_at(x,station)<water-0.35) and ok
            ok = (land.surface_height_at(x+side*bank,station)>water-0.18) and ok
        if absf(station-PROFILE.CREEK_BRIDGE_Z)<=8.0:
            ok = (is_zero_approx(land.creek_basin_weight(station))) and ok
    ok = (largest-smallest>5.0) and ok
    for z in range(-200,201,10):
        ok = (is_zero_approx(land.local_ridge_relief(land.main_road_x(float(z)),float(z)))) and ok
        ok = (is_zero_approx(land.local_ridge_relief(180.0,float(z)))) and ok
    # Extended channel profile and both central/outer mesh seams.
    for z in range(-310,311,5):
        var station := float(z)
        var x := land.creek_x(station)
        var water := land.creek_water_y(station)
        ok = (land.surface_height_at(x,station)<water-0.10) and ok
        ok = (land.creek_excludes_planting(Vector2(x,station))) and ok
    for z in [-210.0,210.0]:
        for x in range(-164,-109,2):
            ok = (absf(land.outer_height_at(float(x),z)-land.height_at(float(x),z))<0.001) and ok
    for z in [-PROFILE.CREEK_REACH_END,-350.0,350.0,PROFILE.CREEK_REACH_END]:
        var x := land.creek_x(z)
        ok = (land.surface_height_at(x,z)<land.creek_water_y(z)-0.10) and ok
    var path: Array[Vector2] = land.creek_bank_trail()
    ok = (path[0].y==-PROFILE.CREEK_BANK_TRAIL_END and path[-1].y==PROFILE.CREEK_BANK_TRAIL_END) and ok
    ok = (path.has(Vector2(-117.0,-23.0))) and ok
    for i in range(path.size()-1):
        var at := path[i].lerp(path[i+1],0.5)
        ok = (land.creek_bank_trail_reserved(at)) and ok
        ok = (land.surface_height_at(at.x,at.y)>land.creek_water_y(at.y)) and ok
        ok = (absf(land.creek_trail_grade(at,100.0)-100.0)<=0.4001) and ok
        for fraction in [0.25,0.75]:
            var sample := path[i].lerp(path[i+1],fraction)
            ok = (land.surface_height_at(sample.x,sample.y)>land.creek_water_y(sample.y)) and ok
    var terrain := TERRAIN.new()
    root.add_child(terrain)
    var country := COUNTRY.new()
    root.add_child(country)
    var creek := CREEK.new()
    root.add_child(creek)
    await physics_frame
    await physics_frame
    ok = (creek.water_segments>600) and ok
    if PROFILE.LOW_VEGETATION:
        ok = (creek.bank_clumps>200 and creek.rooted_sedges>0) and ok
    else:
        ok = (creek.bank_clumps==0 and creek.rooted_sedges==0) and ok
        ok = (creek.find_child("BankGrowth_*",true,false)==null) and ok
        ok = (creek.find_child("RootedBankSedge_*",true,false)==null) and ok
    ok = (creek.creek_stones>40 and creek.core_water_missing_rows==0) and ok
    ok = (creek.extended_water_missing_rows==0) and ok
    ok = (creek.has_node("ContinuousEastBankTrail")) and ok
    # Visual smoothing keeps the bridge endpoints exact and samples the
    # rounded corner instead of reproducing an abrupt right-angle vertex.
    var elbow: Array[Vector2] = [Vector2.ZERO,Vector2(4.0,0.0),Vector2(4.0,4.0)]
    var rounded: Array[Vector2] = creek._trail_points(elbow,0.68)
    ok = (rounded.size()>elbow.size()) and ok
    ok = (rounded[0]==elbow[0] and rounded[-1]==elbow[-1]) and ok
    ok = (not rounded.has(elbow[1])) and ok
    for i in range(rounded.size()-1):
        ok = (rounded[i].distance_to(rounded[i+1])<=0.501) and ok
    for label in ["EastBankTrail","OverlookTrail","ContinuousEastBankTrail","FootbridgeTrailJunction","FarmTrailJunction"]:
        var trail := creek.get_node_or_null(label) as MeshInstance3D
        if trail==null or trail.mesh==null:
            ok = false
            continue
        var trail_arrays := trail.mesh.surface_get_arrays(0)
        var trail_vertices: PackedVector3Array = trail_arrays[Mesh.ARRAY_VERTEX]
        var trail_uv2: PackedVector2Array = trail_arrays[Mesh.ARRAY_TEX_UV2]
        ok = (trail_vertices.size()>0 and trail_vertices.size()==trail_uv2.size()) and ok
        ok = (trail.get_child_count()==0) and ok
        var finish := trail.mesh.surface_get_material(0) as ShaderMaterial
        ok = (finish!=null) and ok
        if finish!=null:
            ok = (is_equal_approx(float(finish.get_shader_parameter("edge_softness")),1.55)) and ok
        if label=="EastBankTrail":
            ok = (trail_uv2[0].y>=0.77 and trail_uv2[-1].y>=0.77) and ok
    for z in [-300.0,-225.0,225.0,300.0]:
        var x := land.creek_x(z)
        var h := land.surface_height_at(x,z)
        var at := Vector3(x,h,z)
        var bed_hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.0,at-Vector3.UP*3.0,1))
        if bed_hit.is_empty():
            ok = false
        else:
            var physical: Vector3 = bed_hit["position"]
            ok = (absf(physical.y-h)<0.05) and ok
    var water_mesh := creek.get_node_or_null("Water") as MeshInstance3D
    if water_mesh==null or water_mesh.mesh==null:
        ok = false
    else:
        var bounds := water_mesh.mesh.get_aabb()
        ok = (bounds.position.z < -PROFILE.CREEK_REACH_END) and ok
        ok = (bounds.position.y < land.creek_water_y(-PROFILE.CREEK_REACH_END)-20.0) and ok
        var arrays := water_mesh.mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        # The AABB adds its origin and size in single precision, rounding
        # the 750 m south edge down. Check the actual shoreline vertices.
        var south_z := -INF
        for vertex in vertices:
            south_z = maxf(south_z,vertex.z)
        ok = (south_z>=PROFILE.CREEK_REACH_END) and ok
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        ok = (vertices.size()==creek.water_segments*CREEK.WATER_COLUMNS*6) and ok
        ok = (colors.size()==vertices.size()) and ok
        var depth_span := 0.0
        var riffle_span := 0.0
        for info in colors:
            depth_span = maxf(depth_span,info.r)
            riffle_span = maxf(riffle_span,info.g)
        ok = (depth_span>0.35 and riffle_span>0.5) and ok
    for z in range(-180,181,10):
        var center_x := land.creek_x(z)
        var water_y := land.creek_water_y(z)
        for side in [-1.0,1.0]:
            var edge: float = creek._water_edge(center_x,z,side,water_y)
            if not is_finite(edge):
                ok = false
            else:
                ok = (absf(land.surface_height_at(edge,z)-water_y)<0.025) and ok
    for z in range(-28,-11):
        ok = (is_zero_approx(land.creek_riffle_weight(z))) and ok
    var center: Vector3 = creek.bridge_center
    var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*3.0,center-Vector3.UP*3.0,1))
    if hit.is_empty():
        ok = false
    else:
        var point: Vector3 = hit["position"]
        ok = (absf(point.y-center.y)<0.05) and ok
    var farm_center: Vector3 = creek.farm_bridge_center
    ok = (creek.has_node("AgriculturalCreekCrossing/FarmCrossingDeckAndRamps")) and ok
    ok = (farm_center.y>=land.creek_water_y(PROFILE.FARM_CROSSING_Z)+1.0) and ok
    var farm_route: Array[Vector2] = land.farm_crossing_path()
    ok = (land.distance_to_line(farm_route[-1],PROFILE.WEST_CART_TRACK)<0.001) and ok
    ok = (land.farm_crossing_reserved(farm_route[0]) and land.farm_crossing_reserved(farm_route[-1])) and ok
    ok = (not land.farm_crossing_reserved(Vector2(farm_center.x, farm_center.z+4.0))) and ok
    for offset in [-12.5,-7.0,0.0,7.0,12.5]:
        var at := Vector2(farm_center.x+float(offset),farm_center.z)
        var h := land.farm_crossing_surface_y(at,farm_center.y)
        var probe := Vector3(at.x,h,at.y)
        var farm_hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*3.0,probe-Vector3.UP*3.0,1))
        if farm_hit.is_empty():
            ok = false
        else:
            var point: Vector3 = farm_hit["position"]
            ok = (absf(point.y-h)<0.05) and ok
    # Report the provisional 12% agricultural grade design aim. A steeper
    # ramp needs refinement before physical acceptance, not a hidden pass.
    ok = (creek.farm_bridge_max_grade<=0.12) and ok
    ok = (creek.farm_bridge_min_underdeck_clearance>=0.60) and ok
    var junction := Vector2(land.creek_x(PROFILE.FARM_CROSSING_Z)+15.5,PROFILE.FARM_CROSSING_Z)
    ok = (land.creek_bank_trail_reserved(junction) and land.farm_crossing_reserved(junction)) and ok
    ok = (not land.farm_crossing_deck(junction)) and ok
    for spec in PROFILE.CREEK_CLEARINGS:
        var at := Vector2(land.creek_x(spec.x)+spec.y,spec.x)
        ok = (land.creek_clearing_weight(at)>0.99) and ok
        ok = (land.creek_clearing_weight(at+Vector2(0.0,spec.w+2.0))==0.0) and ok
    ok = (creek.stabilization_stones>0) and ok
    var ambient := CREEK_AUDIO.new()
    root.add_child(ambient)
    ambient.install()
    ok = (ambient.voices.size()==13) and ok
    var original := CREEK_AUDIO.make_loop()
    ok = (original.data.size()==CREEK_AUDIO.RATE*CREEK_AUDIO.SECONDS*2) and ok
    ok = (original.loop_mode==AudioStreamWAV.LOOP_FORWARD) and ok
    ok = (original.loop_end==CREEK_AUDIO.RATE*CREEK_AUDIO.SECONDS) and ok
    ok = (ambient.stream!=null and ambient.stream.loop and ambient.stream.get_length()>8.0) and ok
    for voice in ambient.voices:
        ok = (voice.stream==ambient.stream and voice.max_distance==54.0) and ok
    ok = (CREEK_AUDIO.target_db(5.0,true)<CREEK_AUDIO.target_db(5.0,false)-20.0) and ok
    ok = (CREEK_AUDIO.target_db(50.0,false)<CREEK_AUDIO.target_db(5.0,false)) and ok
    ambient.shutdown()
    ambient.free()
    var audio := AUDIO.new()
    ok = (audio._recording_group("wet_soil","L")=="soil_L") and ok
    ok = (audio._recording_group("shallow_water","R")=="soil_R") and ok
    var wet_found := false
    var shallow_found := false
    for z in [-100.0,0.0,120.0]:
        var cx := land.creek_x(z)
        for i in range(81):
            var at := Vector2(cx-8.0+float(i)*0.20,z)
            var kind := land.creek_surface_kind(at)
            if kind=="wet_soil" and not land.creek_walk(at):
                wet_found = wet_found or audio.outdoor_surface(at)=="wet_soil"
            if kind=="shallow_water" and not land.creek_walk(at):
                shallow_found = shallow_found or audio.outdoor_surface(at)=="shallow_water"
    ok = (wet_found and shallow_found) and ok
    ok = (land.creek_surface_kind(PROFILE.POLICE_STATION_CENTER)=="") and ok
    ok = (audio.outdoor_surface(junction)=="gravel") and ok
    ok = (audio.outdoor_surface(Vector2(farm_center.x,farm_center.z))=="concrete") and ok
    ok = (audio.outdoor_surface(farm_route[-1])=="gravel") and ok
    ok = (audio.outdoor_surface(Vector2(center.x,center.z))=="wood") and ok
    ok = (audio.outdoor_surface(Vector2(-109,-24))=="gravel") and ok
    audio.free()
    print("CROSSROADS_CREEK_SMOKE: ","PASS" if ok else "FAIL"," segments=",creek.water_segments," clumps=",creek.bank_clumps)
    quit(0 if ok else 1)
