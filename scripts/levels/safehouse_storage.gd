extends RefCounted
## One source of truth: the existing recovery ledger. Preparation is a
## session-local reservation, not a withdrawal, purchase or deployment.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const PROGRESS = preload("res://scripts/levels/crossroads_progress.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
var profile := PROGRESS.new()
var selected: Dictionary = {}
var message := ""
var loaded := false

func refresh(path: String) -> bool:
    var previous: Dictionary = profile.data.duplicate(true)
    var previous_path: String = profile.prefix
    var ok: bool = profile.open_profile(path,false,true)
    var changed := loaded and (previous_path!=path or previous!=profile.data)
    loaded = true
    if changed or not can_prepare():
        selected.clear()
    message = profile.message
    if changed and can_prepare():
        message = "Recovery snapshot changed; staged loadout cleared. Review current stock."
    return ok

func can_prepare() -> bool:
    return profile.usable and not bool(profile.data.get("active",true))

func stash() -> Dictionary:
    if not profile.usable:
        return {}
    return (profile.data.get("stash",{}) as Dictionary).duplicate(true)

func limit_g() -> int:
    return STATE.CAPACITY_G-int(STATE.ITEMS[STATE.OBJECTIVE]["grams"])

func selected_g() -> int:
    return profile.mass(selected)

func available(id: String) -> int:
    return maxi(0,int(stash().get(id,0))-int(selected.get(id,0)))

func max_quantity(id: String) -> int:
    if not can_prepare() or not STATE.ITEMS.has(id) or id==STATE.OBJECTIVE:
        return 0
    var current := int(selected.get(id,0))
    var grams := int(STATE.ITEMS[id]["grams"])
    return current+mini(available(id),maxi(0,floori(float(limit_g()-selected_g())/float(grams))))

func set_quantity(id: String,quantity: int) -> bool:
    if not can_prepare() or not STATE.ITEMS.has(id) or id==STATE.OBJECTIVE or quantity<0:
        message = "Preparation unavailable or invalid item."
        return false
    var current := int(selected.get(id,0))
    if quantity==current:
        return true
    var next: Variant = STATE.edit_loadout(stash(),selected,id,quantity-current)
    if next==null:
        message = "Selection rejected: stock or reserved pack capacity exceeded."
        return false
    selected = next
    message = "Loadout staged — stored stock is unchanged."
    return true

func preset(key: String) -> bool:
    if not can_prepare() or not STATE.LOADOUT_PRESETS.has(key):
        message = "Preset unavailable."
        return false
    selected = STATE.preset_loadout(stash(),key)
    message = "Preset staged from owned supplies only."
    return true

func clear() -> void:
    selected.clear()
    message = "Staged loadout cleared; nothing withdrawn."
