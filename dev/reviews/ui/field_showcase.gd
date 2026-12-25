extends Control
## Read-only design review. No expedition controller or recovery store is created.
const ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const STATES := ["Normal", "Critical", "Overloaded", "Empty inventory", "Successful extraction"]
const HEADLINES := ["Field ready", "Medical attention required", "Mission reserve compromised", "Pack empty", "Records delivered"]
@onready var condition := ProgressBar.new()
@onready var alert := Label.new()
@onready var manifest := VBoxContainer.new()
@onready var detail := Label.new()
@onready var workspaces := GridContainer.new()
var balance := 100
var stored := 0
@onready var order := SpinBox.new()
@onready var confirm := Button.new()
@onready var receipt := Label.new()
@onready var reduced := CheckButton.new()
var fade: Tween

func _label(parent: Control, caption: String, points: int) -> Label:
    var label := Label.new()
    label.text = caption
    label.add_theme_font_size_override("font_size", points)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(label)
    return label

func _ready() -> void:
    var backdrop := ColorRect.new()
    backdrop.color = Color("#101613")
    add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var scroll := ScrollContainer.new()
    add_child(scroll)
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scroll.offset_left = 32
    scroll.offset_right = -32
    scroll.offset_top = 24
    scroll.offset_bottom = -24
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation", 14)
    scroll.add_child(column)
    _label(column, "NORTHLINE   /   ASHFALL", 18)
    _label(column, "Field equipment review", 44)
    _label(column, "Simulated expedition   /   local preview", 18)
    var modes := HFlowContainer.new()
    column.add_child(modes)
    for index in STATES.size():
        var button := Button.new()
        button.text = STATES[index]
        button.pressed.connect(_show_state.bind(index))
        modes.add_child(button)
        if index == 0:
            button.grab_focus()
    var panel := PanelContainer.new()
    column.add_child(panel)
    var body := VBoxContainer.new()
    panel.add_child(body)
    _label(body, "EXPEDITION STATUS", 16)
    body.add_child(alert)
    alert.add_theme_font_size_override("font_size", 28)
    body.add_child(condition)
    condition.custom_minimum_size.y = 12
    condition.show_percentage = false
    column.add_child(workspaces)
    workspaces.add_theme_constant_override("h_separation",16)
    workspaces.add_theme_constant_override("v_separation",12)
    resized.connect(_layout)
    _layout()
    var pack := _workspace("Carried supplies")
    pack.add_child(manifest)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    pack.add_child(detail)
    var equipment := _workspace("Equipment")
    for item in [["Standard backpack","8.00 kg capacity",true],["Field harness","Reduces sprint stamina cost by 15%.",false]]:
        var slot := preload("res://scripts/ui/field_equipment_slot.gd").new()
        slot.configure(item[0],item[1],item[2])
        equipment.add_child(slot)
    var exchange := _workspace("Recovery exchange")
    _label(exchange,"Water bottle   /   22 CR each",18)
    order.min_value = 1
    order.max_value = 4
    exchange.add_child(order)
    exchange.add_child(confirm)
    receipt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    exchange.add_child(receipt)
    order.value_changed.connect(_quote)
    confirm.pressed.connect(_purchase)
    _quote(1)
    receipt.text = "100 CR available   /   0 stored"
    var palette := HFlowContainer.new()
    column.add_child(palette)
    for token in [["Surface","#19211d"],["Ready","#9cae88"],["Hydration","#7da4b6"],["Warning","#e5bc81"],["Critical","#d58d7e"]]:
        var sample := HBoxContainer.new()
        palette.add_child(sample)
        var swatch := ColorRect.new()
        swatch.color = Color(token[1])
        swatch.custom_minimum_size = Vector2(20,12)
        swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        sample.add_child(swatch)
        var caption := Label.new()
        caption.text = token[0]+"  "
        sample.add_child(caption)
    reduced.text = "Reduce interface motion"
    column.add_child(reduced)
    _show_state(0)

func _workspace(title: String) -> VBoxContainer:
    var body := VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    workspaces.add_child(body)
    _label(body,title,26)
    return body

func _layout() -> void:
    workspaces.columns = 3 if size.x>=950 else (2 if size.x>=650 else 1)

func _quote(value: float) -> void:
    confirm.text = "Confirm purchase   /   %d CR" % (int(value)*22)
    confirm.disabled = int(value)*22>balance

func _purchase() -> void:
    var units := int(order.value)
    if units<1 or units*22>balance:
        return
    balance -= units*22
    stored += units
    order.max_value = maxi(1,floori(balance/22.0))
    _quote(order.value)
    receipt.text = "Purchase confirmed   /   %d CR left   /   %d stored" % [balance,stored]

func _show_state(index: int) -> void:
    if fade:
        fade.kill()
    alert.modulate.a = 1
    alert.text = HEADLINES[index]
    alert.modulate = Color("#f2b88d") if index in [1, 2] else Color("#c6d6af")
    if not reduced.button_pressed:
        fade = create_tween()
        fade.tween_property(alert,"modulate:a",1.0,0.12).from(0.72)
    condition.value = [86, 14, 100, 0, 100][index]
    for child in manifest.get_children():
        manifest.remove_child(child)
        child.queue_free()
    detail.text = ""
    if index == 3:
        _label(manifest, "No supplies carried.", 18)
        return
    for item in [["water","Water","Hydration",2],["bandage","Field dressing","Medical",1],["food_tin","Tinned food","Nutrition",3]]:
        var button := Button.new()
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.icon = ICONS.texture_for(item[0], "")
        button.text = "%s   ×%d" % [item[1], item[3]]
        button.pressed.connect(func(): detail.text = "%s   /   %s   /   %d carried" % [item[1],item[2],item[3]])
        manifest.add_child(button)
