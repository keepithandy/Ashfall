extends Control
## Read-only design review. No expedition controller or recovery store is created.
const ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const STATES := ["Normal", "Critical", "Overloaded", "Empty inventory", "Successful extraction"]
const HEADLINES := ["Field ready", "Medical attention required", "Mission reserve compromised", "Pack empty", "Records delivered"]
var condition := ProgressBar.new()
var alert := Label.new()
var manifest := VBoxContainer.new()
var detail := Label.new()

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
    _label(column, "Carried supplies", 28)
    column.add_child(manifest)
    column.add_child(detail)
    _show_state(0)

func _show_state(index: int) -> void:
    alert.text = HEADLINES[index]
    alert.modulate = Color("#f2b88d") if index in [1, 2] else Color("#c6d6af")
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
