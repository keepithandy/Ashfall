extends Node3D
## Inspect the game's live presentation rig in place. The orbit camera is
## independent of the eye transform used by the pose and foot contact solvers.

const Style = preload("res://dev/shared/lab_style.gd")
const LabHud = preload("res://dev/shared/lab_hud.gd")
const OrbitCamera = preload("res://dev/shared/orbit_camera.gd")
const StudioStage = preload("res://dev/shared/studio_stage.gd")
const Presentation = preload("res://scripts/player/player_presentation.gd")
const Movement = preload("res://scripts/levels/exploration_player.gd")

enum Pose { IDLE, WALK, SPRINT, CROUCH, SNEAK, REST }
enum Focus { BODY, SHOULDER, ELBOW, HAND, BOOT }
const POSES := ["Standing", "Walking", "Sprinting", "Crouching", "Crouch walk", "Bind pose"]
const VIEWS := ["Full body", "Shoulder", "Elbow", "Hand", "Boot"]
const SPANS := [2.42, 0.96, 0.68, 0.26, 0.53]
const YAW := [154.0, 138.0, 112.0, 128.0, 119.0]
const RATES := [1.0, 0.5, 0.25]
const CONTROLS := "Drag   Orbit      Right drag   Pan      Wheel   Zoom      F   Reframe      1–5   Focus      X   Switch side\nP   Next pose      Space   Play / pause      .   Step      K   Skeleton      L   Light      G   Grid"

@onready var stage: StudioStage = $StudioStage
@onready var camera: OrbitCamera = $Orbit
@onready var model: Presentation = $CharacterModel
@onready var eye: Camera3D = $EyeReference
@onready var lines: Node2D = $SkeletonLines
@onready var column: VBoxContainer = $Tools/Panel/Column

@onready var hud := LabHud.new()
var pose := Pose.IDLE
var focus := Focus.BODY
var left := false
var playing := true
var rate := 0
var show_skeleton := false
var _reseed := true
var _steps := 0
var _readout_time := 0.0

@onready var _poses := OptionButton.new()
var _play: Button
var _step_button: Button
var _rate_button: Button
var _light: Button
var _grid: Button
var _bones: Button
var _views: Array[Button] = []
var _sides: Array[Button] = []

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    model.detach_equipment()
    model.set_unified_arms(true)
    # The first-person rig disables its own shadows. Enable only this instance.
    for mesh in model.rig.find_children("*", "MeshInstance3D", true, false):
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    lines.draw.connect(_draw_skeleton)
    add_child(hud)
    hud.setup("Character model", CONTROLS)
    hud.ui_toggled.connect(_show_tools)
    _build_panel()
    _show_tools(true)
    _frame()

func _build_panel() -> void:
    $Tools/Panel.add_theme_stylebox_override("panel", Style.surface(Style.PANEL, Style.LINE, 14, 12))
    column.add_child(Style.label("POSE", 14, Style.GOLD))
    column.add_child(_poses)
    _poses.focus_mode = Control.FOCUS_NONE
    _poses.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    _poses.add_theme_stylebox_override("normal", Style.surface(Style.INK, Style.LINE, 12, 4))
    for label in POSES:
        _poses.add_item(label)
    _poses.item_selected.connect(_select_pose)
    _poses.get_popup().window_input.connect(hud._input)
    var transport := HBoxContainer.new()
    column.add_child(transport)
    _play = _button(transport, "Pause", _toggle_play)
    _step_button = _button(transport, "Step", _step)
    _rate_button = _button(transport, "1×", _cycle_rate)
    column.add_child(HSeparator.new())
    column.add_child(Style.label("INSPECT", 14, Style.GOLD))
    for i in VIEWS.size():
        _views.append(_button(column, VIEWS[i], _focus.bind(i), true))
    var sides := HBoxContainer.new()
    column.add_child(sides)
    _sides.append(_button(sides, "Left", _side.bind(true), true))
    _sides.append(_button(sides, "Right", _side.bind(false), true))
    var angles := HBoxContainer.new()
    column.add_child(angles)
    _button(angles, "Front", camera.axis_view.bind(180.0))
    _button(angles, "Side", func(): camera.axis_view(-90.0 if left else 90.0))
    _button(angles, "Back", camera.axis_view.bind(0.0))
    column.add_child(HSeparator.new())
    column.add_child(Style.label("STAGE", 14, Style.GOLD))
    _light = _button(column, "Light   " + stage.light_name, _cycle_light)
    _bones = _button(column, "Skeleton", _toggle_skeleton, true)
    _grid = _button(column, "Grid", _toggle_grid, true)
    _grid.button_pressed = stage.grid_visible

func _button(parent: Control, title: String, action: Callable, toggle := false) -> Button:
    var button := Style.button(title, action)
    button.toggle_mode = toggle
    button.focus_mode = Control.FOCUS_NONE
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(button)
    return button

func _show_tools(shown: bool) -> void:
    $Tools.visible = shown
    if not shown:
        _poses.get_popup().hide()
    lines.visible = shown and show_skeleton
    camera.right_inset = -$Tools/Panel.offset_left if shown else 0.0

func _select_pose(index: int) -> void:
    pose = index as Pose
    _poses.select(index)
    _reseed = true
    _steps = 0
    _readout_time = 0.0
    for button in [_play, _step_button, _rate_button]:
        button.disabled = pose == Pose.REST

func _toggle_play() -> void:
    if pose != Pose.REST:
        playing = not playing
        _play.text = "Pause" if playing else "Play"

func _step() -> void:
    if pose != Pose.REST:
        if playing:
            _toggle_play()
        _steps += 1

func _cycle_rate() -> void:
    if pose != Pose.REST:
        rate = (rate + 1) % RATES.size()
        _rate_button.text = ("1" if rate == 0 else str(RATES[rate])) + "×"

func _focus(index: int) -> void:
    focus = index as Focus
    _frame()

func _side(use_left: bool) -> void:
    left = use_left
    _frame()

func _cycle_light() -> void:
    stage.cycle_lighting()
    _light.text = "Light   " + stage.light_name

func _toggle_grid() -> void:
    stage.toggle_grid()
    _grid.button_pressed = stage.grid_visible

func _toggle_skeleton() -> void:
    show_skeleton = not show_skeleton
    _bones.button_pressed = show_skeleton
    lines.visible = show_skeleton and $Tools.visible

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
    match key:
        KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _focus(key - KEY_1)
        KEY_X: _side(not left)
        KEY_F: _frame()
        KEY_P: _select_pose((pose + 1) % POSES.size())
        KEY_SPACE: _toggle_play()
        KEY_PERIOD: _step()
        KEY_K: _toggle_skeleton()
        KEY_L: _cycle_light()
        KEY_G: _toggle_grid()
        _: return
    get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    if _reseed:
        # Settle the stance and grip blends to a repeatable sample, even on pause.
        model.reset_pose()
        model.rig.reset_bone_poses()
        if pose != Pose.REST:
            _sample(0.8)
        _reseed = false
    elif pose != Pose.REST and (playing or _steps > 0):
        _sample(delta * RATES[rate] if playing else 1.0 / 60.0)
        _steps = maxi(0, _steps - 1)
    camera.follow(_pivot())
    _readout_time -= delta
    if _readout_time <= 0.0:
        _readout_time = 0.1
        _readout()
    if lines.visible:
        lines.queue_redraw()

func _sample(delta: float) -> void:
    var crouched := pose == Pose.CROUCH or pose == Pose.SNEAK
    var speed := 0.0
    match pose:
        Pose.WALK: speed = Movement.WALK_SPEED
        Pose.SPRINT: speed = Movement.SPRINT_SPEED
        Pose.SNEAK: speed = Movement.CROUCH_SPEED
    eye.position.y = Movement.CROUCH_EYE if crouched else Movement.STAND_EYE
    model.update_pose(delta, eye, $EyeReference/Beam, Vector3.FORWARD * speed, true, crouched, false, pose == Pose.SPRINT)

func _joint(name_prefix: String) -> Vector3:
    var bone := model.rig.find_bone(name_prefix + ("_l" if left else "_r"))
    return model.rig.to_global(model.rig.get_bone_global_pose(bone).origin)

func _pivot() -> Vector3:
    match focus:
        Focus.SHOULDER: return _joint("upper_arm")
        Focus.ELBOW: return _joint("forearm")
        Focus.HAND: return _joint("hand").lerp(_joint("middle_3"), 0.55)
        Focus.BOOT: return _joint("foot").lerp(_joint("toe"), 0.45)
    return Vector3(0, 0.86, 0)

func _frame() -> void:
    for i in _views.size():
        _views[i].button_pressed = i == focus
    _sides[0].button_pressed = left
    _sides[1].button_pressed = not left
    var distance: float = SPANS[focus] / (2.0 * tan(deg_to_rad(camera.fov) * 0.5))
    camera.frame(_pivot(), distance, -YAW[focus] if left else YAW[focus], 7.0)
    _readout_time = 0.0

func _readout() -> void:
    var elbow := _joint("forearm")
    var angle := rad_to_deg((elbow - _joint("upper_arm")).angle_to(_joint("hand") - elbow))
    var invalid := 0
    for i in model.rig.get_bone_count():
        if not model.rig.get_bone_global_pose(i).is_finite():
            invalid += 1
    var side := "Left" if left else "Right"
    var projection := "    ·    Orthographic" if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else ""
    var text := "%s    ·    %s%s\n" % [POSES[pose], VIEWS[focus], projection]
    var grid := "Grid   %.2f m" % stage.grid_spacing if stage.grid_visible else "Grid off"
    text += "%s elbow   %.1f°     Wrist Y   %.3f m\n" % [side, angle, _joint("hand").y]
    text += "Ankle Y   %.3f m     %s\n" % [_joint("foot").y, grid]
    text += "%d bones    ·    %d invalid transforms" % [model.rig.get_bone_count(), invalid]
    hud.set_readout(text)

func _draw_skeleton() -> void:
    # Screen-space lines remain legible through the surface during close inspection.
    var rig := model.rig
    for i in rig.get_bone_count():
        var parent := rig.get_bone_parent(i)
        if parent < 0:
            continue
        var a := rig.to_global(rig.get_bone_global_pose(parent).origin)
        var b := rig.to_global(rig.get_bone_global_pose(i).origin)
        if camera.is_position_behind(a) or camera.is_position_behind(b):
            continue
        var chosen := rig.get_bone_name(i).ends_with("_l" if left else "_r")
        var ink := Style.GOLD if chosen else Color("8bc6d5")
        var point := camera.unproject_position(b)
        if rig.get_bone_parent(parent) != -1:
            lines.draw_line(camera.unproject_position(a), point, ink, 1.8, true)
        lines.draw_circle(point, 3.0, Style.INK, true, -1.0, true)
        lines.draw_circle(point, 1.9, ink, true, -1.0, true)
