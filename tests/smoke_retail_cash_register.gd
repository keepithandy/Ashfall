extends SceneTree
const REGISTER = preload("res://scenes/props/retail_cash_register.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var register := REGISTER.instantiate() as Node3D
    root.add_child(register)
    var keyboard := register.get_node_or_null("Keyboard")
    var keys := 0
    if keyboard!=null:
        for child in keyboard.get_children():
            if str(child.name).begins_with("Key_"):
                keys += 1
    var ok := keys==28 and register.has_node("ReceiptSlot") and register.has_node("CustomerDisplayGlass") and register.has_node("OperatorDisplayGlass") and register.has_node("DrawerLock")
    register.free()
    if not ok:
        push_error("Cash register authored components missing")
        quit(1)
        return
    print("RETAIL_CASH_REGISTER_OK")
    quit(0)
