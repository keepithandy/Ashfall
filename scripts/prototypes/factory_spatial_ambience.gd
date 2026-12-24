extends Node3D
## Cosmetic sounds for the isolated factory prototype. Never emit DREAD stimuli.

const METAL_VARIANTS: Array[AudioStream] = [
    preload("res://assets/audio/field_foley/metal_2.ogg"),
    preload("res://assets/audio/field_foley/metal_4.ogg"),
]
const METAL_HEAR_DISTANCE := 9.5

@onready var _hall: AudioStreamPlayer3D = $HallRoomTone
@onready var _yard: AudioStreamPlayer3D = $YardWind
@onready var _metal: AudioStreamPlayer3D = $LooseMetal
@onready var _timer: Timer = $MetalInterval
@onready var _player := get_node_or_null("../Player") as Node3D
var _last_metal := -1

func _ready() -> void:
    _start_bed(_hall)
    _start_bed(_yard)
    _timer.timeout.connect(_on_metal_interval)
    _timer.start(randf_range(14.0, 27.0))

func _start_bed(source: AudioStreamPlayer3D) -> void:
    var looped := source.stream.duplicate() as AudioStreamOggVorbis
    if looped == null:
        return
    looped.loop = true
    source.stream = looped
    source.play()

func _on_metal_interval() -> void:
    _try_play_metal()
    _timer.start(randf_range(20.0, 43.0))

func _try_play_metal() -> bool:
    if not is_instance_valid(_player) or _metal.playing:
        return false
    if _player.global_position.distance_squared_to(_metal.global_position) > METAL_HEAR_DISTANCE * METAL_HEAR_DISTANCE:
        return false
    _last_metal = randi_range(0, 1) if _last_metal < 0 else 1 - _last_metal
    _metal.stream = METAL_VARIANTS[_last_metal]
    _metal.play()
    return true
