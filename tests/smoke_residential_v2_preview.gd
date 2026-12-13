extends SceneTree
# godot --headless --path . --script tests/smoke_residential_v2_preview.gd
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func require(ok: bool,message: String) -> void:
    if not ok:
        failures.append(message)

func _run() -> void:
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    if DisplayServer.get_name()=="headless":
        OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    for i in range(30):
        await physics_frame
    var houses := level.get_node("Houses")
    var house := houses.get_node_or_null("WornWhiteHouse") as Node3D
    var interiors := level.get_node("InteriorFinishing")
    require(houses.get_child_count()==12,"Residence count changed")
    require(bool(interiors.get("residential_v2_active")),"Default V2 residence did not install")
    require(int(interiors.get("houses_finished"))==12,"Interior build incomplete")
    require(house!=null and house.has_node("BuiltCottage") and not house.has_node("InteriorFinish"),"Duplicate or missing house shell")
    if house!=null and house.has_node("BuiltCottage"):
        require(bool(house.get_meta("residential_v2_active",false)),"V2 installation receipt missing")
        var bed := house.get_node_or_null("BuiltCottage/Bedroom/BedFrame") as StaticBody3D
        require(bed!=null and str(bed.get_meta("bedroom_finish_revision",""))=="woven_quilt_joinery_v1","V2 bed finish missing")
        var finish := house.get_node_or_null("BuiltCottage/Bedroom/BedroomFinish")
        require(finish!=null and finish.find_children("*","CollisionObject3D",true,false).is_empty(),"V2 bed details missing or added collision")
        var cabinets: Dictionary = interiors.get("operable_cabinets")
        var cabinet = cabinets.get("cabinet_WornWhiteHouse")
        require(cabinets.size()==12 and is_instance_valid(cabinet) and house.is_ancestor_of(cabinet),"Residential stock registry incorrect")
        var doors: Dictionary = interiors.get("operable_entry_doors")
        for label in ["front","rear","kitchen","living","bedroom","bathroom"]:
            var id: String = "door_entry_WornWhiteHouse_"+str(label)
            require(doors.has(id) and house.is_ancestor_of(doors[id]),"Door registry missing: "+id)
            if doors.has(id):
                var leaf := (doors[id] as Node3D).get_node("Leaf")
                require(str(leaf.get_meta("door_finish_revision",""))=="panel_joinery_v3" and leaf.has_node("PanelJoinery"),"Door finish missing: "+id)
                require(leaf.get_node("PanelJoinery").find_children("*","CollisionObject3D",true,false).is_empty(),"Door detail changed collision")
        var windows := house.get_node_or_null("BuiltCottage/InteriorWindowFinish")
        require(windows!=null and int(windows.get_meta("window_count",0))==4,"Missing interior window reveals")
        var bath := house.get_node_or_null("BuiltCottage/Bathroom")
        require(bath!=null and str(bath.get_meta("washroom_finish_revision",""))=="tiled_wet_room_v2","Missing detailed bathroom")
        if bath!=null:
            require(bath.has_node("CeramicFloor/CeramicTileFaces") and bath.has_node("BathWallTiles/CeramicTileFaces"),"Bathroom tile geometry missing")
            var tub := bath.get_node("Bathtub")
            require(str(tub.get_meta("bath_finish_revision",""))=="pressed_enamel_v2" and tub.has_node("EnamelBathFinish"),"Bath finish missing")
            require(tub.get_node("EnamelBathFinish").find_children("*","CollisionObject3D",true,false).is_empty(),"Bath added collision")
        var sink := house.get_node_or_null("BuiltCottage/KitchenDining/KitchenSinkCabinet")
        require(sink!=null and str(sink.get_meta("kitchen_finish_revision",""))=="domestic_joinery_v2","Missing kitchen finish")
        require(house.has_node("BuiltCottage/InteriorJoinery"),"Missing room joinery")
        var built := house.get_node("BuiltCottage")
        require(str(built.get_meta("room_finish_revision",""))=="five_room_surfaces_v1","Room material refit missing")
        var faces: Dictionary = built.get_meta("room_finish_faces",{})
        for room in ["hall","kitchen","living","bedroom","bathroom"]:
            require(int(faces.get(room,0))>0,"No finished wall faces for "+room)
        require(int(built.get_meta("room_finish_walls",0))>=20,"Incomplete wall surface coverage")
        for node in built.find_children("*","MeshInstance3D",true,false):
            var wall := node as MeshInstance3D
            if bool(wall.get_meta("room_surface_finish",false)):
                require(wall.mesh is ArrayMesh and wall.material_override==null,"Wall surface is not structural")
                require(wall.get_parent() is StaticBody3D and wall.get_parent().get_child(0) is CollisionShape3D,"Original wall collision lost")
        var audio := level.get_node("EnvironmentalAudio")
        audio.call("_location",house.to_global(Vector3(2.4,0.02,-2.0)))
        require(bool(audio.get("inside")) and str(audio.get("current_surface"))=="concrete","Bathroom audio classification")
        audio.call("_location",house.to_global(Vector3(0,0.02,0)))
        require(bool(audio.get("inside")) and str(audio.get("current_surface"))=="wood","Hall audio classification")
        require(str(interiors.call("toggle_unpowered_switch","switch_WornWhiteHouse"))=="Switch clicked. No power.","Switch dispatch failed")
    require(bool(level.get_node("FieldExpedition").get("ready_for_play")),"Expedition installation failed")
    for failure in failures:
        push_error(failure)
    print("ASHFALL_RESIDENTIAL_V2_LIVE_TEST: ","PASS" if failures.is_empty() else "FAIL"," failures=",failures.size())
    level.queue_free()
    await process_frame
    quit(0 if failures.is_empty() else 1)
