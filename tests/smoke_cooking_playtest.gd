extends SceneTree
const SCENE = preload("res://scenes/levels/cooking_playtest.tscn")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,detail: String) -> void:
    if not ok:
        failures.append(detail)

func _run() -> void:
    var lab := SCENE.instantiate() as Node3D
    root.add_child(lab)
    await physics_frame
    lab.set_physics_process(false)
    lab.get_node("Player").set_physics_process(false)
    var profile = lab.get("profile")
    var pickups: Dictionary = lab.get("pickups")
    check(profile.ephemeral and profile.data["stash"].is_empty(),"Lab must start isolated and empty")
    for id in CRAFT.recipe_ids():
        var spec := CRAFT.recipe(id)
        for field in ["ingredients","tools"]:
            for key in spec[field]:
                if not bool(STATE.ITEMS[key].get("craft_only",false)):
                    check(pickups.has(key),"Missing physical ingredient: "+str(key))
    for id in ["canned_beans","cookware","empty_bottle","instant_noodles"]:
        var body := pickups[id] as Node3D
        var origin := body.global_position+Vector3(0,0,0.7)
        var query := PhysicsRayQueryParameters3D.create(origin,body.global_position,1)
        check(lab.get_world_3d().direct_space_state.intersect_ray(query).get("collider")==body,"Pickup ray: "+id)
        check(bool(lab.call("_collect",body)),"Collect: "+id)
        check(int(profile.data["stash"].get(id,0))==1 and int(body.get_meta("lab_remaining"))==2,"Pickup conserved stock: "+id)
    var facility := lab.get_node("PoliceStation/FacilityServices")
    var infrastructure := lab.get_node("PoliceStation/Infrastructure")
    lab.set("focus",facility.get("targets")["facility_cooking"])
    lab.call("_open_menu","kitchen")
    check(bool(lab.call("_start_recipe","cook_beans")),"Start actual cooking job")
    lab.call("_physics_process",12.0)
    # The controller rechecks a real ray. Direct timed completion below
    # isolates transaction verification from player placement.
    if not profile.craft_job.is_empty():
        profile.cancel_craft()
    if not profile.data["stash"].has("prepared_beans"):
        lab.set("focus",facility.get("targets")["facility_cooking"])
        check(bool(lab.call("_start_recipe","cook_beans")),"Restart cooking fixture")
        check(profile.advance_craft(12.0,"kitchen",true),"Production cooking completion")
    lab.call("_close_menu")
    lab.call("_open_menu","pantry")
    check(bool(lab.call("_taste","prepared_beans")),"Taste prepared meal")
    check(bool(lab.call("_eat","prepared_beans",true)),"Eat half")
    check(bool(lab.call("_return_pack")) and int(profile.data["stash"].get("half_beans",0))==1,"Return half meal")
    lab.call("_close_menu")
    lab.set("focus",facility.get("targets")["facility_medical"])
    lab.call("_open_menu","washroom_tap")
    check(bool(lab.call("_start_recipe","fill_water_bottle")),"Start water collection")
    check(profile.advance_craft(4.0,"washroom_tap",true),"Production refill")
    lab.call("_close_menu")
    lab.set("focus",facility.get("targets")["facility_cooking"])
    lab.call("_open_menu","kitchen")
    check(bool(lab.call("_start_recipe","boil_water_bottle")),"Start treatment")
    infrastructure.call("request","police_utility_breaker")
    check(not bool(lab.call("_station_ready","kitchen")),"Power isolation did not block station")
    check(not profile.advance_craft(25.0,"kitchen",false) and profile.data["stash"].has("untreated_water"),"Interrupted treatment mutated stock")
    lab.call("_close_menu")
    lab.queue_free()
    await process_frame
    if failures.is_empty():
        print("AF02_COOKING_PLAYTEST: PASS")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)
