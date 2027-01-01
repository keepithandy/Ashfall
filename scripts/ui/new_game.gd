extends CenterContainer

signal chosen(mode: String)
signal canceled

const Rules = preload("res://scripts/levels/difficulty.gd")
const GOLD := Color("d6bb8c")
const COPY := [
    "Easy   /   More supplies. Map enabled.\nSlower hunger and thirst. Patrol hits hurt less.",
    "Medium   /   Standard supplies. Map enabled.\nNormal hunger, thirst and incoming patrol damage.",
    "Hard   /   About 30% fewer supplies. Map enabled.\nFaster hunger and thirst. Patrol hits hurt more."
]
var slider := HSlider.new()
var description := Label.new()
var start := Button.new()
var blackout := Button.new()

func _ready() -> void:
    name="NewGame"
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation",14)
    add_child(box)
    _label(box,"V E R B O V E     /     NEW GAME",17,GOLD)
    _label(box,"Difficulty",32)
    slider.min_value=0
    slider.max_value=2
    slider.step=1
    slider.tick_count=3
    slider.value=1
    slider.custom_minimum_size=Vector2(540,28)
    slider.accessibility_name="Difficulty"
    box.add_child(slider)
    var row := HBoxContainer.new()
    box.add_child(row)
    for i in 3:
        var button := Button.new()
        button.text=Rules.STANDARD[i].capitalize()
        button.flat=true
        button.size_flags_horizontal=SIZE_EXPAND_FILL
        button.alignment=[HORIZONTAL_ALIGNMENT_LEFT,HORIZONTAL_ALIGNMENT_CENTER,HORIZONTAL_ALIGNMENT_RIGHT][i]
        button.name=button.text
        button.pressed.connect(func(): slider.value=i)
        row.add_child(button)
    description.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    description.add_theme_color_override("font_color",GOLD)
    box.add_child(description)
    _button(box,start,"",func(): chosen.emit(Rules.STANDARD[int(slider.value)]))
    _label(box,"BLACKOUT    /    SEPARATE SAVE",17,GOLD)
    _label(box,"No map or waypoints. About 60% fewer supplies.\nFastest hunger and thirst. Patrol hits hurt the most.",16)
    _button(box,blackout,"Start Blackout",func(): chosen.emit(Rules.BLACKOUT))
    _label(box,"Damage you deal to patrols stays the same in every mode.",16)
    _button(box,Button.new(),"Back",func(): canceled.emit())
    slider.value_changed.connect(_select)
    _select(slider.value)
    slider.grab_focus()

func _select(value: float) -> void:
    description.text=COPY[int(value)]
    start.text="Start "+Rules.STANDARD[int(value)].capitalize()

func _label(box: Container, copy: String, pixels: int, ink:=Color("e1ded4")) -> void:
    var line := Label.new()
    line.text=copy
    line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    line.add_theme_font_size_override("font_size",pixels)
    line.add_theme_color_override("font_color",ink)
    box.add_child(line)

func _button(box: Container, button: Button, copy: String, action: Callable) -> void:
    button.text=copy
    button.custom_minimum_size.y=38
    button.add_theme_font_size_override("font_size",18)
    button.pressed.connect(action)
    box.add_child(button)

func _unhandled_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        canceled.emit()
