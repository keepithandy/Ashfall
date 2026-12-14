extends RefCounted
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## Listener-side acoustic approximation. No connection to gameplay hearing.
const SAMPLE_INTERVAL := 0.12
const CLEAR_HZ := 20000.0
const BLOCKED_HZ := 1800.0
const BLOCKED_DB := -12.0
const THREAT_BUS := &"ThreatObstruction"
const CUE_ROOM_BUS := &"FieldCueRoom"
const ROOM_WET := 0.13

static func blend(current: float,target: float,delta: float) -> float:
    return move_toward(current,clampf(target,0.0,1.0),maxf(delta,0.0)*3.0)

static func obstruction(space: PhysicsDirectSpaceState3D,listener: Vector3,source: Vector3,exclude: Array[RID]) -> float:
    var offset := source-listener
    var distance := offset.length()
    if distance<1.1 or distance>32.0:
        return 0.0
    var direction := offset/distance
    var side := Vector3(direction.z,0.0,-direction.x).normalized()
    var blocked := 0
    # Three lateral samples reduce hard on/off changes at doorway edges.
    # Short endpoint trimming avoids the source's own housing.
    for shift in [-0.28,0.0,0.28]:
        var lateral := side*float(shift)
        var query := PhysicsRayQueryParameters3D.create(listener+direction*0.18+lateral,source-direction*0.18+lateral,1,exclude)
        query.collide_with_areas = false
        if not space.intersect_ray(query).is_empty():
            blocked += 1
    return float(blocked)/3.0

static func bus(name: StringName,send: StringName=&"Master") -> int:
    var index := AudioServer.get_bus_index(name)
    if index<0:
        AudioServer.add_bus()
        index = AudioServer.get_bus_count()-1
        AudioServer.set_bus_name(index,name)
        AudioServer.set_bus_send(index,send)
    return index

static func room_effect() -> AudioEffectReverb:
    var effect := AudioEffectReverb.new()
    effect.room_size = 0.24
    effect.damping = 0.68
    effect.predelay_msec = 24.0
    effect.predelay_feedback = 0.0
    effect.spread = 0.55
    effect.dry = 1.0
    effect.wet = 0.0
    return effect

static func install_room_bus() -> StringName:
    var index := bus(CUE_ROOM_BUS,PRODUCTION_MIX.route(PRODUCTION_MIX.INTERACTIONS))
    if AudioServer.get_bus_effect_count(index)==0:
        AudioServer.add_bus_effect(index,room_effect())
    return CUE_ROOM_BUS

static func set_room(bus_name: StringName,effect_index: int,amount: float) -> void:
    var index := AudioServer.get_bus_index(bus_name)
    if index>=0 and AudioServer.get_bus_effect_count(index)>effect_index:
        var effect := AudioServer.get_bus_effect(index,effect_index) as AudioEffectReverb
        if effect!=null:
            effect.wet = clampf(amount,0.0,1.0)*ROOM_WET

static func install_obstruction_bus(name: StringName,send: StringName=&"Master") -> StringName:
    var index := bus(name,send)
    if AudioServer.get_bus_effect_count(index)==0:
        var filter := AudioEffectLowPassFilter.new()
        filter.cutoff_hz = CLEAR_HZ
        filter.db = AudioEffectFilter.FILTER_12DB
        AudioServer.add_bus_effect(index,filter)
    return name

static func apply_obstruction(name: StringName,amount: float) -> void:
    var index := AudioServer.get_bus_index(name)
    if index<0:
        return
    var fraction := clampf(amount,0.0,1.0)
    var filter := AudioServer.get_bus_effect(index,0) as AudioEffectLowPassFilter
    if filter!=null:
        filter.cutoff_hz = exp(lerpf(log(CLEAR_HZ),log(BLOCKED_HZ),fraction))
    AudioServer.set_bus_volume_db(index,BLOCKED_DB*fraction)

static func critical_cue(kind: String) -> bool:
    # Existing attack warning and injury feedback remain unoccluded.
    return kind in ["warning","injury"]
