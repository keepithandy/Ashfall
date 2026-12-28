extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const AGRICULTURE = preload("res://scripts/levels/crossroads_agriculture.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var audio := AUDIO.new()
    var ok := true
    for parcel in [PROFILE.CROP_FIELD,PROFILE.PASTURE,PROFILE.ORCHARD]:
        for x in range(int(parcel.position.x),int(parcel.end.x)+1):
            for z in range(int(parcel.position.y),int(parcel.end.y)+1):
                var at := Vector2(x,z)
                ok = ok and not land.is_thoroughfare(x,z,1.0)
                ok = ok and not land.creek_excludes_planting(at,1.0)
                ok = ok and not DESTINATIONS.blocks_planting(at,1.0)
                ok = ok and not EVERYDAY.blocks_planting(at,1.0)
                ok = ok and not VEHICLES.blocks_planting(land,at,1.0)
                ok = ok and not SERVICES.blocks_planting(land,at)
    ok = ok and audio.outdoor_surface(PROFILE.CROP_FIELD.get_center())=="soil"
    ok = ok and audio.outdoor_surface(PROFILE.PASTURE.get_center())=="grass"
    ok = ok and not land.cultivated_soil(PROFILE.CROP_FIELD.position)
    for i in range(3):
        var path := land.farm_access_path(i)
        var gate := land.farm_gate_center(i)
        ok = ok and land.farm_access_reserved(gate)
        ok = ok and audio.outdoor_surface(gate)=="gravel"
        ok = ok and land.farm_grade_weight(gate)==0.0
        ok = ok and land.distance_to_line(gate,path)<0.001
    for parcel in [PROFILE.CROP_FIELD,PROFILE.PASTURE,PROFILE.ORCHARD]:
        for x in range(int(parcel.position.x),int(parcel.end.x)+1,2):
            for z in range(int(parcel.position.y),int(parcel.end.y)+1,2):
                var delta := land.height_at(x,z)-land.height_at(x,z,true,false)
                ok = ok and absf(delta)<=0.1601
                if land.farm_grade_weight(Vector2(x,z))==0.0 and land.crop_drain_weight(Vector2(x,z))==0.0:
                    ok = ok and absf(delta)<0.0001
    ok = ok and absf(land.crop_row_axis().length()-1.0)<0.001
    ok = ok and land.crop_drain_weight(Vector2(-64.0,-145.0))>0.5
    ok = ok and land.crop_drain_weight(land.farm_gate_center(0))==0.0
    for at in PROFILE.FARM_SERVICE_LINK:
        ok = ok and land.farm_service_reserved(at)
        ok = ok and audio.outdoor_surface(at)=="gravel"
    for at in PROFILE.FARM_TURNOUT:
        ok = ok and land.farm_turnout_reserved(at)
        ok = ok and audio.outdoor_surface(at)=="gravel"
    ok = ok and land.farm_fixture_reserved(PROFILE.PASTURE_TROUGH_AT)
    audio.free()
    var terrain := TERRAIN.new()
    root.add_child(terrain)
    var agriculture := AGRICULTURE.new()
    root.add_child(agriculture)
    await physics_frame
    await physics_frame
    var access := agriculture.get_node("FarmAccess")
    ok = ok and access.get_child_count()==3
    for field in access.get_children():
        var gate: Vector2 = field.get_meta("gate_center")
        ok = ok and float(field.get_meta("gate_clear_width"))>=4.4-0.001
        var strip := field.get_node("PackedWheelTracks") as MeshInstance3D
        var vertices: PackedVector3Array = strip.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for v in vertices:
            ok = ok and absf(v.y-land.surface_height_at(v.x,v.z)-0.032)<0.006
        # Probe the full opening rather than only its center.
        for offset in [-2.0,-1.0,0.0,1.0,2.0]:
            var at := gate+Vector2(0,float(offset))
            var y := land.surface_height_at(at.x,at.y)
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.0,at.y),Vector3(at.x,y-0.5,at.y),1))
            ok = ok and not hit.is_empty()
            if not hit.is_empty():
                ok = ok and hit["collider"]==terrain
    var link := agriculture.get_node("FarmServiceLink/WornServiceTrack") as MeshInstance3D
    var link_vertices: PackedVector3Array = link.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for v in link_vertices:
        ok = ok and absf(v.y-land.surface_height_at(v.x,v.z)-0.035)<0.006
    var details := agriculture.get_node("WorkingLandscapeDetails")
    var sedges := int(details.get_meta("sedge_count",-1))
    if PROFILE.LOW_VEGETATION:
        var margin := details.get_node_or_null("DrainMarginSedges") as MultiMeshInstance3D
        ok = ok and sedges>0 and margin!=null and margin.multimesh!=null and margin.multimesh.instance_count==sedges
    else:
        ok = ok and sedges==0 and not details.has_node("DrainMarginSedges")
        ok = ok and access.find_child("BoundaryHedge",true,false)==null
    var turnout := details.get_node("LoadingTurnout") as MeshInstance3D
    var turnout_vertices: PackedVector3Array = turnout.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for v in turnout_vertices:
        ok = ok and absf(v.y-land.surface_height_at(v.x,v.z)-0.032)<0.006
    for at in PROFILE.FARM_TURNOUT:
        var y := land.surface_height_at(at.x,at.y)
        var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.0,at.y),Vector3(at.x,y-0.5,at.y),1))
        ok = ok and not hit.is_empty()
        if not hit.is_empty():
            ok = ok and hit["collider"]==terrain
    var orchard := agriculture.get_node("OrchardRows")
    var planted := orchard.get_child_count()
    ok = ok and planted==0
    ok = ok and planted+int(orchard.get_meta("skipped"))==18
    for tree in orchard.get_children():
        var at := Vector2(tree.position.x,tree.position.z)
        ok = ok and agriculture.can_plant(at)
        ok = ok and absf(tree.position.y-land.surface_height_at(at.x,at.y))<0.005
        ok = ok and tree.has_node("RootFlare")
        for other in orchard.get_children():
            if tree!=other:
                ok = ok and tree.position.distance_to(other.position)>4.5
    for point in [PROFILE.CROP_FIELD.get_center(),PROFILE.PASTURE.get_center(),PROFILE.ORCHARD.get_center()]:
        var h := land.surface_height_at(point.x,point.y)
        var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(point.x,h+1.0,point.y),Vector3(point.x,h-1.0,point.y),1))
        ok = ok and not hit.is_empty()
        if not hit.is_empty():
            ok = ok and hit["collider"]==terrain and absf(hit["position"].y-h)<0.025
    print("MP01_4_AGRICULTURE: ","PASS" if ok else "FAIL"," orchard=",planted)
    quit(0 if ok else 1)
