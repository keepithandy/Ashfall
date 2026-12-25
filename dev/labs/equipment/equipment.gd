extends Node3D
## The controller still owns stance, movement, camera and flashlight input.
## This adapter only drives the visible equipment and reports its clearance.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Player = preload("res://scripts/levels/exploration_player.gd")
const Model = preload("res://scripts/player/player_presentation.gd")
const CONTROLS := "G   Switch item     H   Swap hands     J   Stow     V   Hold to inspect     I   Lock inspection     T   Watch     F   Beam     L   Light\n1–3   Start / Wall / Edge     WASD   Move     C   Crouch     B   Body     U   Arms     K   Diagnostics     Esc   Cursor"
const LIGHTS := ["Studio", "Dusk", "Blackout"]

@onready var player: Player = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var beam: SpotLight3D = $Player/Head/Flashlight
@onready var presentation: Model = $Player/CharacterModel

@onready var hud := LabHud.new()
var lighting_mode := 0
var diagnostics := false
var inspect_locked := false
var _refresh := 0.0
var _clock_minutes := 1427.0
var _start: Vector3

func _ready() -> void:
    _start = player.position
    camera.near = 0.06
    camera.cull_mask &= ~4
    add_child(hud)
    hud.setup("First-person equipment", CONTROLS)
    player.arrival_reset.connect(presentation.reset_pose)
    presentation.reset_pose()
    _readout()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.physical_keycode if event.physical_keycode else event.keycode:
        KEY_1: player.set_arrival(_start, 0.0)
        KEY_2: player.set_arrival(Vector3(0, 0.04, 0.38), 0.0)
        KEY_3: player.set_arrival(Vector3(-1.88, 0.04, 0.38), 0.0)
        KEY_G: presentation.cycle_equipment()
        KEY_H: presentation.swap_equipment_hand()
        KEY_J:
            inspect_locked = false
            presentation.detach_equipment()
        KEY_I: inspect_locked = not inspect_locked
        KEY_K: diagnostics = not diagnostics
        KEY_B: presentation.set_body_visible(not presentation.body_visible)
        KEY_U: presentation.set_unified_arms(not presentation.unified_arms)
        KEY_L:
            lighting_mode = (lighting_mode + 1) % LIGHTS.size()
            $Key.light_energy = [1.25, 0.14, 0.0][lighting_mode]
            $Edge.light_energy = [0.75, 0.21, 0.0][lighting_mode]
            $WorldEnvironment.environment.ambient_light_energy = [0.54, 0.12, 0.018][lighting_mode]
        _: return
    _readout()
    get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    if player.position.y < -1.0:
        player.reset_arrival()
    _clock_minutes = fmod(_clock_minutes + delta, 1440.0)
    presentation.set_watch_minutes(floori(_clock_minutes))
    var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
    var watch := captured and Input.is_physical_key_pressed(KEY_T)
    presentation.inspect_item = inspect_locked or (captured and Input.is_physical_key_pressed(KEY_V))
    presentation.update_pose(delta, camera, beam, player.velocity, player.is_on_floor(), player.crouched, watch, player.sprinting)
    _refresh += delta
    if _refresh >= 0.1:
        _refresh = 0.0
        _readout()

func _readout() -> void:
    var gear := presentation.equipment
    var item := gear.item().capitalize()
    var hand := "Left" if gear.left_primary else "Right"
    var text := "%s   /   %s hand" % [item, hand] if gear.attached else "Hands free   /   G to equip"
    text += "\n%s light   ·   %s" % [LIGHTS[lighting_mode], "Inspection locked" if inspect_locked else "Free grip"]
    if gear.uses_left():
        text += "\nSwap hands to view the watch"
    if diagnostics:
        text += "\n%s   ·   %s" % ["Body on" if presentation.body_visible else "Body off", "Rig arms" if presentation.unified_arms else "View arms"]
        text += "\n" + presentation.diagnostic_summary().replace(" | Clearance", "\nClearance")
    hud.set_readout(text)
