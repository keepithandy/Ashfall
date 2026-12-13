extends Node3D
## Positional presentation only. Does not invoke perception or alter AI state.
const CONTACTS = [preload("res://assets/audio/field_foley/threat_contact_1.ogg"),preload("res://assets/audio/field_foley/threat_contact_2.ogg"),preload("res://assets/audio/field_foley/threat_contact_3.ogg"),preload("res://assets/audio/field_foley/threat_contact_4.ogg")]
const BREATH = [preload("res://assets/audio/field_foley/threat_breath_1.ogg"),preload("res://assets/audio/field_foley/threat_breath_2.ogg")]
const GRUNTS = [preload("res://assets/audio/field_foley/threat_grunt_1.ogg"),preload("res://assets/audio/field_foley/threat_grunt_2.ogg")]
const VOICE_RANGE := 19.0
var contact: AudioStreamPlayer3D
var vocal: AudioStreamPlayer3D
var contact_index := 0
var vocal_index := 0
var vocal_wait := 9.0
var contact_events := 0
var vocal_events := 0

func _ready() -> void:
    contact = _voice("ContactTexture",0.14,28.0,2.4)
    vocal = _voice("CreatureVoice",1.48,VOICE_RANGE,2.0)

func _voice(label: String,height: float,radius: float,unit: float) -> AudioStreamPlayer3D:
    var node := AudioStreamPlayer3D.new()
    node.name = label
    node.position.y = height
    node.max_distance = radius
    node.unit_size = unit
    node.volume_db = -60.0
    add_child(node)
    return node

static func contact_gain(pursuing: bool) -> float:
    return -25.0 if pursuing else -31.0

static func voice_interval(pursuing: bool,variant: int) -> float:
    return (6.0 if pursuing else 12.0)+float(posmod(variant,3))*1.7

static func voice_allowed(distance: float,attack_pending: bool,moving: bool) -> bool:
    return distance<=VOICE_RANGE and not attack_pending and moving

func step(pursuing: bool) -> void:
    if not is_instance_valid(contact):
        return
    contact.stop()
    contact.stream = CONTACTS[contact_index%CONTACTS.size()]
    contact.pitch_scale = 0.86+float(contact_index%3)*0.035
    contact.volume_db = contact_gain(pursuing)
    contact.play()
    contact_index += 1
    contact_events += 1

func advance(delta: float,distance: float,pursuing: bool,attack_pending: bool,moving: bool) -> void:
    if not is_instance_valid(vocal):
        return
    if attack_pending or distance>VOICE_RANGE:
        if vocal.playing:
            vocal.stop()
            vocal.stream = null
        return
    if not voice_allowed(distance,attack_pending,moving):
        return
    vocal_wait = maxf(0.0,vocal_wait-delta)
    if vocal_wait>0.0 or vocal.playing:
        return
    # Sparse exertion, not an automatic detection or chase announcement.
    var bank: Array = GRUNTS if pursuing and vocal_index%3==2 else BREATH
    vocal.stream = bank[vocal_index%bank.size()]
    vocal.pitch_scale = 0.90+float(vocal_index%2)*0.045
    vocal.volume_db = -28.0 if pursuing else -35.0
    vocal.play()
    vocal_wait = voice_interval(pursuing,vocal_index)
    vocal_index += 1
    vocal_events += 1

func silence() -> void:
    for voice in [contact,vocal]:
        if is_instance_valid(voice):
            voice.stop()
            voice.stream = null

func reset() -> void:
    silence()
    contact_index = 0
    vocal_index = 0
    vocal_wait = 9.0
    contact_events = 0
    vocal_events = 0
