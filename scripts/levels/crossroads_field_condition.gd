extends RefCounted
## Lightweight field condition. Values are deterministic and advance only
## during an accepted run. No offline drain, combat or random injury.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
var energy := 100.0
var hydration := 100.0
var health := 100.0
var elapsed := 0.0

func reset() -> void:
    energy = 100.0
    hydration = 100.0
    health = 100.0
    elapsed = 0.0

func advance(seconds: float,sprinting: bool,drain_multiplier: float=1.0) -> void:
    if seconds<=0.0 or health<=0.0:
        return
    elapsed += seconds
    var effort := (2.0 if sprinting else 1.0)*clampf(drain_multiplier,0.25,3.0)
    var energy_rate := 0.035*effort
    var water_rate := 0.055*effort
    var until_empty := minf(energy/energy_rate,hydration/water_rate)
    energy = maxf(0.0,energy-seconds*energy_rate)
    hydration = maxf(0.0,hydration-seconds*water_rate)
    var depleted_time := maxf(0.0,seconds-until_empty)
    health = maxf(0.0,health-depleted_time*0.35)

func can_use(id: String) -> bool:
    var parent_id := str(STATE.ITEMS.get(id,{}).get("meal_parent",id))
    match parent_id:
        "prepared_beans","prepared_soup","prepared_noodles","prepared_stew","prepared_meat_noodles","prepared_milk_cereal","juice","canned_beans","canned_soup","soda","pickled_cucumbers": return energy<99.0 or hydration<99.0
        "food_tin","crackers","dried_fruit","protein_bar","canned_meat","cereal","emergency_rations","smoked_sprats","buckwheat": return energy<99.0
        "water","potable_water": return hydration<99.0
        "bandage","sterile_dressing": return health>0.0 and health<99.0
    return false

func use(ledger: STATE,id: String,half: bool=false) -> bool:
    if not can_use(id) or not ledger.consume(id,half):
        return false
    var parent_id := str(STATE.ITEMS[id].get("meal_parent",id))
    var fraction := 0.5 if half or parent_id!=id else 1.0
    match parent_id:
        "prepared_beans":
            energy = minf(100.0,energy+45.0*fraction)
            hydration = minf(100.0,hydration+5.0*fraction)
        "prepared_soup":
            energy = minf(100.0,energy+30.0*fraction)
            hydration = minf(100.0,hydration+20.0*fraction)
        "prepared_noodles":
            energy = minf(100.0,energy+50.0*fraction)
            hydration = minf(100.0,hydration+25.0*fraction)
        "prepared_meat_noodles":
            energy = minf(100.0,energy+75.0*fraction)
            hydration = minf(100.0,hydration+25.0*fraction)
        "prepared_milk_cereal":
            energy = minf(100.0,energy+55.0*fraction)
            hydration = minf(100.0,hydration+35.0*fraction)
        "prepared_stew":
            energy = minf(100.0,energy+65.0*fraction)
            hydration = minf(100.0,hydration+5.0*fraction)
        "crackers": energy = minf(100.0,energy+15.0)
        "dried_fruit": energy = minf(100.0,energy+20.0)
        "protein_bar","smoked_sprats": energy = minf(100.0,energy+25.0)
        "buckwheat": energy = minf(100.0,energy+30.0)
        "pickled_cucumbers":
            energy = minf(100.0,energy+10.0)
            hydration = minf(100.0,hydration+10.0)
        "juice":
            energy = minf(100.0,energy+10.0)
            hydration = minf(100.0,hydration+25.0)
        "canned_beans":
            energy = minf(100.0,energy+35.0)
            hydration = minf(100.0,hydration+5.0)
        "canned_soup":
            energy = minf(100.0,energy+20.0)
            hydration = minf(100.0,hydration+15.0)
        "canned_meat": energy = minf(100.0,energy+35.0)
        "cereal": energy = minf(100.0,energy+25.0)
        "soda":
            energy = minf(100.0,energy+5.0)
            hydration = minf(100.0,hydration+20.0)
        "emergency_rations": energy = minf(100.0,energy+55.0)
        "food_tin": energy = minf(100.0,energy+35.0)
        "water","potable_water": hydration = minf(100.0,hydration+45.0)
        "bandage": health = minf(100.0,health+25.0)
        "sterile_dressing": health = minf(100.0,health+35.0)
    return true
