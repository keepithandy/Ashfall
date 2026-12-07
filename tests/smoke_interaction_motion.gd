extends SceneTree
## Small independent physics test; no production environment assets needed.
const DOOR = preload("res://scripts/levels/crossroads_benchmark_door.gd")
const DRAWER = preload("res://scripts/levels/crossroads_drawer_motion.gd")
const MOTION = preload("res://scripts/levels/crossroads_interaction_motion.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool, why: String) -> void:
    checks += 1
    if not value:
        failures.append(why)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _shape(parent: CollisionObject3D, label: String, size: Vector3, at: Vector3, disabled: bool=false) -> CollisionShape3D:
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    hit.name = label
    hit.shape = box
    hit.position = at
    hit.disabled = disabled
    parent.add_child(hit)
    return hit

func _run() -> void:
    check(MOTION.eased(0.0)==0.0 and MOTION.eased(1.0)==1.0,"Easing endpoints changed")
    check(is_equal_approx(MOTION.eased(0.5),0.5),"Easing midpoint changed")
    check(MOTION.advance(0.0,true,0.3,2.0)==1.0 and MOTION.advance(1.0,false,0.3,2.0)==0.0,"Mechanical travel overshot")
    check(DRAWER.target_at("cabinet_Test",Vector3(0,1.16,0.275))=="cabinet_Test","Stock drawer target changed")
    check(DRAWER.target_at("cabinet_Test",Vector3(0,0.74,0.275))=="drawer_cabinet_Test_1","Middle drawer target missing")
    check(DRAWER.target_at("cabinet_Test",Vector3(0,0.32,0.49))=="drawer_cabinet_Test_0","Extended lower drawer target missing")
    check(DRAWER.target_at("cabinet_Test",Vector3(0,1.16,-0.275)).is_empty(),"Cabinet can be searched through rear")
    check(DRAWER.target_at("cabinet_Test",Vector3(0.52,1.16,0)).is_empty(),"Cabinet can be searched through side")
    var world := Node3D.new()
    root.add_child(world)
    var cabinet := StaticBody3D.new()
    cabinet.collision_layer = 1
    cabinet.collision_mask = 0
    _shape(cabinet,"BodyCollision",Vector3(1.05,1.52,0.55),Vector3(0,0.76,0))
    var drawer := Node3D.new()
    drawer.name = "Drawer2"
    drawer.position.y = 1.16
    cabinet.add_child(drawer)
    var extension := _shape(cabinet,"OpenDrawerCollision",Vector3(0.91,0.37,0.23),Vector3(0,1.16,0.365),true)
    cabinet.set_meta("drawer_open",false)
    cabinet.set_meta("drawer_moving",false)
    world.add_child(cabinet)
    var mechanism := DRAWER.new()
    cabinet.add_child(mechanism)
    var blocker := CharacterBody3D.new()
    blocker.collision_layer = 2
    blocker.collision_mask = 1
    _shape(blocker,"Block",Vector3(0.12,0.12,0.12),Vector3.ZERO)
    blocker.position = Vector3(0,1.16,0.42)
    world.add_child(blocker)
    await _frames(4)
    check(mechanism.request_toggle()=="Drawer blocked.","Drawer accepted occupied extension")
    check(extension.disabled and is_zero_approx(drawer.position.z) and not bool(cabinet.get_meta("drawer_open")),"Blocked request changed drawer state")
    blocker.position = Vector3(4,1.16,4)
    await _frames(4)
    check(mechanism.request_toggle()=="Drawer open.","Clear drawer failed to start")
    await _frames(5)
    check(drawer.position.z>0.0 and drawer.position.z<0.23,"Drawer did not animate")
    check(not extension.disabled and bool(cabinet.get_meta("drawer_moving")),"Sweep collision not reserved during opening")
    var mid := drawer.position.z
    check(mechanism.request_toggle()=="Drawer closed.","Mid-travel reversal rejected")
    check(is_equal_approx(drawer.position.z,mid),"Reversal snapped geometry")
    await _frames(24)
    check(extension.disabled and is_zero_approx(drawer.position.z) and not bool(cabinet.get_meta("drawer_moving")),"Reversed drawer did not finish closed")
    check(mechanism.request_toggle()=="Drawer open.","Drawer could not reopen")
    await _frames(24)
    check(is_equal_approx(drawer.position.z,0.23) and not extension.disabled and bool(cabinet.get_meta("drawer_open")),"Open endpoint mismatch")
    check(mechanism.request_toggle()=="Drawer closed.","Drawer did not accept closure")
    await _frames(5)
    check(not extension.disabled and drawer.position.z>0.0,"Drawer released collision before closing")
    await _frames(24)
    check(extension.disabled and is_zero_approx(drawer.position.z) and not bool(cabinet.get_meta("drawer_open")),"Closed endpoint mismatch")
    var lower := Node3D.new()
    lower.name = "Drawer0"
    lower.position.y = 0.32
    cabinet.add_child(lower)
    var lower_extension := _shape(cabinet,"OpenDrawerCollision0",Vector3(0.91,0.37,0.23),Vector3(0,0.32,0.365),true)
    var lower_mechanism := DRAWER.new()
    lower_mechanism.drawer_index = 0
    cabinet.add_child(lower_mechanism)
    await _frames(3)
    check(lower_mechanism.request_toggle()=="Drawer open.","Non-stock drawer did not open")
    await _frames(24)
    check(is_equal_approx(lower.position.z,0.23) and not lower_extension.disabled,"Non-stock drawer endpoint mismatch")
    check(extension.disabled and is_zero_approx(drawer.position.z) and not bool(cabinet.get_meta("drawer_open")),"Non-stock drawer altered stock drawer")
    lower_mechanism.request_toggle()
    await _frames(24)
    check(lower_extension.disabled and is_zero_approx(lower.position.z),"Non-stock drawer failed to close")
    # Generic metal leaf: exercise nonzero open yaw, lock and a character
    # entering the sweep after preflight. Never alter actual game entrances.
    var door := DOOR.new()
    door.position = Vector3(8,0,0)
    world.add_child(door)
    var leaf := AnimatableBody3D.new()
    leaf.sync_to_physics = false
    leaf.collision_layer = 1
    leaf.collision_mask = 0
    door.add_child(leaf)
    var door_hit := _shape(leaf,"CollisionShape3D",Vector3(1.19,2.32,0.07),Vector3(0.60,1.17,0))
    door.configure_leaf(leaf,door_hit,"door_entry_Test",-1.34,0.0)
    await _frames(4)
    check(door.opened and is_equal_approx(door.rotation.y,-1.34),"Authored nonzero open pose lost")
    check(str(leaf.get_meta("expedition_target"))=="door_entry_Test","Generic door ID missing")
    blocker.position = Vector3(8.60,1.17,0)
    await _frames(4)
    check(door.request_toggle()=="Door blocked.","Door accepted occupied closed endpoint")
    check(door.opened and not door.moving,"Blocked door moved")
    blocker.position = Vector3(4,1.16,4)
    await _frames(4)
    check(door.request_toggle()=="Closing door.","Generic door failed to close")
    await _frames(7)
    check(door.rotation.y>-1.34 and door.rotation.y<0.0,"Generic door snapped instead of animating")
    check(door.request_toggle()=="Door moving.","Moving door accepted duplicate action")
    blocker.position = Vector3(8.60,1.17,0)
    await _frames(48)
    check(door.moving and door.rotation.y<0.0,"Door closed through a late obstruction")
    blocker.position = Vector3(4,1.16,4)
    await _frames(48)
    check(not door.opened and not door.moving and is_zero_approx(door.rotation.y),"Door did not resume and close after obstruction cleared")
    door.locked = true
    check(door.request_toggle()=="Door locked." and not door.moving,"Locked closed door opened")
    door.locked = false
    check(door.request_toggle()=="Opening door.","Unlocked door did not open")
    await _frames(48)
    check(door.opened and not door.moving and is_equal_approx(door.rotation.y,-1.34),"Generic door did not restore original open pose")
    world.queue_free()
    await _frames(3)
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("ASHFALL_INTERACTION_ACCEPTANCE: PASS checks=",checks)
    quit(0 if failures.is_empty() else 1)
