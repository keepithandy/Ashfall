extends SceneTree
const SCENE = preload("res://dev/reviews/cooking/cooking_playtest.tscn")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
var failures: Array[String] = []
var capture_dir := OS.get_environment("ASHFALL_COOKING_SCREENSHOT_DIR")

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,detail: String) -> void:
    if not ok:
        failures.append(detail)

func _run() -> void:
    var lab := SCENE.instantiate() as Node3D
    root.add_child(lab)
    current_scene = lab
    await physics_frame
    lab.set_physics_process(false)
    lab.get_node("Player").set_physics_process(false)
    # Freeze only the fixture camera controller when taking rendered evidence.
    # All cooking progression still goes through the real lab physics method.
    if not capture_dir.is_empty():
        lab.get_node("Player").set_process(false)
    var profile = lab.get("profile")
    var pickups: Dictionary = lab.get("pickups")
    check(profile.ephemeral and profile.data["stash"].is_empty(),"Lab must start isolated and empty")
    var beans := pickups.get("canned_beans") as Node3D
    check(is_instance_valid(beans) and beans.has_node("CannedBeans/PaperSleeve") and beans.has_node("CannedBeans/TopRim"),"Canned beans art instance")
    var meat := pickups.get("canned_meat") as Node3D
    check(is_instance_valid(meat) and meat.has_node("CannedMeat/PaperSleeve") and meat.has_node("CannedMeat/PullTab"),"Canned meat art instance")
    if is_instance_valid(beans) and is_instance_valid(meat):
        var beans_mesh := beans.get_node_or_null("CannedBeans/TinBody") as MeshInstance3D
        var meat_mesh := meat.get_node_or_null("CannedMeat/TinBody") as MeshInstance3D
        if beans_mesh != null and meat_mesh != null:
            var beans_tin := beans_mesh.mesh as CylinderMesh
            var meat_tin := meat_mesh.mesh as CylinderMesh
            check(beans_tin != null and meat_tin != null and meat_tin.height < beans_tin.height and meat_tin.top_radius > beans_tin.top_radius,"Canned meat has distinct short-wide proportions")
        else:
            check(false,"Food tin geometry missing")
        var sleeve := meat.get_node_or_null("CannedMeat/PaperSleeve") as MeshInstance3D
        if sleeve != null:
            var sleeve_mesh := sleeve.mesh as CylinderMesh
            var paper := sleeve_mesh.material as ShaderMaterial if sleeve_mesh != null else null
            check(paper != null and paper.get_shader_parameter("paper_label") is Texture2D,"Canned meat label texture loaded")
        else:
            check(false,"Canned meat sleeve missing")
    var soup := pickups.get("canned_soup") as Node3D
    check(is_instance_valid(soup) and not soup.has_node("CannedBeans") and not soup.has_node("CannedMeat"),"Other supply art remains unchanged")
    for id in CRAFT.recipe_ids():
        var spec := CRAFT.recipe(id)
        for field in ["ingredients","tools"]:
            for key in spec[field]:
                if not bool(STATE.ITEMS[key].get("craft_only",false)):
                    check(pickups.has(key),"Missing physical ingredient: "+str(key))
    for id in ["canned_beans","canned_meat","cookware","empty_bottle","instant_noodles"]:
        var body := pickups[id] as Node3D
        var origin := body.global_position+Vector3(0,0,0.7)
        var query := PhysicsRayQueryParameters3D.create(origin,body.global_position,1)
        check(lab.get_world_3d().direct_space_state.intersect_ray(query).get("collider")==body,"Pickup ray: "+id)
        check(bool(lab.call("_collect",body)),"Collect: "+id)
        check(int(profile.data["stash"].get(id,0))==1 and int(body.get_meta("lab_remaining"))==2,"Pickup conserved stock: "+id)
    var facility := lab.get_node("PoliceStation/FacilityServices")
    var infrastructure := lab.get_node("PoliceStation/Infrastructure")
    var camera := lab.get_node("Player/Head/Camera3D") as Camera3D
    var hotplate := facility.get("targets")["facility_cooking"] as Node3D
    var counter := facility.get("targets")["facility_maintenance"] as Node3D
    var presentation := hotplate.get_node_or_null("CookingPresentation") as Node3D
    var heat := hotplate.get_node_or_null("CookingPresentation/Saucepan/CookingHeat") as Node3D
    check(heat!=null and is_zero_approx(float(heat.get("heat_level"))),"No heat before accepted job")
    check(presentation!=null and not presentation.visible,"Kitchen props hidden before an accepted job")
    if presentation!=null:
        check(presentation.has_node("Saucepan/InnerWall") and presentation.has_node("Saucepan/InsulatedHandle"),"Life-size open saucepan with handle")
        check(presentation.find_children("*","CollisionObject3D",true,false).is_empty(),"Presentation must not own collision or pickup targets")
    camera.make_current()
    # Aim and raycast in the same physics tick. The controller updates the camera every render frame.
    await physics_frame
    camera.global_position = Vector3(-4.5,1.62,-3.5)
    camera.look_at(hotplate.global_position)
    var focused := lab.call("_ray_body") as Node3D
    check(focused==hotplate,"Live hotplate ray")
    lab.set("focus",focused)
    if is_instance_valid(focused):
        lab.call("_interact",focused)
    check(str(lab.get("menu"))=="kitchen","Hotplate opened cooking menu")
    check(bool(lab.call("_start_recipe","cook_beans")),"Start actual cooking job")
    if presentation!=null:
        check(presentation.visible and str(presentation.get("recipe_id"))=="cook_beans","Accepted recipe shows cookware")
        check(presentation.get_node("Ingredients/canned_beans").visible and not presentation.get_node("Ingredients/canned_meat").visible,"Only accepted ingredients staged")
    if presentation!=null:
        check(str(presentation.get("pose_phase"))=="placing" and is_zero_approx(float(presentation.get("progress"))),"Placement starts at accepted time zero")
        check(not (presentation.get_node("Saucepan/StirringSpoon") as Node3D).visible,"Spoon hidden during placement")
    if heat!=null:
        check(str(heat.get("last_cue"))=="start" and is_zero_approx(float(heat.get("heat_level"))),"Accepted start cue without early heat")
    lab.call("_physics_process",4.0)
    if presentation!=null:
        var spoon := presentation.get_node("Saucepan/StirringSpoon") as Node3D
        check(str(presentation.get("pose_phase"))=="stirring" and is_equal_approx(float(presentation.get("progress")),4.0/12.0),"Progress samples authoritative clock")
        check(spoon.visible and (presentation.get_node("Saucepan/Contents") as Node3D).visible,"Meal contents and stirring pose visible")
        var previous_angle := spoon.rotation.y
        lab.call("_physics_process",1.0)
        check(not is_equal_approx(previous_angle,spoon.rotation.y),"Spoon moves with job progress")
        if heat!=null:
            var loop := heat.get_node("SimmerLoop") as AudioStreamPlayer3D
            check(float(heat.get("heat_level"))>0.5 and loop.stream is AudioStreamWAV and loop.playing,"Original simmer loop follows heat")
            check((heat.get_node("SteamWisp2") as Node3D).visible or (heat.get_node("SteamWisp3") as Node3D).visible,"Bounded steam rises during cooking")
        if not capture_dir.is_empty():
            await _capture(lab,camera,hotplate,"01-beans-simmer.png",true)
        lab.call("_physics_process",6.0)
        check(str(presentation.get("pose_phase"))=="settling","End pose is not a completed transaction")
    else:
        lab.call("_physics_process",7.0)
    check(not profile.craft_job.is_empty() and not profile.data["stash"].has("prepared_beans"),"Cook completed early")
    lab.call("_physics_process",1.0)
    check(profile.craft_job.is_empty() and int(profile.data["stash"].get("prepared_beans",0))==1,"Live timed cooking completion")
    check(presentation!=null and not presentation.visible and str(presentation.get("pose_phase"))=="idle","Completion clears cooking props and pose")
    if heat!=null:
        check(str(heat.get("last_cue"))=="complete" and not (heat.get_node("SimmerLoop") as AudioStreamPlayer3D).playing,"Only committed completion cues; heat loop stopped")
    lab.call("_close_menu")
    lab.call("_open_menu","pantry")
    check(bool(lab.call("_taste","prepared_beans")),"Taste prepared meal")
    check(bool(lab.call("_eat","prepared_beans",true)),"Eat half")
    check(bool(lab.call("_return_pack")) and int(profile.data["stash"].get("half_beans",0))==1,"Return half meal")
    lab.call("_close_menu")
    await physics_frame
    camera.global_position = Vector3(-4.5,1.62,-3.5)
    camera.look_at(counter.global_position)
    focused = lab.call("_ray_body") as Node3D
    check(focused==counter,"Live kitchen counter ray")
    lab.set("focus",focused)
    if is_instance_valid(focused):
        lab.call("_interact",focused)
    check(str(lab.get("menu"))=="kitchen_counter","Counter opened water menu")
    check(bool(lab.call("_start_recipe","fill_water_bottle")),"Start water collection")
    check(presentation!=null and not presentation.visible,"Water collection does not stage kitchen props")
    lab.call("_physics_process",4.0)
    check(int(profile.data["stash"].get("untreated_water",0))==1,"Live timed refill")
    lab.call("_close_menu")
    await physics_frame
    camera.global_position = Vector3(-4.5,1.62,-3.5)
    camera.look_at(hotplate.global_position)
    focused = lab.call("_ray_body") as Node3D
    check(focused==hotplate,"Live hotplate ray after refill")
    lab.set("focus",focused)
    if is_instance_valid(focused):
        lab.call("_interact",focused)
    check(bool(lab.call("_start_recipe","boil_water_bottle")),"Start treatment")
    if presentation!=null:
        check(presentation.visible and presentation.get_node("Ingredients/untreated_water").visible and not presentation.get_node("Ingredients/canned_beans").visible,"Treatment stages water only")
    lab.call("_physics_process",6.0)
    if presentation!=null:
        check(str(presentation.get("pose_phase"))=="heating" and not (presentation.get_node("Saucepan/StirringSpoon") as Node3D).visible,"Water heats without stirring")
        check((presentation.get_node("Saucepan/Contents") as Node3D).visible,"Water surface visible during treatment")
    if heat!=null:
        check(bool(heat.get("water_only")) and float(heat.get("heat_level"))>0.9 and (heat.get_node("SimmerLoop") as AudioStreamPlayer3D).playing,"Water uses boil loop")
    if not capture_dir.is_empty():
        await _capture(lab,camera,hotplate,"02-water-boil.png",true)
    infrastructure.call("request","police_utility_breaker")
    lab.call("_physics_process",25.0)
    check(presentation!=null and not presentation.visible and is_zero_approx(float(presentation.get("progress"))),"Interrupted treatment clears cooking props and progress")
    if heat!=null:
        check(is_zero_approx(float(heat.get("heat_level"))) and str(heat.get("last_cue")).is_empty() and not (heat.get_node("SimmerLoop") as AudioStreamPlayer3D).playing and not (heat.get_node("CookwareCue") as AudioStreamPlayer3D).playing,"Power loss clears all cooking effects without completion cue")
        for visual in heat.get_children():
            if visual is MeshInstance3D:
                check(not visual.visible,"Interrupted job left a visible heat mesh")
    check(profile.craft_job.is_empty() and profile.data["stash"].has("untreated_water") and not profile.data["stash"].has("potable_water"),"Interrupted treatment mutated stock")
    if not capture_dir.is_empty():
        await _capture(lab,camera,hotplate,"03-power-off.png",false)
    infrastructure.call("request","police_utility_breaker")
    check(bool(lab.call("_start_recipe","boil_water_bottle")),"Restart treatment")
    check(presentation!=null and is_zero_approx(float(presentation.get("progress"))),"Restart begins at zero, no stale pose")
    lab.call("_physics_process",25.0)
    check(int(profile.data["stash"].get("potable_water",0))==1,"Live timed water treatment")
    lab.call("_close_menu")
    lab.call("_open_menu","pantry")
    check(bool(lab.call("_taste","potable_water")) and bool(lab.call("_eat","potable_water")),"Drink treated water")
    check(bool(lab.call("_return_pack")) and int(profile.data["stash"].get("empty_bottle",0))==1,"Return empty bottle")
    lab.call("_close_menu")
    # Exercise the input handler while the lab still has a real viewport.
    var reset := InputEventKey.new()
    reset.physical_keycode = KEY_F4
    reset.pressed = true
    root.push_input(reset)
    check(root.is_input_handled(),"F4 consumed before the old scene leaves the tree")
    for i in 5:
        await process_frame
        if is_instance_valid(current_scene) and not is_instance_valid(lab):
            break
    check(not is_instance_valid(lab) and is_instance_valid(current_scene),"F4 replaced the lab")
    if is_instance_valid(current_scene):
        var fresh = current_scene.get("profile")
        check(fresh!=profile and fresh.ephemeral and fresh.data["stash"].is_empty(),"F4 restored an empty isolated pantry")
        current_scene.queue_free()
    await process_frame
    # Let the audio thread release the station loops even under --fixed-fps.
    var until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until:
        await process_frame
    check(current_scene==null,"Cooking fixture remained alive")
    if failures.is_empty():
        if not capture_dir.is_empty():
            print("AF02_R072_RENDERED_EVIDENCE: PASS")
        print("AF02_COOKING_PLAYTEST: PASS")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)

# Separate real-renderer invocation of the same regression fixture. Capture
# what the player actually sees, including the active controls; no hidden HUD,
# free-camera beauty shots or artificial lighting changes.
func _capture(lab: Node3D,camera: Camera3D,hotplate: Node3D,filename: String,active_job: bool) -> void:
    if DisplayServer.get_name()=="headless":
        check(false,"Cooking render evidence requested in headless mode")
        return
    await process_frame
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    if active_job:
        var menu_panel := lab.get("panel") as Control
        var center := camera.unproject_position(hotplate.global_position+Vector3.UP*0.12)
        check(not camera.is_position_behind(hotplate.global_position) and root.get_visible_rect().has_point(center),"Hotplate projects into actual view")
        check(menu_panel!=null and menu_panel.visible and not menu_panel.get_global_rect().has_point(center),"Active cooking panel does not cover saucepan")
    var frame := root.get_texture().get_image()
    if frame==null or frame.is_empty():
        check(false,"Empty rendered cooking frame: "+filename)
        return
    check(frame.save_png(capture_dir.path_join(filename))==OK,"Save rendered cooking frame: "+filename)
