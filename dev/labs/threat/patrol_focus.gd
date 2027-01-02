extends RefCounted
## One repeatable hearing reaction. The event never changes the carry mode.
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const CLOTH = preload("res://assets/audio/field_foley/cloth_2.ogg")
const POCKET = preload("res://assets/audio/field_foley/cloth_3.ogg")
const BUCKLE = preload("res://assets/audio/field_foley/gear_1.ogg")
const CLICK = preload("res://assets/audio/field_foley/switch_01.ogg")
const RUSTLE = preload("res://assets/audio/field_foley/gravel_3.ogg")
const FOOTSTEPS := [
    preload("res://assets/audio/field_foley/concrete_1.ogg"),
    preload("res://assets/audio/field_foley/concrete_2.ogg"),
    preload("res://assets/audio/field_foley/concrete_3.ogg"),
    preload("res://assets/audio/field_foley/concrete_4.ogg")
]
var audible := false
var _soles: Array[AudioStreamPlayer3D] = []
var fabric: AudioStreamPlayer3D
var rustles := 0
var _gesture := -1
var _previous := 0.0
var _index := 0
var _grounded := [true,true]
var active := false
var target := Vector3.INF
var label := ""
var player: AudioStreamPlayer3D
var _side := -1.0
var _origin := 0.0
var _age := 0.0
var _stopped := -1.0
var _sound_pending := false

func bind(lab: Node3D) -> void:
    fabric = AudioStreamPlayer3D.new()
    fabric.name = "EquipmentFoley"
    fabric.unit_size = 3.0
    lab.add_child(fabric)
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
func contacts(actor: Node3D,speed: float,stamp := false) -> void:
    for i in 2:
        var down: bool = actor.feet.boots[i].planted
        if audible and down and not _grounded[i]:
            var boot := _soles[i]
            boot.global_position = actor.ankles[i].global_position
            boot.stream = FOOTSTEPS[_index%FOOTSTEPS.size()]
            boot.pitch_scale = 0.93+0.013*float((_index*5)%9)
            boot.volume_db = lerpf(-18.0,-11.0,smoothstep(0.0,4.2,speed))
            if stamp and i==1:
                boot.pitch_scale = .87
                boot.volume_db = -9.0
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
    _gesture = -1
    _previous = 0.0
    rustles = 0
    fabric.stop()
    _index = 0
    for boot in _soles:
        boot.stop()

func reset() -> void:
    active = false
    _sound_pending = false
    target = Vector3.INF
    label = ""
    player.stop()

func respond(dt: float,carrier: Node3D,velocity: Vector3) -> Vector3:
    if _sound_pending:
        player.play()
        _sound_pending = false
    _age += dt
    if _age>=.115:
        target = player.global_position
    if _age<0.14:
        return velocity.normalized()
    if _stopped<0.0 and velocity.length()<0.04:
        _stopped = _age
    var local := _age-_stopped if _stopped>=0.0 else 0.0
    # Eyes and head lead. Transfer weight onto the support foot before
    # stepping round. Let the driver place both boots before moving on.
    var turn := smoothstep(0.16,1.09,local)-smoothstep(2.09,3.05,local)
    var offset := _side*1.02*turn
    carrier.rotation.y = _origin+offset
    if local>=1.8:
        target = carrier.global_position+Vector3.UP*1.54+Vector3.FORWARD.rotated(Vector3.UP,_origin)*15.0
    if local>0.10:
        label = "Looking left" if _side>0.0 else "Looking right"
    if local>1.8:
        label = "Returning"
    if local>=3.42:
        reset()
    return Vector3.ZERO

# Markers use the same elapsed time as the hands. Camera redraws and
# enabling audio mid-gesture cannot replay a marker.
func gesture(idle: Idle,body: Transform3D) -> void:
    var start := _previous if _gesture==idle.action else 0.0
    var t := idle.age
    _gesture = idle.action
    _previous = t
    if not audible or idle.cancel:
        return
    var at := body*Vector3(0,1.23,-.21)
    if idle.action==Idle.Action.KIT:
        if start<.49 and t>=.49:
            _sound(CLOTH,at,-19.0,1.08)
        elif start<1.06 and t>=1.06:
            _sound(BUCKLE if idle.slung else POCKET,at,-21.0,1.16)
    if idle.action==Idle.Action.BREAK:
        if start<.68 and t>=.68 or start<3.61 and t>=3.61:
            _sound(POCKET,at,-17.0,1.18)
        elif start<2.034 and t>=2.034:
            _sound(CLICK,at+Vector3.UP*.326,-19.5,1.48)
        elif start<idle.release_at-.29 and t>=idle.release_at-.29:
            _sound(CLOTH,at,-21.0,1.27)
    if idle.action==Idle.Action.STANCE and start<.34 and t>=.34:
        _sound(CLOTH,at-Vector3.UP*.49,-20.0,.98)

func _sound(stream: AudioStream,at: Vector3,volume: float,pitch: float) -> void:
    fabric.global_position = at
    fabric.stream = stream
    fabric.volume_db = volume
    fabric.pitch_scale = pitch
    fabric.play()
    rustles += 1
