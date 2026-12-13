extends SceneTree
const LEVEL = preload("res://scenes/levels/ashfall_safehouse_legacy_hub.tscn")
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _run() -> void:
    var level := LEVEL.instantiate()
    # Never open or mutate the real player profile in smoke tests.
    level.set("recovery_path","user://safehouse_scene_smoke_"+str(Time.get_ticks_usec()))
    root.add_child(level)
    await physics_frame
    await physics_frame
    check(level.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Safehouse camera missing")
    var production := level.get_node_or_null("VisualProduction")
    check(production!=null and production.get_child_count()>=60,"Visual production detailing missing")
    for path in ["Rooms/Medical/CotMattress/Mesh","Rooms/Quarters/BunkAMattress/Mesh","Rooms/Quarters/BunkAPillow","Rooms/Quarters/BunkABlanket"]:
        var visual := level.get_node_or_null(path) as MeshInstance3D
        check(visual!=null and visual.mesh is ArrayMesh and visual.material_override!=null,"Production bedding mesh/material missing: "+path)
    var refinement := level.get_node_or_null("FidelityRefinement")
    check(refinement!=null and refinement.get_child_count()>=20,"Fidelity structure missing")
    for path in ["Rooms/Medical/CotFrame/Mesh","Rooms/Quarters/Detail/PersonalMug","Rooms/Quarters/Detail/Thermos","Rooms/Quarters/Detail/CanvasKitBag","Rooms/Operations/Radio"]:
        var detail_mesh := level.get_node_or_null(path) as MeshInstance3D
        check(detail_mesh!=null and detail_mesh.mesh is ArrayMesh and detail_mesh.material_override!=null,"Fidelity model missing: "+path)
    var player := level.get_node("Player") as CharacterBody3D
    var camera := player.get_node("Head/Camera3D") as Camera3D
    check(level.call("room_at",Vector3.ZERO)=="CENTRAL CORRIDOR","Corridor identification failed")
    for room in ["Storage","Workshop","Trade","Medical","Quarters","Operations"]:
        var controls := level.get_node_or_null("RoomControls/"+room) as Node3D
        check(controls!=null,"Missing room controls: "+room)
        if controls!=null:
            var outside := controls.global_position+Vector3(2,0,0)
            check(bool(controls.get("target_open")) and is_equal_approx(float(controls.get("fraction")),1.0),"Initial door not open: "+room)
            controls.call("toggle_door",controls.global_position)
            check(bool(controls.get("target_open")),"Occupied doorway accepted close: "+room)
            check(str(controls.get("door_status"))=="blocked","Blocked indicator missing: "+room)
            controls.call("toggle_door",outside)
            controls.call("advance",1.0,outside)
            check(not bool(controls.get("target_open")) and is_zero_approx(float(controls.get("fraction"))),"Door did not close: "+room)
            controls.call("advance",1.3,outside)
            check(str(controls.get("door_status"))=="closed","Closed indicator missing: "+room)
            controls.call("advance",0.1,controls.global_position)
            check(not bool(controls.get("target_open")) and is_zero_approx(float(controls.get("fraction"))),"Closed door opened automatically: "+room)
            controls.call("toggle_door",outside)
            controls.call("advance",1.0,outside)
            controls.call("toggle_door",outside)
            controls.call("advance",0.2,outside)
            var closing_fraction := float(controls.get("fraction"))
            check(closing_fraction>0.0 and closing_fraction<1.0,"Door did not animate: "+room)
            controls.call("advance",0.1,controls.global_position)
            check(bool(controls.get("target_open")) and float(controls.get("fraction"))>closing_fraction,"Door did not reopen on obstruction: "+room)
            controls.call("advance",1.0,outside)
            check(is_equal_approx(float(controls.get("fraction")),1.0),"Door did not reopen fully: "+room)
            controls.call("advance",1.3,outside)
            check(str(controls.get("door_status"))=="open","Open indicator missing: "+room)
            controls.call("toggle_light")
            check(not (level.get_node("Rooms/"+room+"/TaskLight") as OmniLight3D).visible,"Light failed to switch off: "+room)
            check(str(controls.get("light_status"))=="off","Light switch indicator missing: "+room)
            controls.call("toggle_light")
            check((level.get_node("Rooms/"+room+"/TaskLight") as OmniLight3D).visible,"Light failed to restore: "+room)
        var station := level.get_node_or_null("Rooms/"+room+"/Station") as StaticBody3D
        check(station!=null and station.has_meta("safehouse_station"),"Station missing: "+room)
        if station!=null:
            var id := str(station.get_meta("safehouse_station"))
            var approach := level.get_node_or_null("Rooms/"+room+"/Approach") as Marker3D
            check(approach!=null,"Approach marker missing: "+room)
            if approach!=null:
                player.set("controls_locked",true)
                player.global_position = approach.global_position
                player.velocity = Vector3.ZERO
                await physics_frame
                camera.look_at(station.global_position+Vector3(0,1.12,0),Vector3.UP)
                check(level.call("_station_at_look")==id,"Station ray obstructed: "+room)
            level.call("_open_station",id)
            check(str(level.get("active_station"))==id and bool(level.get_node("Player").get("controls_locked")),"Station modal failed: "+room)
            level.call("_close_station")
            check(str(level.get("active_station")).is_empty() and not bool(level.get_node("Player").get("controls_locked")),"Station close failed: "+room)
    var utility := level.get_node("Infrastructure")
    var arrival := level.get_node("RoomControls/Arrival")
    check(level.call("room_at",Vector3(0,0,11.5))=="ARRIVAL VESTIBULE","Arrival room missing")
    check(level.call("room_at",Vector3(-5,0,10))=="UTILITY ROOM","Utility room missing")
    check(level.call("room_at",Vector3(5,0,8.5))=="WASHROOM","Washroom missing")
    check(level.call("room_at",Vector3(5,0,11.5))=="KITCHENETTE","Kitchen missing")
    var storage_controls := level.get_node("RoomControls/Storage")
    storage_controls.call("toggle_light")
    utility.call("toggle","wash_tap")
    utility.call("toggle","kitchen_tap")
    check((level.get_node("Infrastructure/Washroom/WaterFlow") as MeshInstance3D).visible and (level.get_node("Infrastructure/Kitchen/WaterFlow") as MeshInstance3D).visible,"Water flow indicators missing")
    check(bool(utility.get("wash_tap")) and bool(utility.get("kitchen_tap")),"Independent taps failed")
    utility.call("toggle","power")
    check(is_equal_approx(float(utility.get("backup_target")),0.58),"Backup target failed")
    utility.call("_physics_process",0.1)
    check(float(utility.get("backup_energy"))>0.18 and float(utility.get("backup_energy"))<0.58,"Backup ramp skipped")
    utility.call("_physics_process",1.0)
    check(is_equal_approx(float(utility.get("backup_energy")),0.58),"Backup ramp failed")
    check(not bool(utility.call("fan_running")) and not bool(utility.call("pump_running")),"Power did not disable utilities")
    check(not bool(level.get_node("SafehouseAudio").get("electrical_active")),"Power loss left transformer audio active")
    check(not bool(utility.get("wash_tap")) and not bool(utility.get("kitchen_tap")),"Power loss left taps open")
    check(not (level.get_node("Rooms/Storage/TaskLight") as OmniLight3D).visible,"Room circuit still powered")
    for room_name in ["Utility","Washroom","Kitchen"]:
        var lens := level.get_node("Infrastructure/"+room_name+"/Luminaire") as MeshInstance3D
        check(lens.material_override==utility.get("fixture_dark"),"Unpowered fixture still lit: "+room_name)
    check((level.get_node("HallLight2") as OmniLight3D).visible and (level.get_node("Infrastructure/Vestibule/TaskLight") as OmniLight3D).visible,"Emergency lighting failed")
    utility.call("toggle","wash_tap")
    check(not bool(utility.get("wash_tap")),"Unpowered tap accepted")
    utility.call("toggle","power")
    check(bool(utility.call("fan_running")) and bool(utility.call("pump_running")),"Power restore failed")
    utility.call("_physics_process",1.0)
    check(is_equal_approx(float(utility.get("backup_energy")),0.18),"Backup standby failed")
    check(bool(level.get_node("SafehouseAudio").get("electrical_active")),"Power restore did not activate transformer audio")
    check(not (level.get_node("Rooms/Storage/TaskLight") as OmniLight3D).visible,"Local light switch preference was lost")
    check((level.get_node("Rooms/Workshop/TaskLight") as OmniLight3D).visible,"Room lights did not restore")
    for room_name in ["Utility","Washroom","Kitchen"]:
        var lens := level.get_node("Infrastructure/"+room_name+"/Luminaire") as MeshInstance3D
        check(lens.material_override==utility.get("fixture_lit"),"Powered fixture lens did not restore: "+room_name)
    storage_controls.call("toggle_light")
    check(not bool(utility.get("wash_tap")),"Tap restarted automatically")
    utility.call("toggle","pump")
    check(not bool(utility.call("pump_running")),"Pump failed to switch off")
    utility.call("toggle","pump")
    utility.call("toggle","fan")
    check(not bool(utility.call("fan_running")),"Fan failed to switch off")
    utility.call("toggle","fan")
    check(bool(arrival.get("target_open")),"Arrival gate did not start open")
    var gate := arrival as Node3D
    var gate_away := gate.to_global(Vector3(2,0,0))
    gate.call("toggle_door",gate_away)
    gate.call("advance",1.0,gate_away)
    check(is_zero_approx(float(gate.get("fraction"))),"Arrival gate failed to close")
    gate.call("toggle_door",gate_away)
    gate.call("advance",1.0,gate_away)
    check(is_equal_approx(float(gate.get("fraction")),1.0),"Arrival gate failed to reopen")
    # Inspect actual physical control hit bodies, not only state methods.
    for pair in [
        ["Infrastructure/Utility/Approach","Infrastructure/Utility/UtilitySwitch0","power"],
        ["Infrastructure/Utility/Approach","Infrastructure/Utility/UtilitySwitch1","fan"],
        ["Infrastructure/Utility/Approach","Infrastructure/Utility/UtilitySwitch2","pump"],
        ["Infrastructure/Washroom/Approach","Infrastructure/Washroom/Tap","wash_tap"],
        ["Infrastructure/Kitchen/Approach","Infrastructure/Kitchen/Tap","kitchen_tap"]
    ]:
        var marker := level.get_node(str(pair[0])) as Marker3D
        var target := level.get_node(str(pair[1])) as StaticBody3D
        player.set("controls_locked",true)
        player.global_position = marker.global_position
        player.velocity = Vector3.ZERO
        await physics_frame
        camera.look_at(target.global_position,Vector3.UP)
        var hit := level.call("_look_body") as Node3D
        check(hit!=null and str(hit.get_meta("safehouse_utility",""))==str(pair[2]),"Utility ray missed: "+str(pair[2]))
    utility.call("toggle","flush")
    check(bool(level.get_node("SafehouseAudio").get("flush_active")),"Flush audio state not synchronized")
    check(float(utility.get("flush_remaining"))>0.0 and (level.get_node("Infrastructure/Washroom/FlushWater") as MeshInstance3D).visible,"Flush failed")
    var flush_before := float(utility.get("flush_remaining"))
    check(str(utility.call("toggle","flush")).begins_with("Flush already") and is_equal_approx(float(utility.get("flush_remaining")),flush_before),"Flush retrigger accepted")
    utility.call("toggle","pump")
    check(is_zero_approx(float(utility.get("flush_remaining"))) and not (level.get_node("Infrastructure/Washroom/FlushWater") as MeshInstance3D).visible,"Pump loss did not stop flush")
    check(not bool(level.get_node("SafehouseAudio").get("flush_active")),"Pump loss did not stop flush audio")
    utility.call("toggle","pump")
    check(is_zero_approx(float(utility.get("flush_remaining"))),"Flush restarted on pump restore")
    utility.call("toggle","flush")
    utility.call("_physics_process",3.0)
    check(is_zero_approx(float(utility.get("flush_remaining"))) and not bool(level.get_node("SafehouseAudio").get("flush_active")),"Timed flush did not finish")
    for note_id in ["note_arrival","note_quarters","note_operations","note_utility"]:
        level.set("interaction_requested",true)
        level.call("_open_station",note_id)
        check(not bool(level.get("interaction_requested")) and level.get("focused_body")==null,"Modal retained queued interaction")
        check(str(level.get("active_station"))==note_id,"Readable note panel failed: "+note_id)
        level.call("_close_station")
    # The arrival checklist is retained but hidden and cannot capture a ray.
    player.set("controls_locked",true)
    player.global_position = Vector3(0,0.05,11.5)
    player.velocity = Vector3.ZERO
    await physics_frame
    camera.look_at(Vector3(-0.85,1.5,12.55),Vector3.UP)
    level.call("_refresh_focus")
    var note_body := level.get_node("Infrastructure/Vestibule/ArrivalChecklist") as StaticBody3D
    check(not note_body.visible and note_body.collision_layer==0,"Arrival note still visible or targetable")
    check(str(level.get("focus"))!="note_arrival","Hidden arrival note captured focus")
    var switch_body := level.get_node("Infrastructure/Utility/UtilitySwitch0") as Node3D
    level.set("requested_body",switch_body)
    level.set("focused_body",switch_body)
    check(bool(level.call("_same_requested_target")),"Valid queued target rejected")
    level.set("requested_body",note_body)
    check(not bool(level.call("_same_requested_target")),"Different physical switch accepted")
    # Looking away before the queued action is resolved must not open the old note.
    camera.look_at(camera.global_position+Vector3.UP+Vector3(0,0,0.1),Vector3.UP)
    level.call("_refresh_focus")
    check(not bool(level.call("_same_requested_target")),"Look-away retained old interaction target")
    if bool(level.call("_same_requested_target")):
        level.call("_activate_focus")
    check(str(level.get("active_station")).is_empty(),"Stale interaction opened note")
    level.call("_clear_interaction")
    var items: Array = level.get("furniture")
    check(items.size()==10,"Expected six drawers and four cabinets")
    for item in items:
        var fixture := item as Node3D
        var away := fixture.to_global(Vector3(0,0,2.0))
        var occupied := fixture.to_global(Vector3(0,0,0.3))
        fixture.call("toggle",occupied)
        check(not bool(fixture.get("target_open")),"Occupied furniture accepted toggle")
        fixture.call("toggle",away)
        fixture.call("advance",0.12,away)
        var partial := float(fixture.get("fraction"))
        check(partial>0.0 and partial<1.0,"Furniture did not begin moving")
        fixture.call("advance",1.0,occupied)
        check(is_equal_approx(float(fixture.get("fraction")),partial),"Furniture moved through player")
        fixture.call("advance",1.0,away)
        check(is_equal_approx(float(fixture.get("fraction")),1.0),"Furniture did not fully open")
        fixture.call("toggle",away)
        fixture.call("advance",1.0,away)
        check(is_zero_approx(float(fixture.get("fraction"))),"Furniture did not close")
    var sound := level.get_node("SafehouseAudio")
    check(sound.call("surface_at",Vector3(5,0,8.5))=="tile","Washroom foot surface wrong")
    check(sound.call("surface_at",Vector3(0,0,0))=="rubber","Corridor foot surface wrong")
    check(sound.call("surface_at",Vector3(-5,0,0))=="concrete","Room foot surface wrong")
    sound.call("reset_walk")
    sound.set("surface_indices",{})
    var before_steps := int(sound.get("footsteps"))
    sound.call("update_walk",Vector3.ZERO,true,true,0.1,0.91)
    for j in range(1,11):
        sound.call("update_walk",Vector3(float(j)*0.1,0,0),true,true,0.1,0.91)
    check(int(sound.get("footsteps"))==before_steps+1,"Distance-driven step missing")
    sound.call("update_walk",Vector3(8,0,0),true,true,0.1)
    check(int(sound.get("footsteps"))==before_steps+1,"Teleport played footstep")
    sound.call("reset_walk")
    sound.call("update_walk",Vector3(5,0,8.5),true,true,0.1,0.64,true,false)
    for j in range(1,8):
        sound.call("update_walk",Vector3(5+float(j)*0.1,0,8.5),true,true,0.1,0.64,true,false)
    check(int(sound.get("footsteps"))==before_steps+2 and str(sound.get("last_step_surface"))=="tile","Crouch step on tile missing")
    check(is_equal_approx((sound.get("foot") as AudioStreamPlayer3D).volume_db,-28.0),"Crouch volume wrong")
    check((sound.get("foot") as AudioStreamPlayer3D).bus==&"PlayerFoley","Safehouse steps not on shared player mix bus")
    sound.call("reset_walk")
    sound.call("update_walk",Vector3(5,0,8.5),true,true,0.1,0.64,true,false)
    for j in range(1,8):
        sound.call("update_walk",Vector3(5+float(j)*0.1,0,8.5),true,true,0.1,0.64,true,false)
    check(int(sound.get("last_step_variant"))==1,"Surface-specific rotation failed")
    sound.call("reset_walk")
    sound.call("update_walk",Vector3.ZERO,true,true,0.1)
    sound.call("update_walk",Vector3(0.5,0,0),true,false,0.1)
    check(is_zero_approx(float(sound.get("walked"))),"Locked input retained stride distance")
    sound.call("play_interaction","switch",Vector3.ZERO)
    check(int(sound.get("played"))==1,"Safehouse cue routing failed")
    var vent := sound.get("vent") as AudioStreamPlayer3D
    sound.call("set_ventilation",true)
    sound.call("_process",1.0)
    check(is_equal_approx(vent.volume_db,-26.0),"Vent fade-in failed")
    sound.call("set_ventilation",false)
    sound.call("_process",0.1)
    check(vent.volume_db< -26.0 and vent.volume_db> -60.0,"Vent fade-out skipped")
    sound.call("set_ventilation",true)
    sound.call("_process",1.0)
    check(is_equal_approx(vent.volume_db,-26.0),"Vent rapid reversal failed")
    sound.call("silence")
    check(not vent.playing,"Immediate audio shutdown failed")
    level.queue_free()
    await process_frame
    print("ASHFALL_SAFEHOUSE_V7: ", "PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
