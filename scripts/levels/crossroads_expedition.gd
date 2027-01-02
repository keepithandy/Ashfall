extends Node3D
const C07 = preload("res://scripts/levels/c07/pilot.gd")
const HOME_STORE = preload("res://scripts/levels/reclamation/container.gd")
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## First-person interaction and expedition controller. The ledger is the only
## authority for stock, weight, objective possession, and successful extraction.
const INFRASTRUCTURE = preload("res://scripts/architecture/police_station_infrastructure.gd")
const FACILITY = preload("res://scripts/architecture/police_station_facility.gd")
const DRAWER_TARGET = preload("res://scripts/levels/crossroads_drawer_motion.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const INVENTORY = preload("res://scripts/ui/ashfall_inventory.gd")
const INVENTORY_ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const PACK_GRID = preload("res://scripts/levels/crossroads_pack_grid.gd")
const PACK_GRID_VIEW = preload("res://scripts/ui/crossroads_pack_grid_view.gd")
const STONE = preload("res://scripts/levels/crossroads_stone.gd")
const FIELD_WEAPONS = preload("res://scripts/firearms/field_loadout.gd")
const WEAPON_STAND = preload("res://scripts/firearms/station_weapons.gd")
const WEAPON_SPECS = preload("res://scripts/firearms/specs.gd")
var weapons: FIELD_WEAPONS
const FIELD_ARMS = preload("res://scripts/player/crossroads_arms.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const RETICLE = preload("res://scripts/ui/ashfall_reticle.gd")
const INDICATORS = preload("res://scripts/ui/field_indicators.gd")
const MENU = preload("res://scenes/levels/ashfall_menu.tscn")
const PAUSE_MUSIC_DELAY := 90
const SETTINGS_PANEL = preload("res://scripts/ui/ashfall_settings_panel.gd")
const CUES = preload("res://scripts/levels/crossroads_field_cues.gd")
const THREAT = preload("res://scripts/levels/crossroads_threat.gd")
const THREAT_BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE_STORE = preload("res://scripts/levels/crossroads_progress.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const DIRECTOR = preload("res://scripts/levels/crossroads_horror_director.gd")
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const VARIATION = preload("res://scripts/levels/crossroads_run_variation.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const PROPS = preload("res://scripts/levels/crossroads_expedition_props.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
## Enable the gameplay overlay for HUD review without changing modal menus.
@export var show_field_hud := false
var ledger := STATE.new()
var profile := PROFILE_STORE.new()
var difficulty := "medium"
var condition := CONDITION.new()
var dread_director := DIRECTOR.new()
var flashlight_budget_ms := 0.0
var selected_loadout: Dictionary = {}
var arms: FIELD_ARMS
var beam: SpotLight3D
var held_food := ""
var pack_grid := PACK_GRID.new()
var stash_grid := PACK_GRID.new()
var pack_grid_view: PACK_GRID_VIEW
var grid_toggle: Button
var grid_preferred := true
var inventory_sort := 0
var applied_layout := -1
var applied_order := -1
var inventory_filter := "all"
var inspected_item := ""
var filter_control: OptionButton
var inventory_toolbar: HFlowContainer
var inventory_theme := INVENTORY.field_theme()
var inventory_surface := INVENTORY.panel_surface()
var inventory_live_bar: HBoxContainer
var inventory_warning: Label
var inventory_title: Label
var inventory_vitals: INVENTORY.Vitals
var inventory_gear: HBoxContainer
var inventory_charge: Label
var inventory_use_buttons: Dictionary[Button,String] = {}
var inventory_background: ColorRect
var inventory_header: HBoxContainer
var items_section: INVENTORY.Section
var grid_section: INVENTORY.Section
var panel_style: StyleBox
var panel_column: VBoxContainer
var panel_kicker: Label
var panel_rule: HSeparator
var bottom_bar: BoxContainer
var switch_pack: Button
var inventory_sort_control: OptionButton
var inventory_results: Label
var inventory_reset: Button
var inventory_shortcuts: Label
var inventory_context := ""
var inventory_query := ""
var inventory_search: LineEdit
var source_selection: Dictionary = {}
var protected_items: Dictionary = {}
var inventory_columns: BoxContainer
var companion_rows: VBoxContainer
var inventory_scroll: ScrollContainer
var companion_scroll: ScrollContainer
var transfer_strip: VBoxContainer
var transfer_preview: Label
var transfer_button: Button
var recovery_commits := 0
signal presentation_changed
var options := OPTIONS.new()
var settings_overlay: SETTINGS_PANEL
var cues: CUES
var selected_tier := 1
var run_tier := 1
var distractions := 3
var stones: Array[STONE] = []
var distraction_requested := false
var distraction_wait := 0.0
var distraction_count := 0
var previously_winding := false
var meadow_ranges: Dictionary = {}
# Capture authored distances once; slider changes must not compound.
var coverage_ranges := Vector3.ZERO
var diagnostic_label: Label
var dread_review: Node3D
var notice_label: Label
var notice_seconds := 0.0
var diagnostic_elapsed := 0.0
var failure_manifest: Dictionary = {}
var failure_reason := ""
var threat: THREAT
var threat_enabled := true
var threat_noise_sequence := 0
var damage_flash := 0.0
var injury_text_seconds := 0.0
var warning_label: Label
var damage_overlay: ColorRect
var last_damage_time := -100.0
var threat_hits := 0
var props: PROPS
var player: CharacterBody3D
var camera: Camera3D
var ui: CanvasLayer
var field_screen: Control
var indicators: INDICATORS
var pause_menu: Control
var resume_button: Button
var settings_button: Button
var abandon_button: Button
var quit_button: Button
var confirmation_text: Label
var status: Label
const INTERFACE_SOUNDS := {
    "select": preload("res://assets/ui/audio/select.wav"),
    "open": preload("res://assets/ui/audio/open.wav"),
    "settled": preload("res://assets/ui/audio/settled.wav"),
    "denied": preload("res://assets/ui/audio/denied.wav"),
}
# One close, dry handling sound per pickup. Gains match the different
# recording peaks before the user's interface volume is applied.
const SOFT_PICKUPS := [
    [preload("res://assets/audio/field_foley/cloth_2.ogg"),-19.0],
    [preload("res://assets/audio/field_foley/cloth_3.ogg"),-17.0],
    [preload("res://assets/audio/field_foley/cloth_1.ogg"),-23.0],
]
const FIRM_PICKUPS := [
    [preload("res://assets/audio/field_foley/gear_1.ogg"),-24.0],
    [preload("res://assets/audio/field_foley/gear_2.ogg"),-23.0],
]
var _pickup_indices := [0,0]
var _handling := false

# Allocate only when the interface is installed, then immediately parent it.
# Off-tree scene inspection and failed installation must not orphan a Node.
var interface_player: AudioStreamPlayer
var return_to_field: Button
var panel_transition: Tween
var hud_update_elapsed := 0.0
var survival_hud: PanelContainer
var survival_meters: Dictionary = {}
var survival_values: Dictionary = {}
var survival_header: Label
var survival_supplies: Label
var survival_alert: Label
var field_overlay: CanvasLayer
var legacy_stamina: ProgressBar
const PATROL_LOOT := "patrol_loot"
const PATROL_NEAR := 1.65
const PATROL_FACING := 0.68 # Cosine of the walk-up half angle (47 degrees).
const PATROL_REACH_SQ := (SITES.INTERACT_DISTANCE+1.2)**2
var patrol_panel: INVENTORY.PatrolPreview
var opened_patrol: THREAT
var prompt: Label
var dot: RETICLE
var interact_hint := "[E]"
var gamepad_hints := false
var panel: PanelContainer
var heading: Label
var description: Label
var rows: VBoxContainer
var footer: Label
var progress: ProgressBar
var pack_meter: ProgressBar
var pack_meter_label: Label
var focus := ""
var focus_body: Node3D
var open_view := ""
var notice_title := ""
var notice_text := ""
var opened_source := ""
var ready_for_play := false
var installation_stage := "waiting for deferred setup"
var installation_failed := false
var requested := false
var requested_body_id := 0
var extract_elapsed := 0.0
var extracting := false
const EXTRACTION_TARGET := "safehouse_storage"
var successful_extractions := 0
var interaction_checks := 0
var blocked_interactions := 0
var furniture: Dictionary = {}
var household_stores: Dictionary = {}
var furnished_buildings: Dictionary = {}
@onready var verbove: bool = get_parent().has_method("verbove_arrival")
@onready var pilot := get_node_or_null("../Houses/C07") as C07

func _ready() -> void:
    get_window().focus_exited.connect(_window_focus.bind(false))
    get_window().focus_entered.connect(_window_focus.bind(true))
    Input.joy_connection_changed.connect(_pad_connection)
    player = get_node("../Player") as CharacterBody3D
    camera = player.get_node("Head/Camera3D") as Camera3D
    arms = player.get_node("Head/Arms") as FIELD_ARMS
    beam = player.get_node("Head/Flashlight") as SpotLight3D
    beam.visibility_changed.connect(_beam_changed)
    player.flashlight_supply = _reserve_light_power
    player.connect("arrival_reset",_on_arrival_reset)
    player.connect("world_edge_reached",_notify.bind("Edge of Verbove. Turn back." if verbove else "Edge of Crossroads. Turn back."))
    player.connect("noise_made",_on_field_noise.bind("landing"))
    # Destination scripts enqueue their builds before this node is ready.
    call_deferred("_install")
    call_deferred("_verify_installation")

func _pad_connection(_device: int,connected: bool) -> void:
    if connected or not ready_for_play or not options.gamepad or not gamepad_hints:
        return
    _set_control_hints(false)
    _pause_field()

func _window_focus(focused: bool) -> void:
    if not ready_for_play:
        return
    options.apply_focus(focused)
    if not focused and options.pause_unfocused:
        _pause_field()

func _pause_field() -> void:
    if _live_inventory():
        _close()
    if open_view.is_empty() and not player.controls_locked:
        _open("pause")

# A building opts in with a Storage branch under Houses or the
# field_loot_building group. Station services never join the field pool.
func _register_storage(building: Node3D) -> bool:
    var plot := str(building.name).to_lower()
    var bank := building.get_node_or_null("Storage")
    if bank==null:
        return not building.is_in_group(&"af06_ruin") and not building.is_in_group(&"field_loot_building")
    if furnished_buildings.has(plot):
        return false
    var units := {}
    for node in bank.get_children():
        var unit := node as HOME_STORE
        if unit==null:
            unit = node.get_node_or_null("Search") as HOME_STORE
        if unit==null or not unit.valid_for(plot) or furniture.has(unit.key) or units.has(unit.key):
            return false
        units[unit.key] = unit
    if units.is_empty():
        return false
    furnished_buildings[plot] = building
    for unit: HOME_STORE in units.values():
        household_stores[unit.key] = unit
        props.shelf_models.merge(unit.models)
        unit.stock_model = props.stock_model
        furniture[unit.key] = unit.loot_site()
    return true

func _install() -> void:
    props = PROPS.new()
    if verbove: props.land=get_parent().land
    props.name = "ExpeditionProps"
    add_child(props)
    installation_stage = "police station and field board"
    if not props.build():
        _installation_error("Police station or field board could not be constructed.")
        return
    installation_stage = "household furniture"
    if is_instance_valid(pilot):
        furnished_buildings["c07"] = pilot
        for id: String in C07.SEARCHES:
            var slot := id.get_slice("_",1)
            var fixture := pilot.get_node_or_null("Fixtures/"+slot.capitalize()) as StaticBody3D
            if not is_instance_valid(fixture) or METADATA.target(fixture)!=id:
                _installation_error("Missing search target "+id)
                return
            furniture[id] = {"home":"c07","slot":slot,"choices":C07.FINDS[id]}
    var homes := get_node_or_null("../Houses")
    var buildings: Array[Node] = []
    if homes!=null:
        buildings = homes.get_children()
    for candidate in get_tree().get_nodes_in_group(&"field_loot_building"):
        if get_parent().is_ancestor_of(candidate) and candidate not in buildings and not props.is_ancestor_of(candidate):
            buildings.append(candidate)
    for building in buildings:
        if building is Node3D and not _register_storage(building):
            _installation_error("Missing or duplicate search furniture in "+str(building.name))
            return
    if furniture.is_empty():
        _installation_error("No searchable homes found.")
        return
    installation_stage = "profile, audio and settings"
    var profile_path := PROFILE_STORE.default_profile()
    if get_tree().has_meta("ashfall_profile_path"):
        profile_path = str(get_tree().get_meta("ashfall_profile_path"))
        get_tree().remove_meta("ashfall_profile_path")
        if not PROFILE_STORE.valid_session_profile(profile_path):
            _installation_error("Selected save does not belong to this session.")
            return
    difficulty=PROFILE_STORE.RULES.from_profile(profile_path)
    if verbove:
        selected_tier=3 if difficulty=="blackout" else PROFILE_STORE.RULES.STANDARD.find(difficulty)
    if difficulty=="blackout":
        var controls: Label = get_node("../Interface/Controls")
        controls.text=controls.text.replace("    M  Map","")
    profile.open_profile(profile_path,OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1")
    var desk_spares := profile.ready_reception_packs()
    if desk_spares>0:
        selected_loadout["batteries"] = desk_spares
    ledger.last_message = profile.message
    props.safehouse.refresh(profile.data)
    threat_enabled = OS.get_environment("ASHFALL_DISABLE_THREAT")!="1"
    if verbove:
        threat=load("res://scripts/verbove/patrol.gd").new()
        threat.land=props.land
    else:
        threat = THREAT.new()
    threat.name = "RoadPatroller"
    add_child(threat)
    # Never statically preload editor tooling into the shipping package.
    if OS.is_debug_build() and OS.has_feature("editor") and OS.get_environment("ASHFALL_DREAD_DIAGNOSTICS")=="1":
        var recorder = load("res://tools/dread/encounter_recorder.gd")
        if recorder!=null and threat.begin_diagnostics():
            dread_review = recorder.new()
            add_child(dread_review)
    get_node("../EnvironmentalAudio").connect("field_noise",_on_field_noise.bind("footstep"))
    cues = CUES.new()
    cues.name = "FieldCues"
    add_child(cues)
    cues.bind_listener(player)
    options.load_options(profile.ephemeral or DisplayServer.get_name()=="headless")
    if get_tree().has_meta("ashfall_session_options"):
        options.assign_values(get_tree().get_meta("ashfall_session_options"))
    elif not options.memory_only:
        options.apply_display()
    installation_stage = "V7 field interface"
    _build_interface()
    if not is_instance_valid(ui) or not is_instance_valid(survival_hud) or not is_instance_valid(panel) or not is_instance_valid(return_to_field) or not is_instance_valid(status):
        _installation_error("V7 field interface incomplete")
        return
    _apply_options()
    installation_stage = "station equipment"
    weapons = FIELD_WEAPONS.new()
    add_child(weapons)
    weapons.setup(player,props.safehouse.station,ui,threat)
    weapons.station.show_batteries(profile.reception_packs_left())
    weapons.discharged.connect(_on_weapon_fired)
    installation_stage = "player arrival"
    var from_menu := get_tree().has_meta("ashfall_start_at_police")
    if from_menu:
        get_tree().remove_meta("ashfall_start_at_police")
    if PROFILE_STORE.desk_playtest():
        var counter := props.safehouse.station
        var start := counter.to_global(WEAPON_STAND.APPROACH)
        player.set_arrival(start,props.safehouse.arrival_yaw())
        arms.set_stowed(true)
        _face_loan_desk()
    elif verbove:
        get_parent().verbove_arrival(player)
        arms.set_stowed(true)
        var lab_tip:="     •     F4   Debug Dashboard" if OS.is_debug_build() or OS.has_feature("crossroads_playtest") else ""
        var hint:="Blackout    /    Find the police station" if difficulty=="blackout" else "Verbove    /    M   Village map"
        _notify(hint+lab_tip)
    elif from_menu:
        # Regular campaigns still start on South Road.
        var terrain = preload("res://scripts/terrain/crossroads_profile.gd").new()
        var arrival_z := 450.0
        var arrival_x: float = terrain.main_road_x(arrival_z)
        player.call("set_arrival",Vector3(arrival_x,terrain.surface_height_at(arrival_x,arrival_z)+0.15,arrival_z),0.0)
        _notify("Southern countryside / Head north toward the village.")
    ready_for_play = true
    _refresh_hud()
    installation_stage = "complete"
    print("CROSSROADS_EXPEDITION_READY: sources=",furniture.size()," capacity_g=",STATE.CAPACITY_G)
    print("ASHFALL_LIVE_BUILD: version=",ProjectSettings.get_setting("application/config/version")," project=",ProjectSettings.globalize_path("res://")," station=",props.safehouse.station.get_path()," interface=",ui.get_path()," arrival=",player.global_position)

func _face_loan_desk() -> void:
    var eye := props.safehouse.station.to_global(Vector3(WEAPON_STAND.APPROACH.x,player.STAND_EYE,WEAPON_STAND.APPROACH.z))
    var to_gun := weapons.station.focus_point(WEAPON_SPECS.PISTOL) - eye
    player.rotation.y = atan2(-to_gun.x,-to_gun.z)
    player.pitch = atan2(to_gun.y,Vector2(to_gun.x,to_gun.z).length())
    player.head.rotation.x = player.pitch

func _verify_installation() -> void:
    if installation_stage!="complete" and not installation_failed:
        _installation_error("Initialization stopped during: "+installation_stage)

func _installation_error(message: String) -> void:
    if installation_failed:
        return
    installation_failed = true
    ready_for_play = false
    push_error("ASHFALL_INSTALL_FAILED: "+message+" project="+ProjectSettings.globalize_path("res://"))
    get_tree().remove_meta("ashfall_start_at_police")
    if DisplayServer.get_name()=="headless":
        return
    # Fail visibly rather than leaving a misleading exploration-only build.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    var layer := CanvasLayer.new()
    layer.layer = 100
    add_child(layer)
    var background := ColorRect.new()
    background.color = Color(0.045,0.055,0.05,0.98)
    layer.add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    background.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var column := VBoxContainer.new()
    column.custom_minimum_size.x = 420
    center.add_child(column)
    var title := _label("VERBOVE COULD NOT INITIALIZE" if verbove else "CROSSROADS COULD NOT INITIALIZE",24,Color(1.0,0.68,0.50))
    column.add_child(title)
    var detail := _label(message+"\n\nSee Godot Output for ASHFALL_INSTALL_FAILED.\nProject: "+ProjectSettings.globalize_path("res://"),16)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(detail)
    var exit := Button.new()
    exit.text = "Exit to diagnose"
    column.add_child(exit)
    exit.pressed.connect(get_tree().quit)

func _label(text: String,size: int,color: Color=Color(0.91,0.88,0.81)) -> Label:
    var value := Label.new()
    value.text = text
    value.add_theme_font_size_override("font_size",size)
    value.add_theme_color_override("font_color",color)
    value.add_theme_color_override("font_shadow_color",Color(0.018,0.016,0.014,0.90))
    value.add_theme_constant_override("shadow_offset_y",2)
    value.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return value

func _style(color: Color,border: Color=Color(0.39,0.45,0.39)) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(3)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style

func _build_interface() -> void:
    if not is_instance_valid(interface_player):
        interface_player = AudioStreamPlayer.new()
        interface_player.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.UI)
        interface_player.name = "InterfaceAudio"
        add_child(interface_player)
    ui = CanvasLayer.new()
    ui.name = "FieldInterface"
    ui.layer = 5
    add_child(ui)
    var screen := Control.new()
    field_screen = screen
    screen.name = "FieldScreen"
    screen.visible = show_field_hud
    screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    damage_overlay = ColorRect.new()
    damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    damage_overlay.color = Color(0.39,0.065,0.035,0.0)
    screen.add_child(damage_overlay)
    damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    warning_label = _label("",16,Color(0.94,0.73,0.56))
    screen.add_child(warning_label)
    warning_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    warning_label.offset_left = -310
    warning_label.offset_right = 310
    warning_label.offset_top = 8
    warning_label.offset_bottom = 52
    warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    warning_label.add_theme_stylebox_override("normal",_style(Color(0.035,0.025,0.020,0.94),Color(0.65,0.42,0.28)))
    diagnostic_label = _label("",12,Color(0.76,0.83,0.72))
    ui.add_child(diagnostic_label)
    diagnostic_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    diagnostic_label.offset_left = -290
    diagnostic_label.offset_right = -20
    diagnostic_label.offset_top = 55
    diagnostic_label.offset_bottom = 120
    diagnostic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    diagnostic_label.hide()
    notice_label = _label("",15,Color(0.93,0.88,0.72))
    screen.add_child(notice_label)
    notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    notice_label.offset_left = -260
    notice_label.offset_right = 260
    notice_label.offset_top = 18
    notice_label.offset_bottom = 52
    notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    notice_label.hide()
    status = _label("",16)
    var objective_surface := StyleBoxFlat.new()
    objective_surface.bg_color = Color(0.044,0.041,0.037,0.74)
    objective_surface.border_color = Color("#bdae8c")
    objective_surface.border_width_left = 2
    objective_surface.content_margin_left = 9
    objective_surface.content_margin_right = 9
    objective_surface.content_margin_top = 4
    objective_surface.content_margin_bottom = 4
    status.add_theme_stylebox_override("normal",objective_surface)
    status.position = Vector2(24,56)
    status.size.x = 460
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    screen.add_child(status)
    _build_survival_hud(screen)
    indicators = INDICATORS.new()
    screen.add_child(indicators)
    dot = RETICLE.new()
    screen.add_child(dot)
    dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    dot.offset_left = -20
    dot.offset_right = 20
    dot.offset_top = -20
    dot.offset_bottom = 20
    patrol_panel = INVENTORY.PatrolPreview.new()
    screen.add_child(patrol_panel)
    prompt = _label("",17)
    screen.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    prompt.offset_left = -350
    prompt.offset_right = 350
    prompt.offset_top = 34
    prompt.offset_bottom = 82
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    progress = ProgressBar.new()
    progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
    progress.max_value = SITES.EXTRACT_SECONDS
    progress.show_percentage = false
    progress.add_theme_stylebox_override("background",_style(Color(0.10,0.13,0.11,0.85)))
    progress.add_theme_stylebox_override("fill",_style(Color(0.52,0.63,0.43)))
    screen.add_child(progress)
    progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    progress.offset_left = -115
    progress.offset_right = 115
    progress.offset_top = 86
    progress.offset_bottom = 96
    progress.hide()
    inventory_background = ColorRect.new()
    # Intercept clicks outside the panel without obscuring the world.
    inventory_background.color = Color.TRANSPARENT
    inventory_background.hide()
    ui.add_child(inventory_background)
    inventory_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel = PanelContainer.new()
    panel.name = "FieldPanel"
    panel_style = _style(Color(0.055,0.078,0.065,0.97))
    panel.add_theme_stylebox_override("panel",panel_style)
    ui.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.offset_left = -290
    panel.offset_right = 290
    panel.offset_top = -245
    panel.offset_bottom = 245
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",8)
    panel.add_child(column)
    panel_column = column
    panel_kicker = _label("NORTHLINE  /  FIELD OPERATIONS",13,Color(0.65,0.73,0.60))
    column.add_child(panel_kicker)
    heading = _label("",25)
    column.add_child(heading)
    description = _label("",15,Color(0.80,0.84,0.78))
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.custom_minimum_size.x = 490
    column.add_child(description)
    pack_meter_label = _label("",13,Color(0.76,0.83,0.72))
    column.add_child(pack_meter_label)
    pack_meter = ProgressBar.new()
    pack_meter.max_value = STATE.CAPACITY_G
    pack_meter.show_percentage = false
    pack_meter.custom_minimum_size.y = 9
    pack_meter.add_theme_stylebox_override("background",_style(Color(0.10,0.13,0.11,0.85)))
    pack_meter.add_theme_stylebox_override("fill",_style(Color(0.52,0.63,0.43)))
    column.add_child(pack_meter)
    pack_meter.hide()
    pack_meter_label.hide()
    inventory_live_bar = HBoxContainer.new()
    inventory_live_bar.add_theme_constant_override("separation",8)
    var stripe := ColorRect.new()
    stripe.color = INVENTORY.RUST
    stripe.custom_minimum_size.x = 5
    inventory_live_bar.add_child(stripe)
    inventory_title = _label("",21,INVENTORY.WHITE)
    inventory_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_live_bar.add_child(inventory_title)
    inventory_warning = _label("",15,Color("#ff9b86"))
    inventory_live_bar.add_child(inventory_warning)
    inventory_vitals = INVENTORY.Vitals.new()
    inventory_vitals.alignment = BoxContainer.ALIGNMENT_END
    inventory_live_bar.add_child(inventory_vitals)
    column.add_child(inventory_live_bar)
    inventory_gear = HBoxContainer.new()
    inventory_gear.add_theme_constant_override("separation",3)
    column.add_child(inventory_gear)
    inventory_header = HBoxContainer.new()
    column.add_child(inventory_header)
    inventory_toolbar = HFlowContainer.new()
    inventory_toolbar.name = "InventoryToolbar"
    inventory_toolbar.add_theme_constant_override("h_separation",8)
    inventory_toolbar.add_theme_constant_override("v_separation",5)
    inventory_toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_header.add_child(inventory_toolbar)
    filter_control = OptionButton.new()
    filter_control.name = "InventoryCategory"
    filter_control.tooltip_text = "Filter by category"
    filter_control.custom_minimum_size.y = 32
    for name_text in STATE.FILTER_NAMES:
        filter_control.add_item(str(name_text))
    filter_control.select(0)
    filter_control.item_selected.connect(_set_inventory_filter)
    inventory_toolbar.add_child(filter_control)
    filter_control.hide()
    inventory_search = LineEdit.new()
    inventory_search.name = "InventorySearch"
    inventory_search.placeholder_text = "Search items"
    inventory_search.tooltip_text = "Search items   ·   Ctrl+F"
    inventory_search.clear_button_enabled = true
    inventory_search.text_changed.connect(_set_inventory_query)
    inventory_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_search.custom_minimum_size.x = 140
    inventory_toolbar.add_child(inventory_search)
    inventory_search.hide()
    inventory_sort_control = OptionButton.new()
    inventory_sort_control.name = "InventorySort"
    inventory_sort_control.custom_minimum_size.y = 32
    for sort_name in STATE.INVENTORY_SORTS:
        inventory_sort_control.add_item(str(sort_name))
    inventory_sort_control.tooltip_text = "Sort inventory items   ·   Ctrl+T"
    inventory_sort_control.item_selected.connect(_set_inventory_sort)
    inventory_toolbar.add_child(inventory_sort_control)
    inventory_reset = Button.new()
    inventory_reset.text = "[ Reset ]"
    inventory_reset.tooltip_text = "Reset filters   ·   Ctrl+R"
    inventory_reset.accessibility_name = "Reset filters"
    inventory_reset.pressed.connect(_reset_inventory_filters)
    inventory_toolbar.add_child(inventory_reset)
    grid_toggle = Button.new()
    grid_toggle.name = "InventoryLayout"
    grid_toggle.pressed.connect(_toggle_grid)
    inventory_toolbar.add_child(grid_toggle)
    inventory_toolbar.hide()
    inventory_results = _label("",13,Color(0.76,0.83,0.72))
    inventory_results.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(inventory_results)
    inventory_results.hide()
    inventory_shortcuts = _label("",12,Color(0.70,0.77,0.67))
    inventory_shortcuts.name = "InventoryShortcuts"
    inventory_shortcuts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(inventory_shortcuts)
    inventory_shortcuts.hide()
    panel_rule = HSeparator.new()
    column.add_child(panel_rule)
    inventory_columns = BoxContainer.new()
    inventory_columns.vertical = true
    inventory_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
    inventory_columns.add_theme_constant_override("separation",12)
    column.add_child(inventory_columns)
    grid_section = INVENTORY.Section.new()
    items_section = INVENTORY.Section.new()
    inventory_columns.add_child(grid_section)
    inventory_columns.add_child(items_section)
    pack_grid_view = PACK_GRID_VIEW.new()
    pack_grid_view.item_selected.connect(_grid_selected)
    pack_grid_view.pickup_requested.connect(_take)
    pack_grid_view.feedback.connect(_grid_feedback)
    grid_section.add_child(pack_grid_view)
    pack_grid_view.hide()
    inventory_scroll = ScrollContainer.new()
    inventory_scroll.name = "InventoryContents"
    inventory_scroll.custom_minimum_size.y = 120
    inventory_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    inventory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    items_section.add_child(inventory_scroll)
    rows = VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation",6)
    inventory_scroll.add_child(rows)
    companion_scroll = ScrollContainer.new()
    companion_scroll.name = "CarriedContents"
    companion_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    companion_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    companion_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    grid_section.add_child(companion_scroll)
    companion_rows = VBoxContainer.new()
    companion_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    companion_rows.add_theme_constant_override("separation",6)
    companion_scroll.add_child(companion_rows)
    companion_scroll.hide()
    transfer_strip = VBoxContainer.new()
    transfer_strip.name = "TransferStrip"
    column.add_child(transfer_strip)
    var transfer_actions := HBoxContainer.new()
    transfer_strip.add_child(transfer_actions)
    transfer_preview = _label("",15,INVENTORY.PAPER)
    transfer_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    transfer_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    transfer_preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    transfer_actions.add_child(transfer_preview)
    INVENTORY.field_action(transfer_actions,"Clear",_clear_source_selection)
    transfer_button = INVENTORY.field_action(transfer_actions,"Take selected",_transfer_selected,true,"Transfer selected items   ·   Ctrl+Enter")
    transfer_strip.hide()
    get_viewport().size_changed.connect(_layout_inventory)
    bottom_bar = BoxContainer.new()
    bottom_bar.vertical = true
    column.add_child(bottom_bar)
    footer = _label("",14,Color(0.75,0.82,0.70))
    footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    footer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom_bar.add_child(footer)
    switch_pack = INVENTORY.field_action(bottom_bar,"Open pack",_switch_pack)
    switch_pack.hide()
    var close := Button.new()
    return_to_field = close
    close.text = "Return to field   [Esc]"
    close.custom_minimum_size.y = 35
    close.pressed.connect(_close)
    bottom_bar.add_child(close)
    panel.hide()
    _build_pause_menu()
    field_overlay = get_node_or_null("../Interface") as CanvasLayer
    legacy_stamina = get_node_or_null("../Interface/Stamina") as ProgressBar
    field_screen.resized.connect(_layout_field_text)
    prompt.resized.connect(_align_progress)

# Build once. Physics updates only live values and text; no new controls or
# style resources are allocated each tick.
func _build_survival_hud(screen: Control) -> void:
    survival_hud = PanelContainer.new()
    survival_hud.name = "SurvivalHUD"
    survival_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    survival_hud.add_theme_stylebox_override("panel",_compact_style(Color(0.052,0.049,0.045,0.94),Color(0.32,0.28,0.22,0.95)))
    screen.add_child(survival_hud)
    survival_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    survival_hud.offset_left = 24
    survival_hud.offset_right = 374
    survival_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
    survival_hud.offset_top = -56
    survival_hud.offset_bottom = -56
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_theme_constant_override("separation",4)
    survival_hud.add_child(column)
    survival_header = _label("",16,Color("#ecdfc2"))
    column.add_child(survival_header)
    _add_survival_meter(column,"health","Health",Color(0.69,0.39,0.34),100.0)
    _add_survival_meter(column,"water","Hydration",Color(0.40,0.61,0.74),100.0)
    _add_survival_meter(column,"energy","Energy",Color(0.72,0.61,0.34),100.0)
    _add_survival_meter(column,"stamina","Stamina",Color(0.53,0.68,0.43),100.0)
    _add_survival_meter(column,"pack","Pack",Color(0.55,0.64,0.54),float(STATE.CAPACITY_G))
    survival_supplies = _label("",14)
    survival_supplies.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(survival_supplies)
    survival_alert = _label("",14,Color(0.97,0.75,0.45))
    survival_alert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(survival_alert)
    survival_hud.hide()

func _add_survival_meter(parent: VBoxContainer,id: String,title_text: String,tint: Color,maximum: float) -> void:
    var line := HBoxContainer.new()
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    line.add_theme_constant_override("separation",6)
    parent.add_child(line)
    var name_label := _label(title_text,14)
    name_label.custom_minimum_size.x = 67
    line.add_child(name_label)
    var meter := ProgressBar.new()
    meter.name = id+"Meter"
    meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
    meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    meter.custom_minimum_size.y = 6
    meter.max_value = maximum
    meter.show_percentage = false
    var background := StyleBoxFlat.new()
    background.bg_color = Color(0.137,0.124,0.106)
    var fill := StyleBoxFlat.new()
    fill.bg_color = tint
    meter.add_theme_stylebox_override("background",background)
    meter.add_theme_stylebox_override("fill",fill)
    line.add_child(meter)
    var value_label := _label("",14)
    value_label.custom_minimum_size.x = 82
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    line.add_child(value_label)
    survival_meters[id] = meter
    survival_values[id] = value_label

func _set_survival_meter(id: String,value: float,display: String,warning: bool=false) -> void:
    var meter := survival_meters[id] as ProgressBar
    var readout := survival_values[id] as Label
    if meter.value != value:
        meter.value = value
    if readout.text != display:
        readout.text = display
    var tint := Color(1.0,0.73,0.48) if warning else Color.WHITE
    if readout.modulate != tint:
        readout.modulate = tint

func _supply_slot(id: String) -> int:
    if id in ["water","potable_water"]:
        return 1
    if id in ["bandage","sterile_dressing"]:
        return 2
    var item: Dictionary = STATE.ITEMS[id]
    return 0 if item["category"]=="food" and item["behavior"]=="consumable" else -1

# Prefer the basic supply. When it runs out the button and its keyboard
# shortcut both switch to the same usable alternative shown in the pack.
func _ready_supply(index: int) -> String:
    var standard := str(STATE.READY_USE_IDS[index])
    if int(ledger.pack.get(standard,0))>0 and condition.can_use(standard):
        return standard
    var available := standard
    for id in ledger.pack:
        if int(ledger.pack[id])>0 and _supply_slot(id)==index:
            if condition.can_use(id):
                return id
            if not ledger.pack.has(available):
                available = id
    return available

func _refresh_survival_hud() -> void:
    survival_hud.show()
    if legacy_stamina!=null:
        legacy_stamina.self_modulate.a = 0.0
    var torch := player.get("flashlight") as SpotLight3D
    var header_text := "FIELD CONDITION    /    LIGHT "+("ON" if torch.visible else "OFF")
    var stamina := float(player.get("stamina"))
    var grams: int = ledger.weight_g()
    var reserve := 0 if ledger.objective_carried() else int(STATE.ITEMS[STATE.OBJECTIVE]["grams"])
    var free := STATE.CAPACITY_G-grams
    _set_survival_meter("health",condition.health,"%d%%" % ceili(condition.health),condition.health<=25.0)
    _set_survival_meter("water",condition.hydration,"%d%%" % ceili(condition.hydration),condition.hydration<=25.0)
    _set_survival_meter("energy",condition.energy,"%d%%" % ceili(condition.energy),condition.energy<=25.0)
    _set_survival_meter("stamina",stamina,"%d%%" % ceili(stamina),bool(player.get("exhausted")))
    _set_survival_meter("pack",float(grams),"%.2f / 8 kg" % (grams/1000.0),free<reserve)
    # Healthy supplies and stamina occupy one line until a reading needs attention.
    var quiet := condition.health>85.0 and condition.hydration>85.0 and condition.energy>85.0 and stamina>=99.0 and free>=reserve and not extracting and damage_flash<=0.0
    for id in ["water","energy","stamina"]:
        var row := (survival_meters[id] as Control).get_parent() as Control
        if row.visible == quiet:
            row.visible = not quiet
    header_text += "   /   STABLE" if quiet else ""
    if survival_header.text != header_text:
        survival_header.text = header_text
    if field_overlay!=null and (show_field_hud or options.hud_keys):
        var hints := field_overlay.get_node("Controls") as Label
        survival_hud.offset_bottom = minf(-56.0,hints.offset_top-8.0)
    else:
        survival_hud.offset_bottom = -56.0
    var top := survival_hud.offset_bottom-survival_hud.get_combined_minimum_size().y
    if survival_hud.offset_top != top:
        survival_hud.offset_top = top
    var supplies := Vector3i.ZERO
    for id in ledger.pack:
        var slot := _supply_slot(id)
        if slot>=0:
            supplies[slot] += int(ledger.pack[id])
    var supplies_text := "Food %d  /  Water %d  /  Dressings %d  /  Stones %d" % [supplies.x,supplies.y,supplies.z,distractions]
    if survival_supplies.text != supplies_text:
        survival_supplies.text = supplies_text
    var alerts: Array[String] = []
    if condition.health<=25.0:
        alerts.append("LOW HEALTH")
    if condition.hydration<=25.0:
        alerts.append("LOW WATER")
    if condition.energy<=25.0:
        alerts.append("LOW ENERGY")
    if bool(player.get("exhausted")):
        alerts.append("WINDED")
    if free<reserve:
        alerts.append("RECORDS NEED 0.90 KG FREE")
    elif free<=800:
        alerts.append("PACK NEARLY FULL")
    var alert_text := " / ".join(alerts)
    if survival_alert.text != alert_text:
        survival_alert.text = alert_text
    survival_alert.visible = not alerts.is_empty()

func _kg(grams: int) -> String:
    return "%.2f kg" % (float(grams)/1000.0)

# The optional target measures the returned non-mission load, not newly found loot.
# Keep gram precision so 2.995 kg cannot look like a completed 3.00 kg target.
func _optional_target_text(items: Dictionary) -> String:
    var grams: int = RULES.optional_mass(items,STATE.ITEMS)
    return "Optional cargo (incl. loadout): %.3f / 3.00 kg — %s" % [float(grams)/1000.0,"Met" if grams>=3000 else "Below target"]

func _phase_message() -> String:
    match ledger.phase:
        STATE.Phase.READY:
            var desk: Node3D = props.safehouse.desk
            var arrival := "Police reception   /   "+_bearing_to(desk)
            if verbove:
                if difficulty=="blackout":
                    return "VERBOVE    /    BLACKOUT\nFind the police station on Dairy Road."
                return "VERBOVE    /    M   VILLAGE MAP\n"+arrival+"\nPrepare at the station on Dairy Road."
            return "SOUTH ROAD SAFEHOUSE\n"+arrival+"\nUse reception or the field board to prepare an expedition."
        STATE.Phase.ACTIVE:
            if ledger.objective_carried():
                return "RECORDS & EVIDENCE\nFile the records at the storage desk   /   Pack "+_kg(ledger.weight_g())+" of 8.00 kg"
            return "RECOVER SEALED SERVICE RECORDS\nSearch the houses   /   Pack "+_kg(ledger.weight_g())+" of 8.00 kg"
        STATE.Phase.EXTRACTED: return "EXTRACTION COMPLETE\n"+_kg(profile.mass(ledger.returned_items()))+" recovered   /   "+("TAB for staged pack" if _staged_pack() else "TAB for report")
        STATE.Phase.ABANDONED: return "EXPEDITION ABANDONED\nReturn to the safehouse or field board to prepare again."
    return ""

# Reaching the protected south is not settlement and grants no resources.
func _south_road_status() -> String:
    if verbove:
        if ledger.phase==STATE.Phase.ACTIVE:
            return "DAIRY ROAD  /  Safe at the station. Expedition still active."
        return "DAIRY ROAD  /  Recovery and preparation available." if _facility_available() else "DAIRY ROAD  /  Resolve the outstanding save."
    if ledger.phase==STATE.Phase.ACTIVE:
        return "SOUTH ROAD / No hostile contact here; expedition still active."
    if not _facility_available():
        return "SOUTH ROAD / Recovery unavailable; resolve outstanding save."
    return "SOUTH ROAD / Recovery and preparation available."

# The profile prepays ten seconds at a time. Unused time still belongs to
# the current battery and must count in both the pack and the field display.
func _flashlight_remaining_ms() -> float:
    var equipment: Dictionary = profile.data.get("equipment",PROFILE_STORE.EQUIPMENT_DEFAULT)
    return float(equipment["flashlight_ms"]) + flashlight_budget_ms

func _flashlight_percent() -> int:
    return ceili(100.0*_flashlight_remaining_ms()/PROFILE_STORE.FLASHLIGHT_MS)

func _preparation_summary() -> String:
    var equipment: Dictionary = profile.equipment_state()
    var light_seconds := ceili(_flashlight_remaining_ms()/1000.0)
    var harness_owned := bool(profile.data.get("upgrades",{}).get("field_harness",false))
    var harness_status := "%d%%" % int(equipment.get("harness_condition",0)) if harness_owned else "Not installed"
    return "Flashlight: %d s stored charge  /  Harness: %s" % [light_seconds,harness_status]

# Essential non-directional captions describe existing contact/injury only.
# No caption is generated from a hidden creature, ambient source or AI search.
func _critical_feedback(contact_warning: bool) -> String:
    if ledger.phase!=STATE.Phase.ACTIVE:
        return ""
    if injury_text_seconds>0.0:
        return "INJURED   /   BREAK CONTACT"
    return "HOSTILE CONTACT   /   EVADE" if contact_warning else ""

func _refresh_hud() -> void:
    if not ready_for_play or status==null:
        return
    _sync_held_item()
    var in_field := open_view.is_empty()
    if _live_inventory():
        _refresh_inventory_status()
    if not in_field:
        diagnostic_label.hide()
    field_screen.visible = in_field and (options.hud_indicators or show_field_hud or options.hud_prompts or options.hud_objective
        or options.hud_condition or options.hud_captions or options.hud_notices or options.reticle!=0)
    if field_overlay!=null:
        field_overlay.visible = in_field and (show_field_hud or options.hud_keys)
    patrol_panel.visible = in_field and focus==PATROL_LOOT and is_instance_valid(focus_body) and focus_body is THREAT \
        and not extracting and (show_field_hud or options.hud_prompts)
    if patrol_panel.visible:
        patrol_panel.refresh((focus_body as THREAT).loot,interact_hint)
    if not field_screen.visible:
        return
    indicators.visible = options.hud_indicators
    if indicators.visible:
        var load_g: int = ledger.weight_g() if ledger.phase==STATE.Phase.ACTIVE else 0
        indicators.update_values(PackedInt32Array([
            ceili(condition.health), ceili(condition.energy), ceili(condition.hydration),
            ceili(player.stamina), roundi(100.0*load_g/STATE.CAPACITY_G),
            _flashlight_percent()
        ]),beam.visible)
    dot.visible = (show_field_hud or options.reticle!=0) and (weapons==null or weapons.slot==FIELD_WEAPONS.NONE or not options.weapon_spread)
    status.visible = show_field_hud or options.hud_objective
    damage_overlay.visible = show_field_hud or options.hud_condition
    var status_text := ""
    if show_field_hud or options.hud_condition:
        _refresh_survival_hud()
    else:
        survival_hud.hide()
    # Text alternative to the existing attack warning, never a detector of
    # distant threats. Injury takes precedence; no flash/motion required.
    var contact_warning := ledger.phase==STATE.Phase.ACTIVE and threat_enabled and is_instance_valid(threat) and threat.active and threat.brain.attack_pending
    var warning_text := _critical_feedback(contact_warning)
    # Report weather, never whether a hidden guard has detected the player.
    # When visual flashes are disabled, provide a steady text alternative.
    var lightning_hint: bool = warning_text.is_empty() and verbove and (options.hud_captions or options.reduced_flash) and get_parent().weather_front.lightning_cue()
    if warning_text.is_empty() and verbove:
        if lightning_hint:
            warning_text = "LIGHTNING   /   OPEN GROUND LIT"
        elif options.hud_captions and get_parent().weather_front.footstep_mask>=.25:
            warning_text = "THUNDER   /   STEPS MUFFLED"
    if warning_label.text != warning_text:
        warning_label.text = warning_text
    var warning_label_visible := (show_field_hud or options.hud_captions or lightning_hint) and not warning_label.text.is_empty()
    if warning_label.visible != warning_label_visible:
        warning_label.visible = warning_label_visible
    damage_overlay.color.a = 0.0 if options.reduced_flash or ledger.phase!=STATE.Phase.ACTIVE else minf(0.18,damage_flash*0.18)
    if status.visible:
        if ledger.phase==STATE.Phase.ACTIVE:
            status_text = ("FILE RECORDS" if ledger.objective_carried() else "PRIMARY OBJECTIVE")+"\n"+_objective_guidance()
        else:
            status_text = _phase_message()
            if not profile.usable:
                status_text += "\nRecovery save unavailable"
        if is_instance_valid(player) and (props.land.refuge(player.global_position) if verbove else SAFETY.protected_south(player.global_position)):
            status_text += "\n"+_south_road_status()
        if status.text != status_text:
            status.text = status_text
    var notice_label_visible := (show_field_hud or options.hud_notices) and notice_seconds>0.0 and not warning_label_visible
    if notice_label.visible != notice_label_visible:
        notice_label.visible = notice_label_visible
    if not (show_field_hud or options.hud_prompts):
        prompt.hide()
        progress.hide()
        return
    progress.visible = extracting
    if progress.value != extract_elapsed:
        progress.value = extract_elapsed
    var hint := ""
    if extracting:
        hint = "Filing records   ·   Keep facing the storage desk   ·   %.1f s" % maxf(0.0,SITES.EXTRACT_SECONDS-extract_elapsed)
    elif focus==WEAPON_STAND.BATTERY_ID:
        var count := profile.reception_packs_left()
        var action := "Fit flashlight batteries" if _flashlight_remaining_ms()<=0.0 else "Take spare batteries"
        hint = "[E]  %s   ·   %d left" % [action,count]
    elif focus in WEAPON_STAND.IDS:
        hint = weapons.station.prompt(WEAPON_STAND.IDS.find(focus))
    elif focus=="field_board":
        hint = "[E]  Review assignment" if ledger.phase==STATE.Phase.ACTIVE else "[E]  Field briefing"
    elif focus=="safehouse_desk":
        hint = "[E]  Review assignment   ·   Unload in Records & Evidence" if ledger.phase==STATE.Phase.ACTIVE else "[E]  Safehouse / trade / prepare"
    elif focus=="safehouse_storage":
        if ledger.phase==STATE.Phase.ACTIVE:
            hint = "[E]  File records or store supplies" if ledger.objective_carried() else "[E]  Store supplies"
        else:
            hint = "[E]  Recovery storage"
    elif focus in INFRASTRUCTURE.IDS:
        var infrastructure := _infrastructure_component()
        if infrastructure!=null:
            hint = str(infrastructure.call("prompt_for",focus))
    elif FACILITY.TARGETS.has(focus):
        hint = "[E]  "+str(FACILITY.TITLES[focus]) if _facility_available() else "Finish the expedition before using facility services"
    elif focus.begins_with("police_") and is_instance_valid(focus_body) and focus_body.has_meta(METADATA.POLICE_FIXTURE):
        var fixture := focus_body.get_parent()
        if fixture!=null and fixture.has_method("fixture_prompt"):
            hint = str(fixture.call("fixture_prompt"))
    elif focus.begins_with("door_c07_"):
        hint = C07.DOORS.prompt(pilot,focus)
    elif focus.begins_with("clue_ruin_") and is_instance_valid(focus_body):
        hint = "[E]  Examine " + str(focus_body.get_meta("trace_label","object"))
    elif focus.begins_with("door_ruin_") or focus.begins_with("door_south_") or focus.begins_with("door_entry_") or focus.begins_with("police_door_"):
        var hinge := focus_body.get_parent() if is_instance_valid(focus_body) else null
        if hinge!=null and bool(hinge.get("moving")):
            hint = "Door moving"
        elif hinge!=null:
            hint = "[E]  Try locked door" if bool(hinge.get("locked")) and not bool(hinge.get("opened")) else ("[E]  Close door" if bool(hinge.get("opened")) else "[E]  Open door")
        else:
            hint = "[E]  Open / close door"
    elif focus=="clue_south_radio":
        hint = "[E]  Read handwritten warning"
    elif focus=="clue_bus_suspension":
        hint = "[E]  Read transit notice"
    elif focus.begins_with("clue_dread_"):
        hint = "[E]  Examine document"
    elif focus==C07.NOTE:
        hint = "[E]  Read breakfast note"
    elif focus.begins_with("clue_home_"):
        hint = "[E]  Read household letter"
    elif focus.begins_with("drawer_cabinet_"):
        hint = str(get_node("../InteriorFinishing").call("compartment_prompt",focus))
    elif focus.begins_with("switch_"):
        hint = "[E]  Toggle light switch"
    elif focus.begins_with("cabinet_"):
        var drawer_open := is_instance_valid(focus_body) and bool(focus_body.get_meta(METADATA.DRAWER_OPEN,false))
        if ledger.phase==STATE.Phase.ACTIVE:
            hint = "[E]  Inspect storage drawer" if drawer_open else "[E]  Search storage drawer"
        else:
            hint = "[E]  Close storage drawer" if drawer_open else "[E]  Open storage drawer"
    elif household_stores.has(focus):
        if ledger.phase==STATE.Phase.ACTIVE and ledger.remaining.has(focus):
            var unit := household_stores[focus] as HOME_STORE
            var searched: bool = ledger.searched.has(focus)
            hint = "[E]  "+("Inspect " if searched else "Search ")+unit.label
            if searched and ledger.remaining[focus].is_empty():
                hint += "  ·  Empty"
        else:
            hint = "Accept a field assignment first"
    elif C07.SEARCHES.has(focus):
        if ledger.phase==STATE.Phase.ACTIVE and ledger.remaining.has(focus):
            hint = "[E]  "+("Inspect " if ledger.searched.has(focus) else "Search ")+str(C07.SEARCHES[focus])
            if ledger.searched.has(focus) and ledger.remaining[focus].is_empty():
                hint += "  ·  Empty"
        else:
            hint = "Accept a field assignment first"
    # Ladder labels are already bound. A player may use E for climbing.
    hint = hint.replace("[E]",interact_hint)
    if verbove and open_view.is_empty():
        var ladder_hint: String = player.ladder_prompt()
        if not ladder_hint.is_empty():
            hint = ladder_hint
        if player.climbing or not ladder_hint.is_empty():
            patrol_panel.hide()
    prompt.visible = not hint.is_empty()
    if prompt.text != hint:
        prompt.text = hint
        prompt.offset_bottom = prompt.offset_top+maxf(42.0,prompt.get_combined_minimum_size().y)

# A direct hit always wins. Walking up facing a body also works without
# pitching the camera down, unless another interaction is under the reticle.
func _patrol_target(ray: PhysicsRayQueryParameters3D, end: Vector3, allow_near: bool) -> THREAT:
    var best: THREAT
    var nearest := INF
    var forward := -camera.global_basis.z
    var facing := Vector2(forward.x,forward.z).normalized()
    for unit: THREAT in get_tree().get_nodes_in_group(THREAT.LOOT_GROUP):
        if unit.is_queued_for_deletion() or not unit.is_visible_in_tree() or unit.get_world_3d()!=get_world_3d():
            continue
        var hip := unit.global_position+Vector3.UP*0.2
        var delta := hip-ray.from
        # Discard distant actors before converting into the fallen pose.
        if delta.length_squared()>PATROL_REACH_SQ:
            continue
        var distance := unit.loot_hit_distance(ray.from,end)
        if distance==INF and allow_near and forward.y<0.25:
            var flat := Vector2(delta.x,delta.z)
            if flat.length_squared()>PATROL_NEAR*PATROL_NEAR or facing.dot(flat.normalized())<PATROL_FACING or delta.length()>SITES.INTERACT_DISTANCE:
                continue
            ray.to = hip
            if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
                continue
            # Rank all walk-up candidates after direct hits.
            distance = SITES.INTERACT_DISTANCE+delta.length()
        if distance<nearest:
            best = unit
            nearest = distance
    return best

func _ray_target() -> String:
    focus_body = null
    if camera==null or not camera.is_current():
        return ""
    var origin := camera.global_position
    var end := origin-camera.global_basis.z*SITES.INTERACT_DISTANCE
    var query := PhysicsRayQueryParameters3D.create(origin,end,1 | WEAPON_STAND.MASK,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var body := hit.get("collider") as Node
    var targeted := body!=null and METADATA.has_target(body)
    if get_tree().has_group(THREAT.LOOT_GROUP):
        focus_body = _patrol_target(query,hit.get("position",end),not targeted)
        if focus_body!=null:
            return PATROL_LOOT
    if not targeted:
        return ""
    focus_body = body as Node3D
    var id := METADATA.target(body)
    if id.begins_with("cabinet_"):
        return DRAWER_TARGET.target_at(id,focus_body.to_local(hit["position"]))
    return id

# The ledger owns all quantities. The hand only remembers which owned
# provision to return to when the player switches the flashlight off.
func _can_hold(id: String) -> bool:
    return ledger.phase==STATE.Phase.ACTIVE and id in FIELD_ARMS.FOOD_IDS and int(ledger.pack.get(id,0))>0

func _beam_changed() -> void:
    if not ready_for_play:
        return
    if beam.visible:
        arms.set_stowed(false)
    _sync_held_item()

func _sync_held_item() -> void:
    if not is_instance_valid(arms):
        return
    if not held_food.is_empty() and not _can_hold(held_food):
        held_food = ""
    var target := "" if beam.visible else held_food
    if arms.held_id!=target:
        arms.set_held_item(target)

func _hold_item(id: String) -> void:
    if not open_view in ["","pack"] or (not id.is_empty() and not _can_hold(id)):
        return
    weapons.put_away()
    held_food = id
    if not id.is_empty():
        beam.visible = false
    _sync_held_item()
    arms.set_stowed(false)
    if open_view=="pack":
        _close()
    _notify(("Flashlight" if id.is_empty() else str(STATE.ITEMS[id]["name"]))+"   /   "+_binding_name("inspect")+"  Inspect    "+_binding_name("stow")+"  Stow")

func _cycle_held_item() -> void:
    if not open_view.is_empty():
        return
    var choices: Array[String] = [""]
    for id in FIELD_ARMS.FOOD_IDS:
        if _can_hold(id):
            choices.append(id)
    _hold_item(choices[(choices.find(arms.held_id)+1)%choices.size()])

func _toggle_stow() -> void:
    if beam.visible:
        held_food = ""
        beam.visible = false
    arms.set_stowed(not arms.stowed)

func _input(event: InputEvent) -> void:
    if not ready_for_play:
        return
    weapons.observe(event)
    if event is InputEventJoypadMotion and options.gamepad and open_view.is_empty() and not gamepad_hints:
        if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y] and absf(event.axis_value)>0.55:
            _set_control_hints(true)
    if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
        return
    var key := OPTIONS.BINDINGS.code_for(event)
    if open_view=="source" and household_stores.has(opened_source) and panel.modulate.a<.8:
        # A click or confirm may skip the reveal, never take an unseen item.
        if event is InputEventMouseButton or key in [KEY_ENTER,KEY_SPACE,JOY_BUTTON_A]:
            panel_transition.kill()
            panel.modulate.a = 1.0
            inventory_background.modulate.a = 1.0
            get_viewport().set_input_as_handled()
            return
    if event is InputEventJoypadButton:
        if is_instance_valid(settings_overlay):
            return
        if not open_view.is_empty():
            if key in [JOY_BUTTON_B,JOY_BUTTON_START]:
                if pause_menu.visible:
                    _pause_back()
                elif not pack_grid_view.is_visible_in_tree() or not pack_grid_view.cancel_drag():
                    _close()
                get_viewport().set_input_as_handled()
            elif key==JOY_BUTTON_Y and pack_grid_view.is_visible_in_tree():
                pack_grid_view.rotate_selected()
                get_viewport().set_input_as_handled()
            return
        if not options.gamepad:
            return
        if not gamepad_hints:
            _set_control_hints(true)
        if key==JOY_BUTTON_START:
            key = KEY_ESCAPE
        else:
            var action: Variant = options.pad_bindings.find_key(key)
            if action==null:
                return
            key = options.bindings[action]
    elif gamepad_hints and open_view.is_empty():
        _set_control_hints(false)
    if key==KEY_F9 and is_instance_valid(dread_review) and open_view.is_empty():
        _notify(str(dread_review.call("save_receipt",threat)))
        get_viewport().set_input_as_handled()
        return
    if is_instance_valid(settings_overlay):
        if key==KEY_ESCAPE:
            get_viewport().set_input_as_handled()
            settings_overlay.cancel_or_back()
        return
    if pause_menu.visible:
        # Let the same keyboard navigation as the intro reach the buttons.
        if key==KEY_ESCAPE:
            get_viewport().set_input_as_handled()
            _pause_back()
        return
    if not open_view.is_empty():
        if event is InputEventMouseButton:
            return
        # Text and quantity entry must receive ordinary typing; player
        # controls remain locked by the modal. Escape still exits it.
        if get_viewport().gui_get_focus_owner() is LineEdit and key!=KEY_ESCAPE:
            return
        if event.ctrl_pressed and _inventory_shortcut(event):
            get_viewport().set_input_as_handled()
            return
        if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
            return
        if pack_grid_view.is_visible_in_tree():
            if key==KEY_R:
                pack_grid_view.rotate_selected()
                get_viewport().set_input_as_handled()
                return
            if key==KEY_ESCAPE and pack_grid_view.cancel_drag():
                get_viewport().set_input_as_handled()
                return
        if key==KEY_ESCAPE or key==options.bindings.pack or key==options.bindings.interact:
            _close()
            get_viewport().set_input_as_handled()
        return
    if event is InputEventWithModifiers and (event.alt_pressed or event.meta_pressed or (event.ctrl_pressed and key!=KEY_CTRL and KEY_CTRL not in options.bindings.values())):
        return
    if key==KEY_ESCAPE:
        _open("pause")
        get_viewport().set_input_as_handled()
    elif verbove and key==options.bindings.interact and player.call("field_input_active") and player.use_ladder():
        get_viewport().set_input_as_handled()
    elif verbove and player.climbing and key!=options.bindings.arrival and player.call("field_input_active"):
        get_viewport().set_input_as_handled()
    elif weapons.handle_press(key,event):
        get_viewport().set_input_as_handled()
    elif key==options.bindings.arrival and (key>0 or player.call("field_input_active")):
        if ledger.phase==STATE.Phase.ACTIVE:
            _open("abandon_confirm")
        else:
            player.call("reset_arrival")
        get_viewport().set_input_as_handled()
    elif key in [options.bindings.swap,options.bindings.inspect,options.bindings.stow] and player.call("field_input_active"):
        if key==options.bindings.swap:
            _cycle_held_item()
        elif key==options.bindings.inspect:
            arms.set_stowed(false)
            arms.toggle_inspect()
        else:
            _toggle_stow()
        get_viewport().set_input_as_handled()
    elif key==options.bindings.flashlight and player.call("field_input_active"):
        if verbove and not beam.visible: arms.set_stowed(false)
        player.toggle_flashlight()
        get_viewport().set_input_as_handled()
    elif key==options.bindings.throw and player.call("field_input_active"):
        distraction_requested = true
        get_viewport().set_input_as_handled()
    elif key==options.bindings.pack and player.call("field_input_active"):
        _open("pack")
        get_viewport().set_input_as_handled()
    elif key==options.bindings.interact and player.call("field_input_active"):
        # Bind a press to the body shown by the HUD. A turn or despawn
        # before the physics query must not open another patrol or fixture.
        requested_body_id = 0
        if is_instance_valid(focus_body) and (focus==PATROL_LOOT or focus==WEAPON_STAND.BATTERY_ID or focus in WEAPON_STAND.IDS
                or focus_body.has_meta(METADATA.POLICE_FIXTURE) or focus_body.has_meta(METADATA.POLICE_SERVICE) or focus_body.has_meta(METADATA.POLICE_UTILITY)):
            requested_body_id = focus_body.get_instance_id()
        requested = true
        get_viewport().set_input_as_handled()

# Modal-only shortcuts use the same validated action paths as the buttons.
# No shortcut can open remote storage, trade, discard, or deploy.
func _inventory_shortcut(event: InputEventKey) -> bool:
    if not ready_for_play or not event.pressed or event.echo or not event.ctrl_pressed or event.alt_pressed or event.shift_pressed or event.meta_pressed:
        return false
    if not inventory_header.visible or not open_view in ["source","pack","stash","market","history"]:
        return false
    if get_viewport().gui_get_focus_owner() is LineEdit:
        return false
    var key: int = event.physical_keycode if event.physical_keycode!=0 else event.keycode
    match key:
        KEY_F:
            inventory_search.grab_focus()
            inventory_search.select_all()
            return true
        KEY_R:
            _reset_inventory_filters()
            return true
        KEY_T:
            _cycle_inventory_sort()
            return true
        KEY_ENTER, KEY_KP_ENTER:
            if open_view=="source":
                var preview: Dictionary = ledger.bulk_preview(opened_source,source_selection)
                if bool(preview["valid"]):
                    _transfer_selected()
                else:
                    _notify("Select a valid quantity before transferring.")
                return true
        KEY_1, KEY_2, KEY_3:
            if open_view=="pack" and ledger.phase==STATE.Phase.ACTIVE:
                var id := _ready_supply(key-KEY_1)
                if int(ledger.pack.get(id,0))>0 and condition.can_use(id):
                    _use(id)
                else:
                    _notify("No usable "+str(STATE.ITEMS[id]["name"])+" available or not needed.")
                return true
    return false

# D06 is expedition atmosphere, not a recovery or menu effect.
# This gate deliberately does not depend on whether the threat is enabled.
func dread_ambience_active() -> bool:
    return ready_for_play and ledger.phase==STATE.Phase.ACTIVE and open_view.is_empty() and is_instance_valid(player) and bool(player.call("field_input_active"))

# The director observes encounter mode, never gives orders to the brain.
func _dread_contact() -> bool:
    return threat_enabled and is_instance_valid(threat) and threat.active and threat.brain.mode in [THREAT_BRAIN.Mode.INVESTIGATE,THREAT_BRAIN.Mode.PURSUE,THREAT_BRAIN.Mode.SEARCH]

func dread_opportunity(delta: float,at: Vector3,inside: bool) -> bool:
    return dread_director.advance(delta,at,dread_ambience_active(),inside,_dread_contact())

func dread_cue_can_finish(at: Vector3,inside: bool) -> bool:
    return dread_ambience_active() and not inside and not _dread_contact() and DIRECTOR.zone_allowed(at)

func _dread_document_text(id: String,base_text: String) -> String:
    var run_number := int(profile.data.get("started",0)) if ledger.phase==STATE.Phase.ACTIVE else 0
    return VARIATION.document_text(id,base_text,run_number)

func dread_cue_played() -> void:
    dread_director.note_cue()

# Inventory owns the pointer and blocks player actions, but time still passes.
# The extraction report shares the pack route and remains a paused summary.
func _live_inventory() -> bool:
    return open_view in ["source","stash"] or (open_view=="pack" and not _pack_report())

func field_time_active() -> bool:
    return open_view.is_empty() or _live_inventory()

func _physics_process(delta: float) -> void:
    if not ready_for_play:
        return
    if not profile.craft_job.is_empty():
        _tick_cooking(delta)
    _tick_equipment(delta)
    if is_instance_valid(cues):
        cues.set_room(float(get_node("../EnvironmentalAudio").get("acoustic_blend")))
    if opened_source==PATROL_LOOT and (not is_instance_valid(opened_patrol) or not opened_patrol.downed
            or not opened_patrol.is_visible_in_tree() or opened_patrol.is_queued_for_deletion()):
        _close()
    focus = _ray_target() if open_view.is_empty() else ""
    if requested:
        requested = false
        if requested_body_id==0 or (not focus.is_empty() and is_instance_valid(focus_body) and focus_body.get_instance_id()==requested_body_id):
            _interact(focus)
        else:
            blocked_interactions += 1
        requested_body_id = 0
    weapons.tick(delta)
    if damage_flash>0.0:
        damage_flash = maxf(0.0,damage_flash-delta*1.8)
    var running := field_time_active()
    if injury_text_seconds>0.0 and running:
        injury_text_seconds = maxf(0.0,injury_text_seconds-delta)
    if distraction_wait>0.0:
        distraction_wait = maxf(0.0,distraction_wait-delta)
    if notice_seconds>0.0 and running:
        notice_seconds = maxf(0.0,notice_seconds-delta)
    _apply_encumbrance()
    for i in range(stones.size()-1,-1,-1):
        var stone := stones[i]
        if ledger.phase!=STATE.Phase.ACTIVE:
            stone.queue_free()
        elif running:
            stone.advance(delta)
        if stone.is_queued_for_deletion():
            stones.remove_at(i)
    if distraction_requested:
        distraction_requested = false
        _throw_distraction()
    diagnostic_elapsed += delta
    if diagnostic_elapsed>=0.5:
        diagnostic_elapsed = 0.0
        _refresh_diagnostics()
    if running:
        _advance_field_condition(delta)
        if condition.health<=0.0 and ledger.phase!=STATE.Phase.ACTIVE:
            player.call("reset_arrival")
            condition.reset()
    if ledger.phase==STATE.Phase.ACTIVE and running:
        if threat_enabled and threat.downed:
            threat.advance_fall(delta)
        if threat_enabled and threat.active:
            var harm := threat.tick(delta,player)
            if threat.brain.attack_pending and not previously_winding:
                cues.play_at("warning",threat.global_position+Vector3.UP*1.55,-10.0)
            previously_winding = threat.brain.attack_pending
            if harm>0.0:
                condition.health = maxf(0.0,condition.health-harm*RULES.damage_scale(run_tier))
                cues.play_at("injury",player.global_position+Vector3.UP*1.0,-9.0)
                damage_flash = 1.0
                injury_text_seconds = 2.5
                threat_hits += 1
                last_damage_time = condition.elapsed
                ledger.last_message = "Injured by hostile contact. Break line of sight and use a dressing when safe."
        if condition.health<=0.0:
            failure_manifest = ledger.pack.duplicate()
            failure_reason = "Fatal hostile contact." if condition.elapsed-last_damage_time<2.0 else "Field condition collapsed."
            player.call("reset_arrival")
            ledger.last_message = (failure_reason+" Carried supplies lost.") if not bool(profile.data["active"]) else profile.message
            condition.reset()
            _open("failure")
    if extracting:
        if focus!=EXTRACTION_TARGET or focus_body!=props.safehouse.storage_desk or not open_view.is_empty() or not bool(player.call("field_input_active")) or not ledger.objective_carried():
            extracting = false
            extract_elapsed = 0.0
            ledger.last_message = "Filing stopped. Face the storage desk and press "+interact_hint+" to retry."
            _notify(ledger.last_message)
        else:
            extract_elapsed += delta
            if extract_elapsed>=SITES.EXTRACT_SECONDS:
                extracting = false
                extract_elapsed = 0.0
                if profile.settle(ledger.pack,ledger.accounting_snapshot()):
                    if ledger.extract():
                        threat.stop_patrol()
                        props.safehouse.refresh(profile.data)
                        recovery_commits += 1
                        successful_extractions += 1
                        ledger.last_message = "Records filed. Supplies stored. +%d credits." % int(profile.data["last_reward"])
                        _open("pack")
                else:
                    ledger.last_message = profile.message
                    _open("pack")
    hud_update_elapsed += delta
    if hud_update_elapsed>=0.08 or extracting or damage_flash>0.0:
        hud_update_elapsed = 0.0
        _refresh_hud()

func _interact(id: String) -> void:
    interaction_checks += 1
    # This is called only after a fresh physics ray. No remote interaction.
    if id.is_empty():
        blocked_interactions += 1
        return
    if id==PATROL_LOOT:
        var unit := focus_body as THREAT
        if not open_view.is_empty() or not is_instance_valid(unit) or _ray_target()!=id or focus_body!=unit:
            blocked_interactions += 1
            return
        # Only lend the body inventory to the transfer UI while it is open.
        # It never becomes a household search site or rolls supplies.
        opened_patrol = unit
        opened_source = PATROL_LOOT
        ledger.remaining[PATROL_LOOT] = unit.loot
        if ledger.phase==STATE.Phase.ACTIVE:
            ledger.inspect(PATROL_LOOT)
        _open("source")
        return
    if id==WEAPON_STAND.BATTERY_ID:
        _take_reception_battery()
        return
    if id in WEAPON_STAND.IDS:
        if not weapons.interact(WEAPON_STAND.IDS.find(id),focus_body):
            blocked_interactions += 1
        else:
            held_food = ""
            _refresh_hud()
        return
    if id=="field_board":
        _open("briefing")
    elif id=="safehouse_desk":
        _open("briefing" if ledger.phase==STATE.Phase.ACTIVE else "safehouse")
    elif id==EXTRACTION_TARGET:
        if not _at_storage():
            blocked_interactions += 1
            return
        if ledger.phase!=STATE.Phase.ACTIVE:
            _open("stash")
        elif extracting:
            extracting = false
            extract_elapsed = 0.0
            _notify("Filing canceled. Your pack is unchanged.")
        else:
            ledger.last_message = "Stored items are safe even if you abandon the trip."
            _open("delivery")
    elif id in INFRASTRUCTURE.IDS:
        var infrastructure := _infrastructure_component()
        if infrastructure==null or not is_instance_valid(focus_body) or infrastructure.get("controls").get(id)!=focus_body:
            blocked_interactions += 1
            return
        _notify(str(infrastructure.call("request",id)))
        cues.play_at("switch",focus_body.global_position,-25.0)
    elif FACILITY.TARGETS.has(id):
        var service := _facility_component()
        if service==null or service.get("targets").get(id)!=focus_body:
            blocked_interactions += 1
            return
        if not is_instance_valid(focus_body) or not focus_body.has_meta(METADATA.POLICE_SERVICE) or METADATA.target(focus_body)!=id:
            blocked_interactions += 1
            return
        if not _facility_available():
            _notify("Facility services are unavailable during an expedition or while recovery is unavailable.")
            return
        _open(id)
    elif id.begins_with("police_") and not id.begins_with("police_door_"):
        if not is_instance_valid(focus_body) or METADATA.target(focus_body)!=id or not focus_body.has_meta(METADATA.POLICE_FIXTURE):
            blocked_interactions += 1
            return
        var fixture := focus_body.get_parent()
        if fixture==null or not fixture.has_method("request_toggle"):
            blocked_interactions += 1
            return
        var result := str(fixture.call("request_toggle"))
        var kind := str(focus_body.get_meta(METADATA.POLICE_FIXTURE))
        _notify(result)
        if result.contains("blocked"):
            cues.play_at("blocked",focus_body.global_position,-23.0)
        elif not result.contains("moving"):
            cues.play_at("switch" if kind=="switch" else "drawer",focus_body.global_position,-22.0)
            if threat_enabled and ledger.phase==STATE.Phase.ACTIVE and kind!="switch":
                _emit_threat_noise(player.global_position,4.0,"fixture",id)
    elif id.begins_with("clue_ruin_"):
        if _ruin_target(id):
            notice_title = str(focus_body.get_meta(METADATA.CLUE_TITLE))
            notice_text = str(focus_body.get_meta(METADATA.CLUE_TEXT))
            _open("lore_notice")
    elif id.begins_with("door_ruin_") or id.begins_with("door_c07_") or id.begins_with("door_south_") or id.begins_with("door_entry_") or id.begins_with("police_door_"):
        var message := ""
        if id.begins_with("door_c07_"):
            if not _pilot_target(id):
                blocked_interactions += 1
                return
            message = C07.DOORS.toggle(pilot,id)
        elif id.begins_with("door_ruin_"):
            if not _ruin_target(id) or not focus_body.get_parent().has_method("request_toggle"):
                blocked_interactions += 1
                return
            message = str(focus_body.get_parent().call("request_toggle"))
        elif id.begins_with("police_door_"):
            if not is_instance_valid(focus_body) or not bool(focus_body.get_meta(METADATA.POLICE_STATION_DOOR,false)) or METADATA.target(focus_body)!=id:
                blocked_interactions += 1
                return
            var hinge := focus_body.get_parent()
            if hinge==null or not hinge.has_method("request_toggle"):
                blocked_interactions += 1
                return
            message = str(hinge.call("request_toggle"))
        else:
            message = str(get_node("../InteriorFinishing").call("toggle_entry_door",id))
        _notify("Door blocked. Step back from the swing." if message=="Door blocked." else message)
        var at := focus_body.global_position if is_instance_valid(focus_body) else camera.global_position
        if message in ["Door blocked.","Door locked."]:
            cues.play_at("blocked",at,-22.0)
        if message=="Opening door." or message=="Closing door.":
            cues.play_at("door_close" if message=="Closing door." else "door",at,-20.0)
            if threat_enabled and ledger.phase==STATE.Phase.ACTIVE:
                _emit_threat_noise(player.global_position,4.0,"door",id)
    elif id=="clue_south_radio":
        _notify("Handwritten warning: NO REPLY. Do not answer knocking.")
    elif id=="clue_bus_suspension":
        if is_instance_valid(focus_body) and METADATA.target(focus_body)==id:
            notice_title = str(focus_body.get_meta(METADATA.CLUE_TITLE,"Service suspended"))
            notice_text = str(focus_body.get_meta(METADATA.CLUE_TEXT,""))
            _open("lore_notice")
    elif id in ["clue_dread_departure","clue_dread_roll_call"]:
        # Optional lore uses the same closeable reading surface as the transit
        # notice. Recheck the actual camera ray, not a cached interaction ID.
        if not open_view.is_empty() or _ray_target()!=id or not is_instance_valid(focus_body):
            return
        if str(focus_body.get_meta("dread_classification",""))!="cosmetic":
            return
        notice_title = str(focus_body.get_meta(METADATA.CLUE_TITLE,""))
        notice_text = _dread_document_text(id,str(focus_body.get_meta(METADATA.CLUE_TEXT,"")))
        if not notice_title.is_empty() and not notice_text.is_empty():
            _open("lore_notice")
    elif id==C07.NOTE:
        if _pilot_target(id):
            notice_title = str(focus_body.get_meta(METADATA.CLUE_TITLE))
            notice_text = str(focus_body.get_meta(METADATA.CLUE_TEXT))
            _open("lore_notice")
    elif id.begins_with("clue_home_"):
        if is_instance_valid(focus_body) and METADATA.target(focus_body)==id:
            _notify(str(focus_body.get_meta(METADATA.CLUE_TEXT,"")).replace("\n"," "))
    elif id.begins_with("drawer_cabinet_"):
        var message := str(get_node("../InteriorFinishing").call("toggle_compartment",id))
        if not message.is_empty():
            _notify(message)
            var at := focus_body.global_position+Vector3.UP*0.6 if is_instance_valid(focus_body) else camera.global_position
            cues.play_at("blocked" if message=="Drawer blocked." else "drawer",at,-20.0)
            if message!="Drawer blocked." and threat_enabled and ledger.phase==STATE.Phase.ACTIVE:
                _emit_threat_noise(player.global_position,6.0,"drawer",id)
    elif id.begins_with("switch_"):
        var message := str(get_node("../InteriorFinishing").call("toggle_unpowered_switch",id))
        if not message.is_empty():
            _notify(message)
            var at := focus_body.global_position if is_instance_valid(focus_body) else camera.global_position
            cues.play_at("switch",at,-25.0)
    elif id.begins_with("cabinet_"):
        var interiors := get_node("../InteriorFinishing")
        var drawers: Dictionary = interiors.get("operable_cabinets")
        var body := drawers.get(id) as StaticBody3D
        if body==null:
            return
        # During a run an already-open drawer can be inspected again without
        # changing stock. Outside a run retain the normal open/close action.
        var active := ledger.phase==STATE.Phase.ACTIVE
        var was_open := bool(body.get_meta(METADATA.DRAWER_OPEN))
        if not active or not was_open:
            ledger.last_message = str(interiors.call("toggle_cabinet",id))
            _notify(ledger.last_message)
            if ledger.last_message.is_empty() or ledger.last_message=="Drawer blocked.":
                if ledger.last_message=="Drawer blocked.":
                    cues.play_at("blocked",body.global_position,-22.0)
                return
            cues.play_at("drawer",body.global_position+Vector3.UP,-17.0)
            if threat_enabled and active:
                _emit_threat_noise(player.global_position,6.0,"drawer",id)
        if active and bool(body.get_meta(METADATA.DRAWER_OPEN)) and ledger.inspect(id):
            opened_source = id
            _open("source")
            # Opening a modal silences previous world cues; replay the new
            # drawer cue after the transition so the physical action is heard.
            if not was_open:
                cues.play_at("drawer",body.global_position+Vector3.UP,-17.0)
    elif household_stores.has(id):
        var unit := household_stores[id] as HOME_STORE
        if not open_view.is_empty() or _ray_target()!=id or unit!=focus_body \
                or not furnished_buildings[unit.home].is_ancestor_of(unit) or not ledger.inspect(id):
            blocked_interactions += 1
            return
        unit.unseal(ledger.remaining[id],options.reduced_motion)
        var at := unit.global_position
        if threat_enabled:
            _emit_threat_noise(at,6.0,"drawer",id)
        opened_source = id
        _open("source")
        cues.play_at("drawer",at,-17.0)
    elif C07.SEARCHES.has(id):
        if not _pilot_target(id) or not ledger.inspect(id):
            blocked_interactions += 1
            return
        var at := focus_body.global_position
        pilot.slide(id,true)
        if threat_enabled:
            _emit_threat_noise(at,6.0,"drawer",id)
        opened_source = id
        _open("source")
        cues.play_at("drawer",at,-17.0)
    else:
        blocked_interactions += 1

func _at_storage() -> bool:
    return _ray_target()==EXTRACTION_TARGET and focus_body==props.safehouse.storage_desk

func _can_deliver() -> bool:
    return open_view=="delivery" and ledger.phase==STATE.Phase.ACTIVE and _at_storage()

func _deposit(id: String="") -> void:
    if not _can_deliver():
        return
    var items := ledger.pack.duplicate() if id.is_empty() else {id:1}
    items.erase(STATE.OBJECTIVE)
    if profile.deposit(ledger,items):
        props.safehouse.refresh(profile.data)
        pack_grid.sync(ledger.pack)
        _sync_held_item()
        _apply_encumbrance()
        ledger.last_message = "Stored %s. The current search remains open." % _kg(profile.mass(items))
        _interface_sound("open")
    else:
        ledger.last_message = profile.message
    _render_panel()

func _file_records() -> void:
    if not _can_deliver() or not ledger.objective_carried():
        return
    _close()
    notice_seconds = 0.0
    extract_elapsed = 0.0
    extracting = true
    _refresh_hud()

func _file_count() -> String:
    var count := int(profile.data.completed)
    return "1 file archived" if count==1 else "%d files archived" % count

func _render_delivery() -> void:
    heading.text = "Records & Evidence"
    description.text = "%s carried   /   %s stored   /   %s" % [_kg(ledger.weight_g()),_kg(profile.mass(profile.data.stash)),_file_count()]
    if ledger.objective_carried():
        _row("File the sealed records and store the rest of your pack. Keep facing the desk for 3 seconds to finish the trip.","File & store",_file_records,profile.usable,Color(0.94,0.86,0.65),STATE.OBJECTIVE)
    else:
        _row("The assignment stays open until you bring back and file the sealed service records.")
    var supplies := ledger.pack.duplicate()
    supplies.erase(STATE.OBJECTIVE)
    if not supplies.is_empty():
        var unload := "Store supplies and keep searching."
        if ledger.objective_carried():
            unload += " The records stay with you."
        _row(unload,"Store all",_deposit,profile.usable)
        _pack_section_header(rows,"Field pack")
        for id: String in STATE.ordered_items(supplies):
            var label := "%s   ×%d   /   %d stored" % [STATE.ITEMS[id].name,supplies[id],profile.data.stash.get(id,0)]
            _row(label,"Store 1",_deposit.bind(id),profile.usable,_rarity_tint(id),id)
    else:
        _row("No other supplies in your pack.")
    if not ledger.accounting_stored.is_empty():
        _pack_section_header(rows,"Stored this trip")
        for id: String in STATE.ordered_items(ledger.accounting_stored):
            _row("%s   ×%d" % [STATE.ITEMS[id].name,ledger.accounting_stored[id]])

func _ruin_target(id: String) -> bool:
    if not open_view.is_empty() or _ray_target()!=id or not is_instance_valid(focus_body):
        return false
    var home := get_node_or_null("../Houses/"+id.get_slice("_",2).to_upper())
    return home!=null and home.is_in_group(&"af06_ruin") and home.is_ancestor_of(focus_body)

func _pilot_target(id: String) -> bool:
    return is_instance_valid(pilot) and open_view.is_empty() and _ray_target()==id and is_instance_valid(focus_body) and pilot.is_ancestor_of(focus_body)

func _take_reception_battery() -> void:
    if not open_view.is_empty() or not weapons.station.matches_batteries(focus_body) or _ray_target()!=WEAPON_STAND.BATTERY_ID:
        blocked_interactions += 1
        return
    var install := _flashlight_remaining_ms()<=0.0
    if not profile.take_reception_battery(ledger,selected_loadout,install):
        _light_feedback(profile.message)
        return
    var left := profile.reception_packs_left()
    weapons.station.show_batteries(left)
    if left==0:
        focus = ""
        focus_body = null
    var spares := int(_carried_supplies().get("batteries",0))
    var words := "Flashlight charged   ·   "+_binding_name("flashlight")+"  Toggle light" if install else "Spare batteries in pack   ×%d" % spares
    ledger.last_message = words
    _pickup_feedback("batteries")
    _refresh_hud()

func _pickup_feedback(id: String="") -> void:
    # Single pickups, drag/drop and all multi-item transfers converge here.
    if open_view=="source" and (id=="batteries" or id.is_empty()):
        _fit_empty_flashlight()
    source_selection.clear()
    if household_stores.has(opened_source):
        household_stores[opened_source].display_stock(ledger.remaining.get(opened_source,{}))
    if id=="batteries" and open_view.is_empty():
        _light_feedback(ledger.last_message)
    else:
        _notify(ledger.last_message)
    # Fast transfers share the current sound. Never stack a second 3D cue,
    # interrupt the recording mid-click, or suppress an inventory change.
    if not is_instance_valid(interface_player) or (_handling and interface_player.playing):
        return
    var item: Dictionary = STATE.ITEMS.get(id,{})
    var firm := str(item.get("category","")) in ["mechanical","utility","household","valuable"] or id.begins_with("canned_")
    var bank := FIRM_PICKUPS if firm else SOFT_PICKUPS
    var slot := int(firm)
    var index: int = _pickup_indices[slot]
    var variant: Array = bank[index]
    _pickup_indices[slot] = (index+1)%bank.size()
    _handling = true
    interface_player.volume_db = float(variant[1])
    interface_player.pitch_scale = 0.96 if index==0 else 1.02
    interface_player.stream = variant[0]
    interface_player.play()

func _interface_sound(cue: String) -> void:
    if not is_instance_valid(interface_player):
        return
    _handling = false
    interface_player.volume_db = -8.0 if cue=="select" else (-4.0 if cue=="open" else 0.0)
    interface_player.pitch_scale = 0.90 if cue=="select" else 1.0
    interface_player.stream = INTERFACE_SOUNDS[cue]
    interface_player.play()

func _open(view: String) -> void:
    if view!=open_view and not profile.craft_job.is_empty() and profile.craft_job.get("station","")!="kitchen":
        profile.cancel_craft()
        _set_cooking_indicator(false)
        ledger.last_message = "Preparation canceled; supplies unchanged."
    extracting = false
    extract_elapsed = 0.0
    open_view = view
    requested = false
    requested_body_id = 0
    distraction_requested = false
    if not _live_inventory():
        if is_instance_valid(threat):
            threat.silence_audio()
        if cues!=null:
            cues.silence()
    player.velocity.x = 0.0
    player.velocity.z = 0.0
    player.set("controls_locked",true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _interface_sound("settled" if _pack_report() and view=="pack" else "open")
    if view in ["pause","abandon_confirm","quit_confirm"]:
        _show_pause_page(view)
        _refresh_hud()
        return
    pause_menu.hide()
    panel.show()
    if panel_transition:
        panel_transition.kill()
    panel.modulate.a = 1.0
    inventory_background.modulate.a = 1.0
    if not options.reduced_motion and not options.reduced_flash:
        panel_transition = create_tween()
        if view=="source" and household_stores.has(opened_source):
            # Let the drawer finish opening before enabling item actions.
            panel.modulate.a = 0.0
            inventory_background.modulate.a = 0.0
            panel_transition.tween_interval(HOME_STORE.OPEN_TIME+.10)
            panel_transition.tween_property(panel,"modulate:a",1.0,.12)
            panel_transition.parallel().tween_property(inventory_background,"modulate:a",1.0,.12)
        else:
            panel.modulate.a = 0.78
            panel_transition.tween_property(panel,"modulate:a",1.0,0.10)
    _render_panel()
    return_to_field.grab_focus()
    _refresh_hud()

func _close() -> void:
    if not profile.craft_job.is_empty() and profile.craft_job.get("station","")!="kitchen":
        profile.cancel_craft()
        _set_cooking_indicator(false)
        ledger.last_message = "Preparation canceled; supplies unchanged."
    if is_instance_valid(settings_overlay):
        settings_overlay.discard_preview()
        settings_overlay.hide()
        settings_overlay.queue_free()
        settings_overlay = null
    if household_stores.has(opened_source):
        household_stores[opened_source].shut(options.reduced_motion)
        if panel_transition:
            panel_transition.kill()
        panel.modulate.a = 1.0
        inventory_background.modulate.a = 1.0
    if C07.SEARCHES.has(opened_source) and is_instance_valid(pilot):
        pilot.slide(opened_source,false)
    if opened_source.begins_with("cabinet_"):
        var interiors := get_node("../InteriorFinishing")
        var drawers: Dictionary = interiors.get("operable_cabinets")
        var body := drawers.get(opened_source) as StaticBody3D
        if body!=null and bool(body.get_meta(METADATA.DRAWER_OPEN)):
            interiors.call("toggle_cabinet",opened_source)
    if opened_source==PATROL_LOOT:
        ledger.remaining.erase(PATROL_LOOT)
        ledger.searched.erase(PATROL_LOOT)
        opened_patrol = null
    open_view = ""
    opened_source = ""
    inventory_context = ""
    inventory_filter = "all"
    inventory_query = ""
    source_selection.clear()
    inspected_item = ""
    var focused := get_viewport().gui_get_focus_owner()
    if focused!=null and panel.is_ancestor_of(focused):
        focused.release_focus()
    panel.hide()
    pause_menu.hide()
    inventory_background.hide()
    player.set("controls_locked",false)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _refresh_hud()

func _compact_style(background: Color,border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(3)
    style.content_margin_left = 7
    style.content_margin_right = 7
    style.content_margin_top = 5
    style.content_margin_bottom = 5
    return style

func _inventory_icon(id: String) -> TextureRect:
    var item: Dictionary = STATE.ITEMS[id]
    var icon := TextureRect.new()
    icon.texture = INVENTORY_ICONS.texture_for(id,str(item["category"]))
    icon.custom_minimum_size = Vector2(42,42)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.modulate = _rarity_tint(id)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _item_card(parent: VBoxContainer,id: String) -> HBoxContainer:
    var card := PanelContainer.new()
    card.set_meta(METADATA.ITEM_ID,id)
    var tint := _rarity_tint(id)
    var selected := parent==rows and inspected_item==id
    var background := Color(0.15,0.20,0.16) if selected else Color(0.10,0.135,0.115)
    var border := tint if selected else tint.darkened(0.50)
    var style := _compact_style(background,border)
    if grid_toggle.visible:
        style = INVENTORY.surface(INVENTORY.PLATE if selected else INVENTORY.SLOT,8,4)
        style.border_color = INVENTORY.RUST if selected else Color("#59605f")
        style.border_width_left = 3
    else:
        style.border_width_left = 3
    card.add_theme_stylebox_override("panel",style)
    card.tooltip_text = _item_tooltip(id)
    parent.add_child(card)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation",8)
    card.add_child(row)
    row.add_child(_inventory_icon(id))
    return row

func _row(label: String,action: String="",callback: Callable=Callable(),enabled: bool=true,tint: Color=Color(0.88,0.89,0.84),item_id: String="") -> void:
    var row: HBoxContainer
    if STATE.ITEMS.has(item_id):
        row = _item_card(rows,item_id)
    else:
        row = HBoxContainer.new()
        row.add_theme_constant_override("separation",10)
        rows.add_child(row)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation",3)
    row.add_child(content)
    var title := _label(label,15,tint)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.custom_minimum_size.x = 100.0
    content.add_child(title)
    if STATE.ITEMS.has(item_id):
        title.tooltip_text = _item_tooltip(item_id)
        title.mouse_filter = Control.MOUSE_FILTER_STOP
        var item: Dictionary = STATE.ITEMS[item_id]
        var badges := _label("%s  /  %s  /  %s each" % [str(item["rarity"]).to_upper(),str(item["category"]).capitalize(),_kg(int(item["grams"]))],12,Color(0.72,0.79,0.70))
        if item_id==STATE.OBJECTIVE:
            badges.text = "SEALED SERVICE RECORDS   /   "+_kg(int(item.grams))
        badges.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        content.add_child(badges)
        var flags: Array[String] = []
        if item_id==STATE.OBJECTIVE:
            flags.append("REQUIRED")
        if protected_items.has(item_id):
            flags.append("PROTECTED")
        if open_view in ["stash","market"] and int(selected_loadout.get(item_id,0))>0:
            flags.append("%d STAGED" % int(selected_loadout[item_id]))
        if open_view=="source" and int(source_selection.get(item_id,0))>0:
            flags.append("%d SELECTED" % int(source_selection[item_id]))
        if not flags.is_empty():
            var state_label := _label("  /  ".join(flags),12,Color(0.91,0.80,0.52))
            state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            content.add_child(state_label)
    if not action.is_empty():
        var button := Button.new()
        button.text = action
        button.custom_minimum_size = Vector2(104,32)
        button.disabled = not enabled
        button.add_theme_stylebox_override("normal",_compact_style(Color(0.15,0.20,0.15),Color(0.39,0.45,0.39)))
        button.add_theme_stylebox_override("hover",_compact_style(Color(0.24,0.31,0.23),Color(0.62,0.72,0.55)))
        button.add_theme_stylebox_override("pressed",_compact_style(Color(0.10,0.15,0.10),Color(0.62,0.72,0.55)))
        button.add_theme_stylebox_override("disabled",_compact_style(Color(0.09,0.12,0.10),Color(0.23,0.29,0.24)))
        button.add_theme_stylebox_override("focus",_compact_style(Color(0.15,0.20,0.15),Color(0.79,0.85,0.65)))
        button.pressed.connect(callback)
        row.add_child(button)

# The filter is presentation-only. Bulk pickups still act on the entire
# physically opened container, and required records remain visible.
func _set_inventory_filter(index: int) -> void:
    if not open_view in ["source","pack","stash","market","history"] or index<0 or index>=STATE.INVENTORY_FILTERS.size():
        return
    inventory_filter = str(STATE.INVENTORY_FILTERS[index])
    inspected_item = ""
    _render_panel()

func _rarity_tint(id: String) -> Color:
    match str(STATE.ITEMS[id]["rarity"]):
        "Uncommon": return Color(0.68,0.86,0.62)
        "Rare": return Color(0.58,0.75,0.94)
        "Very Rare": return Color(0.78,0.64,0.94)
        "Exceptional": return Color(0.94,0.76,0.43)
        "Objective": return Color(0.95,0.85,0.59)
    return Color(0.88,0.89,0.84)

func _set_inventory_query(query: String) -> void:
    if not open_view in ["source","pack","stash","market","history"] or query==inventory_query:
        return
    inventory_query = query
    inspected_item = ""
    _render_panel()

func _set_inventory_sort(index: int) -> void:
    if not open_view in ["source","pack","stash","market","history"] or index<0 or index>=STATE.INVENTORY_SORTS.size():
        return
    inventory_sort = index
    if open_view=="stash":
        stash_grid.repack(index)
    elif open_view=="pack" and not _pack_report():
        pack_grid.repack(index)
    _render_panel()

func _reset_inventory_filters() -> void:
    if not open_view in ["source","pack","stash","market","history"]:
        return
    inventory_filter = "all"
    inventory_query = ""
    inspected_item = ""
    inventory_search.text = ""
    _render_panel()

# Before acceptance, staged supplies are a selection within saved storage.
# Preview that selection in Tab without creating a second copy in the ledger.
func _carried_supplies() -> Dictionary:
    return ledger.pack if ledger.phase==STATE.Phase.ACTIVE else selected_loadout

func _staged_pack() -> bool:
    return ledger.phase!=STATE.Phase.ACTIVE and not selected_loadout.is_empty()

func _pack_report() -> bool:
    return ledger.phase==STATE.Phase.EXTRACTED and not _staged_pack()

func _inventory_view_items() -> Dictionary:
    match open_view:
        "source": return ledger.remaining.get(opened_source,{})
        "pack": return ledger.returned_items() if _pack_report() else _carried_supplies()
        "stash": return profile.data["stash"]
        "history": return STATE.delivery_manifest(profile.data.last_report,profile.data.get("last_accounting",{}).get("stored",{}))
        "market":
            if exchange_side=="buy":
                return ECONOMY.BUY
            var sale_stock: Dictionary = {}
            for id in profile.data["stash"]:
                if ECONOMY.SELL.has(id):
                    sale_stock[id] = profile.data["stash"][id]
            return sale_stock
    return {}

func _visible_inventory(items: Dictionary) -> Array[String]:
    return STATE.ordered_items(items,inventory_sort,inventory_filter,inventory_query)

func _item_tooltip(id: String) -> String:
    var item: Dictionary = STATE.ITEMS[id]
    var details := "%s / %s / %s each\n%s" % [item["rarity"],_kg(int(item["grams"])),"%d CR" % int(ECONOMY.SELL.get(id,0)) if ECONOMY.SELL.has(id) else "Not for sale",item["description"]]
    for upgrade in ECONOMY.FACILITY_UPGRADES.values():
        if upgrade["parts"].has(id):
            details += "\nFacility repair: "+str(upgrade["name"])
    return details

func _toggle_item_protection(id: String) -> void:
    if id==STATE.OBJECTIVE or not STATE.ITEMS.has(id):
        return
    var stock: Dictionary = {}
    if open_view=="pack" and ledger.phase==STATE.Phase.ACTIVE:
        stock = ledger.pack
    elif open_view=="stash" or open_view=="market":
        if ledger.phase==STATE.Phase.ACTIVE or not profile.usable:
            return
        stock = profile.data["stash"]
    else:
        return
    if int(stock.get(id,0))<=0:
        return
    if protected_items.has(id):
        protected_items.erase(id)
    else:
        protected_items[id] = true
    _render_panel()

func _protection_row(id: String) -> void:
    if id==STATE.OBJECTIVE:
        return
    var locked := protected_items.has(id)
    _row("Protected from discard, sale and facility use (session)" if locked else "Optional item protection (session)","Unlock" if locked else "Protect",_toggle_item_protection.bind(id))

func _selection_quantity(value: float,id: String) -> void:
    if open_view!="source" or not ledger.searched.has(opened_source):
        return
    var stock: Dictionary = ledger.remaining.get(opened_source,{})
    if not id in _visible_inventory(stock):
        return
    var count := clampi(roundi(value),0,int(stock.get(id,0)))
    if count==0:
        source_selection.erase(id)
    else:
        source_selection[id] = count
    _refresh_transfer_preview()

func _refresh_transfer_preview() -> void:
    if open_view!="source" or not is_instance_valid(transfer_preview) or not is_instance_valid(transfer_button):
        return
    var preview: Dictionary = ledger.bulk_preview(opened_source,source_selection)
    transfer_strip.visible = not source_selection.is_empty()
    transfer_preview.text = "%d selected  ·  +%s  ·  %d CR\nPack %.2f / %s" % [
        int(preview["units"]),_kg(int(preview["grams"])),int(preview["sale_value"]),
        float(preview["projected"])/1000.0,_kg(int(preview["limit"]))]
    var visible_items := _visible_inventory(ledger.remaining.get(opened_source,{}))
    var hidden := 0
    for id in source_selection:
        if not id in visible_items:
            hidden += int(source_selection[id])
    if hidden>0:
        transfer_preview.text += "\nIncludes %d hidden by filters" % hidden
    if not bool(preview["valid"]) and not source_selection.is_empty():
        transfer_preview.text += "\n"+str(preview["reason"])
    transfer_preview.modulate = Color(1.0,0.72,0.63) if not bool(preview["valid"]) and not source_selection.is_empty() else Color.WHITE
    transfer_button.disabled = not bool(preview["valid"])

func _transfer_selected() -> void:
    if open_view!="source":
        return
    if ledger.take_selected(opened_source,source_selection)>0:
        _pickup_feedback()
    _render_panel()

func _clear_source_selection() -> void:
    if open_view=="source":
        source_selection.clear()
        _render_panel()

func _selection_row(id: String,count: int) -> void:
    var line := HBoxContainer.new()
    rows.add_child(line)
    var title := _label("Select quantity",13)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(title)
    var quantity := SpinBox.new()
    quantity.min_value = 0
    quantity.max_value = count
    quantity.step = 1
    quantity.value = int(source_selection.get(id,0))
    quantity.tooltip_text = _item_tooltip(id)
    quantity.custom_minimum_size.x = 96
    quantity.value_changed.connect(_selection_quantity.bind(id))
    line.add_child(quantity)
    INVENTORY.field_action(line,"Stack",func() -> void: quantity.value = count)

# Equipment is already installed automatically by the recovery ledger.
# Do not treat recovered clothing/backpacks as equipped or add their mass twice.
func _equipment_slot(parent: VBoxContainer,title_text: String,detail_text: String,installed: bool,key: String,caption: String) -> void:
    if inventory_gear.visible:
        var tip := title_text + ("   ·   Fitted" if installed else "   ·   Locked") + "\n" + detail_text
        var value := INVENTORY.gear_slot(inventory_gear,key,caption,tip,installed)
        if key=="flashlight":
            inventory_charge = value
        return
    var line := HBoxContainer.new()
    line.set_meta("equipment_slot",title_text)
    var label := _label(title_text,16,INVENTORY.PAPER if installed else INVENTORY.MUTED)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(label)
    var state := _label("Fitted" if installed else "Locked",15,INVENTORY.MUTED)
    if installed and key=="flashlight":
        inventory_charge = state
        state.text = "%d%% charge" % _flashlight_percent()
    line.add_child(state)
    line.tooltip_text = detail_text
    line.mouse_filter = Control.MOUSE_FILTER_STOP
    parent.add_child(line)

func _hands_name() -> String:
    if weapons!=null and weapons.slot!=FIELD_WEAPONS.NONE:
        return FIELD_WEAPONS.Specs.NAMES[weapons.slot]
    if not is_instance_valid(arms) or arms.stowed:
        return "Empty"
    return "Flashlight" if arms.held_id.is_empty() else str(STATE.ITEMS[arms.held_id].name)

func _render_equipment(parent: VBoxContainer,preparing: bool) -> void:
    if inventory_gear.visible:
        _sync_held_item()
        INVENTORY.hands_slot(inventory_gear,_hands_name())
    else:
        _pack_section_header(parent,"Equipment")
    var upgrades: Dictionary = profile.data.get("upgrades",{})
    _equipment_slot(parent,"Standard backpack","8.00 kg including the mission reserve.",true,"backpack","PACK")
    var packs := "Spare packs can be found in the houses." if profile.reception_packs_left()==0 else "Find packs at reception or in the houses."
    _equipment_slot(parent,"Flashlight","%s to toggle. Batteries fit automatically at zero. %s" % [_binding_name("flashlight"),packs],true,"flashlight","%d%%" % _flashlight_percent())
    _equipment_slot(parent,"Wristwatch","Hold %s to read the time." % _binding_name("watch"),true,"watch","WATCH")
    _equipment_slot(parent,"Field harness","%d%% condition. Reduces sprint cost by 15%% while serviceable." % int(profile.equipment_state()["harness_condition"]),bool(upgrades.get("field_harness",false)),"harness","HARNESS")
    _equipment_slot(parent,"Ration kit","Slows energy and hydration drain by 10% when unlocked.",bool(upgrades.get("ration_kit",false)),"spoonfork","RATIONS")
    if preparing:
        return
    _pack_section_header(parent,"Quick use")
    var shortcuts: HBoxContainer
    if inventory_gear.visible:
        shortcuts = HBoxContainer.new()
        shortcuts.name = "QuickUse"
        parent.add_child(shortcuts)
    for index in STATE.READY_USE_IDS.size():
        var id := _ready_supply(index)
        var item: Dictionary = STATE.ITEMS[id]
        var count := int(ledger.pack.get(id,0))
        var carried: bool = ledger.phase==STATE.Phase.ACTIVE and count>0
        var usable: bool = carried and condition.can_use(id)
        var key := "Ctrl+%d" % (index+1)
        var use: Button
        if shortcuts:
            var hint := "Use %s   ·   %s" % [item.name,key]
            use = INVENTORY.field_action(shortcuts,"%s   ×%d\n%s" % [key,count,item.name],_use.bind(id),usable,hint)
            use.set_meta(METADATA.READY_USE_ID,id)
            use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            use.alignment = HORIZONTAL_ALIGNMENT_LEFT
            use.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            use.clip_text = true
            use.icon = INVENTORY_ICONS.texture_for(id,item.category)
            use.add_theme_constant_override("icon_max_width",22)
            use.add_theme_font_size_override("font_size",14)
        else:
            var row := HBoxContainer.new()
            row.set_meta(METADATA.READY_USE_ID,id)
            parent.add_child(row)
            var label := _label("%s     %s  ×%d" % [key,item.name,count],16,INVENTORY.PAPER if count>0 else INVENTORY.MUTED)
            label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            row.add_child(label)
            use = INVENTORY.field_action(row,"Use",_use.bind(id),usable)
        if carried:
            inventory_use_buttons[use] = id

func _pack_section_header(parent: VBoxContainer,section: String) -> void:
    var title := _label(section.to_upper(),14,INVENTORY.STEEL if grid_toggle.visible else INVENTORY.ACCENT)
    title.custom_minimum_size.y = 21 if grid_toggle.visible else 29
    title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    title.set_meta("pack_section",section)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(title)

func _render_companion() -> void:
    if ledger.pack.is_empty():
        companion_rows.add_child(_label("No items carried",14))
    var last_section := ""
    for id in STATE.organized_pack(ledger.pack,inventory_sort):
        var section := STATE.pack_section(id)
        if section!=last_section:
            _pack_section_header(companion_rows,section)
            last_section = section
        var item: Dictionary = STATE.ITEMS[id]
        var label := _label("%s ×%d / %s%s" % [item["name"],int(ledger.pack[id]),_kg(int(item["grams"])*int(ledger.pack[id]))," [PROTECTED]" if protected_items.has(id) or id==STATE.OBJECTIVE else ""],14,_rarity_tint(id))
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.tooltip_text = _item_tooltip(id)
        label.mouse_filter = Control.MOUSE_FILTER_STOP
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var card := _item_card(companion_rows,id)
        card.add_child(label)

func _can_stage_loadout() -> bool:
    return open_view=="stash" and ledger.phase!=STATE.Phase.ACTIVE and profile.usable and not bool(profile.data.get("active",true))

func _set_exact_loadout(id: String,quantity: int) -> void:
    if not _can_stage_loadout() or not STATE.ITEMS.has(id) or id==STATE.OBJECTIVE:
        return
    var delta := quantity-int(selected_loadout.get(id,0))
    if delta!=0:
        _select_loadout(id,delta)

func _exact_loadout_row(id: String,maximum: int) -> void:
    var line := HBoxContainer.new()
    rows.add_child(line)
    var title := _label("Staged quantity",15)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.add_child(title)
    var quantity := SpinBox.new()
    quantity.min_value = 0
    quantity.max_value = maximum
    quantity.step = 1
    quantity.value = int(selected_loadout.get(id,0))
    quantity.editable = _can_stage_loadout()
    quantity.custom_minimum_size.x = 88
    quantity.tooltip_text = "Total staged units; stored stock is unchanged until deployment."
    line.add_child(quantity)
    var apply := Button.new()
    apply.text = "[ Stage ]"
    apply.disabled = not _can_stage_loadout()
    apply.pressed.connect(func() -> void: _set_exact_loadout(id,int(quantity.value)))
    line.add_child(apply)
    apply.tooltip_text = "Stage the entered total, or drag this control onto the loadout tray."
    apply.set_meta(METADATA.STAGING_ITEM,id)
    apply.set_drag_forwarding(_stage_drag.bind(id,quantity,apply),Callable(),Callable())

func _stage_drag(_position: Vector2,id: String,quantity: SpinBox,source: Control) -> Variant:
    if not _can_stage_loadout():
        return null
    var preview := _label("%s  ×%d" % [STATE.ITEMS[id]["name"],int(quantity.value)],16)
    source.set_drag_preview(preview)
    return {"source":source,"item":id,"quantity":int(quantity.value)}

func _stage_drop_allowed(_position: Vector2,data: Variant) -> bool:
    if not _can_stage_loadout() or not data is Dictionary:
        return false
    var source: Variant = data.get("source")
    if not source is Button or not is_instance_valid(source) or not rows.is_ancestor_of(source):
        return false
    var id: Variant = data.get("item")
    var quantity: Variant = data.get("quantity")
    return id is String and source.get_meta(METADATA.STAGING_ITEM,"")==id and STATE.ITEMS.has(id) and id!=STATE.OBJECTIVE and quantity is int and quantity>=0 and quantity<=STATE.max_loadout_quantity(profile.data["stash"],selected_loadout,id)

func _stage_drop(_position: Vector2,data: Variant) -> void:
    if _stage_drop_allowed(_position,data):
        _set_exact_loadout(data.item,data.quantity)

func _render_staged_loadout(parent: VBoxContainer) -> void:
    _pack_section_header(parent,"Staged supplies")
    var tray := PanelContainer.new()
    tray.set_drag_forwarding(Callable(),_stage_drop_allowed,_stage_drop)
    tray.add_child(_label("Drop a staged quantity here",15,INVENTORY.MUTED))
    parent.add_child(tray)
    for id in STATE.organized_pack(selected_loadout,inventory_sort):
        var card := _item_card(parent,id)
        var count := int(selected_loadout[id])
        var label := _label("%s  ×%d    ·    %s" % [STATE.ITEMS[id].name,count,_kg(int(STATE.ITEMS[id].grams)*count)],16)
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_child(label)
        INVENTORY.field_action(card,"Remove",_set_exact_loadout.bind(id,0),_can_stage_loadout())
    var actions := HFlowContainer.new()
    parent.add_child(actions)
    if not selected_loadout.is_empty():
        INVENTORY.field_action(actions,"Clear loadout",_clear_loadout,_can_stage_loadout())
    INVENTORY.field_action(actions,"Safehouse",_show_safehouse)
    _render_equipment(parent,true)

func _inspect_inventory_item(id: String) -> void:
    if open_view=="source" and (not ledger.searched.has(opened_source) or ledger.phase!=STATE.Phase.ACTIVE):
        return
    var items := _inventory_view_items()
    if not id in _visible_inventory(items):
        return
    _interface_sound("select")
    inspected_item = "" if inspected_item==id else id
    _render_panel()

# The detail expander stays with its item, rather than producing several
# anonymous inventory rows. All figures are read from the current ledger.
func _item_details(id: String,count: int,inline_details:=false) -> void:
    var item: Dictionary = STATE.ITEMS[id]
    var inspector := PanelContainer.new()
    inspector.set_meta(METADATA.INSPECTION_ID,id)
    if not grid_toggle.visible:
        inspector.add_theme_stylebox_override("panel",_compact_style(Color(0.075,0.10,0.085),_rarity_tint(id).darkened(0.55)))
    rows.add_child(inspector)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation",5)
    inspector.add_child(content)
    if not inline_details:
        var inspect := Button.new()
        inspect.text = "Close inspection" if inspected_item==id else "Inspect "+str(item["name"])
        inspect.custom_minimum_size.y = 28
        inspect.pressed.connect(_inspect_inventory_item.bind(id))
        content.add_child(inspect)
        if inspected_item!=id:
            return
        inspector.set_meta(METADATA.INSPECTION_OPEN,true)
        var identity := HBoxContainer.new()
        content.add_child(identity)
        var icon := _inventory_icon(id)
        icon.custom_minimum_size = Vector2(64,64)
        identity.add_child(icon)
        var name_block := VBoxContainer.new()
        name_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        identity.add_child(name_block)
        var name_label := _label(str(item["name"]),19,_rarity_tint(id))
        name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        name_block.add_child(name_label)
        var classification := _label("%s / %s" % [item["rarity"],str(item["category"]).capitalize()],13)
        classification.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        name_block.add_child(classification)
    var facts: Array[String] = [
        "Quantity: %d   |   Unit weight: %s   |   Stack weight: %s" % [count,_kg(int(item["grams"])),_kg(count*int(item["grams"]))],
        str(item["description"])
    ]
    var behavior := "Recover for storage or trade."
    if str(item["behavior"])=="mission":
        behavior = "File at the Records & Evidence desk in the police station."
    elif str(item["behavior"])=="consumable":
        match id:
            "food_tin": behavior = "Use: restores up to 35 energy."
            "water": behavior = "Use: restores up to 45 hydration."
            "potable_water": behavior = "Use: restores up to 45 hydration; returns the empty bottle."
            "bandage": behavior = "Use: restores up to 25 health."
            "sterile_dressing": behavior = "Use: restores up to 35 health."
            "prepared_beans": behavior = "Use: restores up to 45 energy and 5 hydration."
            "prepared_soup": behavior = "Use: restores up to 30 energy and 20 hydration."
            "prepared_noodles": behavior = "Use: restores up to 50 energy and 25 hydration."
            "prepared_meat_noodles": behavior = "Use: restores up to 75 energy and 25 hydration."
            "prepared_milk_cereal": behavior = "Use: restores up to 55 energy and 35 hydration."
            "prepared_stew": behavior = "Use: restores up to 65 energy and 5 hydration."
            "half_beans": behavior = "Use: restores up to 22.5 energy and 2.5 hydration."
            "half_soup": behavior = "Use: restores up to 15 energy and 10 hydration."
            "half_noodles": behavior = "Use: restores up to 25 energy and 12.5 hydration."
            "half_stew": behavior = "Use: restores up to 32.5 energy and 2.5 hydration."
            "half_meat_noodles": behavior = "Use: restores up to 37.5 energy and 12.5 hydration."
            "half_milk_cereal": behavior = "Use: restores up to 27.5 energy and 17.5 hydration."
            "crackers": behavior = "Use: restores up to 15 energy."
            "dried_fruit": behavior = "Use: restores up to 20 energy."
            "protein_bar": behavior = "Use: restores up to 25 energy."
            "juice": behavior = "Use: restores up to 10 energy and 25 hydration."
            "smoked_sprats": behavior = "Use to restore up to 25 energy."
            "buckwheat": behavior = "Use to restore up to 30 energy."
            "pickled_cucumbers": behavior = "Use to restore up to 10 energy and 10 hydration."
            "canned_beans": behavior = "Use: restores up to 35 energy and 5 hydration. Can also be cooked."
            "canned_soup": behavior = "Use: restores up to 20 energy and 15 hydration. Can also be cooked."
            "canned_meat": behavior = "Use: restores up to 35 energy. Can also be cooked."
            "cereal": behavior = "Use: restores up to 25 energy."
            "soda": behavior = "Use: restores up to 5 energy and 20 hydration."
            "emergency_rations": behavior = "Use: restores up to 55 energy."
    if id in ["gauze","medical_tape","medical_scissors"]:
        behavior = "Medical preparation material" if id!="medical_scissors" else "Reusable medical preparation tool"
    elif id=="cookware":
        behavior = "Reusable at the staff hotplate after extraction. Leave it in storage between runs."
    elif id=="empty_bottle":
        behavior = "Fill at the staff kitchen counter. Treat the water before drinking."
    elif id=="untreated_water":
        behavior = "Boil at the staff hotplate with a saucepan."
    elif id in ["instant_noodles","powdered_milk"]:
        behavior = "Kitchen ingredient. Recover it for the staff hotplate."
    facts.append(behavior)
    if ECONOMY.SELL.has(id):
        facts.append("Sale estimate: %d CR each / %d CR for stack" % [int(ECONOMY.SELL[id]),int(ECONOMY.SELL[id])*count])
    if open_view=="market" and ECONOMY.BUY.has(id):
        facts.append("Purchase: %d CR per unit" % int(ECONOMY.BUY[id]))
    if open_view in ["stash","market"]:
        var staged := int(selected_loadout.get(id,0))
        facts.append("Owned %d / staged %d / unreserved %d" % [count,staged,maxi(0,count-staged)])
    if protected_items.has(id):
        facts.append("Protected from discard, sale and facility use this session.")
    for upgrade in ECONOMY.FACILITY_UPGRADES.values():
        if upgrade["parts"].has(id):
            facts.append("Facility repair: "+str(upgrade["name"]))
    for fact in facts:
        var detail := _label(fact,15 if inline_details else 13,INVENTORY.MUTED)
        detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        content.add_child(detail)

func _unit_count(items: Dictionary) -> String:
    var units := int(STATE.recovery_summary(items).units)
    return "1 item" if units==1 else "%d items" % units

func _accounting_rows(detail: Dictionary) -> void:
    if detail.is_empty() or not bool(detail.get("balanced",false)):
        _row("Detailed accounting unavailable; saved recovery remains authoritative.")
        return
    _row("Brought along   /   %s      Picked up   /   %s" % [_unit_count(detail.staged),_unit_count(detail.found)])
    if not detail.used.is_empty() or not detail.discarded.is_empty():
        _row("Used   /   %s      Discarded   /   %s" % [_unit_count(detail.used),_unit_count(detail.discarded)])
    if not detail.get("drink_returns",{}).is_empty():
        _row("Empty bottles retained after drinking: %d" % int(detail["drink_returns"].get("empty_bottle",0)))
    if not detail.get("meal_halves",{}).is_empty():
        _row("Meals split: %d" % int(STATE.recovery_summary(detail["meal_halves"])["units"]))
    if not detail.get("stored",{}).is_empty():
        _row("Stored earlier   /   %s      Final pack   /   %s" % [_unit_count(detail.stored),_unit_count(detail.held)])

func _balance_rows(balance: Dictionary,title: String,show_items: bool) -> void:
    if balance.is_empty():
        return
    var units := {}
    for key in ["opening","closing","staged","deposited","bought","sold","repairs","forfeited","craft_consumed","craft_produced"]:
        units[key] = int(STATE.recovery_summary(balance.get(key,{}))["units"])
    _row(title,"",Callable(),true,Color(0.75,0.83,0.68))
    _row("Stash   /   %d opening   /   %d closing   /   %+d net" % [units["opening"],units["closing"],int(units["closing"])-int(units["opening"])])
    _row("Staged %d   /   deposited %d   /   bought %d   /   sold %d" % [units["staged"],units["deposited"],units["bought"],units["sold"]])
    if not balance.get("delivered",{}).is_empty():
        _row("Storage desk deliveries   /   "+_unit_count(balance.delivered))
    if not balance.get("reception",{}).is_empty():
        _row("Battery packs collected at reception   /   %d stored" % int(balance.reception.batteries))
    if int(units["repairs"])+int(units["forfeited"])>0:
        _row("Repair parts used %d   /   lost on failed trips %d" % [units["repairs"],units["forfeited"]])
    if int(balance.get("craft_count",0))>0:
        _row("Preparation: %d batches / %d input units / %d output units" % [int(balance["craft_count"]),units["craft_consumed"],units["craft_produced"]])
    _row("Credits   /   %d opening   /   %d closing   /   %+d net" % [balance["opening_credits"],balance["closing_credits"],int(balance["closing_credits"])-int(balance["opening_credits"])])
    if balance.get("details_available",true):
        _row("Reward +%d CR   /   sales +%d CR   /   purchases -%d CR   /   upgrades -%d CR" % [balance["reward"],balance["sale_income"],balance["purchase_cost"],balance["upgrade_cost"]])
    else:
        _row("Earlier transaction prices were not recorded; the saved credit balance is authoritative.")
    if not show_items:
        return
    # Include items that were spent or sold down to zero, even if they
    # never appeared on the return manifest.
    var changes := {"staged":"staged","deposited":"deposited","bought":"bought","sold":"sold","repairs":"used in repairs","forfeited":"lost"}
    changes["reception"] = "from reception"
    changes["delivered"] = "stored at the desk"
    changes["craft_consumed"] = "used in preparation"
    changes["craft_produced"] = "prepared"
    var changed := {}
    for key in changes:
        changed.merge(balance.get(key,{}))
    for id in _visible_inventory(changed):
        var parts: Array[String] = []
        for key in changes:
            if balance.get(key,{}).has(id):
                parts.append("%d %s" % [balance[key][id],changes[key]])
        _row("%s   /   %d to %d   /   %s" % [STATE.ITEMS[id]["name"],balance["opening"].get(id,0),balance["closing"].get(id,0),", ".join(parts)])

func _summary_rows(items: Dictionary) -> void:
    var summary := STATE.recovery_summary(items)
    _row("Records: "+("Delivered" if bool(summary["records"]) else "Not recorded"))
    _row("Optional cargo   /   %s   /   %d total (including carried loadout)" % [_kg(int(summary["optional_grams"])),int(summary["optional_units"])])
    _row("Potential sale value: %d credits (not automatically paid)" % int(summary["sale_value"]))
    var categories: Dictionary = summary["categories"]
    var keys: Array = categories.keys()
    keys.sort()
    for category in keys:
        _row(str(category).capitalize()+": "+str(categories[category])+" units")

func _toggle_grid() -> void:
    grid_preferred = not grid_preferred
    inventory_scroll.scroll_vertical = 0
    inspected_item = ""
    _render_panel()

func _grid_feedback(message: String) -> void:
    footer.text = message

func _grid_selected(id: String) -> void:
    if open_view=="source":
        if not id.is_empty():
            footer.text = "Carrying %d × %s. Open pack to manage." % [int(ledger.pack.get(id,0)),STATE.ITEMS[id]["name"]]
        return
    if open_view in ["pack","stash"]:
        inspected_item = ""
        inventory_scroll.scroll_vertical = 0
        _render_panel()

# Placements are local to each physical container. Filters only change
# visibility, so a hidden item never gives up its cells or its weight.
func _bind_inventory_grid() -> void:
    var stored := open_view=="stash"
    var model := stash_grid if stored else pack_grid
    var items: Dictionary = _inventory_view_items() if stored or open_view=="pack" else ledger.pack
    model.sync(items)
    if not pack_grid_view.visible:
        return
    var selection := pack_grid_view.selected_id if pack_grid_view.grid==model else ""
    var stack := pack_grid_view.selected_stack if not selection.is_empty() else 0
    var matches := STATE.ordered_items(items) if open_view=="source" else _visible_inventory(items)
    if not inspected_item.is_empty() and open_view!="source":
        selection = inspected_item
    if not selection in matches and not matches.is_empty():
        stack = 0
        selection = matches.front()
        for entry in model.entries:
            if entry.page==pack_grid_view.page and entry.id in matches:
                selection = entry.id
                stack = entry.stack
                break
    var case_items: Array = _visible_inventory(_inventory_view_items()) if open_view=="source" else []
    pack_grid_view.bind_grid(model,selection,matches,stack,case_items)

func _layout_inventory() -> void:
    if not is_instance_valid(panel):
        return
    var viewport_size := get_viewport().get_visible_rect().size
    var source_open := open_view=="source"
    var patrol := source_open and opened_source==PATROL_LOOT
    var side_by_side := patrol and viewport_size.x>=920
    var docked := _live_inventory()
    var compact := viewport_size.y<660
    var kitchen_ready := open_view=="facility_cooking" and profile.craft_job.is_empty() and viewport_size.x>=1000.0
    inventory_background.visible = docked and panel.visible
    panel.theme = inventory_theme if docked else null
    panel.add_theme_stylebox_override("panel",inventory_surface if docked else panel_style)
    panel_column.add_theme_constant_override("separation",(4 if compact else 6) if docked else 8)
    for control in [panel_kicker,heading,description,panel_rule]:
        control.visible = not docked
    description.custom_minimum_size.x = 0
    inventory_live_bar.visible = docked
    inventory_title.text = "VICINITY" if source_open else ("SAFEHOUSE" if open_view=="stash" else "EQUIPMENT")
    if patrol:
        inventory_title.text = "PATROL LOOT"
    inventory_gear.visible = docked and open_view=="pack" and grid_preferred
    inventory_search.placeholder_text = "Search" if docked else "Search items"
    inventory_search.custom_minimum_size.x = 92 if docked else 140
    filter_control.fit_to_longest_item = not docked
    filter_control.custom_minimum_size.x = 112 if docked else 0
    inventory_sort_control.fit_to_longest_item = not docked
    inventory_sort_control.custom_minimum_size.x = 92 if docked else 0
    for choice in [filter_control,inventory_sort_control]:
        choice.clip_text = docked
        choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    inventory_toolbar.add_theme_constant_override("h_separation",5 if docked else 8)
    inventory_reset.text = "×" if docked else "[ Reset ]"
    grid_toggle.visible = docked
    grid_toggle.text = "List" if grid_preferred else "Grid"
    pack_grid_view.visible = docked and grid_preferred
    var pack := open_view=="pack"
    grid_section.configure(docked and (not pack or grid_preferred),true)
    items_section.configure(docked and (not pack or not grid_preferred),true)
    grid_section.visible = docked or kitchen_ready
    companion_scroll.visible = grid_section.visible and not pack_grid_view.visible
    inventory_columns.move_child(grid_section,0 if pack_grid_view.visible and not source_open else 1)
    inventory_columns.add_theme_constant_override("separation",8 if docked else 12)
    grid_section.size_flags_stretch_ratio = (2.1 if pack else 1.5) if pack_grid_view.visible else 1.0
    items_section.size_flags_stretch_ratio = 1.55 if kitchen_ready or (docked and not grid_preferred) else 1.0
    inventory_columns.vertical = not (kitchen_ready or side_by_side)
    if side_by_side:
        inventory_columns.move_child(grid_section,0)
        grid_section.size_flags_stretch_ratio = 1.0
        items_section.size_flags_stretch_ratio = 1.0
    transfer_strip.visible = source_open and not source_selection.is_empty()
    bottom_bar.vertical = not docked
    bottom_bar.add_theme_constant_override("separation",6 if docked else 8)
    switch_pack.visible = docked and not opened_source.is_empty()
    switch_pack.text = "Open pack" if source_open else ("Patrol" if opened_source==PATROL_LOOT else "Container")
    return_to_field.text = "Close" if docked else "Return to field   [Esc]"
    if patrol and not gamepad_hints:
        return_to_field.text = "Close   [Esc]"
    return_to_field.tooltip_text = "Return to field   ·   Esc" if docked else ""
    footer.add_theme_color_override("font_color",INVENTORY.STEEL if docked else Color(0.75,0.82,0.70))
    footer.add_theme_font_size_override("font_size",14)
    inventory_scroll.custom_minimum_size.y = (66 if source_open and compact else 90) if docked else 120
    companion_scroll.custom_minimum_size = Vector2(300,0) if kitchen_ready else Vector2.ZERO
    if docked:
        var inset := 12.0 if compact else 20.0
        var width := minf(clampf(viewport_size.y*0.60,438.0,528.0),viewport_size.x*0.46)
        var height := minf(viewport_size.y-inset*2.0,860.0)
        if side_by_side:
            width = minf(viewport_size.x-inset*2.0,1024.0)
            height = minf(height,clampf(viewport_size.y*0.76,488.0,720.0))
            panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
            panel.offset_left = -floorf(width*0.5)
            panel.offset_right = floorf(width*0.5)
            panel.offset_top = -floorf(height*0.5)
            panel.offset_bottom = floorf(height*0.5)
            return
        panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
        panel.offset_left = -floorf(width)-inset
        panel.offset_right = -inset
        panel.offset_top = -floorf(height*0.5)
        panel.offset_bottom = floorf(height*0.5)
        return
    var half_width := minf(530.0 if kitchen_ready else 350.0,maxf(220.0,(viewport_size.x-32.0)*0.5))
    var half_height := minf(365.0,maxf(245.0,(viewport_size.y-24.0)*0.5))
    # Leave the hotplate in sight during an active kitchen job.
    var kitchen_active: bool = open_view=="facility_cooking" and not profile.craft_job.is_empty() and profile.craft_job.get("station","")=="kitchen"
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if kitchen_active else Control.PRESET_CENTER)
    panel.offset_left = -half_width
    panel.offset_right = half_width
    panel.offset_top = -250.0 if kitchen_active else -half_height
    panel.offset_bottom = -12.0 if kitchen_active else half_height
    if kitchen_active:
        inventory_scroll.custom_minimum_size.y = 48

# Refresh the live readouts in place so a tick cannot cancel a drag, scroll or search.
func _refresh_inventory_status() -> void:
    var contact := (options.hud_captions or show_field_hud) and threat_enabled and is_instance_valid(threat) and threat.active and threat.brain.attack_pending
    var injured := injury_text_seconds>0.0
    inventory_warning.visible = injured or contact
    inventory_warning.text = "INJURED" if injured else ("CONTACT" if contact else "")
    inventory_vitals.refresh(ceili(condition.health),ceili(condition.hydration),ceili(condition.energy))
    if inventory_charge!=null:
        inventory_charge.text = ("%d%%" if inventory_gear.visible else "%d%% charge") % _flashlight_percent()
    for button in inventory_use_buttons:
        var usable := condition.can_use(inventory_use_buttons[button])
        if button.disabled==usable:
            button.disabled = not usable
            button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if usable else Control.CURSOR_ARROW

func _inventory_headings(items: Dictionary) -> void:
    _refresh_inventory_status()
    var stored := open_view=="stash"
    var total := items.size()
    var shown := _visible_inventory(items).size()
    var count := "%d of %d" % [shown,total] if shown!=total else ("1 item type" if total==1 else "%d item types" % total)
    var preview := open_view=="pack" and _staged_pack()
    var used := profile.mass(selected_loadout) if stored or preview else ledger.weight_g()
    var reserve := int(STATE.ITEMS[STATE.OBJECTIVE].grams) if stored or preview or (ledger.phase==STATE.Phase.ACTIVE and not ledger.objective_carried()) else 0
    var limit := STATE.CAPACITY_G-reserve
    var capacity := limit if stored else STATE.CAPACITY_G
    var mass := "%.2f / %.2f kg" % [used/1000.0,capacity/1000.0]
    var primary := grid_section if pack_grid_view.visible else items_section
    var secondary := items_section if pack_grid_view.visible else grid_section
    if open_view=="source":
        if opened_source==PATROL_LOOT and items.is_empty():
            count = ""
        items_section.caption(_source_title(),count)
        grid_section.caption("Field pack",mass,float(used)/capacity,used>limit)
    elif stored:
        primary.caption("Storage",count)
        secondary.caption("Loadout",mass,float(used)/capacity,used>limit)
    else:
        primary.caption("Staged pack" if preview else "Field pack",mass,float(used)/capacity,used>limit)
        secondary.caption("Details","")
    if used>limit:
        footer.text = "Keep "+_kg(reserve)+" free for records."
    elif preview:
        footer.text = "Ready for the next trip. Change the loadout at reception."
    elif stored:
        footer.text = _file_count()+"   ·   Staged supplies stay in storage until you leave."
    elif open_view=="source" and not items.is_empty():
        footer.text = "Drag to pack" if grid_preferred else "Select items to take"
    else:
        footer.text = _kg(limit-used)+" free"
    if reserve>0 and used<=limit:
        footer.text += "  ·  "+_kg(reserve)+" reserved for records"

func _source_title() -> String:
    if opened_source==PATROL_LOOT:
        return "Fallen patrol"
    if household_stores.has(opened_source):
        return household_stores[opened_source].label
    if C07.SEARCHES.has(opened_source):
        return str(C07.SEARCHES[opened_source])
    return "Household storage"

func _switch_pack() -> void:
    if open_view=="source":
        _show_pack()
    elif open_view=="pack":
        _show_source()

func _start_pickup(event: InputEvent,id: String,card: Control) -> void:
    if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:
        return
    if open_view!="source" or not pack_grid_view.is_visible_in_tree():
        return
    if not ledger.searched.has(opened_source) or not id in _visible_inventory(_inventory_view_items()):
        return
    if ledger.weight_g()+int(STATE.ITEMS[id].grams)>STATE.CAPACITY_G:
        footer.text = "Not enough space in the pack."
        return
    pack_grid_view.begin_pickup(id,card.get_global_transform_with_canvas()*event.position)
    card.accept_event()

func _inventory_item(id: String,count: int) -> HBoxContainer:
    var item: Dictionary = STATE.ITEMS[id]
    var row := _item_card(rows,id)
    var card := row.get_parent() as Control
    var texture := pack_grid_view.model_texture(id)
    if texture:
        var icon := row.get_child(0) as TextureRect
        icon.texture = texture
        icon.modulate = Color.WHITE
    if open_view=="source" and pack_grid_view.visible:
        card.mouse_default_cursor_shape = Control.CURSOR_DRAG
        card.gui_input.connect(_start_pickup.bind(id,card))
    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(text)
    var title := str(item.name)
    if count>1:
        title += "   ×%d" % count
    var name_label := _label(title,18,INVENTORY.WHITE)
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.add_child(name_label)
    var detail := str(item.category).capitalize()+"    ·    "+_kg(int(item.grams))
    if count>1:
        detail += " each"
    if id==STATE.OBJECTIVE:
        detail += "    ·    Required"
    elif protected_items.has(id):
        detail += "    ·    Protected"
    var subtitle := _label(detail,14,INVENTORY.STEEL)
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.add_child(subtitle)
    return row

func _render_source() -> void:
    var stock: Dictionary = ledger.remaining.get(opened_source,{})
    var visible_stock := _visible_inventory(stock)
    if stock.is_empty():
        var patrol := opened_source==PATROL_LOOT
        if patrol:
            var icon := INVENTORY_ICONS.glyph("patrol_tags",46)
            icon.modulate = INVENTORY.STEEL
            rows.add_child(icon)
        var empty := _label("Nothing to take" if patrol else "Container empty",18,INVENTORY.STEEL if patrol else INVENTORY.MUTED)
        empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        empty.custom_minimum_size.y = 32 if patrol else 72
        empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        rows.add_child(empty)
    elif visible_stock.is_empty():
        _row("No matching items.")
    if not ledger.objective_carried():
        var free := STATE.CAPACITY_G-ledger.weight_g()
        var needed := int(STATE.ITEMS[STATE.OBJECTIVE].grams)
        if free<needed:
            _row("The records need "+_kg(needed)+" free. You have "+_kg(free)+".","",Callable(),true,Color("#e38e76"))
    for id in visible_stock:
        var count := int(stock[id])
        var available := ledger.weight_g()+int(STATE.ITEMS[id].grams)<=STATE.CAPACITY_G
        var row := _inventory_item(id,count)
        INVENTORY.field_action(row,"Take 1",_take.bind(id),available)
        var expanded := inspected_item==id
        INVENTORY.field_action(row,"Less" if expanded else "More",_inspect_inventory_item.bind(id),true,"Inspect or select a quantity")
        if expanded:
            _selection_row(id,count)
            var fitting := ledger.fitting_quantity(opened_source,id)
            if fitting>1:
                INVENTORY.field_action(rows,"Take %d" % fitting,_take_quantity.bind(id,fitting))
            _item_details(id,count,true)
    if not stock.is_empty():
        var plan := ledger.fitting_plan(opened_source)
        var valuable := ledger.valuable_plan(opened_source)
        var bulk := HFlowContainer.new()
        rows.add_child(bulk)
        var hint := "All categories   ·   "+_kg(profile.mass(plan))+"   ·   %d CR" % ECONOMY.salvage_value(plan)
        INVENTORY.field_action(bulk,"Take fitting",_take_fitting,not plan.is_empty(),hint)
        if valuable!=plan and not valuable.is_empty():
            INVENTORY.field_action(bulk,"Take valuable",_take_valuable,true,"Best sale value across all categories   ·   %d CR" % ECONOMY.salvage_value(valuable))
    if not pack_grid_view.visible:
        _render_companion()
    _refresh_transfer_preview()

func _render_carried_item(id: String,count: int) -> void:
    var item: Dictionary = STATE.ITEMS[id]
    var row := _inventory_item(id,count)
    var expanded := inspected_item==id
    INVENTORY.field_action(row,"Less" if expanded else "Inspect",_inspect_inventory_item.bind(id))
    if _staged_pack():
        _row("Staged for the next expedition")
    elif id!=STATE.OBJECTIVE:
        var actions := HFlowContainer.new()
        rows.add_child(actions)
        if _can_hold(id):
            INVENTORY.field_action(actions,"Hold",_hold_item.bind(id))
        if item.behavior=="consumable":
            var splittable := STATE.MEAL_HALVES.has(id)
            var use := INVENTORY.field_action(actions,"Eat all" if splittable else "Use",_use.bind(id),condition.can_use(id))
            inventory_use_buttons[use] = id
            if splittable:
                var half := INVENTORY.field_action(actions,"Eat half",_use.bind(id,true),condition.can_use(id))
                inventory_use_buttons[half] = id
        var locked := protected_items.has(id)
        INVENTORY.field_action(actions,"Unlock" if locked else "Protect",_toggle_item_protection.bind(id),true,"Protect from discard, sale and facility use this session")
        INVENTORY.field_action(actions,"Discard",_discard.bind(id),not locked,"Permanently discard one")
    if expanded:
        _item_details(id,count,true)

func _render_panel() -> void:
    inventory_charge = null
    for child in inventory_gear.get_children():
        inventory_gear.remove_child(child)
        child.queue_free()
    inventory_use_buttons.clear()
    var context := open_view+":"+opened_source if open_view=="source" else open_view
    if context!=inventory_context:
        inventory_context = context
        inventory_filter = "all"
        inventory_query = ""
        inventory_search.text = ""
        source_selection.clear()
        inspected_item = ""
        inventory_scroll.scroll_vertical = 0
        companion_scroll.scroll_vertical = 0
    _layout_inventory()
    if grid_toggle.visible:
        _bind_inventory_grid()
    for child in companion_rows.get_children():
        companion_rows.remove_child(child)
        child.queue_free()
    var inventory_open := open_view in ["source","pack","stash","market","history"]
    var empty_patrol := open_view=="source" and opened_source==PATROL_LOOT and _inventory_view_items().is_empty()
    rows.size_flags_vertical = Control.SIZE_EXPAND_FILL if empty_patrol else Control.SIZE_FILL
    rows.alignment = BoxContainer.ALIGNMENT_CENTER if empty_patrol else BoxContainer.ALIGNMENT_BEGIN
    inventory_header.visible = inventory_open and not empty_patrol
    inventory_toolbar.visible = inventory_open
    inventory_search.visible = inventory_open
    filter_control.visible = inventory_open
    inventory_results.visible = inventory_open and not grid_toggle.visible
    inventory_shortcuts.visible = inventory_results.visible
    if inventory_shortcuts.visible:
        inventory_shortcuts.text = "Ctrl+F Search  /  Ctrl+R Reset filters  /  Ctrl+T Sort"
        if open_view=="source":
            inventory_shortcuts.text += "  /  Ctrl+Enter Transfer selected"
        elif open_view=="pack" and ledger.phase==STATE.Phase.ACTIVE:
            inventory_shortcuts.text += "  /  Ctrl+1 Food  /  Ctrl+2 Water  /  Ctrl+3 Dressing"
    filter_control.select(STATE.INVENTORY_FILTERS.find(inventory_filter))
    inventory_sort_control.select(inventory_sort)
    inventory_reset.visible = inventory_filter!="all" or not inventory_query.is_empty()
    if inventory_open:
        var view_items := _inventory_view_items()
        if not inspected_item.is_empty() and not inspected_item in _visible_inventory(view_items):
            inspected_item = ""
        inventory_results.text = "%d of %d item types  |  %s" % [_visible_inventory(view_items).size(),STATE.ordered_items(view_items).size(),("Requisitions" if exchange_side=="buy" else "Saleable stock") if open_view=="market" else "Required records remain visible when present"]
    for child in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    footer.text = ledger.last_message
    if grid_toggle.visible:
        _inventory_headings(_inventory_view_items())
    var show_weight := open_view=="pack" and _pack_report()
    pack_meter.visible = show_weight
    pack_meter_label.visible = show_weight
    if show_weight:
        pack_meter.value = ledger.recovered_grams
        pack_meter_label.text = "Final pack   %s / %s" % [_kg(ledger.recovered_grams),_kg(STATE.CAPACITY_G)]
    if not profile.usable:
        footer.text = profile.message
    if open_view=="delivery":
        _render_delivery()
    elif open_view=="lore_notice":
        heading.text = notice_title
        description.text = notice_text
        footer.text = "Posted notice / Verbove" if verbove else "Posted notice / Crossroads"
        _row("Return to the roadside","Close",_close)
    elif FACILITY.TITLES.has(open_view):
        _render_facility()
    elif open_view=="safehouse":
        heading.text = "Dairy Road / Police safehouse" if verbove else "South Road / Police safehouse"
        description.text = "Recovery credits: %d. Prepare gear, trade recovered supplies and unlock permanent field equipment. Unload supplies in Records & Evidence." % int(profile.data["credits"])
        _row("Operation 01: Service records","Briefing",_show_briefing,profile.usable)
        _row(_file_count()+" in Records & Evidence")
        _row("Persistent stash and selected loadout","Loadout",_show_stash,profile.usable)
        _row("Buy provisions or sell recovered salvage","Trade",_show_market,profile.usable)
        _row("Permanent field equipment","Upgrades",_show_upgrades,profile.usable)
        _row("Last extraction: +%d credits" % int(profile.data["last_reward"]))
        _row("Facility: "+FACILITY.tier_name(FACILITY.recovery_tier(profile.data)))
        _row(_preparation_summary())
        _row("Inside the station, take the staff hall to Records & Evidence. Use the storage desk to secure supplies and file records.")
        _row("Prepare gear and get first aid at dispatch. Fill bottles at the kitchen counter and cook or boil water at the hotplate.")
    elif open_view=="market":
        _render_exchange()
    elif open_view=="upgrades":
        heading.text = "Safehouse / Field equipment"
        description.text = "%d credits. Equipment ownership is permanent. Service flashlight batteries and harness condition at the station maintenance counter." % int(profile.data["credits"])
        for id in ECONOMY.UPGRADES:
            var upgrade: Dictionary = ECONOMY.UPGRADES[id]
            var owned: bool = profile.data["upgrades"].has(id)
            _row(str(upgrade["name"])+": "+str(upgrade["description"]))
            _row("Installed" if owned else "%d credits" % int(upgrade["cost"]),"Unlock",_market.bind("upgrade",str(id)),profile.usable and not owned and int(profile.data["credits"])>=int(upgrade["cost"]))
        _row("Return to safehouse","Back",_show_safehouse)
    elif open_view=="briefing":
        heading.text = "Operation 01  /  Service records"
        description.text = "Search the village homes for a sealed folder. Bring it back to the police station and file it in Records & Evidence."
        if ledger.phase==STATE.Phase.ACTIVE:
            _row(_objective_guidance())
        _row("Check cupboards, wardrobes and drawers. Some will be empty. Leave 0.90 kg free for the records.")
        _row("Optional goal   /   Bring back 3 kg of supplies, including your loadout and earlier deliveries. No extra credits.")
        _row("Return through the lobby. Take the staff hall to Records & Evidence. Use the desk to unload whenever you need space.")
        _row("Choose File & store and keep facing the desk for 3 seconds to finish the job.")
        if int(profile.data["completed"])>0:
            _row("Watch for extra repair parts among the household supplies.")
        var patrol_warning := "Watch for a patrol in the village." if verbove else "Hostile activity on the northern road."
        _row(patrol_warning+" Crouch to reduce noise and use cover to break sight.")
        if verbove:
            _row("Heavy rain cuts the patrol's view. Stay under cover for lightning, then move with the thunder.")
        _row("Abandoning or quitting costs you anything still in your pack.")
        _row(_binding_name("throw")+" throws a stone. Its first impact draws attention.")
        if ledger.phase!=STATE.Phase.ACTIVE:
            _row("Successful return pays 60 credits.")
            _row("Safehouse: %d credits" % int(profile.data["credits"]),"Prepare",_show_safehouse,profile.usable)
            if verbove:
                _row("Difficulty: "+difficulty.capitalize())
            else:
                _row("Difficulty: "+str(RULES.NAMES[selected_tier]),"Change",_cycle_difficulty)
            _row("Stored supplies: "+_kg(profile.mass(profile.data["stash"])),"Loadout",_show_stash,profile.usable)
            _row("Completed: %d   /   Abandoned: %d" % [int(profile.data["completed"]),int(profile.data["abandoned"])])
            if not (profile.data["last_report"] as Dictionary).is_empty():
                _row("Last saved recovery","Report",_show_history)
            if bool(profile.data["active"]):
                _row("Unsettled abandoned run","Retry",_retry_abandon,profile.usable)
            else:
                _row("Selected loadout: "+_kg(profile.mass(selected_loadout)),"Accept",_accept,profile.usable)
        else:
            _row("Assignment already active")
    elif open_view=="failure":
        heading.text = "Expedition failed"
        description.text = failure_reason+" Carried supplies were lost. Previously secured supplies are unchanged."
        _row("Primary objective incomplete   /   0 CR earned")
        _pack_section_header(rows,"Lost field supplies")
        if failure_manifest.is_empty():
            _row("Pack was empty.")
        for id in STATE.ordered_items(failure_manifest):
            _row("%s   ×%d" % [STATE.ITEMS[id]["name"],failure_manifest[id]],"",Callable(),true,_rarity_tint(id),id)
        _row("Return to arrival","Continue",_close)
    elif open_view=="stash":
        var stash: Dictionary = profile.data["stash"]
        if not _can_stage_loadout():
            _row("Settle the previous run before preparing a loadout.")
        if stash.is_empty():
            _row("Storage is empty.")
        elif _visible_inventory(stash).is_empty():
            _row("No matching items.")
        for id in _visible_inventory(stash):
            if pack_grid_view.visible and id!=pack_grid_view.selected_id:
                continue
            var maximum := STATE.max_loadout_quantity(stash,selected_loadout,id)
            var item_row := _inventory_item(id,int(stash[id]))
            var expanded := inspected_item==id
            INVENTORY.field_action(item_row,"Less" if expanded else "Inspect",_inspect_inventory_item.bind(id))
            INVENTORY.field_action(item_row,"Add 1",_select_loadout.bind(id,1),_can_stage_loadout() and maximum>int(selected_loadout.get(id,0)))
            _exact_loadout_row(id,maximum)
            if expanded:
                _item_details(id,int(stash[id]),true)
                INVENTORY.field_action(rows,"Unlock" if protected_items.has(id) else "Protect",_toggle_item_protection.bind(id))
        _pack_section_header(rows,"Presets")
        var kits := HFlowContainer.new()
        rows.add_child(kits)
        for preset in ["light","extended"]:
            var kit: Dictionary = STATE.preset_loadout(stash,preset)
            var label := "Light kit" if preset=="light" else "Extended kit"
            INVENTORY.field_action(kits,label+"   "+_kg(profile.mass(kit)),_select_preset.bind(str(preset)),_can_stage_loadout() and not kit.is_empty(),"Replace the staged loadout with this kit")
        _render_staged_loadout(rows if pack_grid_view.visible else companion_rows)
    elif open_view=="history":
        heading.text = "Last saved extraction"
        var report := _inventory_view_items()
        description.text = "Expedition %d   /   %s recovered. Required records delivered; optional items deposited in recovery stash." % [int(profile.data["last_run"]),_kg(profile.mass(report))]
        _summary_rows(report)
        if not report.is_empty():
            _row(_optional_target_text(report))
        var detail: Dictionary = profile.data.get("last_accounting",{})
        if not detail.is_empty():
            _accounting_rows(detail)
        elif not report.is_empty():
            _row("Detailed accounting unavailable for this earlier recovery.")
        _balance_rows(profile.balance_report(),"THROUGH THIS EXTRACTION",true)
        var current := profile.balance_report(true)
        if current.get("has_activity",false):
            _balance_rows(current,"SINCE THIS EXTRACTION",true)
        _pack_section_header(rows,"Returned manifest")
        if not report.is_empty() and _visible_inventory(report).is_empty():
            _row("No recovered items match this category.")
        for id in _visible_inventory(report):
            var item: Dictionary = STATE.ITEMS[id]
            _row(str(item["name"])+"   x"+str(report[id]),"",Callable(),true,_rarity_tint(id),id)
            _item_details(id,int(report[id]))
        _row("Return to field briefing","Back",_show_briefing)
    elif open_view=="source":
        _render_source()
    else:
        var recovered := _pack_report()
        heading.text = "Extraction report" if recovered else ("Staged pack" if _staged_pack() else "Field pack")
        var contents: Dictionary = _inventory_view_items()
        description.text = ("Saved recovery   /   "+_kg(profile.mass(contents))) if recovered else ("Health %d   /   Water %d   /   Energy %d" % [ceili(condition.health),ceili(condition.hydration),ceili(condition.energy)])
        if recovered:
            _pack_section_header(rows,"Recovery settlement")
            _row("Service records delivered   /   +%d CR paid" % int(profile.data["last_reward"]))
            _row(_optional_target_text(contents))
            _row("Recovered cargo   /   %s   /   %d CR estimated resale" % [_kg(profile.mass(contents)),ECONOMY.salvage_value(contents)])
            _row("%s   /   %d abandoned   /   %d CR balance" % [_file_count(),int(profile.data["abandoned"]),int(profile.data["credits"])])
            _accounting_rows(profile.data.get("last_accounting",{}))
            _pack_section_header(rows,"Returned manifest")
        if contents.is_empty():
            _row("Your pack is empty.")
            if ledger.phase!=STATE.Phase.ACTIVE:
                _row("Visit reception or the field board to start an expedition.")
        elif not recovered and not pack_grid_view.visible:
            _row("Potential sale value: %d credits (excluding mission payment)" % ECONOMY.salvage_value(contents))
        if not contents.is_empty() and _visible_inventory(contents).is_empty():
            _row("No carried items match this category.")
        var pack_ids := _visible_inventory(contents) if recovered else STATE.organized_pack(contents,inventory_sort,inventory_filter,inventory_query)
        var last_section := ""
        for id in pack_ids:
            if pack_grid_view.visible and id!=pack_grid_view.selected_id:
                continue
            if recovered:
                var label := "%s   ×%d   /   %s" % [STATE.ITEMS[id].name,contents[id],_kg(int(STATE.ITEMS[id].grams)*int(contents[id]))]
                _row(label+("   [REQUIRED]" if id==STATE.OBJECTIVE else ""),"",Callable(),true,_rarity_tint(id),id)
                _item_details(id,int(contents[id]))
                continue
            if not pack_grid_view.visible and STATE.pack_section(id)!=last_section:
                last_section = STATE.pack_section(id)
                _pack_section_header(rows,last_section)
            _render_carried_item(id,int(contents[id]))
        if not recovered:
            _render_equipment(rows if pack_grid_view.visible else companion_rows,_staged_pack())
        if not recovered and ledger.phase==STATE.Phase.ACTIVE and opened_source.is_empty():
            if ledger.objective_carried():
                _row("File the records at the storage desk. From the police lobby, go through to the staff hall and turn left.")
            else:
                _row("Search the homes   /   %d of %d storage spots checked" % [ledger.searched.size(),furniture.size()])
        if recovered:
            _summary_rows(contents)
            _balance_rows(profile.balance_report(),"THROUGH THIS EXTRACTION",false)
            _row("Visit the police staff kitchen to cook with recovered supplies. Stage meals there for your next run.")
            _row("Visit police reception or the field board to trade and upgrade.")
            _row("Additional repair parts can now turn up in the houses.")
            _row("Return to police reception or the field board to begin another run.")

func _accept() -> void:
    if open_view!="briefing" or ledger.phase==STATE.Phase.ACTIVE:
        return
    var map_id := get_parent().scene_file_path
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var seed_value := hash([map_id,rng.randi(),int(profile.data.started)+1])
    var prior: Dictionary = profile.data.get("field_history",{}).get(map_id,{})
    var plan := STATE.LOOT.layout(seed_value,furniture,prior)
    if plan.is_empty():
        ledger.last_message = "No searchable homes available."
        _render_panel()
        return
    if not profile.begin_run(selected_loadout,map_id,plan):
        ledger.last_message = profile.message
        _render_panel()
        return
    props.safehouse.refresh(profile.data)
    var run_number: int = int(profile.data["started"])
    if ledger.begin_live(seed_value,furniture,plan,int(profile.data["completed"])>0):
        PROFILE_STORE.RULES.adjust(ledger.remaining,STATE.ITEMS,STATE.OBJECTIVE,seed_value,difficulty)
        # Furniture is closed when its menu closes. Leave the homes, doors
        # and station exactly as they were on the previous trip.
        ledger.pack = selected_loadout.duplicate(true)
        pack_grid.sync({})
        held_food = ""
        ledger.accounting_staged = selected_loadout.duplicate(true)
        selected_loadout.clear()
        _fit_empty_flashlight()
        dread_director.begin(VARIATION.director_seed(run_number))
        get_node("../EnvironmentalAudio").call("begin_dread_run",VARIATION.ambient_seed(run_number))
        run_tier = selected_tier
        for stone in stones:
            stone.queue_free()
        stones.clear()
        distractions = 3
        distraction_requested = false
        distraction_wait = 0.0
        distraction_count = 0
        previously_winding = false
        failure_manifest.clear()
        failure_reason = ""
        damage_flash = 0.0
        injury_text_seconds = 0.0
        last_damage_time = -100.0
        threat_hits = 0
        if threat_enabled:
            threat.start_patrol(run_number)
        _notify("Assignment accepted   /   Recover the service records")
        _close()

func _show_stash() -> void:
    if open_view in ["briefing","safehouse"] and ledger.phase!=STATE.Phase.ACTIVE:
        open_view = "stash"
        _render_panel()

func _show_history() -> void:
    if open_view=="briefing" and ledger.phase!=STATE.Phase.ACTIVE:
        open_view = "history"
        _render_panel()

func _show_briefing() -> void:
    open_view = "briefing"
    _render_panel()

func _select_loadout(id: String,delta: int) -> void:
    if not _can_stage_loadout():
        return
    var candidate: Variant = STATE.edit_loadout(profile.data["stash"],selected_loadout,id,delta)
    if not candidate is Dictionary:
        ledger.last_message = "Loadout change exceeds stored quantity or mission capacity."
    else:
        selected_loadout = candidate
        ledger.last_message = "Loadout updated. Stored supplies are not yet withdrawn."
    _render_panel()

func _cycle_inventory_sort() -> void:
    if not open_view in ["source","pack","stash","market","history"]:
        return
    _set_inventory_sort((inventory_sort+1)%STATE.INVENTORY_SORTS.size())

func _select_preset(preset: String) -> void:
    if not _can_stage_loadout() or not STATE.LOADOUT_PRESETS.has(preset):
        return
    var kit: Dictionary = STATE.preset_loadout(profile.data["stash"],preset)
    if kit.is_empty():
        return
    selected_loadout = kit
    ledger.last_message = "Loadout selected. Supplies remain stored until deployment."
    _render_panel()

func _clear_loadout() -> void:
    if not _can_stage_loadout():
        return
    selected_loadout.clear()
    _render_panel()

func _retry_abandon() -> void:
    if open_view=="briefing" and ledger.phase!=STATE.Phase.ACTIVE and bool(profile.data["active"]):
        if profile.abandon_active():
            ledger.last_message = "Abandoned expedition recorded."
        else:
            ledger.last_message = profile.message
        _render_panel()

func _use(id: String,half: bool=false) -> void:
    if open_view=="pack" and condition.use(ledger,id,half):
        _render_panel()
        _refresh_hud()


func _show_pack() -> void:
    open_view = "pack"
    _render_panel()

func _show_source() -> void:
    if not opened_source.is_empty():
        open_view = "source"
        _render_panel()

func _take(id: String,cell:=Vector2i.ZERO,sheet:=-1,turned:=false) -> void:
    if open_view!="source":
        return
    var stack := 0
    if sheet>=0:
        if not pack_grid_view.is_visible_in_tree() or not id in _visible_inventory(_inventory_view_items()):
            return
        pack_grid.sync(ledger.pack)
        if not pack_grid.can_receive(id,cell,sheet,turned):
            return
        stack = pack_grid.incoming_stack(id)
    if ledger.take(opened_source,id):
        if sheet>=0:
            pack_grid.sync(ledger.pack)
            var index := pack_grid.index_of(id,stack)
            var turn: bool = pack_grid.entries[index].rotated!=turned
            pack_grid.move(index,cell,sheet,turn)
            pack_grid_view.selected_id = id
            pack_grid_view.selected_stack = stack
        _pickup_feedback(id)
    _render_panel()

func _take_quantity(id: String,quantity: int) -> void:
    if open_view!="source" or quantity<=0 or quantity>ledger.fitting_quantity(opened_source,id):
        return
    if ledger.take_many(opened_source,id,quantity):
        _pickup_feedback(id)
    _render_panel()

func _take_fitting() -> void:
    if open_view!="source":
        return
    if ledger.take_fitting(opened_source)>0:
        _pickup_feedback()
    _render_panel()

func _take_valuable() -> void:
    if open_view!="source":
        return
    if ledger.take_valuable(opened_source)>0:
        _pickup_feedback()
    _render_panel()

func _discard(id: String) -> void:
    if open_view!="pack":
        return
    if protected_items.has(id):
        ledger.last_message = "Unlock this item before discarding."
    else:
        ledger.discard(id)
        _sync_held_item()
    _render_panel()

func _on_arrival_reset() -> void:
    if not ready_for_play:
        return
    if PROFILE_STORE.desk_playtest():
        _face_loan_desk()
    if not profile.craft_job.is_empty():
        profile.cancel_craft()
        _set_cooking_indicator(false)
        ledger.last_message = "Preparation canceled; supplies unchanged."
    if ledger.abandon():
        threat.stop_patrol()
        _apply_encumbrance()
        if not profile.abandon_active():
            ledger.last_message = profile.message
        selected_loadout.clear()
        extracting = false
        extract_elapsed = 0.0
        requested = false
        if not open_view.is_empty():
            _close()
        _refresh_hud()

func _on_weapon_fired(slot: int, impacts: int) -> void:
    extracting = false
    extract_elapsed = 0.0
    _emit_threat_noise(player.global_position,WEAPON_SPECS.REPORT_RADII[slot],"gunshot",WEAPON_STAND.IDS[slot])
    if impacts>0 and threat_enabled and threat.active and ledger.phase==STATE.Phase.ACTIVE:
        threat.receive_hit(impacts*WEAPON_SPECS.HIT_POINTS[slot])
        weapons.hud.hit(threat.downed)
        previously_winding = false

func _on_field_noise(at: Vector3,radius: float,kind: String="footstep") -> void:
    if ready_for_play and open_view.is_empty():
        _emit_threat_noise(at,radius,kind,"player")

func _emit_threat_noise(at: Vector3,radius: float,kind: String,source_id: String) -> void:
    if not threat_enabled or ledger.phase!=STATE.Phase.ACTIVE or not is_instance_valid(threat) or not threat.active:
        return
    threat_noise_sequence += 1
    # The stride emitter already classified the exact surface before its
    # gameplay signal. Other producers do not pretend to know a material.
    var material := "unspecified"
    if kind=="footstep":
        material = str(get_node("../EnvironmentalAudio").get("current_surface"))
    threat.hear(at,_dread_noise_radius(radius,kind),player,kind,threat_noise_sequence,source_id,material)

# Only actual locomotion stimuli use burden and exhaustion. Doors, thrown
# stones, drawers and authored cosmetic events retain their own contracts.
func _dread_noise_radius(radius: float,kind: String) -> float:
    if ledger.phase!=STATE.Phase.ACTIVE or kind not in ["footstep","landing"]:
        return radius
    return radius*RULES.locomotion_noise(ledger.weight_g(),bool(player.get("exhausted")))

func _apply_encumbrance() -> void:
    var active_run := ledger.phase==STATE.Phase.ACTIVE
    var grams: int = ledger.weight_g() if active_run else 0
    # Compare against live properties so resets and external writes remain visible.
    # Exact comparisons preserve the existing per-tick movement and recovery values.
    var mobility: float = RULES.mobility(grams)
    if player.get("mobility_scale") != mobility:
        player.set("mobility_scale",mobility)
    var equipment_scale := profile.harness_multiplier() if active_run else 1.0
    var sprint_cost: float = RULES.stamina_cost(grams)*equipment_scale
    if player.get("sprint_cost_scale") != sprint_cost:
        player.set("sprint_cost_scale",sprint_cost)
    var recovery: float = RULES.stamina_recovery(condition.energy,condition.hydration,condition.health)
    if player.get("stamina_recovery_scale") != recovery:
        player.set("stamina_recovery_scale",recovery)

func _advance_field_condition(delta: float) -> void:
    var tier := run_tier if ledger.phase==STATE.Phase.ACTIVE else 1
    var drain := RULES.drain_scale(tier)*ECONOMY.drain_multiplier(profile.data["upgrades"])
    condition.advance(delta,bool(player.get("sprinting")),drain)

func _light_feedback(words: String) -> void:
    ledger.last_message = words
    _notify(words)
    # The compact HUD defaults to interaction prompts with notices hidden.
    if not show_field_hud and not options.hud_notices and is_instance_valid(weapons):
        weapons.hud.message(words,3.0)

func _fit_empty_flashlight() -> bool:
    if _flashlight_remaining_ms()>0.0 or protected_items.has("batteries"):
        return false
    if not profile.fit_carried_battery(ledger,selected_loadout,protected_items):
        return false
    if _live_inventory():
        _render_panel()
    _light_feedback("Spare batteries fitted   ·   Flashlight charged")
    return true

# Pay before making the beam visible, including a swap from a drawn weapon.
# Never consume another pack while the last prepaid seconds are in use.
func _reserve_light_power() -> bool:
    if flashlight_budget_ms>0.0:
        return true
    if _flashlight_remaining_ms()<=0.0:
        if int(_carried_supplies().get("batteries",0))<=0:
            _light_feedback("Battery empty   ·   Find batteries at reception or in supplies" if profile.reception_packs_left()>0 else "Battery empty   ·   Find batteries in field supplies")
            return false
        if protected_items.has("batteries"):
            _light_feedback("Battery empty   ·   Unlock your spare batteries to use them")
            return false
        if not _fit_empty_flashlight():
            _light_feedback(profile.message if not profile.message.is_empty() else "Could not fit spare batteries")
            return false
    flashlight_budget_ms = float(profile.reserve_flashlight_charge())
    if flashlight_budget_ms<=0.0:
        _light_feedback(profile.message if not profile.message.is_empty() else "Flashlight charge unavailable")
        return false
    return true

func _tick_equipment(delta: float) -> void:
    if not field_time_active() or not is_instance_valid(beam) or not beam.visible:
        return
    if flashlight_budget_ms<=0.0 and not _reserve_light_power():
        beam.hide()
        return
    flashlight_budget_ms = maxf(0.0,flashlight_budget_ms-delta*1000.0)

func _equipment_service_available() -> bool:
    return open_view=="facility_maintenance" and _facility_available() and _ray_target()=="facility_maintenance"

func _equipment_service_error(id: String) -> String:
    # The profile has already debited the current block of light. Include
    # the unused part and use the same rounding as the charge shown here.
    var reason := profile.equipment_service_error(id,selected_loadout,protected_items)
    if reason.is_empty() and id=="flashlight" and _flashlight_percent()>=100:
        return "Charge still reads 100%. Keep your spare."
    return reason

func _service_equipment(id: String) -> void:
    if not _equipment_service_available():
        return
    var reason := _equipment_service_error(id)
    if not reason.is_empty():
        ledger.last_message = reason
    elif profile.service_equipment(id,selected_loadout,protected_items):
        if id=="flashlight":
            flashlight_budget_ms = 0.0
        ledger.last_message = "Battery replaced." if id=="flashlight" else "Field harness repaired; sewing kit retained."
    else:
        ledger.last_message = profile.message
    _render_panel()

func _render_equipment_service() -> void:
    var equipment := profile.equipment_state()
    _row("Flashlight charge: %d%% / Harness condition: %d%%" % [_flashlight_percent(),int(equipment["harness_condition"])])
    _row("Battery: one recovered battery. Harness: two fabric and one duct tape; sewing kit retained. Selected or protected stock stays reserved.")
    for id in ["flashlight","harness"]:
        var reason := _equipment_service_error(id)
        _row("Replace flashlight battery" if id=="flashlight" else "Repair field harness","Service",_service_equipment.bind(id),_equipment_service_available() and reason.is_empty())
        if not reason.is_empty():
            _row(reason)

func _cycle_difficulty() -> void:
    if open_view=="briefing" and ledger.phase!=STATE.Phase.ACTIVE:
        selected_tier = (selected_tier+1)%RULES.NAMES.size()
        _render_panel()

func _build_pause_menu() -> void:
    # Share the intro's actual layout without starting another profile or map.
    pause_menu = MENU.instantiate()
    pause_menu.name = "PauseMenu"
    pause_menu.hide()
    ui.add_child(pause_menu)
    var actions := pause_menu.get_node("Layout/Actions") as VBoxContainer
    resume_button = actions.get_node("Enter")
    resume_button.name = "Resume"
    resume_button.disabled = false
    resume_button.pressed.connect(_pause_back)
    settings_button = actions.get_node("Settings")
    actions.move_child(settings_button,1)
    settings_button.pressed.connect(_show_options)
    abandon_button = actions.get_node("Load")
    abandon_button.name = "Abandon"
    abandon_button.text = "[ Abandon ]"
    abandon_button.pressed.connect(_show_abandon)
    quit_button = actions.get_node("Quit")
    quit_button.pressed.connect(_pause_action)
    confirmation_text = Label.new()
    confirmation_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    confirmation_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    confirmation_text.custom_minimum_size.y = 80
    confirmation_text.add_theme_font_size_override("font_size",18)
    confirmation_text.add_theme_color_override("font_color",Color(1,0.95,0.83))
    actions.add_child(confirmation_text)
    actions.move_child(confirmation_text,0)
    for button in [resume_button,quit_button]:
        button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func _show_pause_page(view: String) -> void:
    open_view = view
    panel.hide()
    var confirming := view!="pause"
    var active := ledger.phase==STATE.Phase.ACTIVE
    confirmation_text.visible = confirming
    if confirming:
        confirmation_text.text = "Quit Ashfall?" if view=="quit_confirm" else "Abandon this expedition?"
        if active:
            confirmation_text.text += "\nYou’ll lose everything in your pack. Stored supplies are safe."
    settings_button.visible = not confirming
    abandon_button.visible = not confirming
    abandon_button.disabled = not active
    resume_button.text = "[ Back ]" if confirming else "[ Resume ]"
    quit_button.text = "[ Abandon ]" if view=="abandon_confirm" else "[ Quit Game ]"
    pause_menu.show()
    var music = pause_menu.get_node("MenuMusic")
    if confirming:
        music.fade_out()
    else:
        music.arm(PAUSE_MUSIC_DELAY)
    resume_button.grab_focus()

func _pause_back() -> void:
    if open_view=="pause":
        _close()
    else:
        _show_pause_page("pause")

func _pause_action() -> void:
    match open_view:
        "pause": _show_pause_page("quit_confirm")
        "abandon_confirm": _confirm_abandon()
        "quit_confirm": _confirm_quit()

func _show_options() -> void:
    if is_instance_valid(settings_overlay):
        return
    open_view = "options"
    pause_menu.hide()
    settings_overlay = SETTINGS_PANEL.new()
    ui.add_child(settings_overlay)
    settings_overlay.configure(options,_commit_settings,_hide_settings)

func _commit_settings(values: Dictionary) -> bool:
    options.assign_values(values)
    _apply_options()
    get_tree().set_meta("ashfall_session_options",options.snapshot())
    return options.save_options()

func _hide_settings() -> void:
    settings_overlay.hide()
    settings_overlay.queue_free()
    settings_overlay = null
    _show_pause_page("pause")
    settings_button.grab_focus()

func _show_abandon() -> void:
    if ledger.phase==STATE.Phase.ACTIVE:
        _show_pause_page("abandon_confirm")

func _confirm_abandon() -> void:
    if open_view!="abandon_confirm":
        return
    player.call("reset_arrival")
    if not open_view.is_empty():
        _close()

func _confirm_quit() -> void:
    if open_view!="quit_confirm":
        return
    await pause_menu.get_node("MenuMusic").finish_for_quit()
    if open_view!="quit_confirm":
        return
    if ledger.phase==STATE.Phase.ACTIVE:
        player.call("reset_arrival")
    var environment_audio := get_node_or_null("../EnvironmentalAudio")
    if environment_audio!=null:
        environment_audio.call("shutdown_audio")
    if cues!=null:
        cues.silence()
    # Scene-owned sounds such as the station chimes stop on tree exit.
    # Keep the mixer alive briefly after those players release their streams.
    var tree := get_tree()
    get_parent().queue_free()
    tree.create_timer(0.12,true,false,true).timeout.connect(tree.quit)

func _cycle_option(key: String) -> void:
    if open_view!="options":
        return
    match key:
        "sensitivity": options.sensitivity = 0.5 if options.sensitivity>=1.99 else options.sensitivity+0.25
        "volume": options.volume = 0.0 if options.volume>=0.99 else minf(1.0,options.volume+0.2)
        "fov": options.fov = 65.0 if options.fov>=94.9 else minf(95.0,options.fov+5.0)
        "grass": options.grass_range = 0.5 if options.grass_range>=0.99 else minf(1.0,options.grass_range+0.25)
        "motion": options.reduced_motion = not options.reduced_motion
        "flash": options.reduced_flash = not options.reduced_flash
        "telemetry": options.telemetry = not options.telemetry
    _apply_options()
    if not options.save_options():
        ledger.last_message = "Settings applied for this session; settings file could not be saved."
    _render_panel()

func _apply_options() -> void:
    player.call("apply_preferences",options)
    options.apply_global(get_tree().root)
    options.apply_lights(get_node_or_null("../OvercastDaylight") as DirectionalLight3D,beam)
    var atmosphere := get_node_or_null("../Atmosphere") as WorldEnvironment
    if atmosphere!=null:
        options.apply_field_brightness(atmosphere.environment)
    presentation_changed.emit()
    _apply_interface_preferences()
    var facility := _facility_component()
    if facility!=null:
        facility.call("set_cooking_reduced_motion",options.reduced_motion)
    # The legacy meadow is retired in live Crossroads. Apply the existing
    # graphics option to the streamed coverage and all three LOD tiers.
    var coverage := get_node_or_null("../AshfallGrassCoverage")
    if coverage != null:
        if coverage_ranges == Vector3.ZERO:
            coverage_ranges = Vector3(float(coverage.get("near_distance")), float(coverage.get("mid_distance")), float(coverage.get("render_distance")))
        var scale := clampf(options.grass_range, 0.5, 1.0)
        coverage.set("near_distance", coverage_ranges.x * scale)
        coverage.set("mid_distance", coverage_ranges.y * scale)
        coverage.set("render_distance", coverage_ranges.z * scale)
    for path in ["../LivingLandscape/MeadowDetail","../LivingLandscape/MeadowDistance"]:
        var meadow := get_node_or_null(path)
        if meadow==null:
            continue
        for child in meadow.get_children():
            var batch := child as MultiMeshInstance3D
            if batch==null:
                continue
            var id := batch.get_instance_id()
            if not meadow_ranges.has(id):
                meadow_ranges[id] = Vector2(batch.visibility_range_begin,batch.visibility_range_end)
            var ranges: Vector2 = meadow_ranges[id]
            batch.visibility_range_begin = ranges.x*options.grass_range
            batch.visibility_range_end = ranges.y*options.grass_range
    _refresh_diagnostics()

func _binding_name(action: String) -> String:
    if gamepad_hints:
        return OPTIONS.BINDINGS.PAD_NAMES[options.pad_bindings[action]]
    return OPTIONS.BINDINGS.label(options.bindings[action])

func _set_control_hints(pad: bool) -> void:
    gamepad_hints = pad
    interact_hint = "["+_binding_name("interact")+"]"
    if field_overlay!=null:
        field_overlay.get_node("Location").visible = show_field_hud
        field_overlay.get_node("Stance").visible = show_field_hud
        legacy_stamina.modulate.a = 1.0 if show_field_hud else 0.0
        var hints := field_overlay.get_node("Controls") as Label
        var parts: PackedStringArray = []
        if not pad:
            parts.append(_binding_name("jog")+"  Jog")
        for action in ["sprint","crouch","flashlight","watch","inspect","stow","swap","interact","pack","throw"]:
            parts.append(_binding_name(action)+"  "+OPTIONS.BINDINGS.LABELS[action])
        parts.append("Menu  Pause" if pad else "Esc  Menu")
        hints.text = "    ".join(parts)
        hints.anchor_right = 1.0
        hints.offset_right = -268 if options.hud_indicators else -24
        hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
        hints.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        hints.add_theme_color_override("font_outline_color",Color.BLACK)
        hints.add_theme_constant_override("outline_size",3)
        hints.add_theme_stylebox_override("normal",StyleBoxEmpty.new())

func _layout_field_text() -> void:
    # Work in logical canvas units. Large interface scales leave less room
    # between the reticle and the expanded condition card in the lower left.
    var half := field_screen.size.x*0.5
    var reserve_card := (show_field_hud or options.hud_condition) and field_screen.size.y<750.0
    prompt.offset_left = maxf(-350.0,390.0-half) if reserve_card else -350.0
    prompt.offset_right = minf(half-24.0,prompt.offset_left+700.0)
    prompt.offset_bottom = prompt.offset_top+maxf(42.0,prompt.get_combined_minimum_size().y)
    var beside_objective := show_field_hud or options.hud_objective
    notice_label.offset_left = maxf(-260.0,500.0-half) if beside_objective else -260.0
    notice_label.offset_right = minf(half-24.0,notice_label.offset_left+520.0)
    notice_label.offset_top = 108 if options.telemetry and beside_objective else 12
    notice_label.offset_bottom = notice_label.offset_top+36.0
    _align_progress()

func _align_progress() -> void:
    var middle := (prompt.offset_left+prompt.offset_right)*0.5
    progress.offset_left = middle-115
    progress.offset_right = middle+115
    progress.offset_top = prompt.offset_bottom+4
    progress.offset_bottom = prompt.offset_bottom+14

func _apply_interface_preferences() -> void:
    # Preserve temporary pack choices when applying unrelated preferences.
    if applied_layout!=options.inventory_layout:
        applied_layout = options.inventory_layout
        grid_preferred = applied_layout==0
    if applied_order!=options.inventory_order:
        applied_order = options.inventory_order
        inventory_sort = applied_order
    _set_control_hints(options.gamepad and gamepad_hints)
    dot.configure(options.reticle if options.reticle!=0 else 2,options.reticle_color,options.reticle_size,options.reticle_opacity)
    var text_size := int([15,18,22,26][options.caption_size])
    var card := INVENTORY.surface(Color(0,0,0,0.9 if options.caption_backdrop else 0.0),10,4)
    # An outline keeps the interaction readable over both sky and dark rooms.
    # Reserve the configurable caption backdrop for critical alerts.
    for label: Label in [warning_label,prompt,notice_label]:
        label.add_theme_font_size_override("font_size",text_size)
        label.add_theme_stylebox_override("normal",card if label==warning_label else StyleBoxEmpty.new())
        label.add_theme_color_override("font_outline_color",Color.BLACK)
        label.add_theme_constant_override("outline_size",2 if label==warning_label else 4)
    _layout_field_text()

func _refresh_diagnostics() -> void:
    if diagnostic_label==null:
        return
    if is_instance_valid(dread_review):
        diagnostic_label.visible = open_view.is_empty()
        diagnostic_label.offset_left = -490
        diagnostic_label.offset_bottom = 190
        diagnostic_label.text = str(dread_review.call("refresh",threat,open_view.is_empty()))
        return
    diagnostic_label.visible = options.telemetry and open_view.is_empty()
    if diagnostic_label.visible:
        diagnostic_label.text = "FPS %d" % Engine.get_frames_per_second()
        if not options.fps_only:
            diagnostic_label.text += "  /  %d draws\nStatic memory %.0f MiB" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0]
            diagnostic_label.text += "\n"+OPTIONS.resolution_text(get_window())

func _throw_distraction() -> void:
    if ledger.phase!=STATE.Phase.ACTIVE or not open_view.is_empty() or distraction_wait>0.0:
        return
    if distractions<=0:
        _notify("No stone distractions remaining.")
        return
    var origin := camera.global_position
    var end := origin-camera.global_basis.z*12.0
    var query := PhysicsRayQueryParameters3D.create(origin,end,1,[player.get_rid(),threat.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    # A level throw reaches the ground ahead, even if the reticle is on the horizon.
    if hit.is_empty() and absf(camera.global_basis.z.y)<0.18:
        var ahead := origin-Vector3(camera.global_basis.z.x,0,camera.global_basis.z.z).normalized()*10.0
        query.from = ahead
        query.to = ahead-Vector3.UP*4.0
        hit = get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        _notify("Aim at nearby ground or a surface before throwing.")
        return
    var impact: Vector3 = hit["position"]
    if origin.distance_to(impact)<1.2:
        return
    weapons.holster_for_throw()
    distractions -= 1
    distraction_count += 1
    distraction_wait = 1.0
    _notify("Stone thrown. "+str(distractions)+" remaining.")
    var stone := STONE.new()
    add_child(stone)
    stone.setup(camera,impact,player,threat,options.reduced_motion)
    stone.landed.connect(_stone_landed,CONNECT_ONE_SHOT)
    stones.append(stone)

func _stone_landed(impact: Vector3) -> void:
    cues.play_at("stone",impact,-9.0)
    if threat_enabled:
        _emit_threat_noise(impact,20.0,"distraction","stone_impact")

func _notify(words: String) -> void:
    notice_label.text = words
    notice_seconds = 4.5 if options.extended_feedback else 2.5

func _bearing_to(target: Node3D) -> String:
    if not is_instance_valid(target):
        return ""
    var delta := target.global_position-player.global_position
    var flat := Vector2(delta.x,delta.z)
    var compass := ["N","NE","E","SE","S","SW","W","NW"]
    var sector := posmod(roundi(atan2(flat.x,-flat.y)/(PI*0.25)),8)
    return "%d m %s (direct)" % [roundi(flat.length()),compass[sector]] if flat.length()>=3.0 else "Objective nearby"

func _objective_guidance() -> String:
    if ledger.phase!=STATE.Phase.ACTIVE:
        return ""
    var carrying: bool = ledger.objective_carried()
    var guidance := ""
    if carrying:
        guidance = "Police station   /   Records & Evidence desk   ·   "+_bearing_to(props.safehouse.storage_desk)
    else:
        # Directions use search history only. Never reveal the contents of
        # an unopened cabinet, even if the nearest house is empty.
        var nearest: Node3D
        var shortest := INF
        var known := ""
        for key in furniture:
            if ledger.searched.has(key):
                if ledger.remaining.get(key,{}).has(STATE.OBJECTIVE):
                    known = key
                continue
            var home := furnished_buildings.get(furniture[key].home) as Node3D
            if home!=null and home.global_position.distance_squared_to(player.global_position)<shortest:
                nearest = home
                shortest = home.global_position.distance_squared_to(player.global_position)
        if not known.is_empty():
            var place: String = C07.SEARCHES[known] if C07.SEARCHES.has(known) else household_stores[known].label
            var house := furnished_buildings.get(furniture[known].home) as Node3D
            guidance = "Records located   /   "+place+"   ·   "+_bearing_to(house)
        else:
            guidance = "Search homes   /   %d of %d checked   ·   Nearest home   %s" % [ledger.searched.size(),furniture.size(),_bearing_to(nearest)]
    guidance += "\n"+_optional_target_text(ledger.returned_items())
    if not carrying and STATE.CAPACITY_G-ledger.weight_g()<int(STATE.ITEMS[STATE.OBJECTIVE]["grams"]):
        guidance += "\nPACK SPACE: leave 0.90 kg for records"
    return guidance

func _facility_available() -> bool:
    return profile.usable and not profile.read_only and not bool(profile.data.get("active",false)) and ledger.phase!=STATE.Phase.ACTIVE

func _facility_component() -> Node3D:
    if props==null or props.safehouse==null or props.safehouse.station==null:
        return null
    return props.safehouse.station.get_node_or_null("FacilityServices") as Node3D

func _infrastructure_component() -> Node3D:
    if props==null or props.safehouse==null or props.safehouse.station==null:
        return null
    return props.safehouse.station.get_node_or_null("Infrastructure") as Node3D

func _repair_station(id: String) -> void:
    if open_view!="facility_maintenance" or not _facility_available():
        return
    if profile.repair_facility(id,selected_loadout,protected_items):
        ledger.last_message = "%s complete. Repair materials used." % ECONOMY.FACILITY_UPGRADES[id]["name"]
        if id=="station_task_lamp":
            ledger.last_message += " The task lamp now works whenever the station has power."
        props.safehouse.refresh(profile.data)
    else:
        ledger.last_message = profile.message
    _render_panel()

func _render_facility() -> void:
    var tier := FACILITY.recovery_tier(profile.data)
    var stash: Dictionary = profile.data.get("stash",{})
    heading.text = "Police station / "+str(FACILITY.TITLES[open_view])
    description.text = "%s | %d completed recoveries" % [FACILITY.tier_name(tier),int(profile.data.get("completed",0))]
    var available := _facility_available()
    if open_view=="facility_cooking" and not profile.craft_job.is_empty() and profile.craft_job.get("station","")=="kitchen":
        description.text = "Leave to keep cooking. Cancel to keep your ingredients."
        _row("Preparing "+str(CRAFT.recipe(str(profile.craft_job["id"]))["name"]),"Cancel",_cancel_cooking)
        return
    if open_view=="facility_cooking":
        _render_cooking()
        return
    _row("Next installation: "+("After 1 successful recovery" if tier==0 else ("After 3 successful recoveries" if tier==1 else "All current facility installations complete")))
    match open_view:
        "facility_prepare":
            _row("Operation 01: Service records","Briefing",_show_briefing,available)
            _row("Treatment and field dressings","First aid",_open.bind("facility_medical"),available)
            _row("Selected loadout: "+_kg(profile.mass(selected_loadout))+" / 7.10 kg")
            _row("Top up owned provisions without removing other selected items. Stock stays in the stash until deployment.")
            var desired := {"food_tin":1,"water":1,"bandage":1}
            _row("Light kit: one of each","Top up",_facility_top_up.bind(desired),available and FACILITY.top_up(stash,selected_loadout,desired)!=selected_loadout)
            var extended := {"food_tin":2,"water":2,"bandage":2}
            _row("Extended top-up: two of each" if tier>=2 else "Extended top-up unlocks after three recoveries","Top up",_facility_top_up.bind(extended),available and tier>=2 and FACILITY.top_up(stash,selected_loadout,extended)!=selected_loadout)
            for id in ECONOMY.UPGRADES:
                var item: Dictionary = ECONOMY.UPGRADES[id]
                var owned := bool(profile.data.get("upgrades",{}).get(id,false))
                _row(str(item["name"])+(" / installed" if owned else " / %d credits" % int(item["cost"])),"Install",_facility_install.bind(str(id)),available and not owned and int(profile.data["credits"])>=int(item["cost"]))
        "facility_medical":
            _row("Current health: %d / 100" % ceili(condition.health))
            _row("Between-run treatment restores health only. It cannot heal during a run or create items.","Treat",_facility_recover.bind("health"),available and condition.health<100.0)
            _row("Dressings in stash: %d / staged: %d" % [int(stash.get("bandage",0)),int(selected_loadout.get("bandage",0))])
            var medical := {"bandage":1 if tier<1 else 3}
            _row("Stage owned dressings","Stage",_facility_top_up.bind(medical),available and FACILITY.top_up(stash,selected_loadout,medical)!=selected_loadout)
            _render_medical_preparation()
            _row("Equipment preparation","Back",_open.bind("facility_prepare"))
        "facility_maintenance":
            _render_equipment_service()
            _render_water_collection()
            var facility := _facility_component()
            var repaired := facility!=null and (bool(facility.get("repaired")) or bool(facility.get("permanently_repaired")))
            _row("Inspect service task lamp / "+("Serviced" if repaired else "Inspection due"))
            _row("Restore the local maintenance lamp. Available after the first recovery; repair lasts for this session.","Service",_facility_service,available and tier>=1 and not repaired)
            _row("Permanent infrastructure repairs use unselected, unlocked recovered components. No credit charge.")
            for id in ECONOMY.FACILITY_UPGRADES:
                var spec: Dictionary = ECONOMY.FACILITY_UPGRADES[id]
                var owned := bool(profile.data["upgrades"].get(id,false))
                var parts := PackedStringArray()
                for part in spec["parts"]:
                    var free := maxi(0,int(stash.get(part,0))-int(selected_loadout.get(part,0))) if not protected_items.has(part) else 0
                    parts.append("%s %d/%d" % [STATE.ITEMS[part]["name"],free,int(spec["parts"][part])])
                var reason := ECONOMY.facility_repair_error(profile.data,id,selected_loadout,protected_items)
                _row(str(spec["name"])+(" / installed" if owned else " / "+"; ".join(parts)),"Install" if not owned else "",_repair_station.bind(str(id)),available and reason.is_empty())
                if not owned and not reason.is_empty():
                    _row(reason)
            _row("Stored salvage value: %d credits (estimate only)" % ECONOMY.salvage_value(stash))
    _row("Return to room","Close",_close)

func _cooking_available() -> bool:
    if open_view!="facility_cooking" or not is_instance_valid(camera):
        return false
    if not _cooking_supply_available():
        return false
    var hotplate := _facility_component().get("targets").get("facility_cooking") as Node3D
    return is_instance_valid(hotplate) and camera.global_position.distance_to(hotplate.global_position)<=SITES.INTERACT_DISTANCE

func _cooking_supply_available() -> bool:
    if not _facility_available():
        return false
    var facility := _facility_component()
    var infrastructure := _infrastructure_component()
    if facility==null or infrastructure==null or not bool(infrastructure.get("breaker_on")) or not bool(facility.call("cooking_available")):
        return false
    var hotplate := facility.get("targets").get("facility_cooking") as Node3D
    return is_instance_valid(hotplate)

func _recipe_block_reason(reason: String) -> String:
    match reason:
        "station_unavailable": return "Station access or utility supply required."
        "profile_unavailable": return "Recovery storage is unavailable."
        "missing_tool": return "Missing available reusable equipment."
        "missing_ingredient": return "Missing available ingredients."
        "protected_stock": return "A required item or output is protected."
        "invalid_selection": return "Review reserved expedition supplies."
        "output_capacity": return "Output storage limit reached."
        _: return "Recipe unavailable."

func _recipe_requirements(id: String,stash: Dictionary) -> void:
    for requirement in CRAFT.requirements(id,STATE.ITEMS,stash,selected_loadout,protected_items):
        var item_id := str(requirement["id"])
        var line := "%s — %d/%d available" % [STATE.ITEMS[item_id]["name"],requirement["available"],requirement["needed"]]
        if bool(requirement["retained"]):
            line += " / retained"
        if bool(requirement["protected"]):
            line += " / protected"
        if int(requirement["reserved"])>0:
            line += " / %d staged" % int(requirement["reserved"])
        if int(requirement["missing"])>0:
            line += " / %d missing" % int(requirement["missing"])
        line += " (%d owned)" % int(requirement["owned"])
        _row(line,"",Callable(),true,Color(0.91,0.80,0.52) if int(requirement["missing"])>0 else Color(0.75,0.83,0.68))

func _render_kitchen_recipe(id: String,stash: Dictionary,preview: Dictionary) -> void:
    var spec := CRAFT.recipe(id)
    var ready := bool(preview["ok"])
    var output := str(spec["outputs"].keys()[0])
    var title := "%s   /   %d s" % [spec["name"],ceili(float(spec["duration_ms"])/1000.0)]
    _row(title,"Treat" if id=="boil_water_bottle" else "Cook",_start_cooking.bind(id),ready,_rarity_tint(output),output)
    var parts := PackedStringArray()
    for requirement in CRAFT.requirements(id,STATE.ITEMS,stash,selected_loadout,protected_items):
        var name_text := str(STATE.ITEMS[requirement["id"]]["name"])
        if requirement["protected"]:
            name_text += " (protected)"
        elif int(requirement["reserved"])>0:
            name_text += " (%d staged)" % int(requirement["reserved"])
        if requirement["retained"] and int(requirement["missing"])==0:
            continue
        parts.append("%s %d/%d" % [name_text,requirement["available"],requirement["needed"]])
    var detail := "   ·   ".join(parts)
    if spec["outputs"].has("empty_bottle"):
        detail += "   ·   Returns bottle"
    if not ready and not str(preview["reason"]) in ["missing_tool","missing_ingredient"]:
        detail += "   ·   "+_recipe_block_reason(str(preview["reason"]))
    _row(detail,"",Callable(),true,Color(0.76,0.83,0.72) if ready else Color(0.89,0.78,0.53))

func _stage_serving(id: String) -> void:
    if not _cooking_available() or _ray_target()!="facility_cooking" or not profile.craft_job.is_empty():
        return
    if id!="potable_water" and not STATE.MEAL_HALVES.has(id) and not id in STATE.MEAL_HALVES.values():
        return
    var candidate: Variant = STATE.edit_loadout(profile.data["stash"],selected_loadout,id,1)
    if candidate is Dictionary:
        selected_loadout = candidate
        ledger.last_message = str(STATE.ITEMS[id]["name"])+" staged for the next expedition."
    _render_panel()

func _render_pantry(stash: Dictionary) -> void:
    var parent := companion_rows if companion_scroll.visible else rows
    _pack_section_header(parent,"Kitchen stock")
    var stock_ids := {"cookware":true,"empty_bottle":true,"untreated_water":true}
    for id in CRAFT.recipe_ids():
        var spec := CRAFT.recipe(id)
        if spec["station"]=="kitchen":
            for key in spec["ingredients"]:
                stock_ids[key] = true
    for item_id in stock_ids:
        var owned := int(stash.get(item_id,0))
        if owned==0 and item_id!="cookware":
            continue
        var card := _item_card(parent,item_id)
        var label := _label("%s   ×%d" % [STATE.ITEMS[item_id]["name"],owned],15,_rarity_tint(item_id))
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        card.add_child(label)
    var help := _label("Search the houses for a pan and ingredients. Cooking keeps the pan. Fill bottles at the kitchen counter below the hotplate and boil the water here.",14)
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(help)

func _render_cooking() -> void:
    var station_ready := _cooking_available()
    heading.text = "Staff kitchen   /   Hotplate"
    _row("Rest and restore energy and hydration","Rest",_facility_recover.bind("rest"),_facility_available() and (condition.energy<100.0 or condition.hydration<100.0))
    description.text = "Cook from recovery storage. Staged and protected supplies stay reserved." if station_ready else "The hotplate needs power and access to recovery storage between expeditions."
    if not profile.craft_job.is_empty():
        _row("Preparing "+str(CRAFT.recipe(str(profile.craft_job["id"]))["name"]),"Cancel",_cancel_cooking)
        return
    var stash: Dictionary = profile.data.get("stash",{})
    var ready_ids: Array[String] = []
    var blocked_ids: Array[String] = []
    var previews: Dictionary = {}
    for id in CRAFT.recipe_ids():
        var spec := CRAFT.recipe(id)
        if spec["station"]!="kitchen":
            continue
        var preview := profile.craft_preview(id,"kitchen",station_ready,selected_loadout,protected_items)
        previews[id] = preview
        if bool(preview["ok"]):
            ready_ids.append(id)
        else:
            blocked_ids.append(id)
    _render_pantry(stash)
    var servings: Array = ["potable_water"] + STATE.MEAL_HALVES.keys() + STATE.MEAL_HALVES.values()
    var has_servings := false
    for id in servings:
        var count := int(stash.get(id,0))
        if count==0:
            continue
        if not has_servings:
            _pack_section_header(rows,"Ready to pack")
            has_servings = true
        var staged := int(selected_loadout.get(id,0))
        var space := STATE.max_loadout_quantity(stash,selected_loadout,id)>staged
        _row("%s   ×%d   /   %d staged" % [STATE.ITEMS[id]["name"],count,staged],"Stage",_stage_serving.bind(id),station_ready and space,_rarity_tint(id),id)
    _pack_section_header(rows,"Ready to prepare (%d)" % ready_ids.size())
    if ready_ids.is_empty():
        _row("No recipes ready. Each recipe shows available and required quantities.")
    for id in ready_ids:
        _render_kitchen_recipe(id,stash,previews[id])
    if not blocked_ids.is_empty():
        _row("Unavailable (%d)" % blocked_ids.size(),"",Callable(),true,Color(0.91,0.80,0.52))
        for id in blocked_ids:
            _render_kitchen_recipe(id,stash,previews[id])

func _at_service(view: String, target_id: String) -> bool:
    if open_view!=view or not _facility_available() or not is_instance_valid(camera):
        return false
    var facility := _facility_component()
    if facility==null:
        return false
    var target := facility.get("targets").get(target_id) as Node3D
    return is_instance_valid(target) and camera.global_position.distance_to(target.global_position)<=SITES.INTERACT_DISTANCE+0.5

func _water_collection_available() -> bool:
    var infrastructure := _infrastructure_component()
    return infrastructure!=null and bool(infrastructure.call("water_available")) and _at_service("facility_maintenance","facility_maintenance")

func _medical_preparation_available() -> bool:
    return _at_service("facility_medical","facility_prepare")

func _render_medical_preparation() -> void:
    _row("Medical preparation","",Callable(),true,Color(0.75,0.83,0.68))
    if not profile.craft_job.is_empty():
        if profile.craft_job["station"]=="medical":
            _row("Assembling dressing","Cancel",_cancel_cooking)
        return
    var stash: Dictionary = profile.data.get("stash",{})
    var preview := profile.craft_preview("prepare_dressing","medical",_medical_preparation_available(),selected_loadout,protected_items)
    _row("Assemble one field dressing / 8 s","Prepare",_start_cooking.bind("prepare_dressing"),bool(preview["ok"]))
    _recipe_requirements("prepare_dressing",stash)
    _row("Produces one field dressing; scissors retained. Sterile dressings can be used directly from the field pack.")
    if not bool(preview["ok"]):
        _row(_recipe_block_reason(str(preview["reason"])))

func _render_water_collection() -> void:
    _row("Kitchen counter / Collect water","",Callable(),true,Color(0.75,0.83,0.68))
    _row("Restore kitchen water and switch on the power to fill an empty bottle. Boil the water at the hotplate before drinking.")
    if not profile.craft_job.is_empty():
        if profile.craft_job["station"]=="kitchen_counter":
            _row("Filling bottle","Cancel",_cancel_cooking)
        return
    var station_ready := _water_collection_available()
    var preview := profile.craft_preview("fill_water_bottle","kitchen_counter",station_ready,selected_loadout,protected_items)
    _row("Collect one bottle / 4 s","Fill",_start_cooking.bind("fill_water_bottle"),bool(preview["ok"]))
    var stash: Dictionary = profile.data.get("stash",{})
    _recipe_requirements("fill_water_bottle",stash)
    if not bool(preview["ok"]):
        _row(_recipe_block_reason(str(preview["reason"])))
    for id in ["empty_bottle","untreated_water","potable_water"]:
        _row("%s stored: %d" % [STATE.ITEMS[id]["name"],int(stash.get(id,0))])

func _start_cooking(id: String) -> void:
    var station := str(CRAFT.recipe(id).get("station",""))
    var station_ready := false
    match station:
        "kitchen":
            station_ready = _cooking_available() and _ray_target()=="facility_cooking"
        "kitchen_counter":
            station_ready = _water_collection_available() and _ray_target()=="facility_maintenance"
        "medical":
            station_ready = _medical_preparation_available() and _ray_target()=="facility_prepare"
        _:
            return
    if profile.start_craft(id,station,station_ready,selected_loadout,protected_items):
        _set_cooking_indicator(station=="kitchen",id)
        ledger.last_message = "Cooking started. You may walk away." if station=="kitchen" else "Preparation started. Close or cancel to stop without using supplies."
    else:
        ledger.last_message = _recipe_block_reason(profile.message) if profile.message.is_valid_identifier() else profile.message
    _render_panel()

func _cancel_cooking() -> void:
    profile.cancel_craft()
    _set_cooking_indicator(false)
    ledger.last_message = "Preparation canceled; supplies unchanged."
    _render_panel()

func _set_cooking_indicator(value: bool,recipe_id: String="") -> void:
    var facility := _facility_component()
    if facility!=null:
        facility.call("set_cooking_reduced_motion",options.reduced_motion)
        facility.call("set_cooking_active",value,recipe_id)

func _tick_cooking(delta: float) -> void:
    if profile.craft_job.is_empty():
        return
    var id := str(profile.craft_job["id"])
    # Kitchen jobs continue unattended; other stations require local interaction.
    var station := str(profile.craft_job["station"])
    var available := false
    match station:
        "kitchen":
            available = _cooking_supply_available()
        "kitchen_counter":
            available = _water_collection_available() and _ray_target()=="facility_maintenance"
        "medical":
            available = _medical_preparation_available() and _ray_target()=="facility_prepare"
    var completed := profile.advance_craft(delta,station,available,selected_loadout,protected_items)
    if profile.craft_job.is_empty():
        if station=="kitchen":
            var facility := _facility_component()
            if facility!=null:
                facility.call("finish_cooking",completed)
        else:
            _set_cooking_indicator(false)
        ledger.last_message = profile.message
        if completed:
            var outputs: Dictionary = CRAFT.recipe(id)["outputs"]
            var names := PackedStringArray()
            for item in outputs:
                names.append(str(STATE.ITEMS[item]["name"]))
            ledger.last_message = "Stored   /   "+", ".join(names)
            props.safehouse.refresh(profile.data)
        if open_view.is_empty():
            _notify(ledger.last_message)
        elif open_view in ["facility_cooking","facility_medical","facility_maintenance","safehouse","stash","briefing","market","pack"]:
            _render_panel()
    else:
        if station=="kitchen":
            var facility := _facility_component()
            if facility!=null:
                facility.call("update_cooking_progress",id,float(profile.craft_job["remaining_ms"]))
        if open_view in ["facility_cooking","facility_medical","facility_maintenance"]:
            footer.text = ("Cooking / %d seconds remaining — you may walk away." if station=="kitchen" else "Preparation / %d seconds remaining — close or cancel to stop.") % ceili(float(profile.craft_job["remaining_ms"])/1000.0)

func _facility_top_up(desired: Dictionary) -> void:
    if not _facility_available() or not open_view in ["facility_prepare","facility_medical"]:
        return
    # The UI and handler independently enforce the allowed kit and tier.
    var tier := FACILITY.recovery_tier(profile.data)
    var light := {"food_tin":1,"water":1,"bandage":1}
    var extended := {"food_tin":2,"water":2,"bandage":2}
    if open_view=="facility_prepare" and desired!=light and (tier<2 or desired!=extended):
        return
    if open_view=="facility_medical" and desired!={"bandage":1 if tier<1 else 3}:
        return
    selected_loadout = FACILITY.top_up(profile.data["stash"],selected_loadout,desired)
    ledger.last_message = "Prepared from owned stock. No supplies withdrawn."
    _render_panel()

func _facility_install(id: String) -> void:
    if open_view!="facility_prepare" or not _facility_available() or not ECONOMY.UPGRADES.has(id):
        return
    if profile.market("upgrade",id):
        ledger.last_message = "%s fitted. %s" % [ECONOMY.UPGRADES[id]["name"],ECONOMY.UPGRADES[id]["description"]]
        props.safehouse.refresh(profile.data)
    else:
        ledger.last_message = profile.message
    _render_panel()

func _facility_recover(kind: String) -> void:
    if not _facility_available():
        return
    if open_view=="facility_medical" and kind=="health":
        condition.health = 100.0
    elif open_view=="facility_cooking" and kind=="rest":
        condition.energy = 100.0
        condition.hydration = 100.0
    else:
        return
    ledger.last_message = "Between-run recovery complete. No supplies or credits awarded."
    _render_panel()

func _facility_service() -> void:
    if open_view!="facility_maintenance" or not _facility_available() or FACILITY.recovery_tier(profile.data)<1:
        return
    var facility := _facility_component()
    if facility!=null and bool(facility.call("service_lamp")):
        ledger.last_message = "Local maintenance lamp serviced."
    _render_panel()

func _show_safehouse() -> void:
    if ledger.phase!=STATE.Phase.ACTIVE and open_view in ["briefing","safehouse","market","upgrades","stash"]:
        open_view = "safehouse"
        _render_panel()

var exchange_side := "buy"

func _switch_exchange() -> void:
    exchange_side = "sell" if exchange_side=="buy" else "buy"
    inspected_item = ""
    _render_panel()

func _render_exchange() -> void:
    var buying := exchange_side=="buy"
    var credits := int(profile.data["credits"])
    var stock: Dictionary = profile.data["stash"]
    heading.text = "Recovery exchange / "+("Requisitions" if buying else "Salvage sales")
    description.text = "%d credits available. %s" % [credits,"Purchases are delivered to storage." if buying else "Reserved supplies and locked items stay in storage."]
    _row("Exchange counter","Sell salvage" if buying else "Buy supplies",_switch_exchange)
    var offers := _visible_inventory(_inventory_view_items())
    if offers.is_empty():
        _row("No matching provisions." if buying else "No matching salvage in storage.")
    for id in offers:
        var count := int(stock.get(id,0))
        var price := int(ECONOMY.BUY[id] if buying else ECONOMY.SELL[id])
        var limit := mini(PROFILE_STORE.MAX_COUNT-count,floori(float(credits)/price)) if buying else mini(count-int(selected_loadout.get(id,0)),floori(float(ECONOMY.MAX_CREDITS-credits)/price))
        var reason := ""
        if not profile.usable:
            reason = "Storage unavailable"
        elif not buying and protected_items.has(id):
            reason = "Locked against sale"
        elif limit<1:
            reason = ("Storage full" if count>=PROFILE_STORE.MAX_COUNT else "Insufficient credits") if buying else ("Reserved for deployment" if count<=int(selected_loadout.get(id,0)) else "Credit limit reached")
        var summary := "%s  /  %d CR each  /  %d stored" % [STATE.ITEMS[id]["name"],price,count]
        if not reason.is_empty():
            summary += "  /  "+reason
        _row(summary,"",Callable(),true,_rarity_tint(id),id)
        _item_details(id,count)
        if inspected_item==id and reason.is_empty():
            _exchange_order(id,price,limit)
        if not buying:
            _protection_row(id)
    _row("Return to safehouse","Back",_show_safehouse)

func _exchange_order(id: String,price: int,limit: int) -> void:
    var line := HFlowContainer.new()
    rows.add_child(line)
    var quantity := SpinBox.new()
    quantity.update_on_text_changed = true
    quantity.min_value = 1
    quantity.max_value = limit
    quantity.value = 1
    quantity.tooltip_text = "Number of units to trade"
    line.add_child(quantity)
    var maximum := Button.new()
    maximum.text = "Max"
    maximum.pressed.connect(func(): quantity.value = limit)
    line.add_child(maximum)
    var confirm := Button.new()
    line.add_child(confirm)
    var side := exchange_side
    var preview := func(value: float):
        var total := price*int(value)
        var balance := int(profile.data["credits"])+(-total if side=="buy" else total)
        confirm.text = "Confirm %s / %d CR" % [side,total]
        confirm.tooltip_text = "%d units  /  balance after trade %d CR" % [int(value),balance]
    quantity.value_changed.connect(preview)
    preview.call(quantity.value)
    confirm.pressed.connect(func():
        if line.is_inside_tree() and not line.is_queued_for_deletion() and exchange_side==side:
            _market(side,id,int(quantity.value))
    )

func _show_market() -> void:
    if open_view=="safehouse" and ledger.phase!=STATE.Phase.ACTIVE:
        open_view = "market"
        _render_panel()

func _show_upgrades() -> void:
    if open_view=="safehouse" and ledger.phase!=STATE.Phase.ACTIVE:
        open_view = "upgrades"
        _render_panel()

func _market(action: String,id: String,quantity: int=1) -> void:
    if ledger.phase==STATE.Phase.ACTIVE or (action=="upgrade" and open_view!="upgrades") or (action in ["buy","sell"] and open_view!="market"):
        return
    if action=="sell" and protected_items.has(id):
        _interface_sound("denied")
        ledger.last_message = "Unlock this item before selling."
    elif action=="sell" and quantity>int(profile.data["stash"].get(id,0))-int(selected_loadout.get(id,0)):
        _interface_sound("denied")
        ledger.last_message = "Selected loadout supplies are protected from sale."
    elif profile.market(action,id,quantity):
        _interface_sound("settled")
        ledger.last_message = "Safehouse transaction saved."
        props.safehouse.refresh(profile.data)
    else:
        _interface_sound("denied")
        ledger.last_message = profile.message
    _render_panel()
