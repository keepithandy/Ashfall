extends RefCounted
## Static, conservative output mix. No threat-aware ducking or gameplay input.
const WORLD := &"WorldAmbience"
const THREAT := &"ThreatMix"
const INTERACTIONS := &"InteractionMix"
const UI := &"InterfaceMix"
const TRIMS := {WORLD:-3.0,THREAT:0.0,INTERACTIONS:-2.0,UI:-10.0}
const LIMIT_DB := -1.0
const LIMIT_RELEASE := 0.15

static func install() -> void:
    # Create parent buses before children: Godot sends towards lower indices.
    for key in TRIMS:
        var name := StringName(key)
        var index := AudioServer.get_bus_index(name)
        if index<0:
            AudioServer.add_bus()
            index = AudioServer.get_bus_count()-1
            AudioServer.set_bus_name(index,name)
        AudioServer.set_bus_send(index,&"Master")
        AudioServer.set_bus_volume_db(index,float(TRIMS[key]))
    # Idempotent across scene loads; never change owner's Master volume or mute.
    for i in range(AudioServer.get_bus_effect_count(0)):
        if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter:
            return
    var limiter := AudioEffectHardLimiter.new()
    limiter.ceiling_db = LIMIT_DB
    limiter.pre_gain_db = 0.0
    limiter.release = LIMIT_RELEASE
    AudioServer.add_bus_effect(0,limiter)

static func route(name: StringName) -> StringName:
    if AudioServer.get_bus_index(name)<0:
        install()
    return name


# Static player preference, not dynamic ducking. Preserve Master, threat,
# interaction and interface buses and the existing safety limiter.
static func apply_quiet_ambience(enabled: bool) -> void:
    if AudioServer.get_bus_index(WORLD)<0:
        install()
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index(WORLD),float(TRIMS[WORLD])-(6.0 if enabled else 0.0))
