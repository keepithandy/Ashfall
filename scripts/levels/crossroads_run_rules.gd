extends RefCounted
## Per-expedition rules. Standard preserves the previously authored balance.
const NAMES := ["Explorer","Standard","Survivor","Hardcore"]
const DRAIN := [0.65,1.0,1.4,1.8]
const DAMAGE := [0.65,1.0,1.25,1.5]
const PACK_GRAMS := 8000
const RECORD_GRAMS := 900

static func valid_tier(tier: int) -> bool:
    return tier>=0 and tier<NAMES.size()

static func drain_scale(tier: int) -> float:
    return DRAIN[tier] if valid_tier(tier) else 1.0

static func damage_scale(tier: int) -> float:
    return DAMAGE[tier] if valid_tier(tier) else 1.0

static func mobility(weight_g: int) -> float:
    # Mild encumbrance, preserving full mobility at zero carried mass.
    return lerpf(1.0,0.82,clampf(float(weight_g)/float(PACK_GRAMS),0.0,1.0))

static func stamina_cost(weight_g: int) -> float:
    return lerpf(1.0,1.35,clampf(float(weight_g)/float(PACK_GRAMS),0.0,1.0))

static func optional_mass(items: Dictionary,catalog: Dictionary) -> int:
    var grams := 0
    for id in items:
        if id!="service_records" and catalog.has(id):
            grams += int(catalog[id]["grams"])*int(items[id])
    return grams


# D10: read-only field condition adapters. Never change walking speed, jump
# geometry, inventory or survival drain; a struggling player can still retreat.
const MIN_STAMINA_RECOVERY := 0.70
const MAX_LOCOMOTION_NOISE := 1.20

static func stamina_recovery(energy: float,hydration: float,health: float) -> float:
    if not is_finite(energy) or not is_finite(hydration) or not is_finite(health):
        return 1.0
    var reserve := clampf(minf(energy,hydration),0.0,100.0)
    var reserve_factor := lerpf(0.85,1.0,smoothstep(15.0,55.0,reserve))
    var injury_factor := lerpf(0.80,1.0,smoothstep(20.0,70.0,clampf(health,0.0,100.0)))
    return maxf(MIN_STAMINA_RECOVERY,reserve_factor*injury_factor)

static func locomotion_noise(weight_g: int,exhausted: bool) -> float:
    var burden := clampf(float(weight_g)/float(PACK_GRAMS),0.0,1.0)
    return minf(MAX_LOCOMOTION_NOISE,1.0+burden*0.15+(0.05 if exhausted else 0.0))
