extends RefCounted
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
## First-person presentation only. No gameplay noise or movement changes.
const BUS := &"PlayerFoley"
const ACOUSTICS = preload("res://scripts/levels/field_acoustics.gd")
const MATERIAL_DB := {
    "grass": 0.0, "gravel": -2.0, "asphalt": -1.0, "wood": -1.5,
    "concrete": -2.0, "metal": -3.0, "wet_soil": 0.0, "shallow_water": -2.0,
    "soil": 0.0, "stone": -2.0, "tile": -1.0, "rubber": 0.0
}

static func install_bus() -> StringName:
    PRODUCTION_MIX.install()
    if AudioServer.get_bus_index(BUS)>=0:
        return BUS
    AudioServer.add_bus()
    var index := AudioServer.get_bus_count()-1
    AudioServer.set_bus_name(index,BUS)
    AudioServer.set_bus_send(index,&"Master")
    var highpass := AudioEffectHighPassFilter.new()
    highpass.cutoff_hz = 70.0
    AudioServer.add_bus_effect(index,highpass)
    var eq := AudioEffectEQ6.new()
    eq.set_band_gain_db(0,-2.0)
    eq.set_band_gain_db(4,-2.0)
    eq.set_band_gain_db(5,-3.0)
    AudioServer.add_bus_effect(index,eq)
    AudioServer.add_bus_effect(index,ACOUSTICS.room_effect())
    return BUS

static func set_indoor(amount: float) -> void:
    ACOUSTICS.set_room(BUS,2,amount)

static func step_db(surface: String,crouched: bool,sprinting: bool,variation_db: float=0.0) -> float:
    var movement := -27.0 if crouched else (-18.0 if sprinting else -22.0)
    return movement+float(MATERIAL_DB.get(surface,0.0))+clampf(variation_db,-1.0,0.0)

static func step_pitch(crouched: bool,sprinting: bool,variation: float=1.0) -> float:
    var movement := 0.985 if crouched else (1.015 if sprinting else 1.0)
    return movement*clampf(variation,0.98,1.02)
