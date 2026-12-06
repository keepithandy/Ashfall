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
    match id:
        "food_tin": return energy<99.0
        "water": return hydration<99.0
        "bandage": return health<99.0
    return false

func use(ledger: STATE,id: String) -> bool:
    if not can_use(id) or not ledger.consume(id):
        return false
    match id:
        "food_tin": energy = minf(100.0,energy+35.0)
        "water": hydration = minf(100.0,hydration+45.0)
        "bandage": health = minf(100.0,health+25.0)
    return true
