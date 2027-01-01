extends RefCounted
## One repeatable hearing reaction. The event never changes the carry mode.
const RUSTLE = preload("res://assets/audio/field_foley/gravel_3.ogg")
const FOOTSTEPS := [
    preload("res://assets/audio/field_foley/concrete_1.ogg"),
    preload("res://assets/audio/field_foley/concrete_2.ogg"),
    preload("res://assets/audio/field_foley/concrete_3.ogg"),
    preload("res://assets/audio/field_foley/concrete_4.ogg")
]
var audible := false
var _soles: Array[AudioStreamPlayer3D] = []
var _index := 0
var _grounded := [true,true]
var active := false
var gaze := 0.0
var label := ""
var player: AudioStreamPlayer3D
var _side := -1.0
var _origin := 0.0
var _age := 0.0
var _stopped := -1.0
var _sound_pending := false

func bind(lab: Node3D) -> void:
    player = AudioStreamPlayer3D.new()
    player.name = "OffscreenFootstep"
    player.stream = RUSTLE
    player.unit_size = 5.0
    player.volume_db = -4.0
    lab.add_child(player)
    for i in 2:
        var boot := AudioStreamPlayer3D.new()
        boot.name = "LeftTread" if i==0 else "RightTread"
        boot.unit_size = 4.0
        lab.add_child(boot)
        _soles.append(boot)

# Optional contact sound follows the real landing, including a planted
# turn or a final gathering step after forward speed has reached zero.
func contacts(actor: Node3D,speed: float) -> void:
    for i in 2:
        var down: bool = actor.feet.boots[i].planted
        if audible and down and not _grounded[i]:
            var boot := _soles[i]
            boot.global_position = actor.ankles[i].global_position
            boot.stream = FOOTSTEPS[_index%FOOTSTEPS.size()]
            boot.pitch_scale = 0.93+0.013*float((_index*5)%9)
            boot.volume_db = lerpf(-18.0,-11.0,smoothstep(0.0,4.2,speed))
            boot.play()
            _index += 1
        _grounded[i] = down

func trigger(carrier: Node3D) -> void:
    if active:
        return
    active = true
    _sound_pending = true
    _side = -_side
    _origin = carrier.rotation.y
    _age = 0.0
    _stopped = -1.0
    label = "Noise left" if _side>0.0 else "Noise right"
    player.global_position = carrier.to_global(Vector3(-_side*3.4,1.15,-1.34))

func reset_route() -> void:
    reset()
    _grounded.fill(true)
    _index = 0
    for boot in _soles:
        boot.stop()

func reset() -> void:
    active = false
    _sound_pending = false
    gaze = 0.0
    label = ""
    player.stop()

func respond(dt: float,carrier: Node3D,velocity: Vector3) -> Vector3:
    if _sound_pending:
        player.play()
        _sound_pending = false
    _age += dt
    if _age<0.14:
        return velocity.normalized()
    if _stopped<0.0 and velocity.length()<0.04:
        _stopped = _age
    var local := _age-_stopped if _stopped>=0.0 else 0.0
    # Eyes and head lead. Transfer weight onto the support foot before
    # stepping round. Let the driver place both boots before moving on.
    var turn := smoothstep(0.16,1.09,local)-smoothstep(2.09,3.05,local)
    var look := smoothstep(0.14,0.5,_age)-smoothstep(1.81,2.56,local)
    var offset := _side*1.02*turn
    carrier.rotation.y = _origin+offset
    gaze = clampf(_side*1.19*look-offset,-0.91,0.91)
    if local>0.10:
        label = "Looking left" if _side>0.0 else "Looking right"
    if local>1.8:
        label = "Returning"
    if local>=3.42:
        reset()
    return Vector3.ZERO
