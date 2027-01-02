extends "res://tools/verbove/joinery.gd"
## St Michael's. The Blender model and its matching box colliders share the
## original finished-floor origin. Keep the loot IDs independent of the art.
const PARISH := preload("res://scenes/props/civic/st_michael.scn")
const STRUCTURE := preload("res://scenes/props/civic/st_michael_structure.scn")

func build() -> void:
    interior(8.76,16.72,2.128,"wood")
    root.add_child(PARISH.instantiate())
    root.add_child(STRUCTURE.instantiate())
    store("linen","AltarLinen",-2.716,-7.672)
    store("sideboard","Vestry",2.792,-7.675)
    store("entry","OfferingBox",3.53,6.45,-PI*.5)
    store("bench","CandleBox",-3.54,6.071,PI*.5)
