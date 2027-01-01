extends RefCounted

func build(k) -> void:
    # Light from the rear window falls across the writer's left shoulder.
    # The drawer pedestal is on the doorway side of the desk.
    k.reuse("office_desk", Vector3(-0.55, 0, -3.38), -PI / 2.0)
    k.reuse("wooden_dining_chair", Vector3(-1.36, 0, -3.68), deg_to_rad(72.0))
    k.reuse("bookshelf", Vector3(-4.54, 0, -0.97), PI / 2.0)
