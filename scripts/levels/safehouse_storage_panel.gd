extends VBoxContainer
## V6 catalog, sort/filter, icon and exact loadout rules shared with Crossroads.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const STORAGE = preload("res://scripts/levels/safehouse_storage.gd")
signal refresh_requested
var storage: RefCounted
var query := ""
var category := "all"
var sort_mode := 0
var search: LineEdit
var categories: OptionButton
var sorts: OptionButton
var summary: Label
var status: Label
var meter: ProgressBar
var panes: GridContainer
var stash_scroll: ScrollContainer
var pack_scroll: ScrollContainer
var stash_rows: VBoxContainer
var pack_rows: VBoxContainer
var buttons: Array[Button] = []
var toolbar: FlowContainer
var action_bar: FlowContainer

func _ready() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_theme_constant_override("separation",8)
    summary = _label("",15)
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(summary)
    meter = ProgressBar.new()
    meter.show_percentage = false
    meter.custom_minimum_size.y = 14
    add_child(meter)
    var filters := HFlowContainer.new()
    toolbar = filters
    add_child(filters)
    search = LineEdit.new()
    search.placeholder_text = "Search stored items"
    search.clear_button_enabled = true
    search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    filters.add_child(search)
    search.text_changed.connect(_search)
    categories = OptionButton.new()
    for name in STATE.FILTER_NAMES:
        categories.add_item(name)
    filters.add_child(categories)
    categories.item_selected.connect(_filter)
    sorts = OptionButton.new()
    for name in STATE.INVENTORY_SORTS:
        sorts.add_item(name)
    filters.add_child(sorts)
    sorts.item_selected.connect(_sort)
    var actions := HFlowContainer.new()
    action_bar = actions
    add_child(actions)
    for entry in [["Light kit","light"],["Extended kit","extended"],["Clear loadout","clear"]]:
        var button := Button.new()
        button.text = entry[0]
        button.pressed.connect(_preset.bind(str(entry[1])))
        actions.add_child(button)
        buttons.append(button)
    var reload := Button.new()
    reload.text = "Refresh recovery data"
    reload.pressed.connect(func(): refresh_requested.emit())
    actions.add_child(reload)
    panes = GridContainer.new()
    panes.columns = 2
    panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panes.add_theme_constant_override("h_separation",12)
    panes.add_theme_constant_override("v_separation",8)
    add_child(panes)
    stash_scroll = _scroll("Stored recovery stock")
    stash_rows = stash_scroll.get_child(0) as VBoxContainer
    pack_scroll = _scroll("Staged deployment loadout")
    pack_rows = pack_scroll.get_child(0) as VBoxContainer
    status = _label("",14)
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(status)
    resized.connect(_layout)

func _layout() -> void:
    if is_instance_valid(panes):
        panes.columns = 2 if size.x>=760.0 else 1

func _label(value: String,point_size: int=14) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size",point_size)
    return label

func _scroll(heading: String) -> ScrollContainer:
    var holder := VBoxContainer.new()
    holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    holder.add_child(_label(heading,18))
    panes.add_child(holder)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(0,110)
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    holder.add_child(scroll)
    var rows := VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation",5)
    scroll.add_child(rows)
    return scroll

func _search(value: String) -> void:
    query = value
    render()

func _filter(index: int) -> void:
    category = STATE.INVENTORY_FILTERS[index]
    render()

func _sort(index: int) -> void:
    sort_mode = index
    render()

func _preset(key: String) -> void:
    if storage==null:
        return
    if key=="clear":
        storage.call("clear")
    else:
        storage.call("preset",key)
    render()

func _apply(id: String,quantity: SpinBox) -> void:
    if storage==null:
        return
    storage.call("set_quantity",id,int(quantity.value))
    render()

func _remove(id: String) -> void:
    if storage!=null:
        storage.call("set_quantity",id,0)
        render()

func _clear_rows(rows: VBoxContainer) -> void:
    for child in rows.get_children():
        rows.remove_child(child)
        child.queue_free()

func _card(parent: VBoxContainer,id: String,count: int,staged: bool) -> void:
    var item: Dictionary = STATE.ITEMS[id]
    var card := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10,0.14,0.11)
    var rarity := str(item["rarity"])
    var tint := Color(0.75,0.81,0.71)
    match rarity:
        "Uncommon": tint = Color(0.66,0.83,0.60)
        "Rare": tint = Color(0.55,0.73,0.91)
        "Very Rare": tint = Color(0.79,0.65,0.91)
        "Exceptional": tint = Color(0.92,0.77,0.44)
    style.border_color = tint.darkened(0.55)
    style.set_border_width_all(1)
    style.set_corner_radius_all(3)
    style.set_content_margin_all(6)
    card.add_theme_stylebox_override("panel",style)
    parent.add_child(card)
    var row := HBoxContainer.new()
    card.add_child(row)
    var icon := TextureRect.new()
    icon.texture = ICONS.texture_for(id,str(item["category"]))
    icon.custom_minimum_size = Vector2(30,30)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = tint
    row.add_child(icon)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(content)
    var heading := _label("%s ×%d" % [item["name"],count],15)
    heading.modulate = tint
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(heading)
    var sub := _label("%s / %.2f kg / %d CR" % [rarity,float(item["grams"])*count/1000.0,int(ECONOMY.SELL.get(id,0))*count],12)
    sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(sub)
    card.tooltip_text = str(item["description"])
    if staged:
        var remove := Button.new()
        remove.text = "Remove"
        remove.disabled = not bool(storage.call("can_prepare"))
        remove.pressed.connect(_remove.bind(id))
        row.add_child(remove)
    else:
        var controls := HBoxContainer.new()
        content.add_child(controls)
        var quantity := SpinBox.new()
        quantity.min_value = 0
        quantity.max_value = int(storage.call("max_quantity",id))
        quantity.step = 1
        quantity.value = int((storage.get("selected") as Dictionary).get(id,0))
        quantity.editable = bool(storage.call("can_prepare"))
        quantity.tooltip_text = "Exact staged quantity, not a withdrawal."
        controls.add_child(quantity)
        var apply := Button.new()
        apply.text = "Stage"
        apply.disabled = not bool(storage.call("can_prepare"))
        apply.pressed.connect(_apply.bind(id,quantity))
        controls.add_child(apply)

func render() -> void:
    if storage==null or not is_node_ready():
        return
    var stock: Dictionary = storage.call("stash")
    var selected: Dictionary = storage.get("selected")
    var stats: Dictionary = STATE.recovery_summary(stock)
    var profile: RefCounted = storage.get("profile")
    var data: Dictionary = profile.get("data")
    var grams := int(storage.call("selected_g"))
    var limit := int(storage.call("limit_g"))
    summary.text = "%d stored units / %.2f kg / %d CR balance\nStaged %.2f / %.2f kg • %.2f kg mission reserve" % [stats["units"],float(stats["grams"])/1000.0,int(data.get("credits",0)),grams/1000.0,limit/1000.0,float(STATE.CAPACITY_G-limit)/1000.0]
    meter.max_value = limit
    meter.value = grams
    status.text = str(storage.get("message"))
    if status.text.is_empty():
        status.text = "Staging only. Deployment is not connected yet."
    for button in buttons:
        button.disabled = not bool(storage.call("can_prepare"))
    var left_offset := stash_scroll.scroll_vertical
    var right_offset := pack_scroll.scroll_vertical
    _clear_rows(stash_rows)
    _clear_rows(pack_rows)
    var ids: Array[String] = STATE.ordered_items(stock,sort_mode,category,query)
    stash_rows.add_child(_label("%d / %d item types shown" % [ids.size(),stock.size()]))
    for id in ids:
        _card(stash_rows,id,int(stock[id]),false)
    if ids.is_empty():
        stash_rows.add_child(_label("No stored items match."))
    for id in STATE.ordered_items(selected,sort_mode):
        _card(pack_rows,id,int(selected[id]),true)
    if selected.is_empty():
        pack_rows.add_child(_label("No supplies staged."))
    stash_scroll.set_deferred("scroll_vertical",left_offset)
    pack_scroll.set_deferred("scroll_vertical",right_offset)
