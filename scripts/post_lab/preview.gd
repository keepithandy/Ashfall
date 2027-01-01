extends RefCounted
## Paused inspection is camera-only. Never teleport the player, change the clock or spend a battery.
const SHOTS := {
    2:["W03",Vector3(7.6,2.18,18.69),Vector3(3.9,1.79,7.99),47.],
    3:["W03",Vector3(4.185,1.52,4.94),Vector3(5.74,1.08,8.113),72.],
    4:["N04",Vector3(3.21,1.37,17.45),Vector3(3.58,1.68,8.05),48.],
    5:["E01",Vector3(4.89,1.52,5.75),Vector3(1.25,1.04,7.78),68.],
    6:["W04",Vector3(9.1,2.5,23),Vector3(4.17,3.67,9),48.]
}
var world
var player
var field
var camera: Camera3D
var original: Camera3D
var lamp: SpotLight3D
var rig
var previous_mouse: Input.MouseMode
var hidden: Array[CanvasLayer] = []
var previous_mask: int
var looking := false
var cursor := Vector2.ZERO
var shot := 0
var full_map := false
var fly_speed := 3.
var shot_far: float

func begin(scene: Node3D, renderer: RefCounted) -> void:
    world = scene
    rig = renderer
    field = world.get_node("FieldExpedition")
    player = field.player
    original = field.camera
    previous_mouse = Input.mouse_mode
    player.controls_locked = true
    world.get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    for layer in [field.ui,field.field_overlay]:
        if is_instance_valid(layer) and layer.visible:
            hidden.append(layer)
            layer.hide()
    camera = Camera3D.new()
    camera.name = "LabCamera"
    camera.near = original.near
    camera.far = original.far
    camera.cull_mask = original.cull_mask
    world.add_child(camera)
    camera.make_current()
    # Preview light has the same shape but no visibility, equipment or power callbacks.
    lamp = rig.beam.duplicate(0)
    lamp.name = "LabLamp"
    camera.add_child(lamp)
    lamp.transform = original.global_transform.affine_inverse()*rig.beam.global_transform
    previous_mask = rig.beam.light_cull_mask
    rig.beam.light_cull_mask = 0
    rig.beam = lamp
    set_shot(0)

func end() -> void:
    stop_look()
    rig.beam = field.beam
    rig.beam.light_cull_mask = previous_mask
    lamp.hide()
    original.make_current()
    camera.queue_free()
    for layer in hidden:
        if is_instance_valid(layer): layer.show()
    hidden.clear()
    player.controls_locked = false
    Input.mouse_mode = previous_mouse
    world.get_tree().paused = false

func set_shot(index: int) -> void:
    if full_map: camera.far = shot_far
    shot = index
    if index==0:
        if camera.has_meta("verbove_survey"):
            camera.remove_meta("verbove_survey")
            camera.far=original.far
        camera.global_transform = original.global_transform
        camera.fov = original.fov
    elif world.has_method("verbove_shot"):
        world.verbove_shot(index,camera)
    elif index in [1,7]:
        var x: float = world.land.main_road_x(174.)
        camera.global_position = Vector3(x,world.land.surface_height_at(x,174.)+1.65,174.)
        camera.look_at(Vector3(world.land.main_road_x(148.),1.6,148.))
        camera.fov = 68.
        if index==7:
            camera.look_at(camera.global_position+Vector3(-.67,.085,-1.))
            camera.fov = 55.
    elif SHOTS.has(index):
        var spec: Array = SHOTS[index]
        var house: Node3D = world.get_node("Houses/"+spec[0])
        camera.global_position = house.to_global(spec[1])
        camera.look_at(house.to_global(spec[2]))
        camera.fov = spec[3]
    shot_far = camera.far
    set_full_map(full_map)

func set_full_map(enabled: bool) -> void:
    full_map = enabled
    camera.set_meta("full_map",enabled)
    camera.far = maxf(shot_far,10000.) if enabled else shot_far

func start_look(at: Vector2) -> void:
    looking = true
    cursor = at
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func turn(relative: Vector2) -> void:
    var amount := .002*camera.fov/70.
    camera.rotation = Vector3(clampf(camera.rotation.x-relative.y*amount,-1.55,1.55),camera.rotation.y-relative.x*amount,0.)

func movement_speed(boosted: bool) -> float:
    return fly_speed * (13. / 3.) if boosted else fly_speed

func fly(delta: float) -> void:
    if not looking: return
    var direction := Vector3(
        float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
        float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)),
        float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    var speed := movement_speed(Input.is_key_pressed(KEY_SHIFT))
    camera.global_position += camera.global_basis*direction.normalized()*speed*minf(delta,.05)

func stop_look() -> void:
    if looking:
        looking = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        camera.get_viewport().warp_mouse(cursor)

func pick(at: Vector2) -> float:
    var start := camera.project_ray_origin(at)
    var target := start + camera.project_ray_normal(at)*125.
    var q := PhysicsRayQueryParameters3D.create(start,target,0xffffffff,[player.get_rid()])
    var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
    if hit.is_empty(): return -1.
    return -camera.to_local(hit.position).z
