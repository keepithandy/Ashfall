extends RefCounted
## Internal recovery credits, not real money. One mission reward per durable
## extraction; returned loadout has no additional sale credit until sold.
const REWARD := 60
const MAX_CREDITS := 1000000000
const MAX_TRANSACTIONS := 10000000
const BUY := {"food_tin":15,"water":22,"bandage":25}
const SELL := {"food_tin":7,"water":10,"bandage":12,"tool_kit":55,"spare_parts":32,"seed_sack":20,"wire_coil":24}
const UPGRADES := {
    "field_harness":{"name":"Field harness","cost":120,"description":"15% lower sprint stamina cost while equipped."},
    "ration_kit":{"name":"Field ration kit","cost":180,"description":"10% slower energy and hydration drain."}
}

static func stamina_multiplier(upgrades: Dictionary) -> float:
    return 0.85 if bool(upgrades.get("field_harness",false)) else 1.0

static func drain_multiplier(upgrades: Dictionary) -> float:
    return 0.90 if bool(upgrades.get("ration_kit",false)) else 1.0
