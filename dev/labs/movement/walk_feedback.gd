extends Node
## Only show a hand when carrying the lit flashlight. Foot contacts stay
## synchronized to the gait and never broadcast gameplay noise.
const Player = preload("res://scripts/levels/exploration_player.gd")
const Equipment = preload("res://scripts/player/player_equipment.gd")
const Grip = preload("res://scripts/player/field_grip.gd")
const Mix = preload("res://scripts/levels/player_foley_mix.gd")
const Foley = preload("res://scripts/levels/player_physical_foley.gd")
const Stride = preload("res://scripts/levels/stride_feedback.gd")
const VIEW_SCALE := Stride.VIEW_SCALE
const RAISE_SPEED := Stride.RAISE_SPEED
const STEPS := [
    preload("res://assets/audio/field_foley/concrete_1.ogg"),
    preload("res://assets/audio/field_foley/concrete_3.ogg"),
    preload("res://assets/audio/field_foley/concrete_2.ogg"),
    preload("res://assets/audio/field_foley/concrete_4.ogg")
]

var _boots: Array[AudioStreamWAV] = []
var _variation := RandomNumberGenerator.new()
var _player: Player
var _rig: Node3D
var _grip := Node3D.new()
var _cuff: Node3D
var _voices: Array[AudioStreamPlayer] = []
var _bulb: StandardMaterial3D
var _enabled := true
var _last_contact := 0
var _landing_quiet := 0.0
var _raised := 0.0

func setup(player: Player, visual_root: Node3D) -> void:
    _player = player
    _rig = visual_root
    # Keep the view models inside the capsule when facing a wall. Scaling
    # around the eye keeps the projected size and the grip alignment intact.
    _rig.scale = Vector3.ONE * VIEW_SCALE
    _build_flashlight()
    for take in STEPS:
        _boots.append(Stride.soften_boot(take))
    for label in ["LeftBoot", "RightBoot", "Cloth", "Pack", "Landing"]:
        var voice := AudioStreamPlayer.new()
        voice.name = label
        add_child(voice)
        _voices.append(voice)
    _player.landed.connect(_land)
    reset_feedback()

func _build_flashlight() -> void:
    _grip.name = "TorchHand"
    _rig.add_child(_grip)
    var glove := Grip.hand(0)
    _grip.add_child(glove)
    _cuff = Grip.sleeve()
    _grip.add_child(_cuff)
    Grip.fit("",glove,_cuff)
    var torch := Equipment.PROPS[0].instantiate() as Node3D
    torch.get_node("WorldCollision").free()
    torch.get_node("Emitter").free()
    torch.position.z = -torch.get_node("Grip").position.z
    torch.rotation.z = deg_to_rad(-34.0)
    var diode := torch.get_node("Geometry/Diode") as MeshInstance3D
    _bulb = diode.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    _bulb.emission = Color(1.0, 0.89, 0.65)
    _bulb.emission_energy_multiplier = 3.5
    diode.material_override = _bulb
    _grip.add_child(torch)
    for mesh in _grip.find_children("*", "MeshInstance3D", true, false):
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_enabled(value: bool) -> void:
    _enabled = value
    reset_feedback()

func reset_feedback() -> void:
    for voice in _voices:
        voice.stop()
    _last_contact = 0
    _landing_quiet = 0.0
    _raised = float(_player.flashlight.visible)
    _pose_flashlight()

func sample(gait_phase: float, effort: float, speed: float, delta: float) -> void:
    if not _enabled:
        return
    _landing_quiet = maxf(0.0, _landing_quiet - delta)
    var contact := floori(gait_phase)
    if contact > _last_contact and speed > 0.1 and _player.is_on_floor() and _landing_quiet == 0.0:
        _step(contact, effort)
    _last_contact = contact
    _raised = move_toward(_raised, float(_player.flashlight.visible), delta * RAISE_SPEED)
    _pose_flashlight()

func _pose_flashlight() -> void:
    _rig.visible = _enabled and _raised > 0.0
    if not _rig.visible:
        return
    var beam := _player.flashlight
    _bulb.emission_enabled = beam.visible
    var pose := Stride.carry_pose(beam.transform, _raised)
    _grip.transform = pose
    Grip.follow(_cuff,pose)

func _land(impact: float) -> void:
    if not _enabled:
        return
    # A landing replaces the nearest heel strike, even with forward input.
    _landing_quiet = 0.12
    var boot := _voices[4]
    boot.stream = _boots[(_last_contact + 1) % _boots.size()]
    boot.pitch_scale = lerpf(0.91, 0.78, smoothstep(Player.SOFT_LANDING, Player.HARD_LANDING, impact))
    boot.volume_db = Foley.landing_gain(impact, _player.crouched) + 2.0 * _player._burden()
    boot.play()
    _play_layer(_voices[2], Foley.CLOTH, _last_contact, -36.0)

func _step(contact: int, effort: float) -> void:
    var low := _player.crouched
    var fast := effort > 2.5
    var take := (contact - 1) % _boots.size()
    var foot := _voices[take % 2]
    foot.stream = _boots[take]
    foot.pitch_scale = Mix.step_pitch(low, fast, _variation.randf_range(0.98, 1.02))
    var gain := lerpf(Mix.step_db("concrete", low, false), Mix.step_db("concrete", low, true),
        smoothstep(1.0, 3.0, effort))
    foot.volume_db = gain - 5.5 + _variation.randf_range(-0.8, 0.5)
    foot.play()
    var cloth := Foley.cloth_interval(low, fast)
    var gear := Foley.gear_interval(low, fast, _player._burden())
    if contact % cloth == 0:
        _play_layer(_voices[2], Foley.CLOTH, floori(float(contact) / cloth), -40.0 if low else -36.0)
    if gear > 0 and contact % gear == 0:
        _play_layer(_voices[3], Foley.GEAR, floori(float(contact) / gear), -39.0)

func _play_layer(voice: AudioStreamPlayer, clips: Array, index: int, db: float) -> void:
    if not voice.playing:
        voice.stream = clips[index % clips.size()]
        voice.volume_db = db
        voice.play()
