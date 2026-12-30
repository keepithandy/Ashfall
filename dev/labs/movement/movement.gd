extends Node3D
## Compare the experimental gait with the field controller on the same course.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Style = preload("res://dev/shared/lab_style.gd")
const Player = preload("res://dev/labs/movement/movement_player.gd")
const Rules = preload("res://scripts/levels/crossroads_run_rules.gd")
const Course = preload("res://dev/labs/movement/course.gd")
const Trial = preload("res://dev/labs/movement/braking_trial.gd")
const Sidearm = preload("res://dev/labs/movement/sidearm.gd")
const Station = Course.Station
const CONTROLS := "WASD   Move     Shift   Sprint     C   Crouch     Space   Jump     F   Light     Tab   Next     X   Reverse     P   Pack     [  ]   ±1 kg     R   Retry     Esc   Cursor"

@onready var player: Player = $Player
@onready var course: Course = $Obstacles
@onready var hud := LabHud.new()
var sidearm := Sidearm.new()
var station := Station.BRAKING
var profile := 0
var reverse := false
var brake := Trial.new()
var _weight := 0
var _refresh := 0.0
var _previous := ""
var _buttons: Array[Button] = []
var _panel := PanelContainer.new()
var _mode: Label
var _test: Label
var _status: Label
var _hint: Label

func _ready() -> void:
    # Sample after the player's slide and the pistol so speed and ammo agree.
    process_physics_priority = player.process_physics_priority + 2
    $StudioStage.configure(10.0)
    $StudioStage.key.light_energy = 0.62
    $StudioStage.key.directional_shadow_max_distance = 34.0
    $StudioStage.floor_material.set_shader_parameter("charcoal", Color("343e41"))
    $StudioStage.floor_mesh.scale = Vector3.ONE * 6.0
    $StudioStage.floor_material.set_shader_parameter("cell_width", 1.0 / 6.0)
    $StudioStage.floor_material.set_shader_parameter("turntable", false)
    add_child(hud)
    hud.setup("Movement", CONTROLS)
    _build_controls()
    add_child(sidearm)
    sidearm.setup(player, course.pistol, hud, CONTROLS)
    sidearm.carried.connect(_place_panel)
    player.arrival_reset.connect(_retry)
    _go_to_start()

func _build_controls() -> void:
    var row := HBoxContainer.new()
    hud.add_child(row)
    row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    row.grow_horizontal = Control.GROW_DIRECTION_BOTH
    row.offset_top = 10
    row.add_theme_constant_override("separation", 4)
    for i in Course.TITLES.size():
        var button := Style.button("%d    %s" % [i + 1, Course.TITLES[i]], _select.bind(i))
        button.focus_mode = Control.FOCUS_NONE
        button.toggle_mode = true
        row.add_child(button)
        _buttons.append(button)

    hud.add_child(_panel)
    _place_panel(false)
    _panel.custom_minimum_size.x = 332
    _panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _panel.add_theme_stylebox_override("panel", Style.surface(Color("101516eb"), Style.LINE, 18, 12))
    var lines := VBoxContainer.new()
    _panel.add_child(lines)
    lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _mode = Style.label("", 17)
    _test = Style.label("", 17, Style.GOLD)
    _status = Style.label("", 24)
    _hint = Style.label("", 17, Style.SUBTLE)
    for line in [_mode, _test, _status, _hint]:
        lines.add_child(line)

func _place_panel(armed: bool) -> void:
    # Keep the trial numbers clear of the right wrist during a run.
    _panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if armed else Control.PRESET_BOTTOM_RIGHT)
    _panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _panel.grow_vertical = Control.GROW_DIRECTION_END if armed else Control.GROW_DIRECTION_BEGIN
    _panel.offset_right = -20
    if armed:
        _panel.offset_top = 66
    else:
        _panel.offset_bottom = -56
    _refresh = 0.0

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():
        return
    var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
    match key:
        KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _select(key - KEY_1)
        KEY_TAB: _select(station)
        KEY_V: set_natural(not player.natural)
        KEY_R: player.reset_arrival()
        KEY_J:
            if player.natural:
                player.jog_requested = not player.jog_requested
                _refresh = 0.0
        KEY_X:
            if station != Station.BRAKING:
                reverse = not reverse
                _go_to_start()
        KEY_P:
            var half_pack := Rules.PACK_GRAMS / 2
            var next := half_pack if _weight < half_pack else Rules.PACK_GRAMS
            set_pack_weight(0 if _weight >= Rules.PACK_GRAMS else next)
            player.reset_arrival()
        KEY_BRACKETLEFT: set_pack_weight(_weight - 1000)
        KEY_BRACKETRIGHT: set_pack_weight(_weight + 1000)
        _: return
    get_viewport().set_input_as_handled()

# Apply the same gram-based rules as the field inventory, without a harness.
# Let a live load change ease through the usual acceleration and braking.
func set_pack_weight(grams: int) -> void:
    var load_g := clampi(grams, 0, Rules.PACK_GRAMS)
    if load_g == _weight:
        return
    if brake.phase == Trial.Phase.COAST:
        brake.cancel("Pack changed while braking")
    _weight = load_g
    player.mobility_scale = Rules.mobility(_weight)
    player.sprint_cost_scale = Rules.stamina_cost(_weight)
    _refresh = 0.0

func set_natural(enabled: bool) -> void:
    player.natural = enabled
    player.jog_requested = false
    player.reset_arrival()

func _select(next: int) -> void:
    if next == station:
        profile = (profile + 1) % Course.PROFILES[station].size()
    else:
        station = next
        profile = 0
        reverse = false
    _go_to_start()

func _go_to_start() -> void:
    for i in _buttons.size():
        _buttons[i].set_pressed_no_signal(i == station)
    player.set_arrival(Course.start(station, profile, reverse), PI if reverse else 0.0)

func _retry() -> void:
    brake = Trial.new()
    player.pitch = deg_to_rad(-25.0 if reverse else -8.0)
    course.board.text = "—"
    player.head.rotation.x = player.pitch
    _test.text = "%s    /    %s    ·    %d of %d" % [Course.TITLES[station].to_upper(),
        Course.dimensions(station, profile), profile + 1, Course.PROFILES[station].size()]
    _refresh = 0.0
    _readout(0.0)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        brake.cancel("Window lost focus")

func _physics_process(delta: float) -> void:
    if player.position.y < -1.0:
        player.reset_arrival()
        return
    if station == Station.BRAKING:
        var was := brake.phase
        brake.sample(player, delta)
        if brake.phase != was:
            _refresh = 0.0
            if brake.phase == Trial.Phase.STOPPED:
                _previous = "Last    %s %s   ·   %s kg   ·   %.1f cm" % [
                    "Natural" if player.natural else "Classic", brake.gait, str(_weight / 1000.0), brake.result.distance * 100.0]
    _refresh -= delta
    if _refresh <= 0:
        # At sprint speed even a 50 ms delay hides nearly 30 cm of travel.
        var timing := station == Station.BRAKING and brake.phase == Trial.Phase.APPROACH
        _refresh = 0.0 if timing or player.pistol_equipped else 0.05
        var velocity := player.get_real_velocity()
        _readout(Vector2(velocity.x, velocity.z).length())

func _readout(speed: float) -> void:
    var distance := player.position - player.spawn_position
    var stance := player.gait_name()
    if player.natural:
        _mode.text = "NATURAL     ·     J   %s     V   Classic" % ("Walk" if player.jog_requested else "Jog")
    else:
        _mode.text = "CLASSIC     ·     V   Natural"
    var contact := "Grounded" if player.is_on_floor() else "In air"
    var readout := "Pack   %s / %d kg     Walk target   %.2f m/s\nSpeed   %.2f m/s     %s   ·   %s\nFrom start   %.2f m     Stamina   %.0f%%" % [
        str(_weight / 1000.0), Rules.PACK_GRAMS / 1000, player.walk_target(), speed, stance, contact,
        Vector2(distance.x, distance.z).length(), player.stamina]
    if player.pistol_equipped:
        readout += "\n" + sidearm.readout()
    hud.set_readout(readout)
    if station == Station.BRAKING:
        _braking_readout()
        return
    var direction := "Reverse" if reverse else "Forward"
    _status.text = "%s    /    Height  %.2f m" % [direction, maxf(0, player.position.y)]
    match station:
        Station.SLOPES:
            var floor_angle := rad_to_deg(player.get_floor_angle()) if player.is_on_floor() else 0.0
            _hint.text = "Floor angle   %.1f°     ·     X   Switch ends" % floor_angle
            if Course.SLOPES[profile] == 53:
                _hint.text = "Too steep to walk up. Try the 52° lane."
        Station.STAIRS:
            _hint.text = "Five steps   ·   Rise × tread   ·   X   Switch ends"
        Station.CURBS:
            _hint.text = "Walk up the curb without jumping."
            if not player.natural and Course.CURBS[profile] == 35:
                _hint.text = "Classic needs a jump here. V   Try Natural"
        Station.CLEARANCE:
            match profile:
                0: _hint.text = "C   Crouch to enter. Stand after you exit."
                1: _hint.text = "C   Crouch first. Standing up is blocked."
                2: _hint.text = "C   Crouch first. Press C to stand inside."

func _braking_readout() -> void:
    var retry := "Backspace" if player.pistol_equipped else "R"
    match brake.phase:
        Trial.Phase.READY, Trial.Phase.APPROACH:
            var side := "to the line" if player.position.z >= 0 else "past the line"
            course.board.text = "%.2f m" % player.position.z
            _status.text = "%.2f m %s" % [absf(player.position.z), side]
            _hint.text = "Release movement to stop on the gold line."
            if not _previous.is_empty():
                _hint.text += "\n" + _previous
        Trial.Phase.COAST:
            course.board.text = "COAST"
            _status.text = "Braking    /    %.2f m/s" % brake.release_speed
            _hint.text = "Keep movement released until you stop."
        Trial.Phase.STOPPED:
            var stop := brake.result
            var miss := "past" if stop.error > 0.0 else "short"
            var offset := "On target"
            if absf(stop.error) >= 1.0:
                offset = "%.2f m %s" % [absf(stop.error), miss]
            elif absf(stop.error) >= 0.0005:
                offset = "%.1f cm %s" % [absf(stop.error) * 100.0, miss]
            course.board.text = offset.to_upper()
            _status.text = "%.1f cm coast    /    %s" % [stop.distance * 100.0, offset]
            _hint.text = "%s   %.2f m/s   ·   %.3f s   ·   %d ticks\n%s   Retry     P   Change pack" % [
                stop.gait, stop.speed, stop.time, stop.ticks, retry]
        Trial.Phase.INVALID:
            course.board.text = "RETRY"
            _status.text = brake.reason
            _hint.text = retry + "   Retry in one approach."
