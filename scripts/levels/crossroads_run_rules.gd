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
