extends RefCounted
## Static, conservative output mix. No threat-aware ducking or gameplay input.
const WORLD := &"WorldAmbience"
const THREAT := &"ThreatMix"
const INTERACTIONS := &"InteractionMix"
const UI := &"InterfaceMix"
const MUSIC := &"MusicMix"
const TRIMS := {WORLD:-3.0,THREAT:0.0,INTERACTIONS:-2.0,UI:-10.0,MUSIC:-10.0}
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
            AudioServer.set_bus_volume_db(index,float(TRIMS[key]))
        AudioServer.set_bus_send(index,&"Master")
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

static func set_level(bus: StringName,amount: float,offset_db:=0.0) -> void:
    var index := AudioServer.get_bus_index(bus)
    var base := float(TRIMS.get(bus,0.0))+offset_db
    AudioServer.set_bus_volume_db(index,base+linear_to_db(maxf(0.001,amount)))
    AudioServer.set_bus_mute(index,amount<=0.0)

static func set_output_effects(mono: bool,night: bool) -> void:
    # Only manage our own effects. Keep the master limiter last and avoid
    # stacking duplicate effects when entering the field or applying twice.
    for tag in ["Ashfall mono","Ashfall night"]:
        var enabled := mono if tag=="Ashfall mono" else night
        var index := -1
        for i in AudioServer.get_bus_effect_count(0):
            if AudioServer.get_bus_effect(0,i).resource_name==tag:
                index = i
                break
        if index<0 and enabled:
            var effect: AudioEffect
            if tag=="Ashfall mono":
                var fold := AudioEffectStereoEnhance.new()
                fold.pan_pullout = 0.0
                fold.time_pullout_ms = 0.0
                fold.surround = 0.0
                effect = fold
            else:
                var compressor := AudioEffectCompressor.new()
                compressor.threshold = -24.0
                compressor.ratio = 4.0
                compressor.gain = 0.0
                compressor.attack_us = 800.0
                compressor.release_ms = 200.0
                effect = compressor
            effect.resource_name = tag
            AudioServer.add_bus_effect(0,effect,0)
            index = 0
        if index>=0:
            AudioServer.set_bus_effect_enabled(0,index,enabled)

# Static player preference, not dynamic ducking. Preserve Master, threat,
# interaction and interface buses and the existing safety limiter.
static func apply_quiet_ambience(enabled: bool) -> void:
    if AudioServer.get_bus_index(WORLD)<0:
        install()
    set_level(WORLD,1.0,-6.0 if enabled else 0.0)
