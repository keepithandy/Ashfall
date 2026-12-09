@tool
extends MeshInstance3D
## Drop this reusable scene into any map or select a different clump in Inspector.
const LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
@export_enum("Short verge","Meadow","Fence edge","Seed heads","Dry grass") var variant: int=1:
    set(value):
        variant = value
        if is_inside_tree():
            _refresh()
@export var low_detail: bool=false:
    set(value):
        low_detail = value
        if is_inside_tree():
            _refresh()
func _ready() -> void:
    _refresh()
func _refresh() -> void:
    mesh = LIBRARY.build(variant,low_detail)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
