extends Node3D
## Standalone safehouse. V7.1.0 reads the existing recovery profile without
## changing it; deployment and economy transactions remain disconnected.
const SAFEHOUSE_AUDIO = preload("res://scripts/levels/safehouse_audio.gd")
const STORAGE = preload("res://scripts/levels/safehouse_storage.gd")
const STORAGE_PANEL = preload("res://scripts/levels/safehouse_storage_panel.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
@export var recovery_path := "user://crossroads_progress_v1"
var storage := STORAGE.new()
var storage_panel: VBoxContainer
const STATIONS := {
    "stash":["Recovery storage","Inspect durable recovery stock and stage a loadout. Staging does not remove items from storage."],
    "workshop":["Equipment workshop","Maintain and fit recovered field equipment. Existing permanent upgrade transactions will be connected in a later pass."],
    "trade":["Recovery exchange","A dedicated exchange counter for buying supplies and selling salvage. No transactions occur in this scene preview."],
    "medical":["Medical / rest","A quiet recovery room with a cot and medical storage. No health or resource effects in this architectural pass."],
    "quarters":["Living quarters","Sleeping, eating and personal space. No time skip or free supplies in this preview."],
    "dispatch":["Operations / deployment","The dispatch station will own mission preparation and departure; live scene transitions are deliberately not enabled yet."],
    "note_arrival":["Arrival checklist","Keep the inner gate closed after entry. Confirm room power, ventilation and pump before unpacking. Leave the corridor clear. The field exit is sealed during this preview."],
    "note_quarters":["A note by the bunks","Leave the spare blanket folded. Whoever comes in after you will need it. The thermos belongs to the night watch."],
    "note_operations":["Dispatch log / unsigned","The last crew marked the return route on the map. No confirmed report from the road since. Check equipment before leaving."],
    "note_utility":["Maintenance record","Ventilation bearing is noisy. Check the pump before using either basin. The emergency corridor circuit is separate. Do not drink untreated wash water."]
}
@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
var prompt: Label
var room_indicator: Label
var panel: PanelContainer
var title: Label
var detail: Label
var focus := ""
var control_focus: Node3D
var control_kind := ""
var feedback: Label
var feedback_seconds := 0.0
var active_station := ""
var utility_kind := ""
var interaction_requested := false
var focused_body: Node3D
var requested_body: Node3D
var controls_hint: Label
@onready var infrastructure: Node3D = $Infrastructure
var sound: Node3D
var furniture: Array[Node3D] = []

func _ready() -> void:
    sound = SAFEHOUSE_AUDIO.new()
    sound.name = "SafehouseAudio"
    add_child(sound)
    sound.call("bind_listener",player)
    infrastructure.connect("ventilation_changed",Callable(sound,"set_ventilation"))
    infrastructure.connect("power_changed",Callable(sound,"set_power"))
    infrastructure.connect("water_changed",Callable(sound,"set_water"))
    infrastructure.connect("flush_changed",Callable(sound,"set_flush"))
    sound.call("set_ventilation",bool(infrastructure.call("fan_running")))
    sound.call("set_power",bool(infrastructure.get("power_on")))
    sound.call("set_water",false,false)
    _collect_furniture(self)
    player.connect("arrival_reset",_clear_interaction)
    player.connect("landed",_on_player_landed)
    var layer := CanvasLayer.new()
    add_child(layer)
    var screen := Control.new()
    screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var header := Label.new()
    header.text = "NORTHLINE / SAFEHOUSE V7.1.0  •  RECOVERY STORAGE"
    header.position = Vector2(24,20)
    screen.add_child(header)
    room_indicator = Label.new()
    room_indicator.position = Vector2(24,44)
    room_indicator.modulate = Color(0.77,0.83,0.72)
    screen.add_child(room_indicator)
    prompt = Label.new()
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    screen.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    prompt.offset_left = -330
    prompt.offset_right = 330
    prompt.offset_top = 22
    prompt.offset_bottom = 60
    controls_hint = Label.new()
    controls_hint.text = "WASD Move   F Flashlight   E Interact   Esc Close / release mouse"
    screen.add_child(controls_hint)
    controls_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    controls_hint.offset_left = -340
    controls_hint.offset_right = 340
    controls_hint.offset_top = -38
    controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback = Label.new()
    feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback.modulate = Color(0.87,0.80,0.59)
    screen.add_child(feedback)
    feedback.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    feedback.offset_left = -350
    feedback.offset_right = 350
    feedback.offset_top = 62
    feedback.offset_bottom = 95
    panel = PanelContainer.new()
    screen.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.offset_left = -260
    panel.offset_right = 260
    panel.offset_top = -120
    panel.offset_bottom = 120
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.06,0.09,0.07,0.98)
    style.set_content_margin_all(16)
    panel.add_theme_stylebox_override("panel",style)
    var column := VBoxContainer.new()
    panel.add_child(column)
    title = Label.new()
    title.add_theme_font_size_override("font_size",24)
    column.add_child(title)
    detail = Label.new()
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(detail)
    storage_panel = STORAGE_PANEL.new()
    storage_panel.set("storage",storage)
    column.add_child(storage_panel)
    storage_panel.connect("refresh_requested",_refresh_storage)
    storage_panel.hide()
    var close := Button.new()
    close.text = "Return to safehouse"
    close.pressed.connect(_close_station)
    column.add_child(close)
    panel.hide()

func _collect_furniture(node: Node) -> void:
    if node is Node3D and node.has_method("occupied") and node.has_method("toggle"):
        furniture.append(node as Node3D)
    for child in node.get_children():
        _collect_furniture(child)

func _on_player_landed(impact: float) -> void:
    if is_instance_valid(sound):
        sound.call("play_landing",player.global_position,impact,bool(player.get("crouched")),bool(player.call("field_input_active")) and active_station.is_empty())

func _physics_process(delta: float) -> void:
    sound.call("update_walk",player.global_position,player.is_on_floor(),not bool(player.get("controls_locked")) and active_station.is_empty(),delta,float(player.call("stride_length")),bool(player.get("crouched")),bool(player.get("sprinting")),float(player.get("stamina")),float(player.call("_burden")))
    for item in furniture:
        item.call("advance",delta,player.global_position)
    for room in $RoomControls.get_children():
        room.call("advance",delta,player.global_position)
    feedback_seconds = maxf(0.0,feedback_seconds-delta)
    if feedback_seconds<=0.0:
        feedback.text = ""
    if not active_station.is_empty():
        interaction_requested = false
        return
    room_indicator.text = "LOCATION / "+room_at(player.global_position)
    _refresh_focus()
    if interaction_requested:
        interaction_requested = false
        # Require the same body under the fresh ray: a turn between input
        # and physics must not activate a different nearby switch.
        if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not bool(player.get("controls_locked")) and _same_requested_target():
            _activate_focus()
        requested_body = null

func _same_requested_target() -> bool:
    return is_instance_valid(requested_body) and is_instance_valid(focused_body) and requested_body==focused_body

func _clear_interaction() -> void:
    interaction_requested = false
    requested_body = null
    focus = ""
    control_focus = null
    focused_body = null
    control_kind = ""
    utility_kind = ""
    if is_instance_valid(prompt):
        prompt.text = "+"
    if is_instance_valid(sound):
        sound.call("reset_walk")

func _refresh_focus() -> void:
    focus = ""
    control_focus = null
    control_kind = ""
    utility_kind = ""
    var body := _look_body()
    focused_body = body
    if body!=null:
        var id := str(body.get_meta(METADATA.SAFEHOUSE_STATION,""))
        if STATIONS.has(id):
            focus = id
        utility_kind = str(body.get_meta(METADATA.SAFEHOUSE_UTILITY,""))
        var kind := str(body.get_meta(METADATA.SAFEHOUSE_CONTROL,""))
        if kind in ["door","light"] and body.get_parent().has_method("action_label"):
            control_focus = body.get_parent() as Node3D
            control_kind = kind
        elif kind=="furniture" and body.get_parent().has_method("toggle"):
            control_focus = body.get_parent() as Node3D
            control_kind = kind
    if not utility_kind.is_empty():
        prompt.text = "E  /  "+str(infrastructure.call("action_label",utility_kind))
    elif control_focus!=null and control_kind=="furniture":
        prompt.text = "E  /  "+str(control_focus.call("action_label"))
    elif control_focus!=null:
        prompt.text = "E  /  "+str(control_focus.call("action_label",control_kind))
    elif not focus.is_empty():
        prompt.text = "E  /  "+str(STATIONS[focus][0])
    else:
        prompt.text = "+"

static func room_at(at: Vector3) -> String:
    if at.z>7.0:
        if absf(at.x)<=1.8:
            return "ARRIVAL VESTIBULE"
        if at.x<0.0:
            return "UTILITY ROOM"
        return "WASHROOM" if at.z<10.0 else "KITCHENETTE"
    if absf(at.x)<=1.8:
        return "CENTRAL CORRIDOR"
    if at.z< -7.0/3.0:
        return "RECOVERY STORAGE" if at.x<0.0 else "WORKSHOP"
    if at.z>7.0/3.0:
        return "LIVING QUARTERS" if at.x<0.0 else "OPERATIONS"
    return "RECOVERY EXCHANGE" if at.x<0.0 else "MEDICAL"

func _look_body() -> Node3D:
    var start := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(start,start-camera.global_transform.basis.z*2.8,1,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return null
    return hit.get("collider") as Node3D

func _station_at_look() -> String:
    var body := _look_body()
    if body==null:
        return ""
    var id := str(body.get_meta(METADATA.SAFEHOUSE_STATION,""))
    return id if STATIONS.has(id) else ""

# Resolve the actual hit in the physics tick, never use a stale target from
# the previous frame. Input only queues one request.
func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and active_station.is_empty() and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        player.set("controls_locked",false)
        _clear_interaction()
        controls_hint.text = "WASD Move   F Flashlight   E Interact   Esc Close / release mouse"
        get_viewport().set_input_as_handled()
        return
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.physical_keycode==KEY_ESCAPE:
        _clear_interaction()
        if not active_station.is_empty():
            _close_station()
        else:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
            player.set("controls_locked",Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED)
            controls_hint.text = "Click or press Esc to resume" if bool(player.get("controls_locked")) else "WASD Move   F Flashlight   E Interact   Esc Close / release mouse"
        get_viewport().set_input_as_handled()
    elif event.physical_keycode==KEY_E and active_station.is_empty() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not bool(player.get("controls_locked")):
        interaction_requested = true
        requested_body = focused_body
        get_viewport().set_input_as_handled()

func _activate_focus() -> void:
    if not is_instance_valid(focused_body):
        return
    var source_position := focused_body.global_position
    if not utility_kind.is_empty():
        feedback.text = str(infrastructure.call("toggle",utility_kind))
        var utility_cue := "blocked" if feedback.text.begins_with("Water unavailable") or feedback.text.begins_with("Flush already") else "switch"
        sound.call("play_interaction",utility_cue,source_position)
        feedback_seconds = 2.5
    elif is_instance_valid(control_focus):
        var cue := "switch"
        if control_kind=="door":
            feedback.text = str(control_focus.call("toggle_door",player.global_position))
            cue = "blocked" if feedback.text.begins_with("Doorway occupied") else "door"
        elif control_kind=="light":
            feedback.text = str(control_focus.call("toggle_light"))
        elif control_kind=="furniture":
            feedback.text = str(control_focus.call("toggle",player.global_position))
            cue = "blocked" if feedback.text.begins_with("Furniture blocked") else "drawer"
        sound.call("play_interaction",cue,source_position)
        feedback_seconds = 2.5
    elif not focus.is_empty():
        _open_station(focus)

func _open_station(id: String) -> void:
    if not STATIONS.has(id):
        return
    _clear_interaction()
    active_station = id
    feedback.text = ""
    feedback_seconds = 0.0
    title.text = str(STATIONS[id][0])
    detail.text = str(STATIONS[id][1])
    storage_panel.visible = id=="stash"
    if id=="stash":
        panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        panel.offset_left = 24
        panel.offset_top = 64
        panel.offset_right = -24
        panel.offset_bottom = -52
        _refresh_storage()
    else:
        panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
        panel.offset_left = -260
        panel.offset_right = 260
        panel.offset_top = -120
        panel.offset_bottom = 120
    player.set("controls_locked",true)
    player.velocity = Vector3.ZERO
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    prompt.hide()
    panel.show()

func _refresh_storage() -> void:
    storage.refresh(recovery_path)
    storage_panel.call("render")

func _close_station() -> void:
    var focused := get_viewport().gui_get_focus_owner()
    if focused!=null and panel.is_ancestor_of(focused):
        focused.release_focus()
    storage_panel.hide()
    _clear_interaction()
    active_station = ""
    panel.hide()
    prompt.show()
    player.set("controls_locked",false)
    if DisplayServer.get_name()!="headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
