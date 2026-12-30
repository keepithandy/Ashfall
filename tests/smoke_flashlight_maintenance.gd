extends SceneTree
## AF02 R10. Exercise the station buttons and durable ledger together, in memory.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const PROFILE = preload("res://scripts/levels/crossroads_progress.gd")

class Counter:
    extends "res://scripts/levels/crossroads_expedition.gd"

    # Only the world ray and unrelated panels are outside this fixture.
    var target := "facility_maintenance"

    func _ray_target() -> String:
        return target

    func _render_panel() -> void:
        pass

    func service_button(title: String="Replace flashlight battery") -> Button:
        for child in rows.get_children():
            child.free()
        _render_equipment_service()
        for row in rows.get_children():
            for label in row.find_children("*","Label",true,false):
                if label.text==title:
                    for button in row.find_children("*","Button",true,false):
                        return button as Button
        return null

var checks := 0
var failures := 0

func check(ok: bool,why: String) -> bool:
    checks += 1
    if not ok:
        failures += 1
        push_error(why)
    return ok

func _initialize() -> void:
    var field := Counter.new()
    field.rows = VBoxContainer.new()
    field.beam = SpotLight3D.new()
    field.add_child(field.rows)
    field.add_child(field.beam)
    _test(field)
    field.free()
    print("AF02_R10_LIGHT_SERVICE checks=%d failures=%d" % [checks,failures])
    quit(1 if failures else 0)

func _test(field: Counter) -> void:
    var store := field.profile
    if not check(store.open_profile("user://test_flashlight_maintenance",true) and store.ephemeral
            and store.begin_run({}) and store.settle({STATE.OBJECTIVE:1,"batteries":2}),"Cannot seed disposable stash"):
        return
    field.open_view = "facility_maintenance"
    var initial := field.service_button()
    if not check(initial!=null and initial.disabled,"New full battery enabled service"):
        return
    field.open_view = ""
    if not check(field._reserve_light_power() and field.flashlight_budget_ms==10000.0
            and store.equipment_state().flashlight_ms==590000,"First reservation failed"):
        return
    var before := store.data.duplicate(true)
    # Zero, one and just under six seconds used all display 100%.
    var used_ms := 0
    for step_ms in [0,1000,4999]:
        field.open_view = ""
        field._tick_equipment(float(step_ms)/1000.0)
        used_ms += step_ms
        field.open_view = "facility_maintenance"
        field._tick_equipment(1.0)
        check(field._flashlight_remaining_ms()==PROFILE.FLASHLIGHT_MS-used_ms and field._flashlight_percent()==100,
            "Unexpected budget or drain at the counter after %d ms" % used_ms)
        check(field.service_button().disabled,"Service enabled at displayed 100%% after %d ms" % used_ms)
        # Simulate a stale callback bypassing the disabled control.
        field._service_equipment("flashlight")
        if not check(store.data==before and field.flashlight_budget_ms==10000.0-used_ms,
                "Full display spent a spare or lost prepaid light after %d ms" % used_ms):
            return

    field.open_view = ""
    field._tick_equipment(0.001)
    field.open_view = "facility_maintenance"
    check(field._flashlight_remaining_ms()==594000.0 and field._flashlight_percent()==99
        and not field.service_button().disabled,"Service unavailable at 99%")
    field.target = ""
    field._service_equipment("flashlight")
    check(store.data==before,"Serviced without targeting counter")
    field.target = "facility_maintenance"
    field.protected_items = {"batteries":true}
    check(field.service_button().disabled,"Protected batteries enabled service")
    field._service_equipment("flashlight")
    field.protected_items.clear()
    field.selected_loadout = {"batteries":2}
    check(field.service_button().disabled,"All batteries reserved yet service enabled")
    field._service_equipment("flashlight")
    check(store.data==before and field.flashlight_budget_ms==4000.0,"Rejected service changed state")
    field.selected_loadout = {"batteries":1}
    var available := field.service_button()
    check(not available.disabled,"A second unreserved spare should allow replacement")
    available.pressed.emit()
    check(store.data.stash=={"batteries":1} and store.data.revision==before.revision+1
        and store.balance_report(true).repairs=={"batteries":1},"Replacement did not spend exactly one free pack")
    check(field._flashlight_remaining_ms()==PROFILE.FLASHLIGHT_MS and field.flashlight_budget_ms==0.0,
        "Successful service should replace the old reservation")
    field.selected_loadout.clear()
    check(field.service_button().disabled,"Replacement left the service button enabled")
    # A full light must not block a separately eligible harness repair.
    if not check(store.begin_run({}) and store.settle({STATE.OBJECTIVE:1})
            and store.market("upgrade","field_harness") and store.begin_run({})
            and store.settle({STATE.OBJECTIVE:1,"fabric":2,"duct_tape":1,"sewing_kit":1}),"Cannot seed worn harness"):
        return
    var harness := field.service_button("Repair field harness")
    if check(harness!=null and not harness.disabled,"Flashlight rule blocked harness repair"):
        harness.pressed.emit()
        check(store.equipment_state().harness_condition==100 and store.data.stash=={"batteries":1,"sewing_kit":1},
            "Harness service changed flashlight stock or lost sewing kit")
