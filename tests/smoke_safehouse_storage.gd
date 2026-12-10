extends SceneTree
const PROGRESS = preload("res://scripts/levels/crossroads_progress.gd")
const STORAGE = preload("res://scripts/levels/safehouse_storage.gd")
const PANEL = preload("res://scripts/levels/safehouse_storage_panel.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _run() -> void:
    var prefix := "user://safehouse_storage_smoke_"+str(Time.get_ticks_usec())
    var writer := PROGRESS.new()
    check(writer.open_profile(prefix),"Fixture open failed")
    check(writer.begin_run({}),"Fixture deployment failed")
    check(writer.settle({STATE.OBJECTIVE:1,"food_tin":3,"water":3,"bandage":2,"camera":1}),"Fixture settlement failed")
    var expected := writer.data.duplicate(true)
    var storage := STORAGE.new()
    check(storage.refresh(prefix) and storage.can_prepare(),"Read-only storage open failed")
    check(storage.stash()==expected["stash"],"Persistent stock mismatch")
    check(storage.preset("light") and storage.selected=={"food_tin":1,"water":1,"bandage":1},"Light kit wrong")
    check(storage.max_quantity("water")==3 and STATE.max_loadout_quantity(expected["stash"],storage.selected,STATE.OBJECTIVE)==0,"Shared quantity limit incorrect")
    check(storage.set_quantity("water",3),"Exact quantity rejected")
    check(storage.selected_g()==3120,"Selection weight wrong")
    var selection := storage.selected.duplicate(true)
    check(not storage.set_quantity("water",4) and storage.selected==selection,"Invalid selection mutated staging")
    check(not storage.set_quantity(STATE.OBJECTIVE,1),"Objective staging accepted")
    check(storage.refresh(prefix) and storage.selected==selection,"Unchanged refresh lost loadout")
    check(not storage.profile.begin_run({}),"Read-only profile accepted deployment")
    check(not storage.profile.market("sell","camera",1),"Read-only profile accepted trade")
    check(storage.profile.data==expected,"Read-only profile was mutated")
    var ui := PANEL.new()
    ui.storage = storage
    root.add_child(ui)
    ui.render()
    check(ui.stash_rows.get_child_count()==5,"Stash card count wrong")
    check(ui.pack_rows.get_child_count()==3,"Staged card count wrong")
    ui.call("_search","camera")
    check(ui.stash_rows.get_child_count()==2 and ui.pack_rows.get_child_count()==3,"Search hid staged loadout")
    ui.queue_free()
    await process_frame
    check(writer.market("sell","camera",1),"Fixture external transaction failed")
    check(storage.refresh(prefix) and storage.selected.is_empty(),"Changed snapshot did not clear staging")
    check(writer.begin_run({"food_tin":1}),"Fixture active run failed")
    var active := writer.data.duplicate(true)
    check(storage.refresh(prefix) and not storage.can_prepare(),"Active profile accepted preparation")
    check(storage.profile.data==active and bool(storage.profile.data["active"]),"Inspect-only open reconciled active run")
    check(not storage.profile.abandon_active(),"Read-only profile accepted abandonment")
    var recheck := PROGRESS.new()
    check(recheck.open_profile(prefix,false,true) and recheck.data==active,"Disk snapshot changed during inspection")
    for suffix in [".0.json",".1.json",".0.json.tmp",".1.json.tmp"]:
        var path := prefix+str(suffix)
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    var corrupt := prefix+"_corrupt"
    var file := FileAccess.open(corrupt+".0.json",FileAccess.WRITE)
    if file!=null:
        file.store_string("invalid fixture")
        file.close()
        check(not storage.refresh(corrupt) and not storage.can_prepare() and storage.stash().is_empty(),"Corrupt profile exposed stock")
        check(FileAccess.get_file_as_string(corrupt+".0.json")=="invalid fixture","Corrupt save rewritten")
        DirAccess.remove_absolute(ProjectSettings.globalize_path(corrupt+".0.json"))
    else:
        check(false,"Corrupt fixture could not be written")
    print("ASHFALL_SAFEHOUSE_STORAGE: ", "PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
