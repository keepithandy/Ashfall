extends SceneTree
## Render the actual recovery panels against a disposable two-slot profile.
## Skip world installation so this test never opens the player's profile.
class ReportView:
    extends "res://scripts/levels/crossroads_expedition.gd"

    var cues_seen: Array[String] = []

    func _interface_sound(cue: String) -> void:
        cues_seen.append(cue)

    func _ready() -> void:
        _build_interface()

    func report_text(view: String) -> String:
        open_view = view
        _render_panel()
        var lines: Array[String] = []
        for label in rows.find_children("*","Label",true,false):
            lines.append(label.text)
        return "\n".join(lines)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var path := "user://r01_report_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    var panel := ReportView.new()
    root.add_child(panel)
    var failure := _verify(panel,path)
    for suffix in [".0.json",".1.json",".0.json.tmp",".1.json.tmp"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    panel.free()
    if not failure.is_empty():
        push_error(failure)
        quit(1)
        return
    print("AF02_R01_REPORT: live report, history and later market activity match saved balances")
    quit(0)

func _verify(panel: ReportView,path: String) -> String:
    var store := panel.profile
    var run := panel.ledger
    var seed := {run.OBJECTIVE:1,"food_tin":2,"camera":1,"wire_coil":1,"fuse":1}
    if not (store.open_profile(path) and store.begin_run({}) and store.settle(seed)):
        return "Could not seed the report profile"
    var secured := store.data.duplicate(true)
    panel.open_view = "market"
    panel.protected_items = {"fuse":true}
    panel.selected_loadout = {"wire_coil":1}
    panel._market("sell","fuse")
    panel._market("sell","wire_coil")
    if panel.cues_seen!=["denied","denied"]:
        return "SV10 missing denial feedback"
    if store.data!=secured or not store.open_profile(path) or store.data!=secured:
        return "SV10 reserved parts sold"
    panel.protected_items.clear()
    panel.selected_loadout.clear()
    if not (store.market("sell","camera") and store.market("buy","food_tin",2)):
        return "Could not trade recovered goods"
    if not (store.market("upgrade","field_harness") and store.repair_facility("station_distribution")):
        return "Could not install the harness and distribution repair"
    var loadout := {"food_tin":1}
    if not (store.begin_run(loadout) and run.begin()):
        return "Could not begin the loaded trip"
    run.pack = loadout.duplicate()
    run.accounting_staged = loadout.duplicate()
    if not (run.inspect("store_counter") and run.take_many("store_counter","food_tin",2) and run.consume("food_tin")):
        return "Field pickup or consumption failed"
    if not (run.inspect("utility_records") and run.take("utility_records",run.OBJECTIVE)):
        return "Could not collect the records"
    if not (store.settle(run.pack,run.accounting_snapshot()) and run.extract()):
        return "Could not settle the loaded trip"
    var live := panel.report_text("pack")
    var snapshot := store.data.duplicate(true)
    if not store.open_profile(path) or store.data!=snapshot:
        return "Saved profile changed on reload"
    var history := panel.report_text("history")
    if snapshot["stash"]!={"food_tin":5} or snapshot["credits"]!=60:
        return "Wrong saved stash or credit balance"
    for line in ["5 opening   /   5 closing","Staged 1   /   deposited 2   /   bought 2   /   sold 1",
            "Repair parts used 2","60 opening   /   60 closing","Reward +60 CR   /   sales +90 CR   /   purchases -30 CR   /   upgrades -120 CR"]:
        if not live.contains(line) or not history.contains(line):
            return line+" missing from report or history"
    if not history.contains("1 to 0   /   1 sold") or not history.contains("1 to 0   /   1 used in repairs"):
        return "History omitted items spent down to zero"
    if not (store.market("buy","water") and store.open_profile(path)):
        return "Could not reload the later purchase"
    var later := panel.report_text("history")
    if not later.contains("SINCE THIS EXTRACTION") or not later.contains("60 opening   /   38 closing"):
        return "Missing current balance"
    if not later.contains("60 opening   /   60 closing") or store.data["credits"]!=38:
        return "Current spending rewrote the prior settlement"
    if not store.begin_run(loadout) or not run.begin():
        return "SV03 loaded deployment failed"
    run.pack = loadout.duplicate()
    var active := store.data.duplicate(true)
    panel._show_abandon()
    for button in panel.rows.find_children("*","Button",true,false):
        if button.text=="Back":
            button.pressed.emit()
            break
    if panel.open_view!="pause" or run.phase!=run.Phase.ACTIVE or run.pack!=loadout or store.data!=active:
        return "SV03 cancellation changed the active trip"
    if not run.abandon() or not store.abandon_active() or store.abandon_active():
        return "SV03 abandonment did not resolve once"
    if not store.open_profile(path) or store.data["abandoned"]!=1 or store.data["stash"]["food_tin"]!=4:
        return "SV03 loadout was returned or charged twice"
    print("AF02_R03_UI: SV03 cancellation and SV10 reserved sales passed")
    return ""
