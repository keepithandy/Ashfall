extends VBoxContainer

var sequence: Tween
var done := false
var status: Label
var skip: Label
var title := Label.new()
var body := Label.new()

func play(location: Label, mapless: bool) -> void:
    status=location
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    alignment=BoxContainer.ALIGNMENT_CENTER
    add_theme_constant_override("separation",24)
    for line in [title,body]:
        line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        add_child(line)
    title.add_theme_color_override("font_color",Color("d6bb8c"))
    title.add_theme_font_size_override("font_size",30)
    body.add_theme_font_size_override("font_size",22)
    body.add_theme_constant_override("line_spacing",8)
    modulate.a=0
    skip=Label.new()
    skip.text="Esc   /   Skip"
    skip.modulate=Color("928d81")
    get_parent().add_child(skip)
    skip.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
    skip.position-=Vector2(32,24)
    sequence=create_tween()
    sequence.tween_interval(1.0)
    sequence.tween_property(status,"modulate:a",0.0,0.45)
    _slide("The last broadcast",
        "Ash fell on the market before dawn. By noon, the roads were sealed.\nThe last voice on the radio was the duty officer’s.\n“Anyone still in Verbove, report to reception.”",7.0)
    var route := "Go southwest from the market." if mapless else "Open the map with M and select D."
    _slide("Find the police station",
        "Head to Dairy Road. "+route+"\nUse the paperwork at reception to take your first assignment.\nMilitary patrols sweep the town. Stay low and keep out of sight.",8.0)
    sequence.tween_callback(_finish)

func _slide(heading: String, copy: String, duration: float) -> void:
    sequence.tween_callback(func():
        title.text=heading
        body.text=copy)
    sequence.tween_property(self,"modulate:a",1.0,0.55)
    sequence.tween_interval(duration)
    sequence.tween_property(self,"modulate:a",0.0,0.45)

func _input(event: InputEvent) -> void:
    if not done and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        cancel()

func cancel() -> void:
    if not done:
        sequence.kill()
        _finish()

func _finish() -> void:
    skip.hide()
    done=true
    hide()
    status.text="Entering Verbove…"
    status.modulate.a=1.0
