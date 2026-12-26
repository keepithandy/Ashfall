extends Node3D
## Dedicated F6-only cooking lab. Never opens or writes the player's profile.
## Production ledger, progression, recipes, field condition, hotplate and
## utility scripts remain authoritative; only collection and test setup differ.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE = preload("res://scripts/levels/crossroads_progress.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const META = preload("res://scripts/levels/crossroads_metadata.gd")
const FACILITY = preload("res://scripts/architecture/police_station_facility.gd")
const CANNED_BEANS = preload("res://scenes/food/canned_beans.tscn")
const CANNED_MEAT = preload("res://scenes/food/canned_meat.tscn")
const PICKUP_UNITS := 3
const LAB_SOURCE := "lab_pickup"
const LAB_RECORDS := "lab_records"
@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var facility: Node3D = $PoliceStation/FacilityServices
@onready var infrastructure: Node3D = $PoliceStation/Infrastructure
var profile := PROFILE.new()
var ledger := STATE.new()
var condition := CONDITION.new()
var pickups: Dictionary = {}
var focus: Node3D
var queued: Node3D
var menu := ""
var panel: PanelContainer
var rows: VBoxContainer
var progress_label: Label
var hud: Label
var prompt: Label
var notice := "Collect ingredients from the four tables, then enter the station."
var notice_left := 0.0
var ready_for_play := false

static func supply_ids() -> Array[String]:
    var ids: Array[String] = []
    for id in STATE.ITEMS:
        var item: Dictionary = STATE.ITEMS[id]
        if item["category"]=="food" and not bool(item.get("craft_only",false)):
            ids.append(str(id))
    for id in CRAFT.recipe_ids():
        var spec := CRAFT.recipe(id)
        for field in ["ingredients","tools"]:
            for key in spec[field]:
                if not bool(STATE.ITEMS[key].get("craft_only",false)) and not str(key) in ids:
                    ids.append(str(key))
    ids.sort()
    return ids

func _ready() -> void:
    profile.open_profile("user://unused_cooking_lab",true)
    # Restore utilities in this test fixture only, without fake live upgrades.
    infrastructure.call("refresh",{"upgrades":{"station_distribution":true,"station_water":true}})
    infrastructure.call("request","police_utility_pump")
    infrastructure.call("request","police_utility_tap")
    _build_supplies()
    _build_ui()
    ready_for_play = true
    print("COOKING_PLAYTEST_READY: ",pickups.size()," supply types; memory-only profile")

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.85
    return mat

func _box(parent: Node3D,at: Vector3,size: Vector3,color: Color,solid: bool=false) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = _material(color)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    if solid:
        var body := StaticBody3D.new()
        body.position = at
        body.collision_layer = 1
        body.collision_mask = 0
        parent.add_child(body)
        body.add_child(visual)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)
    else:
        visual.position = at
        parent.add_child(visual)

func _sign(parent: Node3D,at: Vector3,words: String,size: float=0.003) -> Label3D:
    var sign := Label3D.new()
    sign.position = at
    sign.text = words
    sign.font_size = 40
    sign.pixel_size = size
    sign.outline_size = 6
    sign.modulate = Color(0.92,0.90,0.79)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(sign)
    return sign

func _build_supplies() -> void:
    var display := Node3D.new()
    display.name = "CookingSupplies"
    add_child(display)
    var ids := supply_ids()
    var slots := maxi(5,ceili(ids.size()/4.0))
    for table_index in range(4):
        # Two tables on either side of the central approach.
        var center := Vector3(-3.6 if table_index%2==0 else 3.6,0.0,9.6+float(floori(float(table_index)/2.0))*2.5)
        _box(display,center+Vector3(0,0.9,0),Vector3(4.1,0.12,0.9),Color(0.33,0.27,0.20),true)
        for x in [-1.8,1.8]:
            for z in [-0.33,0.33]:
                _box(display,center+Vector3(x,0.42,z),Vector3(0.12,0.84,0.12),Color(0.22,0.23,0.21))
        for index in range(slots):
            var offset := table_index*slots+index
            if offset>=ids.size():
                break
            _build_pickup(display,ids[offset],center+Vector3(lerpf(-1.6,1.6,float(index)/(slots-1)),1.08,0))
    _sign(display,Vector3(0,2.2,8.2),"COOKING PLAYTEST / STATION ENTRANCE",0.005)
    _sign(display,Vector3(0,1.65,8.2),"Hotplate: staff room   |   Sink: washroom",0.003)

func _build_pickup(parent: Node3D,id: String,at: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = id
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    body.set_meta("lab_item",id)
    body.set_meta("lab_remaining",PICKUP_UNITS)
    parent.add_child(body)
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.26,0.29,0.26)
    if id=="canned_beans":
        var can_model := CANNED_BEANS.instantiate() as Node3D
        # Match the existing enlarged lab display; the reusable prop is life-size.
        can_model.scale = Vector3.ONE * 2.0
        can_model.position.y = -0.008
        body.add_child(can_model)
    elif id=="canned_meat":
        var meat_model := CANNED_MEAT.instantiate() as Node3D
        meat_model.scale = Vector3.ONE * 2.0
        # Display body is centered 0.12 m above the table; align the lower rim.
        meat_model.position.y = -0.05
        body.add_child(meat_model)
    else:
        var color := Color(0.51,0.57,0.42)
        var visual := MeshInstance3D.new()
        if id.begins_with("canned_") or id in ["food_tin","soda","water","empty_bottle","cookware"]:
            var cylinder := CylinderMesh.new()
            cylinder.top_radius = 0.10
            cylinder.bottom_radius = 0.10
            cylinder.height = 0.23
            if id=="cookware":
                cylinder.top_radius = 0.14
                cylinder.bottom_radius = 0.14
                cylinder.height = 0.16
                color = Color(0.38,0.40,0.39)
                shape.size = Vector3(0.32,0.29,0.32)
            elif id in ["water","empty_bottle"]:
                cylinder.top_radius = 0.065
                cylinder.bottom_radius = 0.085
                color = Color(0.38,0.61,0.70)
            visual.mesh = cylinder
        else:
            var carton := BoxMesh.new()
            carton.size = Vector3(0.22,0.23,0.16)
            visual.mesh = carton
            color = Color(0.68,0.55,0.34)
        visual.material_override = _material(color)
        body.add_child(visual)
    var hit := CollisionShape3D.new()
    hit.shape = shape
    body.add_child(hit)
    var label := _sign(body,Vector3(0,0.31,0),str(STATE.ITEMS[id]["name"])+"\nx%d" % PICKUP_UNITS,0.0018)
    label.name = "StockLabel"
    pickups[id] = body

func _label(parent: Node,text_value: String) -> Label:
    var label := Label.new()
    label.text = text_value
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(label)
    return label

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    layer.add_child(hud)
    hud.position = Vector2(16,12)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var dot := Label.new()
    layer.add_child(dot)
    dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    dot.text = "+"
    dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    prompt = Label.new()
    layer.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    prompt.offset_left = -480
    prompt.offset_right = 480
    prompt.offset_top = -72
    prompt.offset_bottom = -15
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel = PanelContainer.new()
    layer.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.offset_left = 110
    panel.offset_right = -110
    panel.offset_top = 105
    panel.offset_bottom = -90
    var outer := VBoxContainer.new()
    panel.add_child(outer)
    var top := HBoxContainer.new()
    outer.add_child(top)
    var title := _label(top,"ASHFALL / COOKING PLAYTEST — isolated session")
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var close := Button.new()
    close.text = "Close / Esc"
    close.pressed.connect(_close_menu)
    top.add_child(close)
    progress_label = _label(outer,"")
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    outer.add_child(scroll)
    rows = VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(rows)
    panel.hide()

func _row(text_value: String,action: String="",callback: Callable=Callable(),enabled: bool=true) -> void:
    var line := HBoxContainer.new()
    rows.add_child(line)
    var label := _label(line,text_value)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if not action.is_empty():
        var button := Button.new()
        button.text = action
        button.disabled = not enabled
        button.pressed.connect(callback)
        line.add_child(button)

func _say(message: String) -> void:
    notice = message
    notice_left = 4.0

func _ray_body() -> Node3D:
    if not camera.is_current():
        return null
    var origin := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*SITES.INTERACT_DISTANCE,1,[player.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Node3D

func _input(event: InputEvent) -> void:
    if not ready_for_play or not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.physical_keycode:
        KEY_F4:
            if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
                return
            # Keep the viewport attached until this input event is handled.
            get_tree().reload_current_scene.call_deferred()
        KEY_TAB:
            if menu.is_empty():
                _open_menu("pantry")
            else:
                _close_menu()
        KEY_ESCAPE:
            if menu.is_empty():
                return
            _close_menu()
        KEY_E:
            if not menu.is_empty():
                _close_menu()
            elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
                queued = focus
        _:
            return
    get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    if not ready_for_play:
        return
    focus = _ray_body()
    if is_instance_valid(queued):
        var target := queued
        queued = null
        if target==focus and menu.is_empty():
            _interact(target)
    if not profile.craft_job.is_empty():
        var station := str(profile.craft_job["station"])
        var id := str(profile.craft_job["id"])
        var completed := profile.advance_craft(delta,station,_station_ready(station))
        if profile.craft_job.is_empty():
            if station=="kitchen":
                facility.call("finish_cooking",completed)
            else:
                facility.call("set_cooking_active",false)
            _say("Prepared: "+str(CRAFT.recipe(id)["name"]) if completed else profile.message)
            _render_menu()
        else:
            if station=="kitchen":
                facility.call("update_cooking_progress",id,float(profile.craft_job["remaining_ms"]))
            progress_label.text = "%s — %.1f seconds remaining" % [CRAFT.recipe(id)["name"],float(profile.craft_job["remaining_ms"])/1000.0]
    if ledger.phase==STATE.Phase.ACTIVE and menu.is_empty():
        condition.advance(delta,bool(player.get("sprinting")))
    notice_left = maxf(0.0,notice_left-delta)
    hud.text = "COOKING LAB | WASD / E interact / Tab pantry / F4 reset\nEnergy %.1f   Hydration %.1f   Pack %.2f kg   Pantry %d item types" % [condition.energy,condition.hydration,float(ledger.weight_g())/1000.0,profile.data["stash"].size()]
    if not menu.is_empty():
        prompt.text = ""
    elif notice_left>0.0:
        prompt.text = notice
    else:
        prompt.text = _focus_prompt()

func _focus_prompt() -> String:
    if not is_instance_valid(focus):
        return "Collect supplies outside; cook at the staff-room hotplate. Tab: pantry / taste."
    if focus.has_meta("lab_item"):
        return "[E] Collect "+str(STATE.ITEMS[str(focus.get_meta("lab_item"))]["name"])
    var id := META.target(focus)
    if id=="facility_cooking":
        return "[E] Use hotplate"
    if id=="facility_medical":
        return "[E] Collect water at sink"
    if focus.has_meta(META.POLICE_UTILITY):
        return str(infrastructure.call("prompt_for",id))
    if focus.has_meta(META.POLICE_FIXTURE) and focus.get_parent().has_method("fixture_prompt"):
        return str(focus.get_parent().call("fixture_prompt"))
    return ""

func _interact(body: Node3D) -> void:
    if body.has_meta("lab_item"):
        _collect(body)
        return
    var id := META.target(body)
    if body==facility.get("targets").get("facility_cooking"):
        _open_menu("kitchen")
    elif body==facility.get("targets").get("facility_medical"):
        _open_menu("washroom_tap")
    elif body.has_meta(META.POLICE_UTILITY) and body==infrastructure.get("controls").get(id):
        _say(str(infrastructure.call("request",id)))
    elif body.has_meta(META.POLICE_FIXTURE) and body.get_parent().has_method("request_toggle"):
        _say(str(body.get_parent().call("request_toggle")))

func _collect(body: Node3D) -> bool:
    if not is_instance_valid(body) or not body.has_meta("lab_item"):
        return false
    var id := str(body.get_meta("lab_item"))
    if pickups.get(id)!=body or int(body.get_meta("lab_remaining",0))<=0:
        return false
    if bool(profile.data["active"]):
        _say("Return the tasting pack via Tab before collecting more stock.")
        return false
    # Lab-only micro-return: the actual field pickup and profile settlement
    # move the unit to the isolated pantry. The hidden record is a fixture.
    var trial := STATE.new()
    if not trial.begin():
        return false
    trial.remaining = {LAB_SOURCE:{id:1},LAB_RECORDS:{STATE.OBJECTIVE:1}}
    if not (trial.inspect(LAB_SOURCE) and trial.take(LAB_SOURCE,id) and trial.inspect(LAB_RECORDS) and trial.take(LAB_RECORDS,STATE.OBJECTIVE) and profile.begin_run({})):
        _say("Could not collect supply.")
        return false
    if not profile.settle(trial.pack,trial.accounting_snapshot()):
        _say(profile.message)
        profile.abandon_active()
        return false
    var left := int(body.get_meta("lab_remaining"))-1
    body.set_meta("lab_remaining",left)
    if left==0:
        pickups.erase(id)
        body.queue_free()
    else:
        var label := body.get_node("StockLabel") as Label3D
        label.text = str(STATE.ITEMS[id]["name"])+"\nx%d" % left
    _say("Stored one "+str(STATE.ITEMS[id]["name"])+" in the lab pantry.")
    return true

func _station_ready(station: String) -> bool:
    if not is_instance_valid(focus) or bool(profile.data["active"]):
        return false
    if station=="kitchen":
        return menu=="kitchen" and focus==facility.get("targets").get("facility_cooking") and bool(facility.call("cooking_available")) and bool(infrastructure.get("breaker_on"))
    if station=="washroom_tap":
        return menu=="washroom_tap" and focus==facility.get("targets").get("facility_medical") and bool(infrastructure.call("water_available")) and bool(infrastructure.get("tap_on"))
    return false

func _open_menu(view: String) -> void:
    menu = view
    player.set("controls_locked",true)
    player.velocity = Vector3.ZERO
    if DisplayServer.get_name()!="headless":
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    panel.show()
    _render_menu()

func _close_menu() -> void:
    profile.cancel_craft()
    facility.call("set_cooking_active",false)
    menu = ""
    panel.hide()
    player.set("controls_locked",false)
    if DisplayServer.get_name()!="headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _start_recipe(id: String) -> bool:
    var station := str(CRAFT.recipe(id).get("station",""))
    if not profile.start_craft(id,station,_station_ready(station)):
        _say(profile.message)
        _render_menu()
        return false
    facility.call("set_cooking_active",station=="kitchen",id)
    _render_menu()
    return true

func _cancel_job() -> void:
    profile.cancel_craft()
    facility.call("set_cooking_active",false)
    _say("Canceled. Supplies unchanged.")
    _render_menu()

func _toggle_utility(id: String) -> void:
    _say(str(infrastructure.call("request",id)))
    # A running job is revalidated on the next physics tick, exactly as live.
    if profile.craft_job.is_empty():
        _render_menu()

func _render_menu() -> void:
    if menu.is_empty():
        return
    var kitchen_active: bool = menu=="kitchen" and not profile.craft_job.is_empty() and profile.craft_job.get("station","")=="kitchen"
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.anchor_top = 1.0 if kitchen_active else 0.0
    panel.offset_left = 110
    panel.offset_right = -110
    panel.offset_top = -195 if kitchen_active else 105
    panel.offset_bottom = -12 if kitchen_active else -90
    for child in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    progress_label.text = notice if not notice.is_empty() else "Test stock only. No campaign saves."
    if menu=="pantry":
        _render_pantry()
        return
    var station := menu
    _row("Hotplate / cooking and water treatment" if station=="kitchen" else "Washroom / collect untreated water")
    if bool(profile.data["active"]):
        _row("Return your tasting pack first (Tab).")
    if station=="kitchen":
        _row("Power: "+("ON" if bool(infrastructure.get("breaker_on")) else "OFF"),"Toggle breaker",_toggle_utility.bind("police_utility_breaker"))
    else:
        _row("Pump: "+("ON" if bool(infrastructure.get("pump_on")) else "OFF"),"Toggle pump",_toggle_utility.bind("police_utility_pump"))
        _row("Tap: "+("OPEN" if bool(infrastructure.get("tap_on")) else "CLOSED"),"Toggle tap",_toggle_utility.bind("police_utility_tap"))
    if not profile.craft_job.is_empty():
        _row("Preparing "+str(CRAFT.recipe(str(profile.craft_job["id"]))["name"]),"Cancel",_cancel_job)
        return
    var stock: Dictionary = profile.data["stash"]
    var ordered: Array[String] = []
    for ready in [true,false]:
        for id in CRAFT.recipe_ids():
            if CRAFT.recipe(id)["station"]==station and bool(profile.craft_preview(id,station,_station_ready(station))["ok"])==ready:
                ordered.append(id)
    for id in ordered:
        var spec := CRAFT.recipe(id)
        var preview := profile.craft_preview(id,station,_station_ready(station))
        _row("%s / %.0f s" % [spec["name"],float(spec["duration_ms"])/1000.0],"Prepare",_start_recipe.bind(id),bool(preview["ok"]))
        for req in CRAFT.requirements(id,STATE.ITEMS,stock):
            _row("    %s: %d/%d available%s" % [STATE.ITEMS[req["id"]]["name"],req["available"],req["needed"]," (retained)" if req["retained"] else ""])
        var outputs := PackedStringArray()
        for output in spec["outputs"]:
            outputs.append("%s x%d" % [STATE.ITEMS[output]["name"],spec["outputs"][output]])
        _row("    Produces: "+"; ".join(outputs))
        if not bool(preview["ok"]):
            _row("    Unavailable: "+str(preview["reason"]).replace("_"," "))
    _row("Close, then Tab to see and taste the results.")

func _render_pantry() -> void:
    if ledger.phase==STATE.Phase.ACTIVE:
        _row("Tasting pack | Energy %.1f / Hydration %.1f" % [condition.energy,condition.hydration])
        _row("Lower test vitals for another consumption check.","Set hunger/thirst",_reset_vitals)
        var ids: Array = ledger.pack.keys()
        ids.sort()
        for id in ids:
            if id==STATE.OBJECTIVE:
                continue
            var item: Dictionary = STATE.ITEMS[id]
            _row("%s x%d / %d g" % [item["name"],ledger.pack[id],int(item["grams"])*int(ledger.pack[id])],"Eat all" if STATE.MEAL_HALVES.has(id) else "Use",_eat.bind(str(id),false),condition.can_use(str(id)))
            if STATE.MEAL_HALVES.has(id):
                _row("    Retain the other half","Eat half",_eat.bind(str(id),true),condition.can_use(str(id)))
        _row("Deposit everything remaining in the lab pantry.","Return pack",_return_pack)
        return
    _row("Collected stock and prepared meals. Select one edible item to begin a real tasting run.")
    var stock: Dictionary = profile.data["stash"]
    var ids: Array = stock.keys()
    ids.sort()
    if ids.is_empty():
        _row("Pantry empty. Pick up supplies outside the station.")
    for id in ids:
        var item: Dictionary = STATE.ITEMS[id]
        var edible: bool = str(item["behavior"])=="consumable"
        _row("%s x%d / %d g each" % [item["name"],stock[id],item["grams"]],"Taste" if edible else "",_taste.bind(str(id)) if edible else Callable(),edible)

func _reset_vitals() -> void:
    condition.energy = 10.0
    condition.hydration = 10.0
    condition.health = 50.0
    _render_menu()

func _taste(id: String) -> bool:
    if not STATE.ITEMS.has(id) or STATE.ITEMS[id]["behavior"]!="consumable" or ledger.phase==STATE.Phase.ACTIVE:
        return false
    var loadout := {id:1}
    if not profile.begin_run(loadout):
        _say(profile.message)
        return false
    ledger.begin()
    ledger.pack = loadout.duplicate(true)
    ledger.accounting_staged = loadout.duplicate(true)
    _reset_vitals()
    return true

func _eat(id: String,half: bool=false) -> bool:
    var used := condition.use(ledger,id,half)
    _say(ledger.last_message if used else "Cannot consume this item now.")
    _render_menu()
    return used

func _return_pack() -> bool:
    if ledger.phase!=STATE.Phase.ACTIVE:
        return false
    if not ledger.objective_carried():
        ledger.remaining[LAB_RECORDS] = {STATE.OBJECTIVE:1}
        if not (ledger.inspect(LAB_RECORDS) and ledger.take(LAB_RECORDS,STATE.OBJECTIVE)):
            return false
    if not profile.settle(ledger.pack,ledger.accounting_snapshot()):
        _say(profile.message)
        _render_menu()
        return false
    ledger.extract()
    # Start with a fresh field object for the next isolated tasting run.
    ledger = STATE.new()
    _say("Remaining food and containers returned to the lab pantry.")
    _render_menu()
    return true
