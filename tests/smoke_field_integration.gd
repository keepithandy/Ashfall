extends "res://tests/smoke_crossroads.gd"

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    if DisplayServer.get_name()=="headless":
        OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    await _settle(30)
    await _inspect_expedition(level,level.get_node("Player"))
    for message in failures:
        push_error(message)
    print("ASHFALL_FIELD_INTEGRATION: ", "PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
