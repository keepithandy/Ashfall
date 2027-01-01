extends Node3D
## The existing WorldAmbience bus owns user mix, mono and quiet-mode settings.
## Thunder shares the simulation's cue. The mixer does not emit AI noise events.
const Front = preload("res://scripts/verbove/weather/front.gd")
const Mix = preload("res://scripts/levels/production_audio_mix.gd")
const Acoustics = preload("res://scripts/levels/field_acoustics.gd")
const OUTSIDE := &"VerboveOutdoorRain"
const THUNDER := &"VerboveThunder"
const Clips := {
    "lane":preload("res://assets/audio/verbove/lane.ogg"),
    "torrent":preload("res://assets/audio/verbove/torrent.ogg"),
    "roof":preload("res://assets/audio/verbove/roof.ogg"),
    "gust":preload("res://assets/audio/verbove/gust.ogg"),
    "eave":preload("res://assets/audio/verbove/eave.ogg"),
    "near":preload("res://assets/audio/verbove/near.ogg"),
    "ridge":preload("res://assets/audio/verbove/ridge.ogg"),
    "far":preload("res://assets/audio/verbove/far.ogg")
}
var beds := {}
var gutter := AudioStreamPlayer3D.new()
var rolls: Array[AudioStreamPlayer3D]=[]
var _voice:=0
var _ease:=0.
var _gutter_gain:=0.
var _rng:=RandomNumberGenerator.new()
var _step:=AudioStreamPlayer.new()
var last_roll:=""
var heard:=0

func _ready() -> void:
    _rng.seed=1429
    var world:=Mix.route(Mix.WORLD)
    Acoustics.install_obstruction_bus(OUTSIDE,world)
    Acoustics.install_obstruction_bus(THUNDER,world)
    for key in ["lane","torrent","gust","roof"]:
        var bed:=AudioStreamPlayer.new()
        bed.name=key.capitalize()
        bed.bus=world if key=="roof" else OUTSIDE
        bed.stream=_loop(key)
        bed.volume_db=-80.
        add_child(bed)
        beds[key]=bed
    gutter.name="RoofEdge"
    gutter.bus=world
    gutter.unit_size=1.8
    gutter.max_distance=9.
    gutter.stream=_loop("eave")
    gutter.volume_db=-80.
    add_child(gutter)
    for i in 3:
        var voice:=AudioStreamPlayer3D.new()
        voice.name="Thunder%d"%i
        voice.bus=THUNDER
        voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
        voice.attenuation_filter_db=0.
        voice.panning_strength=.56
        add_child(voice)
        rolls.append(voice)
    _step.name="WetBoot"
    _step.bus=world
    add_child(_step)

func _loop(key: String) -> AudioStreamOggVorbis:
    var clip:=Clips[key].duplicate() as AudioStreamOggVorbis
    clip.loop=true
    return clip

# Some field menus stop simulation time without pausing the scene tree.
func pause_thunder(hold:bool) -> void:
    for voice in rolls:
        if voice.stream_paused!=hold: voice.stream_paused=hold

func thunder(source:Vector3, roll:Front.Roll) -> void:
    var voice:=rolls[_voice]
    _voice=(_voice+1)%rolls.size()
    last_roll=roll.clip
    voice.stream=Clips[last_roll]
    voice.global_position=source
    voice.pitch_scale=roll.pitch
    voice.volume_db=roll.gain_db
    voice.play()
    heard+=1

func _bed(key:String, gain:float) -> void:
    var bed:AudioStreamPlayer=beds[key]
    if gain<.0002:
        if bed.playing:bed.stop()
        return
    bed.volume_db=linear_to_db(gain)
    if not bed.playing:
        bed.play(_rng.randf()*bed.stream.get_length())

func update_mix(dt:float,rain:float,film:float,gust:float,shelter:float,edge:Vector3) -> void:
    _ease=move_toward(_ease,1.,dt*.71)
    Acoustics.apply_obstruction(OUTSIDE,shelter)
    Acoustics.apply_obstruction(THUNDER,shelter*.46)
    var torrent:=smoothstep(.23,.94,rain)
    var wash:=sqrt(rain)*_ease
    _bed("lane",wash*(.93-.55*torrent))
    _bed("torrent",torrent*_ease*(.54+.26*gust))
    _bed("gust",gust*_ease*.74)
    _bed("roof",wash*shelter*(.39+.29*rain))
    var target:=film*(.18+.58*rain) if edge.is_finite() else 0.
    _gutter_gain=move_toward(_gutter_gain,target,dt*1.6)
    if _gutter_gain>.001:
        if edge.is_finite():
            if not gutter.playing or gutter.global_position.distance_squared_to(edge)>49.:
                gutter.global_position=edge
            else:
                gutter.global_position=gutter.global_position.lerp(edge,1.-exp(-7.*dt))
        gutter.volume_db=linear_to_db(_gutter_gain*_ease*(1.-.37*shelter))
        if not gutter.playing:gutter.play(_rng.randf()*gutter.stream.get_length())
    elif gutter.playing:gutter.stop()

func wet_step(bank:Array,film:float) -> void:
    if bank.is_empty():return
    _step.stream=bank[_rng.randi_range(0,bank.size()-1)]
    _step.volume_db=linear_to_db(.095*film)
    _step.pitch_scale=_rng.randf_range(1.07,1.26)
    _step.play()
