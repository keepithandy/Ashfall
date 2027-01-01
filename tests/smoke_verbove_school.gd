extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_verbove_school.gd -- --verbove
## One arrival on the lane. All subsequent movement, including the return
## through both stairways, uses the field player's normal movement actions.
const LEVEL := "res://scenes/levels/verbove.tscn"
const Rain = preload("res://scripts/verbove/weather/rainfall.gd")
const LANE := Vector2(1.28,21.5)
const BIRCH := Vector2(1.28,14.)
const PATH := Vector2(.24,10.15)
const YARD := Vector2(2.5,-11.3)
const ROUTE := [
    ["School Lane to birch",BIRCH],
    ["birch to steps",PATH],
    ["main stairs up",Vector2(0.,6.9)],
    ["main entrance",Vector2(0.,4.1)],
    ["south corridor",Vector2(-6.6,4.1)],
    ["south classroom",Vector2(-6.6,-1.68)],
    ["aisle to board",Vector2(-11.55,-1.68)],
    ["return along aisle",Vector2(-6.6,-1.68)],
    ["south classroom exit",Vector2(-6.6,4.1)],
    ["staff doorway",Vector2(-2.5,4.1)],
    ["staff room",Vector2(-2.5,-1.4)],
    ["staff room exit",Vector2(-2.5,4.1)],
    ["north corridor",Vector2(6.6,4.1)],
    ["north classroom",Vector2(6.6,-3.7)],
    ["side opening to cloakroom",Vector2(2.5,-3.7)],
    ["service exit",Vector2(2.5,-6.6)],
    ["service stairs down",YARD],
    ["service stairs up",Vector2(2.5,-6.6)],
    ["service entrance",Vector2(2.5,-3.7)],
    ["side opening to classroom",Vector2(6.6,-3.7)],
    ["north classroom exit",Vector2(6.6,4.1)],
    ["cloakroom doorway",Vector2(2.5,4.1)],
    ["cloakroom from corridor",Vector2(2.5,-3.7)],
    ["cloakroom to corridor",Vector2(2.5,4.1)],
    ["central hall",Vector2(0.,4.1)],
    ["main exit",Vector2(0.,6.9)],
    ["main stairs down",PATH],
    ["steps to birch",BIRCH],
    ["birch to School Lane",LANE],
]
var world
var school: Node3D
var actor
var distance := 0.
var peak_rise := 0.
var peak_drop := 0.
var completed := 0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    _run.call_deferred()

func _run() -> void:
    create_timer(180.).timeout.connect(func(): push_error("School walk timed out"); quit(2))
    world = load(LEVEL).instantiate()
    var destinations: Node3D = world.get_node("VillageDestinations")
    school = destinations.get_node_or_null("VillageSchool")
    if school == null:
        push_error("Missing VillageDestinations/VillageSchool")
        world.free()
        quit(2)
        return
    root.add_child(world)
    current_scene = world
    while not world.has_meta("play_ready"):
        await process_frame
    actor = world.get_node("Player")
    if not _shelter():
        push_error("School roof survey does not match the playable building")
        quit(1)
        return
    var start := school.to_global(Vector3(LANE.x,0.,LANE.y))
    actor.set_arrival(world.land.here(Vector2(start.x,start.z),.15),school.global_rotation.y)
    for i in 24:
        await physics_frame
    if not actor.field_input_active() or not _arrived(LANE):
        push_error("School lane start failed at %s" % _feet())
    else:
        print("SCHOOL WALK start ",_feet())
        for stop: Array in ROUTE:
            if not await _walk(stop[0],stop[1]):
                break
            completed += 1
    var passed := completed == ROUTE.size()
    print("SCHOOL WALK ", "PASS" if passed else "FAIL", " ",completed,"/",ROUTE.size(),
        " legs, %.2f m, max rise %.3f m, max drop %.3f m per tick" % [distance,peak_rise,peak_drop])
    world.queue_free()
    await process_frame
    await process_frame
    quit(0 if passed else 1)

func _feet() -> Vector3:
    return school.to_local(actor.global_position)

func _arrived(target: Vector2) -> bool:
    var p := _feet()
    if not actor.is_on_floor() or Vector2(p.x,p.z).distance_to(target) > .19:
        return false
    if target in [LANE, BIRCH, PATH, YARD]:
        var at: Vector3 = actor.global_position
        return absf(at.y-world.land.surface_height_at(at.x,at.z)) < .13
    return absf(p.y) < .07

func _walk(label: String,target: Vector2) -> bool:
    var p := _feet()
    var offset := target-Vector2(p.x,p.z)
    var heading := offset.normalized()
    # Arrival faces down the school's -Z axis. A small second-axis input
    # corrects any braking error left over from the preceding leg.
    var lateral := "ashfall_right" if heading.x > 0. else "ashfall_left"
    var longitudinal := "ashfall_back" if heading.y > 0. else "ashfall_forward"
    if heading.x != 0.:
        Input.action_press(lateral,absf(heading.x))
    if heading.y != 0.:
        Input.action_press(longitudinal,absf(heading.y))
    var stalled := 0
    var airborne := 0
    var fault := ""
    var braking := 0
    for i in ceili(60.*(offset.length()/1.2+2.)):
        await physics_frame
        var next := _feet()
        var step := next-p
        var flat := Vector2(step.x,step.z)
        distance += flat.length()
        peak_rise = maxf(peak_rise,step.y)
        peak_drop = maxf(peak_drop,-step.y)
        p = next
        airborne = 0 if actor.is_on_floor() else airborne+1
        if airborne > 15 or absf(step.y) > .43 or flat.length() > .12:
            fault = "discontinuous travel"
            break
        if braking > 0:
            braking -= 1
            if braking == 0:
                break
            continue
        stalled = stalled+1 if flat.dot(heading) < .002 else 0
        if stalled > 32:
            fault = "stalled"
            break
        if (target-Vector2(p.x,p.z)).dot(heading) <= .18:
            Input.action_release(lateral)
            Input.action_release(longitudinal)
            braking = 18
    Input.action_release(lateral)
    Input.action_release(longitudinal)
    if not fault.is_empty() or not _arrived(target):
        push_error("FAIL %s %s at %s toward %s, grounded=%s" % [label,fault,p,target,actor.is_on_floor()])
        for i in actor.get_slide_collision_count():
            var hit: KinematicCollision3D = actor.get_slide_collision(i)
            print("  hit ",hit.get_collider().get_path()," normal ",hit.get_normal())
        return false
    print("PASS ",label," at ",p)
    return true

func _shelter() -> bool:
    for x: float in [-9., -2.5, 2.5, 9.]:
        for z: float in [-4., 0., 4.1]:
            if Rain.shelter(school.to_global(Vector3(x, 1.6, z))) < .99:
                return false
    for point in [LANE, YARD]:
        if Rain.shelter(school.to_global(Vector3(point.x, 1.6, point.y))) > .01:
            return false
    return true
