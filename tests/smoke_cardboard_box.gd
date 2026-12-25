extends SceneTree
## godot --headless --path . --script res://tests/smoke_cardboard_box.gd
const CARDBOARD = preload("res://scripts/architecture/cardboard_box.gd")

func _initialize() -> void:
    var visual := MeshInstance3D.new()
    var wanted := Vector3(0.38, 0.23, 0.37)
    CARDBOARD.apply_to(visual,wanted)
    var actual := visual.mesh.get_aabb().size * visual.scale
    var valid := actual.is_equal_approx(wanted) and visual.material_override == CARDBOARD.MATERIAL
    visual.free()
    if not valid:
        push_error("Cardboard prop bounds or material mismatch")
        quit(1)
        return
    print("CARDBOARD_BOX_OK")
    quit(0)
