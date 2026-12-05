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

func advance(seconds: float,sprinting: bool) -> void:
    if seconds<=0.0 or health<=0.0:
        return
    elapsed += seconds
    var effort := 2.0 if sprinting else 1.0
    energy = maxf(0.0,energy-seconds*0.035*effort)
    hydration = maxf(0.0,hydration-seconds*0.055*effort)
    if energy<=0.0 or hydration<=0.0:
        health = maxf(0.0,health-seconds*0.35)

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
