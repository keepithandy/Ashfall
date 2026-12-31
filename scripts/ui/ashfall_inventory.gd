extends RefCounted
## Presentation shared by field containers, the player pack and recovery storage.
## All quantities and actions stay with the expedition.

const PAPER := Color("#ebe3cc")
const MUTED := Color("#aaa699")
const LINE := Color("#393732")
const ACCENT := Color("#c6b489")
const BACKGROUND := Color("#121210")
const MARK = preload("res://assets/ui/intro_ashfall_wordmark.png")

# Field-only palette. Menu settings share the base theme above.
const ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const WHITE := Color("#eff1ed")
const STEEL := Color("#bcc2c1")
const RUST := Color("#d66046")
const PLATE := Color("#333939ea")
const SLOT := Color("#242929dd")

# The preview never takes focus or changes the expedition ledger.
class PatrolPreview extends CenterContainer:
    const Items = preload("res://scripts/levels/crossroads_expedition_state.gd")
    const MAX_ROWS := 4
    var summary: Label
    var keycap: Label
    var contents := VBoxContainer.new()
    var lines: Array[Label] = []
    var last_stock: Dictionary = {}

    func _init() -> void:
        name = "PatrolLoot"
        mouse_filter = MOUSE_FILTER_IGNORE
        # Keep the sight line clear as the preview grows or shrinks.
        anchor_left = 0.58
        anchor_right = 0.58
        anchor_top = 0.24
        anchor_bottom = 1.0
        offset_right = 316
        hide()

        var frame := PanelContainer.new()
        frame.custom_minimum_size.x = 316
        var plate := StyleBoxFlat.new()
        plate.bg_color = Color("#111617e6")
        plate.set_content_margin_all(10)
        plate.content_margin_left = 14
        plate.content_margin_right = 14
        plate.border_color = RUST
        plate.border_width_left = 4
        plate.shadow_color = Color("#00000059")
        plate.shadow_size = 5
        frame.add_theme_stylebox_override("panel",plate)
        add_child(frame)

        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation",8)
        frame.add_child(column)
        var header := HBoxContainer.new()
        header.add_theme_constant_override("separation",9)
        column.add_child(header)
        var tags := ICONS.glyph("patrol_tags",36)
        tags.modulate = PAPER
        header.add_child(tags)
        var identity := VBoxContainer.new()
        identity.size_flags_horizontal = SIZE_EXPAND_FILL
        identity.add_theme_constant_override("separation",0)
        header.add_child(identity)
        identity.add_child(_label("FALLEN PATROL",18,WHITE))
        summary = _label("Empty",15,STEEL)
        identity.add_child(summary)

        keycap = _label("",15,BACKGROUND)
        keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        keycap.custom_minimum_size = Vector2(26,25)
        keycap.size_flags_vertical = SIZE_SHRINK_CENTER
        var key_style := StyleBoxFlat.new()
        key_style.bg_color = PAPER
        key_style.content_margin_left = 5
        key_style.content_margin_right = 5
        key_style.set_corner_radius_all(2)
        keycap.add_theme_stylebox_override("normal",key_style)
        header.add_child(keycap)
        header.add_child(_label("Open",16,PAPER))

        column.add_child(contents)
        var divider := ColorRect.new()
        divider.custom_minimum_size.y = 1
        divider.color = Color("#515958")
        contents.add_child(divider)
        for i in MAX_ROWS+1:
            var line := _label("",16 if i<MAX_ROWS else 14,WHITE if i<MAX_ROWS else STEEL)
            line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            contents.add_child(line)
            lines.append(line)
        mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED

    func _label(text: String, pixels: int, tint: Color) -> Label:
        var label := Label.new()
        label.text = text
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size",pixels)
        label.add_theme_color_override("font_color",tint)
        return label

    func refresh(stock: Dictionary, hint: String) -> void:
        var key := hint.trim_prefix("[").trim_suffix("]")
        if keycap.text==key and last_stock==stock:
            return
        keycap.text = key
        last_stock = stock.duplicate()
        var ids := Items.ordered_items(stock)
        var units := 0
        for id in ids:
            units += int(stock[id])
        summary.text = "Empty" if units==0 else ("1 item" if units==1 else "%d items" % units)
        contents.visible = not ids.is_empty()
        for i in lines.size():
            var line := lines[i]
            line.visible = i<ids.size()
            if not line.visible:
                continue
            if i==MAX_ROWS:
                line.text = "+ %d more" % (ids.size()-MAX_ROWS)
            else:
                var id := ids[i]
                var count := int(stock[id])
                line.text = str(Items.ITEMS[id].name)+("  ×%d" % count if count>1 else "")


class Vitals extends HBoxContainer:
    var values: Array[Label] = []

    func _init() -> void:
        add_theme_constant_override("separation",11)
        for stat in [["health","Health"],["water_drop","Water"],["food","Energy"]]:
            var group := HBoxContainer.new()
            group.add_theme_constant_override("separation",3)
            group.tooltip_text = stat[1]
            group.mouse_filter = MOUSE_FILTER_STOP
            group.add_child(ICONS.glyph(stat[0],18))
            var value := Label.new()
            value.add_theme_font_size_override("font_size",16)
            value.custom_minimum_size.x = 25
            value.accessibility_name = stat[1]
            group.add_child(value)
            values.append(value)
            add_child(group)

    func refresh(health: int, water: int, energy: int) -> void:
        var current := [health,water,energy]
        for i in values.size():
            var value := values[i]
            var number := str(current[i])
            if value.text != number:
                value.text = number
                value.get_parent().modulate = Color("#ff8972") if current[i]<=25 else WHITE

class Section extends VBoxContainer:
    var band := PanelContainer.new()
    var header := HBoxContainer.new()
    var title := Label.new()
    var info := Label.new()
    var rule := ColorRect.new()
    var fill := ColorRect.new()

    func _init() -> void:
        size_flags_horizontal = SIZE_EXPAND_FILL
        size_flags_vertical = SIZE_EXPAND_FILL
        add_theme_constant_override("separation", 3)
        band.theme_type_variation = &"CargoHeader"
        add_child(band)
        band.add_child(header)
        title.size_flags_horizontal = SIZE_EXPAND_FILL
        title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        title.clip_text = true
        title.add_theme_color_override("font_color", WHITE)
        header.add_child(title)
        info.add_theme_color_override("font_color", STEEL)
        info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        header.add_child(info)
        rule.custom_minimum_size.y = 2
        rule.color = Color("#474d4e")
        add_child(rule)
        rule.add_child(fill)
        fill.anchor_bottom = 1
        fill.color = Color("#a9bc94")

    func configure(show_title: bool, compact: bool) -> void:
        title.add_theme_font_size_override("font_size", 17 if compact else 24)
        info.add_theme_font_size_override("font_size", 14 if compact else 16)
        band.visible = show_title
        rule.visible = show_title

    func caption(label: String, detail: String, fraction := 0.0, warning := false) -> void:
        title.text = label.to_upper()
        title.tooltip_text = label
        info.text = detail
        fill.anchor_right = clampf(fraction, 0.0, 1.0)
        fill.color = RUST if warning else Color("#a9bc94")

static func surface(color: Color, horizontal := 0, vertical := 0) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.content_margin_left = horizontal
    style.content_margin_right = horizontal
    style.content_margin_top = vertical
    style.content_margin_bottom = vertical
    return style

static func panel_surface() -> StyleBoxFlat:
    var style := surface(Color("#111516cf"),10,9)
    style.border_color = Color("#969e9f66")
    style.set_border_width_all(1)
    style.shadow_color = Color(0,0,0,0.4)
    style.shadow_size = 8
    return style

static func theme() -> Theme:
    var skin := Theme.new()
    var blank := surface(Color.TRANSPARENT, 8, 4)
    var focus := surface(Color.TRANSPARENT)
    focus.border_color = ACCENT
    focus.border_width_left = 2
    focus.border_width_right = 2
    var input := surface(BACKGROUND, 10, 5)
    input.border_color = LINE
    input.border_width_bottom = 1
    var hover := surface(Color("#21201c"), 8, 4)
    for type in [&"Button", &"OptionButton"]:
        skin.set_stylebox("normal", type, input if type == &"OptionButton" else blank)
        skin.set_stylebox("disabled", type, blank)
        skin.set_stylebox("hover", type, hover)
        skin.set_stylebox("pressed", type, hover)
        skin.set_stylebox("focus", type, focus)
        skin.set_color("font_color", type, Color("#c9c5b9"))
        skin.set_color("font_hover_color", type, Color("#fff2d4"))
        skin.set_color("font_focus_color", type, Color("#fff2d4"))
        skin.set_color("font_disabled_color", type, Color("#77746d"))
        skin.set_font_size("font_size", type, 17)
    skin.set_stylebox("normal", "LineEdit", input)
    skin.set_stylebox("focus", "LineEdit", focus)
    skin.set_stylebox("panel", "PanelContainer", surface(BACKGROUND, 10, 7))
    skin.set_color("font_color", "LineEdit", PAPER)
    skin.set_color("font_placeholder_color", "LineEdit", MUTED)
    skin.set_color("caret_color", "LineEdit", PAPER)
    skin.set_font_size("font_size", "LineEdit", 16)
    skin.set_stylebox("scroll", "VScrollBar", surface(Color("#141413"), 3))
    for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
        skin.set_stylebox(state, "VScrollBar", surface(Color("#656156") if state=="grabber" else ACCENT, 3, 8))
    return skin

static func field_theme() -> Theme:
    var skin := theme()
    var band := surface(PLATE,8,2)
    band.border_width_left = 3
    band.border_color = RUST
    skin.set_type_variation(&"CargoHeader",&"PanelContainer")
    skin.set_stylebox("panel","CargoHeader",band)
    var normal := surface(PLATE,8,4)
    var input := surface(SLOT,8,5)
    var hot := surface(Color("#954936"),8,4)
    var focus := surface(Color.TRANSPARENT)
    focus.border_color = WHITE
    focus.set_border_width_all(1)
    for type in [&"Button", &"OptionButton", &"LineEdit"]:
        skin.set_stylebox("normal",type,normal if type==&"Button" else input)
        skin.set_stylebox("focus",type,focus)
        skin.set_color("font_color",type,WHITE)
        skin.set_font_size("font_size",type,16)
        if type!=&"LineEdit":
            skin.set_stylebox("disabled",type,surface(SLOT,8,4))
            skin.set_stylebox("hover",type,hot)
            skin.set_stylebox("pressed",type,hot)
            skin.set_color("font_hover_color",type,Color.WHITE)
            skin.set_color("font_focus_color",type,WHITE)
            skin.set_color("font_disabled_color",type,Color("#898e8b"))
    skin.set_color("font_placeholder_color","LineEdit",STEEL)
    skin.set_stylebox("scroll","VScrollBar",surface(Color("#15191a80"),3))
    for state in ["grabber","grabber_highlight","grabber_pressed"]:
        skin.set_stylebox(state,"VScrollBar",surface(Color("#7b8482") if state=="grabber" else STEEL,3,8))
    return skin

# The equipped kit is a readout of the field loadout, separate from movable cargo.
static func gear_slot(parent: HBoxContainer, key: String, caption: String, detail: String, fitted: bool) -> Label:
    var tile := PanelContainer.new()
    var plate := surface(SLOT,2,2)
    plate.border_color = Color("#9cae92") if fitted else Color("#525656")
    plate.border_width_bottom = 2
    tile.add_theme_stylebox_override("panel",plate)
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.tooltip_text = detail
    tile.mouse_filter = Control.MOUSE_FILTER_STOP
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation",0)
    content.modulate = WHITE if fitted else Color("#909591")
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(ICONS.glyph(key,24))
    var text := Label.new()
    text.text = caption
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    text.add_theme_font_size_override("font_size",12)
    text.clip_text = true
    content.add_child(text)
    tile.add_child(content)
    parent.add_child(tile)
    return text

static func hands_slot(parent: HBoxContainer, held: String) -> void:
    var tile := PanelContainer.new()
    tile.add_theme_stylebox_override("panel",surface(PLATE,6,1))
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tile.size_flags_stretch_ratio = 2.75
    tile.tooltip_text = "In hands   ·   " + held
    tile.mouse_filter = Control.MOUSE_FILTER_STOP
    var line := HBoxContainer.new()
    line.add_child(ICONS.glyph("glove",25))
    var labels := VBoxContainer.new()
    labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    labels.alignment = BoxContainer.ALIGNMENT_CENTER
    labels.add_theme_constant_override("separation",0)
    for word in ["HANDS",held]:
        var text := Label.new()
        text.text = word
        text.add_theme_color_override("font_color",STEEL if word=="HANDS" else WHITE)
        text.add_theme_font_size_override("font_size",12 if word=="HANDS" else 16)
        text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        text.clip_text = true
        labels.add_child(text)
    line.add_child(labels)
    tile.add_child(line)
    parent.add_child(tile)

static func wordmark() -> TextureRect:
    var logo := TextureRect.new()
    logo.texture = MARK
    logo.custom_minimum_size = Vector2(158, 38)
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return logo

static func action(parent: Control, title: String, callback: Callable, enabled := true, hint := "") -> Button:
    return field_action(parent,"[ " + title + " ]",callback,enabled,hint)

static func field_action(parent: Control, title: String, callback: Callable, enabled := true, hint := "") -> Button:
    var button := Button.new()
    button.text = title
    button.disabled = not enabled
    button.tooltip_text = hint
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
    button.pressed.connect(callback)
    parent.add_child(button)
    return button
