extends PanelContainer
## A fitted or locked field-equipment slot, shared by the live pack and review.
func configure(title: String, description: String, fitted: bool) -> void:
    set_meta("equipment_slot", title)
    var body := VBoxContainer.new()
    add_child(body)
    var heading := Label.new()
    heading.text = title+"   /   "+("FITTED" if fitted else "LOCKED")
    heading.modulate = Color("#d5dfc4") if fitted else Color("#b1b9ac")
    heading.add_theme_font_size_override("font_size",16)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(heading)
    var detail := Label.new()
    detail.text = description
    detail.add_theme_font_size_override("font_size",14)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(detail)
