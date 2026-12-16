extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## Positional presentation only. Does not invoke perception or alter AI state.
const CONTACTS = [preload("res://assets/audio/field_foley/threat_contact_1.ogg"),preload("res://assets/audio/field_foley/threat_contact_2.ogg"),preload("res://assets/audio/field_foley/threat_contact_3.ogg"),preload("res://assets/audio/field_foley/threat_contact_4.ogg")]
const BREATH = [preload("res://assets/audio/field_foley/threat_breath_1.ogg"),preload("res://assets/audio/field_foley/threat_breath_2.ogg")]
const GRUNTS = [preload("res://assets/audio/field_foley/threat_grunt_1.ogg"),preload("res://assets/audio/field_foley/threat_grunt_2.ogg")]
# Reuse the credited AF01 surface library; no new external dependencies.
const SURFACES := {
    "grass":[preload("res://assets/audio/field_foley/grass_1.ogg"),preload("res://assets/audio/field_foley/grass_2.ogg")],
    "gravel":[preload("res://assets/audio/field_foley/gravel_1.ogg"),preload("res://assets/audio/field_foley/gravel_2.ogg")],
    "concrete":[preload("res://assets/audio/field_foley/concrete_1.ogg"),preload("res://assets/audio/field_foley/concrete_2.ogg")],
    "wood":[preload("res://assets/audio/field_foley/wood_1.ogg"),preload("res://assets/audio/field_foley/wood_2.ogg")],
    "metal":[preload("res://assets/audio/field_foley/metal_1.ogg"),preload("res://assets/audio/field_foley/metal_2.ogg")],
    "shallow_water":[preload("res://assets/audio/field_foley/shallow_water_1.ogg"),preload("res://assets/audio/field_foley/shallow_water_2.ogg")]
}
const VOICE_RANGE := 19.0
const CONTACT_RANGE := 28.0
const ACOUSTICS = preload("res://scripts/levels/field_acoustics.gd")
var obstruction_bus: StringName
var occlusion := 0.0
var target_occlusion := 0.0
var sample_wait := 0.0
var contact: AudioStreamPlayer3D
var vocal: AudioStreamPlayer3D
var contact_index := 0
var vocal_index := 0
var vocal_wait := 9.0
var contact_events := 0
var vocal_events := 0
var listener_room := 0.0
var listener_room_target := 0.0
var last_surface := "unspecified"

func _ready() -> void:
    obstruction_bus = ACOUSTICS.install_obstruction_bus(ACOUSTICS.THREAT_BUS,PRODUCTION_MIX.route(PRODUCTION_MIX.THREAT))
    var index := AudioServer.get_bus_index(obstruction_bus)
    if AudioServer.get_bus_effect_count(index)==1:
        AudioServer.add_bus_effect(index,ACOUSTICS.room_effect())
    ACOUSTICS.apply_obstruction(obstruction_bus,0.0)
    ACOUSTICS.set_room(obstruction_bus,1,0.0)
    contact = _voice("ContactTexture",0.14,28.0,2.4)
    vocal = _voice("CreatureVoice",1.48,VOICE_RANGE,2.0)

func _voice(label: String,height: float,radius: float,unit: float) -> AudioStreamPlayer3D:
    var node := AudioStreamPlayer3D.new()
    node.name = label
    node.bus = obstruction_bus
    node.position.y = height
    node.max_distance = radius
    node.unit_size = unit
    node.volume_db = -60.0
    add_child(node)
    return node

static func contact_gain(pursuing: bool) -> float:
    return -25.0 if pursuing else -31.0

static func surface_bank(surface: String) -> Array:
    # Asphalt/concrete and soil/grass are documented proxies, not
    # separately recorded material sounds.
    var key := "concrete" if surface=="asphalt" else ("grass" if surface=="soil" else surface)
    return SURFACES.get(key,[])

static func foot_gain(surface: String,pursuing: bool) -> float:
    var adjustment := -3.0 if surface in ["grass","soil"] else (1.0 if surface in ["metal","gravel"] else 0.0)
    return (-11.0 if pursuing else -17.0)+adjustment

static func voice_interval(pursuing: bool,variant: int) -> float:
    return (6.0 if pursuing else 12.0)+float(posmod(variant,3))*1.7

static func voice_allowed(distance: float,attack_pending: bool,moving: bool) -> bool:
    return is_finite(distance) and distance>=0.0 and distance<=VOICE_RANGE and not attack_pending and moving

func step(pursuing: bool,surface: String="unspecified",distance: float=0.0) -> void:
    if not is_instance_valid(contact) or not is_finite(distance) or distance>CONTACT_RANGE or distance<0.0:
        return
    last_surface = surface
    contact.stop()
    contact.stream = CONTACTS[contact_index%CONTACTS.size()]
    contact.pitch_scale = 0.86+float(contact_index%3)*0.035
    contact.volume_db = contact_gain(pursuing)-3.0
    contact.play()
    contact_index += 1
    contact_events += 1

func advance(delta: float,distance: float,pursuing: bool,attack_pending: bool,moving: bool) -> void:
    if not is_instance_valid(vocal):
        return
    if not voice_allowed(distance,attack_pending,moving):
        if vocal.playing:
            vocal.stop()
            vocal.stream = null
        return
    if not is_finite(delta) or delta<=0.0:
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

func update_obstruction(delta: float,listener: CharacterBody3D,inside: bool=false) -> void:
    listener_room_target = 1.0 if inside else 0.0
    listener_room = ACOUSTICS.blend(listener_room,listener_room_target,delta)
    sample_wait -= delta
    if sample_wait<=0.0:
        sample_wait = ACOUSTICS.SAMPLE_INTERVAL
        var head := listener.get_node_or_null("Head") as Node3D
        var ear := head.global_position if head!=null else listener.global_position+Vector3.UP*1.5
        var exclude: Array[RID] = [listener.get_rid()]
        var body := get_parent() as CollisionObject3D
        if body!=null:
            exclude.append(body.get_rid())
        target_occlusion = ACOUSTICS.obstruction(get_world_3d().direct_space_state,ear,global_position+Vector3.UP*0.85,exclude)
    occlusion = ACOUSTICS.blend(occlusion,target_occlusion,delta)
    ACOUSTICS.apply_obstruction(obstruction_bus,occlusion)
    # Listener room is subtle and independent of enemy knowledge. Do not
    # duck wind/creek ambience or boost a hidden enemy to defeat masking.
    ACOUSTICS.set_room(obstruction_bus,1,listener_room*(1.0-0.65*occlusion))

func silence() -> void:
    occlusion = 0.0
    target_occlusion = 0.0
    sample_wait = 0.0
    listener_room = 0.0
    listener_room_target = 0.0
    if not obstruction_bus.is_empty():
        ACOUSTICS.apply_obstruction(obstruction_bus,0.0)
        ACOUSTICS.set_room(obstruction_bus,1,0.0)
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
    last_surface = "unspecified"
