extends Node3D
## Read-only physical display. Quantities always come from the sole recovery
## profile owner. Four visible examples per item, exact count on each card.
const IDS := ["food_tin","water","bandage"]
var last_stock: Dictionary = {}

func refresh(stash: Dictionary) -> void:
    last_stock.clear()
    for id in IDS:
        var count := maxi(0,int(stash.get(id,0)))
        last_stock[id] = count
        var rack := get_node(id)
        for i in range(4):
            (rack.get_node("Unit"+str(i)) as Node3D).visible = i<count
        (rack.get_node("Count") as Label3D).text = "%s  x%d" % [str(rack.get_meta("caption")),count]

func _ready() -> void:
    refresh({})
