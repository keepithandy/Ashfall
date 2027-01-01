extends RefCounted
## Versioned local recovery ledger. The active expedition is intentionally
## forfeited on process exit; a completed recovery is committed before UI
## acknowledgement. Two checked snapshots protect the previous valid save.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const RULES = preload("res://scripts/levels/difficulty.gd")
const VERSION := 2
const MAX_COUNT := 100000
const MAX_RUNS := 1000000
const FLASHLIGHT_MS := 600000
const RECEPTION_PACKS := 3
const EQUIPMENT_DEFAULT := {"flashlight_ms":FLASHLIGHT_MS,"harness_condition":100}
const EQUIPMENT_SERVICE := {
    "flashlight":{"parts":{"batteries":1},"tools":{}},
    "harness":{"parts":{"fabric":2,"duct_tape":1},"tools":{"sewing_kit":1}}
}
const MAX_BALANCE_VALUE := 9000000000000000
const REGULAR_PROFILE := "user://crossroads_progress_v1"
const PLAYTEST_PROFILE := "user://crossroads_playtest_progress_v1"

# The active map owns the ledger namespace. Existing profiles keep their
# paths, including the older Crossroads campaign and desk playtest.
static var verbove := false
static var lab_selected := false

static func launch_verbove() -> bool:
    var args:=OS.get_cmdline_user_args()
    if args.has("--crossroads") or args.has("--campaign"):
        return false
    if args.has("--verbove"):return true
    if args.has("--desk-playtest") or OS.get_environment("ASHFALL_PLAYTEST_PROFILE")=="1":return false
    return OS.has_feature("verbove") or not OS.has_feature("crossroads_playtest")

# F5 selects individual games. F6 and pre-menu saves use a fixed prefix.
# Both entry points must agree on which profiles belong to this session.
static func is_playtest() -> bool:
    return desk_playtest() or (not verbove and OS.get_environment("ASHFALL_PLAYTEST_PROFILE")=="1")

static func desk_playtest() -> bool:
    # The dedicated Windows build and the project launcher opt in. Standard
    # launches retain their campaign paths and the South Road handoff.
    if verbove:
        var args:=OS.get_cmdline_user_args()
        return args.has("--desk-playtest") and args.has("--verbove")
    if "--campaign" in OS.get_cmdline_user_args(): return false
    return lab_selected or OS.has_feature("crossroads_playtest") or "--desk-playtest" in OS.get_cmdline_user_args() or "--crossroads" in OS.get_cmdline_user_args()

static func window_title() -> String:
    if verbove:
        return "Ashfall  |  Verbove"
    return "Ashfall  |  Crossroads Playtest" if desk_playtest() else "Ashfall"

static func default_profile() -> String:
    if verbove:
        return "user://verbove_desk_progress_v1" if is_playtest() else "user://verbove_progress_v1"
    return PLAYTEST_PROFILE if is_playtest() else REGULAR_PROFILE

static func selection_path() -> String:
    if verbove:
        return "user://verbove_desk_selection.txt" if is_playtest() else "user://verbove_selection.txt"
    return "user://ashfall_playtest_current_profile.txt" if is_playtest() else "user://ashfall_current_profile.txt"

static func blackout_selection() -> String:
    return selection_path().get_basename()+"_blackout.txt"

static func game_prefix() -> String:
    if verbove:
        return "user://verbove_desk_game_" if is_playtest() else "user://verbove_game_"
    return "user://ashfall_playtest_game_" if is_playtest() else "user://ashfall_game_"

static func valid_session_profile(path: String) -> bool:
    if path==default_profile():
        return true
    if not path.begins_with(game_prefix()):
        return false
    var parts := path.trim_prefix(game_prefix()).split("_")
    if parts.size()==3 and verbove and RULES.RATES.has(parts[2]):
        parts.remove_at(2)
    return parts.size()==2 and parts[0].is_valid_int() and parts[1].is_valid_int()

var data: Dictionary = {}
var prefix := default_profile()
var ephemeral := false
var read_only := false
var active_slot := -1
var usable := false
var message := ""
# Session-only; reopening never resumes a job.
var craft_job: Dictionary = {}

func _empty() -> Dictionary:
    return {"version":VERSION,"revision":0,"started":0,"completed":0,"abandoned":0,"active":false,"stash":{},"last_report":{},"last_run":0,"credits":0,"market_transactions":0,"upgrades":{},"last_reward":0,"equipment":EQUIPMENT_DEFAULT.duplicate()}

func _integer(value: Variant,low: int,high: int) -> bool:
    if not (value is int or value is float):
        return false
    var number := float(value)
    return is_finite(number) and number==floor(number) and number>=low and number<=high

func _valid_items(items: Variant,allow_records: bool,limit: int=MAX_COUNT) -> bool:
    if not items is Dictionary:
        return false
    for id in items:
        if not STATE.ITEMS.has(id) or (id==STATE.OBJECTIVE and not allow_records) or not _integer(items[id],1,limit):
            return false
        if id==STATE.OBJECTIVE and int(items[id])!=1:
            return false
    return true

func mass(items: Dictionary) -> int:
    var grams := 0
    for id in items:
        if STATE.ITEMS.has(id):
            grams += int(STATE.ITEMS[id]["grams"])*int(items[id])
    return grams

# Optional v2 detail: old snapshots retain their original manifest, without
# fabricated historical counts. New reports must balance for every item.
const ACCOUNT_FIELDS := ["staged","found","used","discarded","lost","held"]

func _valid_accounting(detail: Variant,items: Dictionary) -> bool:
    if not detail is Dictionary or detail.get("balanced")!=true:
        return false
    var has_returns: bool = detail.has("drink_returns")
    var has_halves: bool = detail.has("meal_halves")
    if not _valid_items(detail.get("stored",{}),false):
        return false
    if detail.size()!=ACCOUNT_FIELDS.size()+1+int(has_returns)+int(has_halves)+int(detail.has("stored")):
        return false
    for field in ACCOUNT_FIELDS:
        if not detail.has(field) or not _valid_items(detail[field],field in ["found","held"]):
            return false
    if not detail["lost"].is_empty() or detail["held"]!=items or int(detail["found"].get(STATE.OBJECTIVE,0))!=1:
        return false
    var returned_bottles := int(detail["used"].get("potable_water",0))
    var drink_returns: Variant = detail.get("drink_returns",{})
    # JSON decodes integer counters as floats before normalization. Compare
    # validated counts numerically rather than comparing a freshly built map.
    if not _valid_items(drink_returns,false):
        return false
    if drink_returns.size()!=(1 if returned_bottles>0 else 0) or int(drink_returns.get("empty_bottle",0))!=returned_bottles:
        return false
    var halves: Variant = detail.get("meal_halves",{})
    if not _valid_items(halves,false):
        return false
    var balance: Dictionary = drink_returns.duplicate(true)
    for full_id in halves:
        if not STATE.MEAL_HALVES.has(full_id) or int(halves[full_id])>int(detail["used"].get(full_id,0)):
            return false
        var leftover := str(STATE.MEAL_HALVES[full_id])
        balance[leftover] = int(balance.get(leftover,0))+int(halves[full_id])
    # Leftovers can only be staged or produced by consuming a full meal.
    for leftover in STATE.MEAL_HALVES.values():
        if detail["found"].has(leftover):
            return false
    for field in ACCOUNT_FIELDS:
        var sign := 1 if field in ["staged","found"] else -1
        for id in detail[field]:
            balance[id] = int(balance.get(id,0))+sign*int(detail[field][id])
    for id in detail.get("stored",{}):
        _add_count(balance,id,-int(detail.stored[id]))
    for id in balance:
        if int(balance[id])!=0:
            return false
    return true

func _normalize_counts(counts: Dictionary) -> void:
    for id in counts:
        counts[id] = int(counts[id])

# One period runs from the previous recovery through the next successful
# extraction. Trades and failed launches accumulate by ID, never by event.
# The next opening is also the previous closing, so the two cannot drift.
func _new_balance(source: Dictionary) -> Dictionary:
    var opening := {"stash":source["stash"].duplicate(),"credits":source["credits"],
        "upgrades":source["upgrades"].duplicate(),"market_transactions":source["market_transactions"]}
    return {"opening":opening,"bought":{},"sold":{},"forfeited":{},"trades":0,
        "purchase_cost":0,"sale_income":0,"upgrade_cost":0,"repairs":{}}

func _add_legacy_balance_receipts(period: Dictionary,closing: Dictionary) -> void:
    if period.has("purchase_cost"):
        return
    var purchase_cost := 0
    var sale_income := 0
    for id in period["bought"]:
        if ECONOMY.BUY.has(id):
            purchase_cost += int(ECONOMY.BUY[id])*int(period["bought"][id])
    for id in period["sold"]:
        if ECONOMY.SELL.has(id):
            sale_income += int(ECONOMY.SELL[id])*int(period["sold"][id])
    var upgrade_cost := 0
    var repairs := {}
    var opening_upgrades: Dictionary = period["opening"]["upgrades"]
    for id in closing["upgrades"]:
        if opening_upgrades.has(id):
            continue
        if ECONOMY.UPGRADES.has(id):
            upgrade_cost += int(ECONOMY.UPGRADES[id]["cost"])
        elif ECONOMY.FACILITY_UPGRADES.has(id):
            for part in ECONOMY.FACILITY_UPGRADES[id]["parts"]:
                _add_count(repairs,str(part),int(ECONOMY.FACILITY_UPGRADES[id]["parts"][part]))
    period["purchase_cost"] = purchase_cost
    period["sale_income"] = sale_income
    period["upgrade_cost"] = upgrade_cost
    period["repairs"] = repairs
    if period.has("staged"):
        period["reward"] = int(closing["credits"])-int(period["opening"]["credits"])-sale_income+purchase_cost+upgrade_cost

func _transaction() -> Dictionary:
    var next := data.duplicate(true)
    # Start observing old profiles at the first real transaction. Do not
    # infer any transactions from their historical manifest.
    if not next.has("balance"):
        next["balance"] = _new_balance(data)
    else:
        var current_balance: Dictionary = next["balance"]
        if not current_balance.has("purchase_cost") and bool(_reconcile(current_balance,next,next.get("active_staged",{}),{},0).get("details_available",false)):
            _add_legacy_balance_receipts(current_balance,next)
        if next.has("last_balance"):
            var previous_balance: Dictionary = next["last_balance"]
            if not previous_balance.has("purchase_cost") and bool(_reconcile(previous_balance,next["balance"]["opening"],previous_balance["staged"],next["last_report"],int(next["last_reward"])).get("details_available",false)):
                _add_legacy_balance_receipts(previous_balance,next["balance"]["opening"])
    return next

func _add_count(counts: Dictionary,id: String,amount: int) -> void:
    var total := int(counts.get(id,0))+amount
    if total==0:
        counts.erase(id)
    else:
        counts[id] = total

func _valid_upgrades(upgrades: Variant,completed: int) -> bool:
    if not upgrades is Dictionary:
        return false
    for id in upgrades:
        if not upgrades[id] is bool or not upgrades[id]:
            return false
        if ECONOMY.FACILITY_UPGRADES.has(id):
            var spec: Dictionary = ECONOMY.FACILITY_UPGRADES[id]
            var dependency := str(spec["requires"])
            if completed<int(spec["returns"]) or (not dependency.is_empty() and not upgrades.has(dependency)):
                return false
        elif not ECONOMY.UPGRADES.has(id):
            return false
    return true

func _valid_period(period: Variant,completed: int,closed: bool) -> bool:
    if not period is Dictionary or not period.get("opening") is Dictionary:
        return false
    var legacy_size := 6 if closed else 5
    var recorded_size := 11 if closed else 9
    if period.has("equipment_transactions"):
        if not period.has("purchase_cost") or not _integer(period["equipment_transactions"],1,ECONOMY.MAX_TRANSACTIONS):
            return false
        recorded_size += 1
    # One sealed pack per pickup. Stored spares enter the stash immediately.
    # A pack fitted on the spot or taken during a run never enters it here.
    if period.has("reception"):
        var receipt: Variant = period["reception"]
        if not receipt is Dictionary or receipt.size()!=2 or not _integer(receipt.get("taken"),1,RECEPTION_PACKS):
            return false
        if not _integer(receipt.get("stored"),0,int(receipt.taken)) or int(receipt.taken)>int(period.get("equipment_transactions",0)):
            return false
        recorded_size += 1
    if period.has("delivered") or period.has("delivery_count"):
        if not period.has("purchase_cost") or not _integer(period.get("delivery_count"),1,ECONOMY.MAX_TRANSACTIONS):
            return false
        if not _valid_items(period.get("delivered"),false,MAX_COUNT*ECONOMY.MAX_TRANSACTIONS):
            return false
        var delivered_units := 0
        for count in period.delivered.values():
            delivered_units += int(count)
        if delivered_units<int(period.delivery_count):
            return false
        recorded_size += 2
    var craft_fields := ["craft_count","craft_consumed","craft_produced"]
    var has_crafts: bool = period.has("craft_count")
    for field in craft_fields:
        if period.has(field)!=has_crafts:
            return false
    if has_crafts:
        recorded_size += craft_fields.size()
        if not period.has("purchase_cost") or not _integer(period["craft_count"],1,ECONOMY.MAX_TRANSACTIONS):
            return false
        for field in ["craft_consumed","craft_produced"]:
            if not _valid_items(period[field],false,MAX_COUNT*ECONOMY.MAX_TRANSACTIONS) or period[field].is_empty():
                return false
            # Each completed recipe uses and produces at least one unit.
            # Validate booked terms rather than re-pricing old recipes.
            var total_units := 0
            for quantity in period[field].values():
                total_units += int(quantity)
            if total_units<int(period["craft_count"]):
                return false
    var has_receipts: bool = period.has("purchase_cost") and period.has("sale_income") and period.has("upgrade_cost") and period.has("repairs")
    if (has_receipts and period.size()!=recorded_size) or (not has_receipts and period.size()!=legacy_size):
        return false
    if closed and period.has("reward")!=has_receipts:
        return false
    var opening: Dictionary = period["opening"]
    if opening.size()!=4 or not _valid_items(opening.get("stash"),false) or not _valid_upgrades(opening.get("upgrades"),completed):
        return false
    if not _integer(opening.get("credits"),0,ECONOMY.MAX_CREDITS) or not _integer(opening.get("market_transactions"),0,ECONOMY.MAX_TRANSACTIONS):
        return false
    if not _integer(period.get("trades"),0,ECONOMY.MAX_TRANSACTIONS):
        return false
    # Cumulative trades can exceed the per-stack cap across multiple batches.
    for key in ["bought","sold","forfeited"]:
        if not _valid_items(period.get(key),false,MAX_COUNT*ECONOMY.MAX_TRANSACTIONS):
            return false
    if has_receipts:
        for key in ["purchase_cost","sale_income","upgrade_cost"]:
            if not _integer(period.get(key),0,MAX_BALANCE_VALUE):
                return false
        if not _valid_items(period["repairs"],false,MAX_COUNT*ECONOMY.MAX_TRANSACTIONS):
            return false
        if closed and not _integer(period.get("reward"),0,ECONOMY.MAX_CREDITS):
            return false
    return not closed or (_valid_items(period.get("staged"),false) and mass(period["staged"])<=STATE.CAPACITY_G-int(STATE.ITEMS[STATE.OBJECTIVE]["grams"]))

# Rebuild both balances independently from the opening, catalog and manifest.
# Use the same calculation for commit validation, disk reads and report rows.
func _reconcile(period: Dictionary,closing: Dictionary,staged: Dictionary,manifest: Dictionary,reward: int) -> Dictionary:
    var opening: Dictionary = period["opening"]
    var expected: Dictionary = opening["stash"].duplicate()
    var reception := {}
    var stored := int(period.get("reception",{}).get("stored",0))
    if stored>0:
        reception["batteries"] = stored
        _add_count(expected,"batteries",stored)
    var deliveries: Dictionary = period.get("delivered",{})
    for id in deliveries:
        _add_count(expected,id,int(deliveries[id]))
    var deposits := manifest.duplicate()
    deposits.erase(STATE.OBJECTIVE)
    var sale_income := 0
    var purchase_cost := 0
    var upgrade_cost := 0
    var catalog_repairs := {}
    var catalog_available := true
    var minimum_trades := 0
    var maximum_trades := 0
    for key in ["bought","sold"]:
        for id in period[key]:
            var quantity := int(period[key][id])
            minimum_trades += ceili(float(quantity)/MAX_COUNT)
            maximum_trades += quantity
            if key=="bought":
                if not ECONOMY.BUY.has(id):
                    catalog_available = false
                else:
                    purchase_cost += int(ECONOMY.BUY[id])*quantity
                _add_count(expected,id,quantity)
            else:
                if not ECONOMY.SELL.has(id):
                    catalog_available = false
                else:
                    sale_income += int(ECONOMY.SELL[id])*quantity
                _add_count(expected,id,-quantity)
    var trades := int(period["trades"])
    if trades<minimum_trades or trades>maximum_trades or not closing["upgrades"].has_all(opening["upgrades"].keys()):
        return {}
    # Legacy counter tracks all durable safehouse transactions.
    var transactions := int(opening["market_transactions"])+trades+int(period.get("craft_count",0))+int(period.get("equipment_transactions",0))+int(period.get("delivery_count",0))
    for id in closing["upgrades"]:
        if opening["upgrades"].has(id):
            continue
        transactions += 1
        if ECONOMY.UPGRADES.has(id):
            upgrade_cost += int(ECONOMY.UPGRADES[id]["cost"])
        elif ECONOMY.FACILITY_UPGRADES.has(id):
            var parts: Dictionary = ECONOMY.FACILITY_UPGRADES[id]["parts"]
            for part in parts:
                _add_count(catalog_repairs,part,int(parts[part]))
        else:
            catalog_available = false
    if transactions!=int(closing["market_transactions"]):
        return {}
    var has_receipts := period.has("purchase_cost")
    var repairs: Dictionary = period["repairs"].duplicate() if has_receipts else catalog_repairs
    if has_receipts:
        purchase_cost = int(period["purchase_cost"])
        sale_income = int(period["sale_income"])
        upgrade_cost = int(period["upgrade_cost"])
        catalog_available = true
    var craft_consumed: Dictionary = period.get("craft_consumed",{})
    var craft_produced: Dictionary = period.get("craft_produced",{})
    for id in craft_consumed:
        _add_count(expected,str(id),-int(craft_consumed[id]))
    for id in craft_produced:
        _add_count(expected,str(id),int(craft_produced[id]))
    for id in period["forfeited"]:
        _add_count(expected,id,-int(period["forfeited"][id]))
    if not _valid_items(expected,false):
        return {}
    for id in staged:
        if int(expected.get(id,0))<int(staged[id]):
            return {}
        _add_count(expected,id,-int(staged[id]))
    for id in deposits:
        _add_count(expected,id,int(deposits[id]))
    var inventory_without_repairs: Dictionary = expected.duplicate()
    for id in repairs:
        _add_count(expected,str(id),-int(repairs[id]))
    var terms_match: bool = expected.size()==closing["stash"].size()
    if terms_match:
        for id in expected:
            if int(expected[id])!=int(closing["stash"].get(id,0)):
                terms_match = false
                break
    if not terms_match and not has_receipts:
        # Early PR #80 snapshots recorded unit counts but not the terms used
        # for trades or repairs. Recover repair consumption from the exact
        # stock difference and mark its historical prices as unavailable.
        var inferred_repairs := {}
        var can_infer_repairs := true
        var installed_facilities := 0
        for id in closing["upgrades"]:
            if not opening["upgrades"].has(id) and ECONOMY.FACILITY_UPGRADES.has(id):
                installed_facilities += 1
        var all_ids := {}
        for id in inventory_without_repairs:
            all_ids[id] = true
        for id in closing["stash"]:
            all_ids[id] = true
        for id in all_ids:
            var before_repairs := int(inventory_without_repairs.get(id,0))
            var after_repairs := int(closing["stash"].get(id,0))
            if after_repairs>before_repairs:
                can_infer_repairs = false
                break
            if before_repairs>after_repairs:
                inferred_repairs[id] = before_repairs-after_repairs
        if not can_infer_repairs or (not inferred_repairs.is_empty() and installed_facilities==0) or not _valid_items(inferred_repairs,false):
            return {}
        repairs = inferred_repairs
        expected = closing["stash"].duplicate()
        catalog_available = false
        terms_match = true
    elif not terms_match:
        return {}
    # Before normalization the JSON reader supplies floats for whole counts.
    if expected.size()!=closing["stash"].size():
        return {}
    for id in expected:
        if int(expected[id])!=int(closing["stash"].get(id,0)):
            return {}
    var saved_reward := int(period.get("reward",reward))
    if saved_reward!=reward:
        return {}
    var net_change := sale_income-purchase_cost-upgrade_cost
    var catalog_credits_match := int(opening["credits"])+net_change+saved_reward==int(closing["credits"])
    if has_receipts and not catalog_credits_match:
        return {}
    if not has_receipts and not catalog_credits_match:
        catalog_available = false
    return {"has_activity":transactions!=int(opening["market_transactions"]) or not staged.is_empty() or not period["forfeited"].is_empty() or not manifest.is_empty(),
        "opening":opening["stash"],"closing":expected,"staged":staged,"deposited":deposits,"delivered":deliveries,"reception":reception,
        "bought":period["bought"],"sold":period["sold"],"repairs":repairs,"forfeited":period["forfeited"],"details_available":catalog_available,
        "craft_count":int(period.get("craft_count",0)),"craft_consumed":craft_consumed,"craft_produced":craft_produced,
        "opening_credits":int(opening["credits"]),"closing_credits":int(closing["credits"]),
        "reward":saved_reward,"sale_income":sale_income,"purchase_cost":purchase_cost,"upgrade_cost":upgrade_cost}

func _valid_balances(d: Dictionary) -> bool:
    if not d.has("balance"):
        return not d.has("last_balance")
    if int(d["version"])!=VERSION or not _valid_period(d["balance"],int(d["completed"]),false):
        return false
    if bool(d["active"])!=d.has("active_staged"):
        return false
    if _reconcile(d["balance"],d,d.get("active_staged",{}),{},0).is_empty():
        return false
    if not d.has("last_balance"):
        return true
    if int(d["completed"])<1 or not _valid_period(d["last_balance"],int(d["completed"])-1,true):
        return false
    var last: Dictionary = d["last_balance"]
    if last.has("reward") and int(last["reward"])!=int(d["last_reward"]):
        return false
    if d.has("last_accounting") and last["staged"]!=d["last_accounting"]["staged"]:
        return false
    return not _reconcile(last,d["balance"]["opening"],last["staged"],d["last_report"],int(d["last_reward"])).is_empty()

func balance_report(current: bool=false) -> Dictionary:
    if current and data.has("balance"):
        return _reconcile(data["balance"],data,data.get("active_staged",{}),{},0).duplicate(true)
    if not current and data.has("last_balance"):
        var last: Dictionary = data["last_balance"]
        return _reconcile(last,data["balance"]["opening"],last["staged"],data["last_report"],int(data["last_reward"])).duplicate(true)
    return {}

func _valid(value: Variant) -> bool:
    if not value is Dictionary:
        return false
    var d: Dictionary = value
    if d.has("field_history"):
        if not d.field_history is Dictionary:
            return false
        for map_id in d.field_history:
            var plan: Variant = d.field_history[map_id]
            if not map_id is String or map_id.is_empty() or not plan is Dictionary:
                return false
            if not plan.get("home") is String or not plan.get("records") is String or not plan.get("empty") is Array:
                return false
            if plan.home.is_empty() or plan.records.is_empty() or plan.records in plan.empty:
                return false
            for key in plan.empty:
                if not key is String:
                    return false
    if d.has("equipment"):
        var equipment: Variant = d["equipment"]
        if not equipment is Dictionary or equipment.size()!=2 or not _integer(equipment.get("flashlight_ms"),0,FLASHLIGHT_MS) or not _integer(equipment.get("harness_condition"),0,100):
            return false
    for key in ["version","revision","started","completed","abandoned","active","stash","last_report","last_run"]:
        if not d.has(key):
            return false
    if not _integer(d["version"],1,VERSION) or not _integer(d["revision"],0,MAX_RUNS*2+ECONOMY.MAX_TRANSACTIONS):
        return false
    for key in ["started","completed","abandoned","last_run"]:
        if not _integer(d[key],0,MAX_RUNS):
            return false
    if not d["active"] is bool:
        return false
    if int(d["started"])!=int(d["completed"])+int(d["abandoned"])+(1 if d["active"] else 0):
        return false
    var transactions := 0
    if int(d["version"])==VERSION:
        for key in ["credits","market_transactions","upgrades","last_reward"]:
            if not d.has(key):
                return false
        if not _integer(d["credits"],0,ECONOMY.MAX_CREDITS) or not _integer(d["market_transactions"],0,ECONOMY.MAX_TRANSACTIONS) or not _integer(d["last_reward"],0,ECONOMY.MAX_CREDITS):
            return false
        if (int(d["completed"])==0 and int(d["last_reward"])!=0):
            return false
        if not _valid_upgrades(d["upgrades"],int(d["completed"])):
            return false
        transactions = int(d["market_transactions"])
    else:
        for key in ["credits","market_transactions","upgrades","last_reward"]:
            if d.has(key):
                return false
    if int(d["revision"])!=int(d["started"])+int(d["completed"])+int(d["abandoned"])+transactions:
        return false
    if not _valid_items(d["stash"],false) or not _valid_items(d["last_report"],true):
        return false
    var report: Dictionary = d["last_report"]
    if d.has("active_staged") and (int(d["version"])!=VERSION or not d["active"] or not _valid_items(d["active_staged"],false) or mass(d["active_staged"])>STATE.CAPACITY_G-int(STATE.ITEMS[STATE.OBJECTIVE]["grams"])):
        return false
    if d.has("last_accounting"):
        if int(d["version"])!=VERSION or int(d["completed"])==0 or not _valid_accounting(d["last_accounting"],report):
            return false
    if not _valid_balances(d):
        return false
    if d.has("reception_taken") and not _integer(d.reception_taken,_known_desk_pickups(d),RECEPTION_PACKS):
        return false
    if int(d["completed"])==0:
        return report.is_empty() and int(d["last_run"])==0
    return int(report.get(STATE.OBJECTIVE,0))==1 and mass(report)<=STATE.CAPACITY_G and int(d["last_run"])>=1 and int(d["last_run"])<=int(d["started"])

func _path(slot: int) -> String:
    return prefix+"."+str(slot)+".json"

func _read(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path,FileAccess.READ)
    if file==null or file.get_length()>1048576:
        return {}
    var outer := JSON.new()
    var parse_result := outer.parse(file.get_as_text())
    file.close()
    if parse_result!=OK:
        return {}
    var raw: Variant = outer.data
    if not raw is Dictionary or not raw.get("payload") is String or not raw.get("sha256") is String:
        return {}
    var payload: String = raw["payload"]
    if payload.sha256_text()!=raw["sha256"]:
        return {}
    var inner := JSON.new()
    if inner.parse(payload)!=OK:
        return {}
    var candidate: Variant = inner.data
    if not _valid(candidate):
        return {}
    # JSON numbers may deserialize as floats. Canonicalize validated counters
    # so equality and stale-writer detection use exactly one representation.
    var normalized: Dictionary = candidate
    # Old versions kept only two periods of receipts. Preserve every known
    # pickup before a later return rotates either period out of the save.
    if normalized.has("reception_taken") or _known_desk_pickups(normalized)>0:
        normalized.reception_taken = int(normalized.get("reception_taken",_known_desk_pickups(normalized)))
    if not normalized.has("equipment"):
        normalized["equipment"] = EQUIPMENT_DEFAULT.duplicate()
    for key in EQUIPMENT_DEFAULT:
        normalized["equipment"][key] = int(normalized["equipment"][key])
    # Read old snapshots without rewriting them. The first successful
    # transaction writes a v2 inactive slot; no retroactive reward grant.
    if int(normalized["version"])==1:
        normalized["version"] = VERSION
        normalized["credits"] = 0
        normalized["market_transactions"] = 0
        normalized["upgrades"] = {}
        normalized["last_reward"] = 0
    for key in ["version","revision","started","completed","abandoned","last_run","credits","market_transactions","last_reward"]:
        normalized[key] = int(normalized[key])
    for field in ["stash","last_report"]:
        _normalize_counts(normalized[field])
    if normalized.has("active_staged"):
        _normalize_counts(normalized["active_staged"])
    if normalized.has("last_accounting"):
        for field in ACCOUNT_FIELDS:
            _normalize_counts(normalized["last_accounting"][field])
        if normalized["last_accounting"].has("stored"):
            _normalize_counts(normalized["last_accounting"]["stored"])
        if normalized["last_accounting"].has("drink_returns"):
            _normalize_counts(normalized["last_accounting"]["drink_returns"])
        if normalized["last_accounting"].has("meal_halves"):
            _normalize_counts(normalized["last_accounting"]["meal_halves"])
    for key in ["balance","last_balance"]:
        if not normalized.has(key):
            continue
        var period: Dictionary = normalized[key]
        period["trades"] = int(period["trades"])
        if period.has("reception"):
            _normalize_counts(period["reception"])
        for counter in ["credits","market_transactions"]:
            period["opening"][counter] = int(period["opening"][counter])
        _normalize_counts(period["opening"]["stash"])
        for field in ["bought","sold","forfeited","staged","repairs","craft_consumed","craft_produced","delivered"]:
            if period.has(field):
                _normalize_counts(period[field])
        for field in ["purchase_cost","sale_income","upgrade_cost","reward","craft_count","equipment_transactions","delivery_count"]:
            if period.has(field):
                period[field] = int(period[field])
    return normalized

func open_profile(path: String=default_profile(),memory_only: bool=false,inspect_only: bool=false) -> bool:
    craft_job.clear()
    read_only = inspect_only
    prefix = path
    ephemeral = memory_only
    active_slot = -1
    data = _empty()
    usable = true
    message = ""
    if ephemeral:
        return true
    var first := _read(_path(0))
    var second := _read(_path(1))
    if first.is_empty() and second.is_empty():
        if FileAccess.file_exists(_path(0)) or FileAccess.file_exists(_path(1)):
            usable = false
            message = "Recovery saves cannot be read. Existing files preserved; expeditions disabled."
            return false
        return true
    if not first.is_empty() and not second.is_empty() and int(first["revision"])==int(second["revision"]) and first!=second:
        usable = false
        message = "Conflicting recovery snapshots. Existing files preserved; expeditions disabled."
        return false
    if second.is_empty() or (not first.is_empty() and int(first["revision"])>=int(second["revision"])):
        data = first
        active_slot = 0
    else:
        data = second
        active_slot = 1
    var has_unreadable_sibling := (first.is_empty() and FileAccess.file_exists(_path(0))) or (second.is_empty() and FileAccess.file_exists(_path(1)))
    if has_unreadable_sibling:
        message = "One recovery snapshot was unreadable; using the surviving valid snapshot."
    var recovery_warning := message
    if bool(data["active"]) and read_only:
        message = "An expedition is active or interrupted. Storage preparation is disabled until the normal recovery flow resolves it."
        return true
    if bool(data["active"]):
        # Never restore an unfinished run at a different position or restore
        # consumed loadout. Record the lost expedition before accepting another.
        if not abandon_active():
            usable = false
            return false
        var recovery_action_message := message
        message = "An interrupted expedition was abandoned; previously secured supplies retained."
        if not recovery_warning.is_empty():
            message += " "+recovery_warning
        if not recovery_action_message.is_empty() and recovery_action_message!=recovery_warning:
            message += " "+recovery_action_message
    return true

func _commit(next: Dictionary) -> bool:
    if read_only:
        message = "Read-only recovery profile. No transaction applied."
        return false
    if not usable:
        return false
    next["revision"] = int(data["revision"])+1
    if not _valid(next):
        message = "Recovery transaction rejected: invalid progression state."
        return false
    if ephemeral:
        data = next
        message = ""
        return true
    # Detect a stale writer before changing an inactive slot. This is a
    # safety check, not a substitute for exclusive multi-process locking.
    var disk_a := _read(_path(0))
    var disk_b := _read(_path(1))
    var unreadable_a := disk_a.is_empty() and FileAccess.file_exists(_path(0))
    var unreadable_b := disk_b.is_empty() and FileAccess.file_exists(_path(1))
    var preserve_path := ""
    if active_slot<0:
        if FileAccess.file_exists(_path(0)) or FileAccess.file_exists(_path(1)):
            message = "Recovery data changed outside this session. Restart before continuing."
            return false
    else:
        var current := disk_a if active_slot==0 else disk_b
        var other := disk_b if active_slot==0 else disk_a
        # A restored backup may occupy both slots. Match open_profile: only
        # an identical sibling can share this revision. Recheck both on disk.
        var competing := not other.is_empty() and int(other["revision"])>=int(data["revision"]) and other!=data
        if current.is_empty() or current!=data or competing:
            message = "Recovery data changed or became unreadable. Restart before continuing."
            return false
        if (active_slot==0 and unreadable_b) or (active_slot==1 and unreadable_a):
            preserve_path = _unused_quarantine_path(_path(1-active_slot))
    var slot := 0 if active_slot!=0 else 1
    var destination := _path(slot)
    var temp := destination+".tmp"
    var payload := JSON.stringify(next)
    var file := FileAccess.open(temp,FileAccess.WRITE)
    if file==null:
        message = "Recovery save unavailable. Transaction not applied."
        return false
    file.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
    file.flush()
    var result := file.get_error()
    file.close()
    if result!=OK or _read(temp).is_empty():
        message = "Recovery save verification failed. Transaction not applied."
        return false
    # Only replace the inactive slot. The current valid slot is never removed.
    var dest_abs := ProjectSettings.globalize_path(destination)
    if not preserve_path.is_empty():
        if DirAccess.rename_absolute(dest_abs,ProjectSettings.globalize_path(preserve_path))!=OK:
            message = "Cannot preserve the unreadable recovery snapshot. Transaction not applied."
            return false
    elif FileAccess.file_exists(destination) and DirAccess.remove_absolute(dest_abs)!=OK:
        message = "Cannot replace older recovery snapshot. Transaction not applied."
        return false
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),dest_abs)!=OK:
        message = "Cannot publish recovery snapshot. Transaction not applied."
        if not preserve_path.is_empty():
            message += " The unreadable copy remains preserved at "+preserve_path+"."
        return false
    data = next
    active_slot = slot
    message = "Unreadable recovery snapshot preserved at "+preserve_path+"." if not preserve_path.is_empty() else ""
    return true

func _unused_quarantine_path(destination: String) -> String:
    var base := destination+".corrupt"
    var candidate := base
    var suffix := 1
    while FileAccess.file_exists(candidate) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(candidate)):
        candidate = base+"."+str(suffix)
        suffix += 1
    return candidate

func begin_run(loadout: Dictionary,map_id: String="",plan: Dictionary={}) -> bool:
    if not usable or bool(data["active"]) or not _valid_items(loadout,false) or mass(loadout)>STATE.CAPACITY_G-int(STATE.ITEMS[STATE.OBJECTIVE]["grams"]):
        message = "Cannot begin expedition with this loadout."
        return false
    var next := _transaction()
    var stash: Dictionary = next["stash"]
    for id in loadout:
        if int(stash.get(id,0))<int(loadout[id]):
            message = "Selected supplies no longer available."
            return false
        stash[id] = int(stash[id])-int(loadout[id])
        if int(stash[id])==0:
            stash.erase(id)
    next["started"] = int(next["started"])+1
    next["active"] = true
    next["active_staged"] = loadout.duplicate(true)
    # Record placement with the departure itself, even if the trip is later
    # interrupted. Avoid repeating that map's last house and empty set.
    if not map_id.is_empty():
        if not next.has("field_history"):
            next["field_history"] = {}
        next.field_history[map_id] = plan.duplicate(true)
    if not next.has("equipment"):
        next["equipment"] = EQUIPMENT_DEFAULT.duplicate()
    if bool(next["upgrades"].get("field_harness",false)):
        next["equipment"]["harness_condition"] = maxi(0,int(next["equipment"]["harness_condition"])-10)
    return _commit(next)

func equipment_state() -> Dictionary:
    return data.get("equipment",EQUIPMENT_DEFAULT).duplicate(true)

func harness_multiplier() -> float:
    # Read only: avoid deep-copying equipment on every physics tick.
    var equipment: Dictionary = data.get("equipment",EQUIPMENT_DEFAULT)
    return ECONOMY.stamina_multiplier(data.get("upgrades",{})) if int(equipment["harness_condition"])>0 else 1.0

# Debit before use. A crash cannot refill a battery; at most ten seconds of
# prepaid lighting are lost when the run ends. No per-frame disk writes.
func reserve_flashlight_charge() -> int:
    if not usable or read_only:
        return 0
    var equipment := equipment_state()
    var amount := mini(10000,int(equipment["flashlight_ms"]))
    if amount<=0:
        return 0
    var next := _transaction()
    equipment["flashlight_ms"] = int(equipment["flashlight_ms"])-amount
    next["equipment"] = equipment
    return amount if _commit_flashlight(next) else 0

# A charge change must not invalidate an ongoing meal. No kitchen recipe
# uses batteries. Only carry a current job across a successful save.
func _commit_flashlight(next: Dictionary) -> bool:
    next["balance"]["equipment_transactions"] = int(next["balance"].get("equipment_transactions",0))+1
    next["market_transactions"] = int(next["market_transactions"])+1
    var current_job: bool = not craft_job.is_empty() and craft_job["revision"]==data["revision"]
    if not _commit(next):
        return false
    if current_job:
        craft_job["revision"] = data["revision"]
    return true

# The starter packs belong to a save, independent of expedition receipts.
static func _known_desk_pickups(snapshot: Dictionary) -> int:
    var taken := 0
    for key in ["last_balance","balance"]:
        taken += int(snapshot.get(key,{}).get("reception",{}).get("taken",0))
    return mini(RECEPTION_PACKS,taken)

func reception_packs_left() -> int:
    return RECEPTION_PACKS-int(data.get("reception_taken",_known_desk_pickups(data)))

# Restore only the desk spares still accounted for in this recovery period.
# Never convert pre-existing storage into free-roam flashlight power.
func ready_reception_packs() -> int:
    if not usable or bool(data.active):
        return 0
    var period: Dictionary = data.get("balance",{})
    var count := int(period.get("reception",{}).get("stored",0))
    for spent in ["forfeited","sold","repairs","craft_consumed"]:
        count -= int(period.get(spent,{}).get("batteries",0))
    return clampi(count,0,int(data.stash.get("batteries",0)))

func take_reception_battery(run: STATE, staged: Dictionary, fit_now: bool) -> bool:
    var active := run.phase==STATE.Phase.ACTIVE
    if not usable or read_only or active!=bool(data.active) or reception_packs_left()<=0:
        message = "Reception batteries unavailable."
        return false
    if fit_now and int(equipment_state().flashlight_ms)>0:
        message = "A battery is already fitted."
        return false
    var next := _transaction()
    next.reception_taken = RECEPTION_PACKS-reception_packs_left()+1
    var receipt: Dictionary = next.balance.get("reception",{"taken":0,"stored":0})
    receipt.taken += 1
    next.balance["reception"] = receipt
    if fit_now:
        next.equipment = equipment_state()
        next.equipment.flashlight_ms = FLASHLIGHT_MS
    elif active:
        if run.weight_g()+int(STATE.ITEMS.batteries.grams)>STATE.CAPACITY_G:
            message = "Pack full. Make room for a spare battery."
            return false
    else:
        if int(next.stash.get("batteries",0))>=MAX_COUNT:
            message = "Battery storage full."
            return false
        _add_count(next.stash,"batteries",1)
        if STATE.edit_loadout(next.stash,staged,"batteries",1)==null:
            message = "Loadout full. Make room for a spare battery."
            return false
        receipt.stored += 1
    # The scene and carried goods change only after the durable write.
    if not _commit_flashlight(next):
        return false
    if active:
        _add_count(run.accounting_found,"batteries",1)
        _add_count(run.accounting_used if fit_now else run.pack,"batteries",1)
    elif not fit_now:
        _add_count(staged,"batteries",1)
    return true

# Never draw remotely from unselected storage or consume a protected stack.
func fit_carried_battery(run: STATE, staged: Dictionary, protected: Dictionary) -> bool:
    var active := run.phase==STATE.Phase.ACTIVE
    var stock := run.pack if active else staged
    if not usable or read_only or active!=bool(data.active) or protected.has("batteries"):
        return false
    if int(stock.get("batteries",0))<1 or int(equipment_state().flashlight_ms)>0:
        return false
    var next := _transaction()
    if not active:
        if int(next.stash.get("batteries",0))<int(stock.batteries):
            return false
        _add_count(next.stash,"batteries",-1)
        _add_count(next.balance.repairs,"batteries",1)
    next.equipment = equipment_state()
    next.equipment.flashlight_ms = FLASHLIGHT_MS
    if not _commit_flashlight(next):
        return false
    _add_count(stock,"batteries",-1)
    if active:
        _add_count(run.accounting_used,"batteries",1)
    return true

func equipment_service_error(id: String,selected: Dictionary={},protected: Dictionary={}) -> String:
    if not usable or read_only or bool(data.get("active",true)) or not EQUIPMENT_SERVICE.has(id):
        return "Equipment service unavailable."
    var equipment := equipment_state()
    if id=="flashlight" and int(equipment["flashlight_ms"])==FLASHLIGHT_MS:
        return "Battery already full."
    if id=="harness" and (not bool(data["upgrades"].get("field_harness",false)) or int(equipment["harness_condition"])==100):
        return "No worn field harness to repair."
    var spec: Dictionary = EQUIPMENT_SERVICE[id]
    for group in ["parts","tools"]:
        for item in spec[group]:
            if protected.has(item) or int(data["stash"].get(item,0))-int(selected.get(item,0))<int(spec[group][item]):
                return "Missing unselected, unlocked materials or reusable tool."
    return ""

func service_equipment(id: String,selected: Dictionary={},protected: Dictionary={}) -> bool:
    message = equipment_service_error(id,selected,protected)
    if not message.is_empty():
        return false
    var next := _transaction()
    var equipment := equipment_state()
    equipment["flashlight_ms" if id=="flashlight" else "harness_condition"] = FLASHLIGHT_MS if id=="flashlight" else 100
    next["equipment"] = equipment
    next["balance"]["equipment_transactions"] = int(next["balance"].get("equipment_transactions",0))+1
    for item in EQUIPMENT_SERVICE[id]["parts"]:
        var amount := int(EQUIPMENT_SERVICE[id]["parts"][item])
        next["stash"][item] = int(next["stash"][item])-amount
        if int(next["stash"][item])==0:
            next["stash"].erase(item)
        if next["balance"].has("repairs"):
            _add_count(next["balance"]["repairs"],str(item),amount)
    next["market_transactions"] = int(next["market_transactions"])+1
    return _commit(next)

# A delivery at the evidence desk can precede the records. Commit the
# stash and its receipt together before touching the player's carried items.
func deposit(run: STATE,items: Dictionary) -> bool:
    if not usable or read_only or not bool(data.active) or run.phase!=STATE.Phase.ACTIVE:
        return false
    if items.is_empty() or not _valid_items(items,false) or not run.accounting_snapshot().balanced or run.accounting_staged!=data.active_staged:
        message = "Choose supplies from your field pack. Service records must be filed."
        return false
    for id in items:
        if int(items[id])>int(run.pack.get(id,0)) or int(items[id])+int(data.stash.get(id,0))>MAX_COUNT:
            message = "Cannot store this quantity."
            return false
    var next := _transaction()
    var period: Dictionary = next.balance
    if not period.has("delivered"):
        period["delivered"] = {}
        period["delivery_count"] = 0
    var transfer := items.duplicate()
    for id in transfer:
        _add_count(next.stash,id,int(transfer[id]))
        _add_count(period.delivered,id,int(transfer[id]))
    period.delivery_count += 1
    next.market_transactions += 1
    if not _commit(next):
        return false
    for id in transfer:
        _add_count(run.pack,id,-int(transfer[id]))
        _add_count(run.accounting_stored,id,int(transfer[id]))
    return true

func settle(items: Dictionary,accounting: Dictionary={}) -> bool:
    if not usable or not bool(data["active"]) or not _valid_items(items,true) or int(items.get(STATE.OBJECTIVE,0))!=1 or mass(items)>STATE.CAPACITY_G:
        message = "Invalid extraction transaction."
        return false
    if not accounting.is_empty() and (not data.has("active_staged") or not _valid_accounting(accounting,items) or accounting["staged"]!=data["active_staged"]):
        message = "Recovery accounting does not reconcile. Transaction not applied."
        return false
    var next := data.duplicate(true)
    var stash: Dictionary = next["stash"]
    for id in items:
        if id!=STATE.OBJECTIVE:
            stash[id] = int(stash.get(id,0))+int(items[id])
    next["active"] = false
    next["completed"] = int(next["completed"])+1
    next["last_report"] = items.duplicate(true)
    next.erase("active_staged")
    next.erase("last_accounting")
    if not accounting.is_empty():
        next["last_accounting"] = accounting.duplicate(true)
    next["last_run"] = int(next["started"])
    next["credits"] = int(next["credits"])+ECONOMY.REWARD
    next["last_reward"] = ECONOMY.REWARD
    if data.has("balance"):
        next["last_balance"] = next["balance"]
        next["last_balance"]["staged"] = data["active_staged"].duplicate()
        if next["last_balance"].has("purchase_cost"):
            next["last_balance"]["reward"] = ECONOMY.REWARD
        next["balance"] = _new_balance(next)
    return _commit(next)

func abandon_active() -> bool:
    if not usable or not bool(data["active"]):
        return false
    var next := data.duplicate(true)
    next["active"] = false
    next["abandoned"] = int(next["abandoned"])+1
    if next.has("balance"):
        for id in next["active_staged"]:
            _add_count(next["balance"]["forfeited"],id,int(next["active_staged"][id]))
    next.erase("active_staged")
    return _commit(next)

# Quantity purchases/sales are one durable transaction, not a series of
# partially completed purchases. One-unit legacy callers are unchanged.
func market(action: String,id: String,quantity: int=1) -> bool:
    if not usable or bool(data.get("active",true)):
        message = "Safehouse transactions are unavailable during an expedition."
        return false
    if quantity<=0 or quantity>MAX_COUNT or (action=="upgrade" and quantity!=1):
        message = "Invalid transaction quantity."
        return false
    var next := _transaction()
    var stash: Dictionary = next["stash"]
    var credits := int(next["credits"])
    match action:
        "buy":
            if not ECONOMY.BUY.has(id) or credits<int(ECONOMY.BUY[id])*quantity or int(stash.get(id,0))+quantity>MAX_COUNT:
                message = "Purchase unavailable at this quantity."
                return false
            next["credits"] = credits-int(ECONOMY.BUY[id])*quantity
            stash[id] = int(stash.get(id,0))+quantity
        "sell":
            if not ECONOMY.SELL.has(id) or int(stash.get(id,0))<quantity:
                message = "Insufficient stored items for sale."
                return false
            if credits+int(ECONOMY.SELL[id])*quantity>ECONOMY.MAX_CREDITS:
                message = "Sale exceeds recovery credit limit."
                return false
            next["credits"] = credits+int(ECONOMY.SELL[id])*quantity
            stash[id] = int(stash[id])-quantity
            if int(stash[id])==0:
                stash.erase(id)
        "upgrade":
            if not ECONOMY.UPGRADES.has(id) or next["upgrades"].has(id) or credits<int(ECONOMY.UPGRADES[id]["cost"]):
                message = "Upgrade unavailable."
                return false
            next["credits"] = credits-int(ECONOMY.UPGRADES[id]["cost"])
            next["upgrades"][id] = true
        _:
            message = "Unknown safehouse transaction."
            return false
    if action in ["buy","sell"]:
        var period: Dictionary = next["balance"]
        period["trades"] = int(period["trades"])+1
        _add_count(period["bought" if action=="buy" else "sold"],id,quantity)
    next["market_transactions"] = int(next["market_transactions"])+1
    if next["balance"].has("purchase_cost"):
        if action=="buy":
            next["balance"]["purchase_cost"] = int(next["balance"]["purchase_cost"])+int(ECONOMY.BUY[id])*quantity
        elif action=="sell":
            next["balance"]["sale_income"] = int(next["balance"]["sale_income"])+int(ECONOMY.SELL[id])*quantity
        else:
            next["balance"]["upgrade_cost"] = int(next["balance"]["upgrade_cost"])+int(ECONOMY.UPGRADES[id]["cost"])
    return _commit(next)

# Consume the exact recipe and grant the permanent installation in one
# snapshot. Selected/locked items are excluded; no credit or reward changes.
func repair_facility(id: String,selected: Dictionary={},protected: Dictionary={}) -> bool:
    if not usable or read_only:
        message = "Recovery profile is unavailable or read-only."
        return false
    message = ECONOMY.facility_repair_error(data,id,selected,protected)
    if not message.is_empty():
        return false
    var next := _transaction()
    var stash: Dictionary = next["stash"]
    var parts: Dictionary = ECONOMY.FACILITY_UPGRADES[id]["parts"]
    for part in parts:
        stash[part] = int(stash[part])-int(parts[part])
        if int(stash[part])==0:
            stash.erase(part)
        if next["balance"].has("repairs"):
            _add_count(next["balance"]["repairs"],str(part),int(parts[part]))
    next["upgrades"][id] = true
    next["market_transactions"] = int(next["market_transactions"])+1
    return _commit(next)

# Caller supplies live station availability. Only completion commits stock.
func craft_preview(id: String,station: String,station_ready: bool,selected: Dictionary={},protected: Dictionary={}) -> Dictionary:
    if not usable or read_only or bool(data.get("active",true)):
        return {"ok":false,"reason":"profile_unavailable"}
    return CRAFT.plan(id,STATE.ITEMS,data["stash"],station,station_ready,selected,protected)

func start_craft(id: String,station: String,station_ready: bool,selected: Dictionary={},protected: Dictionary={}) -> bool:
    if not craft_job.is_empty():
        message = "A preparation job is already in progress."
        return false
    var plan := craft_preview(id,station,station_ready,selected,protected)
    if not bool(plan["ok"]):
        message = str(plan["reason"])
        return false
    craft_job = {"id":id,"station":station,"revision":int(data["revision"]),"remaining_ms":float(plan["duration_ms"])}
    message = ""
    return true

func cancel_craft() -> void:
    craft_job.clear()

func advance_craft(delta: float,station: String,station_ready: bool,selected: Dictionary={},protected: Dictionary={}) -> bool:
    if craft_job.is_empty():
        return false
    var id := str(craft_job["id"])
    var plan := craft_preview(id,station,station_ready,selected,protected)
    if not bool(plan["ok"]) or str(craft_job["station"])!=station or int(craft_job["revision"])!=int(data.get("revision",-1)):
        cancel_craft()
        message = "Preparation interrupted; no supplies used."
        return false
    if not is_finite(delta) or delta<=0.0:
        return false
    craft_job["remaining_ms"] = maxf(0.0,float(craft_job["remaining_ms"])-delta*1000.0)
    if float(craft_job["remaining_ms"])>0.0:
        return false
    # Clear before publication. A failed write requires a fresh job.
    cancel_craft()
    var next := _transaction()
    var period: Dictionary = next["balance"]
    if not period.has("purchase_cost"):
        message = "Earlier balance terms unavailable; complete a recovery first."
        return false
    if not period.has("craft_count"):
        period["craft_count"] = 0
        period["craft_consumed"] = {}
        period["craft_produced"] = {}
    for id_used in plan["consumed"]:
        _add_count(period["craft_consumed"],str(id_used),int(plan["consumed"][id_used]))
    for id_made in plan["produced"]:
        _add_count(period["craft_produced"],str(id_made),int(plan["produced"][id_made]))
    period["craft_count"] = int(period["craft_count"])+1
    next["stash"] = plan["stash_after"]
    next["market_transactions"] = int(next["market_transactions"])+1
    return _commit(next)
