extends RefCounted
## Keep the original prop transforms for carrying and inspecting food.
const FOOD_IDS := ["canned_beans", "smoked_sprats", "buckwheat", "juice", "pickled_cucumbers", "instant_noodles"]

static func fit(id: String, prop: Node3D) -> void:
    match id:
        "canned_beans":
            prop.rotation.y = -0.95
        "smoked_sprats":
            prop.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.013, 0, 0))
        "buckwheat":
            var axes := Basis(Vector3.BACK * 0.76, Vector3.LEFT, Vector3.DOWN)
            prop.transform = Transform3D(axes, Vector3(0.016, 0, 0))
        "juice":
            prop.rotation.y = 1.52
        "instant_noodles":
            prop.position.y = 0.014
            prop.rotation.y = -1.05
        "pickled_cucumbers":
            prop.position.y = -0.056
            prop.rotation.y = -1.05
