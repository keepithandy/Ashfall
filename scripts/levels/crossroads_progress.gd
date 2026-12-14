extends RefCounted
## Versioned local recovery ledger. The active expedition is intentionally
## forfeited on process exit; a completed recovery is committed before UI
## acknowledgement. Two checked snapshots protect the previous valid save.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const VERSION := 2
const MAX_COUNT := 100000
const MAX_RUNS := 1000000
var data: Dictionary = {}
var prefix := "user://crossroads_progress_v1"
var ephemeral := false
var read_only := false
var active_slot := -1
var usable := false
var message := ""

func _empty() -> Dictionary:
    return {"version":VERSION,"revision":0,"started":0,"completed":0,"abandoned":0,"active":false,"stash":{},"last_report":{},"last_run":0,"credits":0,"market_transactions":0,"upgrades":{},"last_reward":0}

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
    if not detail is Dictionary or detail.size()!=ACCOUNT_FIELDS.size()+1 or detail.get("balanced")!=true:
        return false
    for field in ACCOUNT_FIELDS:
        if not detail.has(field) or not _valid_items(detail[field],field in ["found","held"]):
            return false
    if not detail["lost"].is_empty() or detail["held"]!=items or int(detail["found"].get(STATE.OBJECTIVE,0))!=1:
        return false
    var balance: Dictionary = {}
    for field in ACCOUNT_FIELDS:
        var sign := 1 if field in ["staged","found"] else -1
        for id in detail[field]:
            balance[id] = int(balance.get(id,0))+sign*int(detail[field][id])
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
    return {"opening":opening,"bought":{},"sold":{},"forfeited":{},"trades":0}

func _transaction() -> Dictionary:
    var next := data.duplicate(true)
    # Start observing old profiles at the first real transaction. Do not
    # infer any transactions from their historical manifest.
    if not next.has("balance"):
        next["balance"] = _new_balance(data)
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
    if not period is Dictionary or period.size()!=(6 if closed else 5) or not period.get("opening") is Dictionary:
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
    return not closed or (_valid_items(period.get("staged"),false) and mass(period["staged"])<=STATE.CAPACITY_G-int(STATE.ITEMS[STATE.OBJECTIVE]["grams"]))

# Rebuild both balances independently from the opening, catalog and manifest.
# Use the same calculation for commit validation, disk reads and report rows.
func _reconcile(period: Dictionary,closing: Dictionary,staged: Dictionary,manifest: Dictionary,reward: int) -> Dictionary:
    var opening: Dictionary = period["opening"]
    var expected: Dictionary = opening["stash"].duplicate()
    var deposits := manifest.duplicate()
    deposits.erase(STATE.OBJECTIVE)
    var sale_income := 0
    var purchase_cost := 0
    var upgrade_cost := 0
    var repairs := {}
    var minimum_trades := 0
    var maximum_trades := 0
    for key in ["bought","sold"]:
        for id in period[key]:
            var quantity := int(period[key][id])
            minimum_trades += ceili(float(quantity)/MAX_COUNT)
            maximum_trades += quantity
            if key=="bought":
                if not ECONOMY.BUY.has(id):
                    return {}
                purchase_cost += int(ECONOMY.BUY[id])*quantity
                _add_count(expected,id,quantity)
            else:
                if not ECONOMY.SELL.has(id):
                    return {}
                sale_income += int(ECONOMY.SELL[id])*quantity
                _add_count(expected,id,-quantity)
    var trades := int(period["trades"])
    if trades<minimum_trades or trades>maximum_trades or not closing["upgrades"].has_all(opening["upgrades"].keys()):
        return {}
    var transactions := int(opening["market_transactions"])+trades
    for id in closing["upgrades"]:
        if opening["upgrades"].has(id):
            continue
        transactions += 1
        if ECONOMY.UPGRADES.has(id):
            upgrade_cost += int(ECONOMY.UPGRADES[id]["cost"])
        else:
            var parts: Dictionary = ECONOMY.FACILITY_UPGRADES[id]["parts"]
            for part in parts:
                _add_count(repairs,part,int(parts[part]))
    var before_reward := int(opening["credits"])+sale_income-purchase_cost-upgrade_cost
    if transactions!=int(closing["market_transactions"]) or before_reward<0 or before_reward+reward!=int(closing["credits"]):
        return {}
    for spent in [repairs,period["forfeited"]]:
        for id in spent:
            _add_count(expected,id,-int(spent[id]))
    if not _valid_items(expected,false):
        return {}
    for id in staged:
        if int(expected.get(id,0))<int(staged[id]):
            return {}
        _add_count(expected,id,-int(staged[id]))
    for id in deposits:
        _add_count(expected,id,int(deposits[id]))
    # Before normalization the JSON reader supplies floats for whole counts.
    if expected.size()!=closing["stash"].size():
        return {}
    for id in expected:
        if int(expected[id])!=int(closing["stash"].get(id,0)):
            return {}
    return {"has_activity":transactions!=int(opening["market_transactions"]) or not staged.is_empty() or not period["forfeited"].is_empty() or not manifest.is_empty(),
        "opening":opening["stash"],"closing":expected,"staged":staged,"deposited":deposits,
        "bought":period["bought"],"sold":period["sold"],"repairs":repairs,"forfeited":period["forfeited"],
        "opening_credits":int(opening["credits"]),"closing_credits":int(closing["credits"]),
        "reward":reward,"sale_income":sale_income,"purchase_cost":purchase_cost,"upgrade_cost":upgrade_cost}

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
    if int(d["completed"])<1 or int(d["last_reward"])!=ECONOMY.REWARD or not _valid_period(d["last_balance"],int(d["completed"])-1,true):
        return false
    var last: Dictionary = d["last_balance"]
    if d.has("last_accounting") and last["staged"]!=d["last_accounting"]["staged"]:
        return false
    return not _reconcile(last,d["balance"]["opening"],last["staged"],d["last_report"],ECONOMY.REWARD).is_empty()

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
        if not _integer(d["credits"],0,ECONOMY.MAX_CREDITS) or not _integer(d["market_transactions"],0,ECONOMY.MAX_TRANSACTIONS) or not _integer(d["last_reward"],0,ECONOMY.REWARD):
            return false
        if int(d["last_reward"]) not in [0,ECONOMY.REWARD] or (int(d["completed"])==0 and int(d["last_reward"])!=0):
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
    for key in ["balance","last_balance"]:
        if not normalized.has(key):
            continue
        var period: Dictionary = normalized[key]
        period["trades"] = int(period["trades"])
        for counter in ["credits","market_transactions"]:
            period["opening"][counter] = int(period["opening"][counter])
        _normalize_counts(period["opening"]["stash"])
        for field in ["bought","sold","forfeited","staged"]:
            if period.has(field):
                _normalize_counts(period[field])
    return normalized

func open_profile(path: String="user://crossroads_progress_v1",memory_only: bool=false,inspect_only: bool=false) -> bool:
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
    if (first.is_empty() and FileAccess.file_exists(_path(0))) or (second.is_empty() and FileAccess.file_exists(_path(1))):
        message = "One recovery snapshot was unreadable; using the surviving valid snapshot."
    if bool(data["active"]) and read_only:
        message = "An expedition is active or interrupted. Storage preparation is disabled until the normal recovery flow resolves it."
        return true
    if bool(data["active"]):
        # Never restore an unfinished run at a different position or restore
        # consumed loadout. Record the lost expedition before accepting another.
        if not abandon_active():
            usable = false
            return false
        message = "An interrupted expedition was abandoned; previously secured supplies retained."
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
    if (disk_a.is_empty() and FileAccess.file_exists(_path(0))) or (disk_b.is_empty() and FileAccess.file_exists(_path(1))):
        message = "A recovery snapshot is unreadable. Existing files preserved; resolve the save before continuing."
        return false
    if active_slot<0:
        if FileAccess.file_exists(_path(0)) or FileAccess.file_exists(_path(1)):
            message = "Recovery data changed outside this session. Restart before continuing."
            return false
    else:
        var current := disk_a if active_slot==0 else disk_b
        var other := disk_b if active_slot==0 else disk_a
        if current.is_empty() or current!=data or (not other.is_empty() and int(other["revision"])>=int(data["revision"])):
            message = "Recovery data changed or became unreadable. Restart before continuing."
            return false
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
    if FileAccess.file_exists(destination) and DirAccess.remove_absolute(dest_abs)!=OK:
        message = "Cannot replace older recovery snapshot. Transaction not applied."
        return false
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),dest_abs)!=OK:
        message = "Cannot publish recovery snapshot. Transaction not applied."
        return false
    data = next
    active_slot = slot
    message = ""
    return true

func begin_run(loadout: Dictionary) -> bool:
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
    return _commit(next)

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
    next["upgrades"][id] = true
    next["market_transactions"] = int(next["market_transactions"])+1
    return _commit(next)
