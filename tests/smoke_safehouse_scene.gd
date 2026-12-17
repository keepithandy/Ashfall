extends SceneTree
## V5.2 isolated police architecture and furniture review. Full facility regression remains in smoke_police_station_asset.
const LEVEL = preload("res://scenes/levels/ashfall_safehouse.tscn")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    var level := LEVEL.instantiate()
    root.add_child(level)
    await physics_frame
    await process_frame
    check(level.name=="PoliceStationReview","Review scene root changed")
    check(level.is_physics_processing(),"Review physics disabled")
    check(level.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Review camera missing")
    check((level.get_node("Player") as Node3D).position.z>5.0,"Review spawn not outside")
    var interior := level.get_node_or_null("PoliceStation/Interiors")
    check(interior!=null and interior.get_child_count()==4,"Unexpected interior content")
    var partitions := level.get_node_or_null("PoliceStation/Interiors/Partitions")
    check(partitions!=null and partitions.get_child_count()==16,"V2 partition count changed")
    if partitions!=null:
        for child in partitions.get_children():
            var wall := child as StaticBody3D
            check(wall!=null and wall.get_node_or_null("Collision") is CollisionShape3D,"Partition missing collision: "+str(child.name))
    var station := level.get_node("PoliceStation") as Node3D
    var space := station.get_world_3d().direct_space_state
    var finishes := station.get_node_or_null("Interiors/Finishes")
    check(finishes!=null,"V4 finishes missing")
    if finishes!=null:
        check(finishes.find_children("*","CollisionObject3D",true,false).is_empty(),"Finish geometry introduced collision bodies")
        for spec in [["Flooring",1],["Thresholds",5],["Skirting",48],["CeilingTrim",60],["WindowReveals",10]]:
            var group := finishes.get_node_or_null(str(spec[0]))
            check(group!=null and group.get_child_count()==int(spec[1]),"V4 finish group mismatch: "+str(spec[0]))
        for child in finishes.get_node("Flooring").get_children():
            var plate := child as MeshInstance3D
            check(plate!=null and plate.mesh is BoxMesh,"Floor finish plate missing")
            if plate!=null and plate.mesh is BoxMesh:
                var box := plate.mesh as BoxMesh
                check(is_equal_approx(plate.position.y+box.size.y*0.5,0.004),"Floor finish is not flush: "+str(child.name))
        for child in finishes.get_node("WindowReveals").get_children():
            check(child.get_child_count()==4,"Incomplete window reveal: "+str(child.name))
        for marker in ["Lobby","Dispatch","Staff","Records","Washroom","Corridor"]:
            var at := (station.get_node("PlacementMarkers/"+marker) as Node3D).global_position
            var ground_ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.5,at-Vector3.UP*0.5,1)
            var floor_hit := space.intersect_ray(ground_ray)
            check(not floor_hit.is_empty() and is_zero_approx(float((floor_hit.get("position",Vector3.UP) as Vector3).y)),"Floor collision height changed: "+marker)
    _check_reception_counter(station,space)
    _check_dispatch_desk(station,space)
    _check_exterior_realism(station,space)
    _check_roof_and_masonry(station)
    _check_atmosphere_finishes(station)
    _check_landing_seams(station,space)
    var road := level.get_node("ReviewLot/Road") as MeshInstance3D
    var forecourt := level.get_node("ReviewLot/Forecourt") as MeshInstance3D
    var road_box := road.mesh as BoxMesh
    var court_box := forecourt.mesh as BoxMesh
    check(is_equal_approx(forecourt.position.z+court_box.size.z*0.5,road.position.z-road_box.size.z*0.5),"Road/forecourt surfaces overlap or separate")
    check(is_equal_approx(forecourt.position.y+court_box.size.y*0.5,road.position.y+road_box.size.y*0.5),"Road/forecourt height mismatch")
    # Low rays cross the five open door assemblies; high rays must hit their headers.
    _check_opening(space,Vector3(-0.85, 1, -2.65),Vector3(-1.65, 1, -2.65),"Staff")
    _check_opening(space,Vector3(-0.85, 1, 2.65),Vector3(-1.65, 1, 2.65),"Lobby")
    _check_opening(space,Vector3(0.85, 1, -2.65),Vector3(1.65, 1, -2.65),"Records")
    _check_opening(space,Vector3(0.85, 1, 0.35),Vector3(1.65, 1, 0.35),"Dispatch")
    _check_opening(space,Vector3(0.85, 1, 3.35),Vector3(1.65, 1, 3.35),"Washroom")
    for x in [-0.7,0.0,0.7]:
        var aisle := PhysicsRayQueryParameters3D.create(Vector3(x,1.0,-3.9),Vector3(x,1.0,3.9),1)
        check(space.intersect_ray(aisle).is_empty(),"Central aisle obstructed")
    for marker_name in ["Lobby","Dispatch","Staff","Records","Washroom","Corridor"]:
        check(station.get_node_or_null("PlacementMarkers/"+marker_name) is Marker3D,"Room marker missing: "+marker_name)
    for path in ["FacilityServices","Infrastructure","PS7Abandonment/Lobby","PS8EnvironmentalRealism/OldHeating","PS9QuietHorror/Records","PS9QuietHorror/GroundLitter","PS10Architecture/Fixtures"]:
        check(level.get_node_or_null("PoliceStation/"+path)==null,"Interior content remained: "+path)
    for path in ["Foundation","Ceiling","RoofDeck"]:
        var body := level.get_node_or_null("PoliceStation/BuildingShell/"+path)
        check(body is StaticBody3D and body.get_node_or_null("Collision") is CollisionShape3D,"Structural collision missing: "+path)
    for path in ["FrontWest","FrontEast","Rear"]:
        var hinge := level.get_node_or_null("PoliceStation/EntranceDetails/"+path)
        check(hinge!=null and hinge.has_method("request_toggle"),"Entrance door missing: "+path)
        if hinge!=null:
            var leaf := hinge.get_node_or_null("Leaf")
            check(leaf is AnimatableBody3D and leaf.has_meta(METADATA.POLICE_STATION_DOOR),"Entrance door collision/metadata missing: "+path)
    _check_institutional_doors(station)
    var door_paths := ["EntranceDetails/FrontWest", "EntranceDetails/FrontEast", "EntranceDetails/Rear", "Interiors/Doors/Staff", "Interiors/Doors/Records", "Interiors/Doors/Dispatch", "Interiors/Doors/Washroom", "Interiors/Doors/LobbySouth", "Interiors/Doors/LobbyNorth"]
    for door_path in door_paths:
        var hinge := station.get_node_or_null(door_path)
        check(hinge!=null and hinge.has_method("request_toggle"),"Door missing: "+door_path)
        if hinge==null:
            continue
        var leaf := hinge.get_node_or_null("Leaf") as AnimatableBody3D
        check(leaf!=null and leaf.has_meta(METADATA.POLICE_STATION_DOOR),"Door collision/metadata missing: "+door_path)
        var model := hinge.get_node_or_null("Leaf/Model") as MeshInstance3D
        check(model!=null and model.mesh is ArrayMesh,"Door lacks authored mesh: "+door_path)
        for part in ["LeverSet","LockCylinder","Hinge0","Hinge1","Hinge2"]:
            check(hinge.get_node_or_null("Leaf/"+part) is MeshInstance3D,"Missing door hardware: "+door_path+"/"+part)
        check(hinge.get_node_or_null("Leaf/MortiseLatch") is MeshInstance3D or hinge.get_node_or_null("Leaf/MeetingStrike") is MeshInstance3D,"Missing latch/strike: "+door_path)
        check(bool(hinge.get("opened")),"Door did not start open: "+door_path)
        check(str(hinge.call("request_toggle")).contains("Closing"),"Door refused clear closing sweep: "+door_path)
        await _settle(hinge)
        check(not bool(hinge.get("opened")) and not bool(hinge.get("moving")),"Door did not close: "+door_path)
        hinge.set("locked",true)
        check(str(hinge.call("request_toggle")).contains("locked"),"Lock state ignored: "+door_path)
        hinge.set("locked",false)
        check(str(hinge.call("request_toggle")).contains("Opening"),"Door refused clear opening sweep: "+door_path)
        await _settle(hinge)
        check(bool(hinge.get("opened")) and not bool(hinge.get("moving")),"Door did not reopen: "+door_path)
    var player := level.get_node("Player") as CharacterBody3D
    var original := player.global_position
    player.set_physics_process(false)
    player.global_position = Vector3(-1.75,0.02,-2.77)
    await physics_frame
    await process_frame
    var staff := station.get_node("Interiors/Doors/Staff")
    check(str(staff.call("request_toggle")).contains("blocked"),"Door sweep did not reject character")
    player.global_position = original
    player.set_physics_process(true)
    # Keep shadow-casting structural geometry separate from single-sided surface finishes.
    var plaster_count := 0
    for child in station.get_node("BuildingShell").find_children("InteriorPlaster","MeshInstance3D",true,false):
        var face := child as MeshInstance3D
        plaster_count += 1
        check(face.mesh is QuadMesh and face.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Plaster must be a single non-shadow-casting surface")
        check(is_equal_approx(absf(face.position.z),0.132),"Plaster face clearance changed")
    check(plaster_count==38,"Plaster coverage changed")
    for finish_mesh in station.get_node("Interiors/Finishes").find_children("*","MeshInstance3D",true,false):
        check((finish_mesh as MeshInstance3D).cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Thin finish casts duplicate shadow")
    var flashlight := level.get_node("Player/Head/Flashlight") as SpotLight3D
    var daylight := level.get_node("Daylight") as DirectionalLight3D
    var review_camera := level.get_node("Player/Head/Camera3D") as Camera3D
    check(flashlight.shadow_enabled and flashlight.shadow_bias>=0.09-0.0001 and flashlight.shadow_normal_bias>=2.0,"Flashlight shadow tuning missing")
    check(daylight.shadow_enabled and daylight.directional_shadow_max_distance<=32.0,"Review sun shadow range changed")
    check(review_camera.far<=80.0 and review_camera.near>=0.10-0.0001,"Review depth precision changed")
    level.call("set_flashlight_shadows",false)
    check(not flashlight.shadow_enabled,"Shadow comparison toggle failed")
    level.call("set_flashlight_shadows",true)
    check(flashlight.shadow_enabled,"Shadow comparison restore failed")
    level.call("set_night_review",true)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.12),"Night review failed")
    level.call("set_night_review",false)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.65),"Day review restore failed")
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.queue_free()
    await process_frame
    check(not is_instance_valid(level),"Review fixture remained alive")
    print("ASHFALL_SAFEHOUSE_V7: ","PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)

func _check_opening(space: PhysicsDirectSpaceState3D,from: Vector3,to: Vector3,room: String) -> void:
    var low := PhysicsRayQueryParameters3D.create(from,to,1)
    check(space.intersect_ray(low).is_empty(),"Opening obstructed: "+room)
    var high := PhysicsRayQueryParameters3D.create(from+Vector3.UP*1.45,to+Vector3.UP*1.45,1)
    check(not space.intersect_ray(high).is_empty(),"Door header missing: "+room)

func _settle(hinge: Node) -> void:
    for frame in range(120):
        await physics_frame
        if not bool(hinge.get("moving")):
            break

# The previous landing meshes overlapped the foundation top by 120/125 mm.
# Test actual visual and physical slab extents, not authored constants alone.
func _check_landing_seams(station: Node3D,space: PhysicsDirectSpaceState3D) -> void:
    var slab_paths := ["EntranceDetails/RearLanding","BuildingShell/Foundation","EntranceDetails/FrontLanding","EntranceDetails/ApproachPaving"]
    var previous_end := 0.0
    for index in range(slab_paths.size()):
        var body := station.get_node(slab_paths[index]) as StaticBody3D
        var model := body.get_node("Mesh") as MeshInstance3D
        var collider := body.get_node("Collision") as CollisionShape3D
        var box := model.mesh as BoxMesh
        var shape := collider.shape as BoxShape3D
        check(box!=null and shape!=null,"Landing requires box geometry: "+str(body.name))
        if box==null or shape==null:
            return
        check(box.size.is_equal_approx(shape.size) and model.position.is_equal_approx(collider.position),"Landing visual/collision mismatch: "+str(body.name))
        var start := model.global_position.z-box.size.z*0.5
        var end := model.global_position.z+box.size.z*0.5
        check(is_zero_approx(model.global_position.y+box.size.y*0.5),"Landing top is not flush: "+str(body.name))
        if index>0:
            check(absf(start-previous_end)<0.0001,"Landing seam gap or coplanar overlap: "+str(body.name))
        previous_end = end
        for z in [start+0.025,end-0.025]:
            var ray := PhysicsRayQueryParameters3D.create(Vector3(0,0.12,z),Vector3(0,-0.15,z),1)
            var hit := space.intersect_ray(ray)
            check(hit.get("collider")==body and absf(float((hit.get("position",Vector3.UP) as Vector3).y))<0.001,"Landing collision seam incorrect: "+str(body.name))

func _check_atmosphere_finishes(station: Node3D) -> void:
    var foundation := station.get_node("BuildingShell/Foundation/Mesh") as MeshInstance3D
    var ceiling := station.get_node("BuildingShell/Ceiling/Mesh") as MeshInstance3D
    var washroom := station.get_node("Interiors/Finishes/Flooring/Washroom") as MeshInstance3D
    for spec in [[foundation,0],[ceiling,2],[washroom,1]]:
        var mesh := spec[0] as MeshInstance3D
        var mat := mesh.get_active_material(0) as ShaderMaterial
        check(mat!=null and mat.shader.resource_path=="res://assets/shaders/police_station_surfaces.gdshader","Original PS8 surface material missing: "+str(mesh.name))
        if mat!=null:
            check(int(mat.get_shader_parameter("surface_kind"))==int(spec[1]),"Original PS8 surface kind changed: "+str(mesh.name))
    for node in station.get_node("BuildingShell").find_children("InteriorPlaster","MeshInstance3D",true,false):
        _check_legacy_wall(node as MeshInstance3D)
    for wall in station.get_node("Interiors/Partitions").get_children():
        _check_legacy_wall(wall.get_node("Mesh") as MeshInstance3D)

func _check_legacy_wall(mesh: MeshInstance3D) -> void:
    var mat := mesh.get_active_material(0) as ShaderMaterial
    check(mat!=null and mat.shader.resource_path=="res://assets/shaders/police_station_weathered.gdshader","Original PS7/PS9 wall shader missing: "+str(mesh.get_path()))
    if mat!=null:
        var photo := mat.get_shader_parameter("albedo_map") as Texture2D
        check(photo!=null and photo.resource_path=="res://assets/materials/grey_plaster/albedo.jpg","Original plaster texture missing: "+str(mesh.get_path()))
        check(is_zero_approx(float(mat.get_shader_parameter("exterior"))),"Interior wall using exterior material")

func _check_exterior_realism(station: Node3D,space: PhysicsDirectSpaceState3D) -> void:
    var canopy := station.get_node("EntranceDetails/FrontCanopy") as StaticBody3D
    var model := canopy.get_node("Mesh") as MeshInstance3D
    var signboard := station.get_node("EntranceDetails/FrontSignBacking") as MeshInstance3D
    var title := station.get_node("EntranceDetails/DepartmentName") as Label3D
    check(model.mesh is ArrayMesh,"Canopy folded steel model missing")
    check(canopy.rotation.x>0.10 and canopy.rotation.x<0.20,"Canopy drainage fall missing")
    check(signboard.position.y-(signboard.mesh as BoxMesh).size.y*0.5>canopy.position.y+0.10,"Sign overlaps canopy")
    check(title.position.y==signboard.position.y and title.pixel_size>=0.0035,"Sign label placement changed")
    for detail in ["FrontBeam","WallLedger","Rafter0","Rafter1","Rafter2","FrontFlashing","GutterBottom","GutterWall0","GutterWall1"]:
        check(canopy.get_node_or_null(detail) is MeshInstance3D,"Canopy construction detail missing: "+detail)
    for post_name in ["CanopyPost0","CanopyPost2"]:
        var post := station.get_node("EntranceDetails/"+post_name) as StaticBody3D
        var post_mesh := post.get_node("Mesh") as MeshInstance3D
        var post_shape := post.get_node("Collision") as CollisionShape3D
        check((post_mesh.mesh as BoxMesh).size.is_equal_approx((post_shape.shape as BoxShape3D).size),"Post visual/collision mismatch")
    for x in [-0.6,0.0,0.6]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(x,1.65,7.0),Vector3(x,1.65,5.1),1)
        check(space.intersect_ray(ray).is_empty(),"Exterior approach obstructed")

func _check_roof_and_masonry(station: Node3D) -> void:
    var roof_group := station.get_node("EntranceDetails/PS2Exterior")
    var roof := roof_group.get_node_or_null("StandingSeamRoof") as MeshInstance3D
    check(roof!=null and roof.mesh is ArrayMesh,"Standing seam roof mesh missing")
    if roof!=null and roof.mesh is ArrayMesh:
        var bounds := roof.mesh.get_aabb()
        check(bounds.size.x>13.8 and bounds.size.z>9.7 and bounds.size.y>0.17,"Roof profile dimensions changed")
    check(roof_group.find_children("RoofStandingSeam*","MeshInstance3D",false,false).is_empty(),"Old overlapping seam bars remain")
    for side in range(2):
        check(station.get_node_or_null("EntranceDetails/RearBaseCourse"+str(side)) is MeshInstance3D,"Rear masonry base course missing")
        for end in range(2):
            check(roof_group.get_node_or_null("DrainFrame"+str(side)+str(end)) is MeshInstance3D,"Roof drainage detail missing")
    var wall_count := 0
    for child in station.get_node("BuildingShell").get_children():
        var name_text := str(child.name)
        if not (name_text.begins_with("Front") or name_text.begins_with("Rear") or name_text.begins_with("West") or name_text.begins_with("East")):
            continue
        if not ("Pier" in name_text or "Sill" in name_text or "Lintel" in name_text) or not child is StaticBody3D:
            continue
        var model := child.get_node("Mesh") as MeshInstance3D
        var material := model.get_active_material(0) as ShaderMaterial
        check(material!=null and material.shader.resource_path=="res://assets/shaders/police_station_review_masonry.gdshader","Exterior masonry material missing: "+name_text)
        wall_count += 1
    check(wall_count==34,"Exterior masonry coverage changed")

func _check_institutional_doors(station: Node3D) -> void:
    for frame_name in ["StaffFrame","RecordsFrame","DispatchFrame","WashroomFrame","LobbyFrame"]:
        var frame_model := station.get_node("Interiors/Doors/"+frame_name+"/Model") as MeshInstance3D
        _check_enamel_coating(frame_model.get_active_material(0) as ShaderMaterial,frame_name)
        check(frame_model.get_parent().get_node_or_null("AgeFix_A_L_0") is MeshInstance3D,"Frame fasteners missing: "+frame_name)
    var roles := {"Staff":"staff","Records":"records","Dispatch":"dispatch","Washroom":"washroom","LobbySouth":"lobby","LobbyNorth":"lobby"}
    var plaque_paths := {"Staff":"res://assets/textures/signs/police_door_staff.svg","Records":"res://assets/textures/signs/police_door_records.svg","Dispatch":"res://assets/textures/signs/police_door_dispatch.svg","Washroom":"res://assets/textures/signs/police_door_washroom.svg"}
    for door_name in roles:
        var leaf := station.get_node("Interiors/Doors/"+door_name+"/Leaf")
        var model := leaf.get_node("Model") as MeshInstance3D
        var collision := leaf.get_node("Collision") as CollisionShape3D
        var shape := collision.shape as BoxShape3D
        check(model.mesh.resource_path.ends_with("/institutional_"+str(roles[door_name])+".obj"),"Wrong institutional door: "+door_name)
        check(model.get_active_material(0) is ShaderMaterial,"Door coating missing: "+door_name)
        var paint := model.get_active_material(0) as ShaderMaterial
        _check_enamel_coating(paint,door_name)
        var bounds := model.mesh.get_aabb()
        check(absf(bounds.size.x-shape.size.x)<0.002 and absf(bounds.size.y-shape.size.y)<0.002 and bounds.size.z<=shape.size.z+0.02,"Door model exceeds sweep dimensions: "+door_name)
        var glazed: bool = door_name=="Dispatch" or door_name.begins_with("Lobby")
        check((leaf.get_node_or_null("VisionGlass") is MeshInstance3D)==glazed,"Door glazing mismatch: "+door_name)
        for side in range(2):
            check(leaf.get_node_or_null("KickPlate"+str(side)) is MeshInstance3D,"Kick plate missing: "+door_name)
            if not door_name.begins_with("Lobby"):
                var plaque := leaf.get_node_or_null("RoomLabel"+str(side)) as MeshInstance3D
                check(plaque!=null and plaque.mesh is QuadMesh,"Physical room identification missing: "+door_name)
                if plaque!=null and plaque.mesh is QuadMesh:
                    var finish := plaque.get_active_material(0) as StandardMaterial3D
                    check(finish!=null and finish.albedo_texture!=null and finish.albedo_texture.resource_path == str(plaque_paths[door_name]),"Weathered plaque texture missing: "+door_name)

func _check_enamel_coating(paint: ShaderMaterial,part_name: String) -> void:
    check(paint!=null,"Institutional enamel missing: "+part_name)
    if paint==null:
        return
    check(paint.shader.resource_path=="res://assets/shaders/police_station_door_age.gdshader","Wrong local-space ageing shader: "+part_name)
    var base := "res://assets/materials/safehouse/institutional_enamel/"
    for spec in [["enamel_albedo","albedo.png"],["enamel_roughness","roughness.png"],["enamel_normal","normal.png"]]:
        var tex := paint.get_shader_parameter(spec[0]) as Texture2D
        check(tex!=null and tex.resource_path==base+str(spec[1]),"Wrong enamel texture: "+part_name+"/"+str(spec[1]))
        if tex!=null:
            check(tex.get_width()==256 and tex.get_height()==256,"Enamel texture size changed: "+part_name)
    check(float(paint.get_shader_parameter("wear"))>0.0 and float(paint.get_shader_parameter("wear"))<=1.0,"Invalid weathering amount: "+part_name)

func _check_reception_counter(station: Node3D,space: PhysicsDirectSpaceState3D) -> void:
    var furniture := station.get_node("Interiors/Furniture")
    check(furniture.get_child_count()==2,"V5.2 should contain reception counter and dispatch desk only")
    var counter := furniture.get_node("ReceptionCounter") as StaticBody3D
    check(counter!=null,"Reception counter missing")
    if counter==null:
        return
    for name_text in ["Body","Worktop","Metal"]:
        var model := counter.get_node(name_text) as MeshInstance3D
        check(model!=null and model.mesh is ArrayMesh,"Reception counter authored mesh missing: "+name_text)
    check(counter.find_children("*","CollisionShape3D",false,false).size()==6,"Counter collision component count changed")
    var public_ray := PhysicsRayQueryParameters3D.create(Vector3(-4.5,0.55,1.98),Vector3(-4.5,0.55,0.9),1)
    check(space.intersect_ray(public_ray).get("collider")==counter,"Counter public fascia not solid")
    var knee_ray := PhysicsRayQueryParameters3D.create(Vector3(-4.5,0.48,-0.25),Vector3(-4.5,0.48,0.92),1)
    check(space.intersect_ray(knee_ray).is_empty(),"Staff knee space obstructed")
    for x in [-6.20,-2.85]:
        var walk_ray := PhysicsRayQueryParameters3D.create(Vector3(x,0.55,-0.25),Vector3(x,0.55,1.98),1)
        check(space.intersect_ray(walk_ray).is_empty(),"Counter side access obstructed")

func _check_dispatch_desk(station: Node3D,space: PhysicsDirectSpaceState3D) -> void:
    var desk := station.get_node("Interiors/Furniture/DispatchDesk") as StaticBody3D
    check(desk!=null,"Dispatch desk missing")
    if desk==null:
        return
    for part_name in ["Laminate","Steel","Hardware"]:
        var mesh := desk.get_node(part_name) as MeshInstance3D
        check(mesh!=null and mesh.mesh is ArrayMesh,"Office desk authored mesh missing: "+part_name)
    check(desk.find_children("*","CollisionShape3D",false,false).size()==7,"Desk collision component count changed")
    for marker_name in ["OperatorApproach","VisitorApproach","ChairPosition"]:
        check(desk.get_node_or_null(marker_name) is Marker3D,"Desk placement marker missing: "+marker_name)
    var top_ray := PhysicsRayQueryParameters3D.create(Vector3(5.0,1.10,1.25),Vector3(5.0,0.60,1.25),1)
    check(space.intersect_ray(top_ray).get("collider")==desk,"Desk worktop not solid")
    var knee_ray := PhysicsRayQueryParameters3D.create(Vector3(4.78,0.40,0.40),Vector3(4.78,0.40,1.25),1)
    check(space.intersect_ray(knee_ray).is_empty(),"Desk knee space obstructed")
    var pedestal_ray := PhysicsRayQueryParameters3D.create(Vector3(5.515,0.40,0.40),Vector3(5.515,0.40,1.25),1)
    check(space.intersect_ray(pedestal_ray).get("collider")==desk,"Desk drawer pedestal not solid")
    for x in [3.8,6.18]:
        var walk_ray := PhysicsRayQueryParameters3D.create(Vector3(x,0.55,0.35),Vector3(x,0.55,2.16),1)
        check(space.intersect_ray(walk_ray).is_empty(),"Desk side access obstructed")
