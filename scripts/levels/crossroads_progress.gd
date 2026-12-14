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

func _valid_items(items: Variant,allow_records: bool) -> bool:
    if not items is Dictionary:
        return false
    for id in items:
        if not STATE.ITEMS.has(id) or (id==STATE.OBJECTIVE and not allow_records) or not _integer(items[id],1,MAX_COUNT):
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
        if not _integer(d["credits"],0,ECONOMY.MAX_CREDITS) or not _integer(d["market_transactions"],0,ECONOMY.MAX_TRANSACTIONS) or not _integer(d["last_reward"],0,ECONOMY.REWARD) or not d["upgrades"] is Dictionary:
            return false
        if int(d["last_reward"]) not in [0,ECONOMY.REWARD] or (int(d["completed"])==0 and int(d["last_reward"])!=0):
            return false
        for id in d["upgrades"]:
            if not (ECONOMY.UPGRADES.has(id) or ECONOMY.FACILITY_UPGRADES.has(id)) or not d["upgrades"][id] is bool or not bool(d["upgrades"][id]):
                return false
        for id in ECONOMY.FACILITY_UPGRADES:
            if d["upgrades"].has(id):
                var spec: Dictionary = ECONOMY.FACILITY_UPGRADES[id]
                var dependency := str(spec["requires"])
                if int(d["completed"])<int(spec["returns"]) or (not dependency.is_empty() and not d["upgrades"].has(dependency)):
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
    var next := data.duplicate(true)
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
    return _commit(next)

func abandon_active() -> bool:
    if not usable or not bool(data["active"]):
        return false
    var next := data.duplicate(true)
    next["active"] = false
    next["abandoned"] = int(next["abandoned"])+1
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
    var next := data.duplicate(true)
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
    var next := data.duplicate(true)
    var stash: Dictionary = next["stash"]
    var parts: Dictionary = ECONOMY.FACILITY_UPGRADES[id]["parts"]
    for part in parts:
        stash[part] = int(stash[part])-int(parts[part])
        if int(stash[part])==0:
            stash.erase(part)
    next["upgrades"][id] = true
    next["market_transactions"] = int(next["market_transactions"])+1
    return _commit(next)
