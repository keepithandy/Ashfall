extends RefCounted
## One straight, grounded approach. The stripe is at z = 0, travel is toward -Z.
## Sample after the controller moves, independently of the HUD refresh rate.
const Player = preload("res://dev/labs/movement/movement_player.gd")
const Course = preload("res://dev/labs/movement/course.gd")
enum Phase { READY, APPROACH, COAST, STOPPED, INVALID }

var phase := Phase.READY
var result := {}
var reason := ""
var release := Vector2.ZERO
var release_speed := 0.0
var gait := ""
var ticks := 0
var elapsed := 0.0

func cancel(message: String) -> void:
    if phase == Phase.APPROACH or phase == Phase.COAST:
        phase = Phase.INVALID
        reason = message

func sample(player: Player, delta: float) -> void:
    if phase == Phase.STOPPED or phase == Phase.INVALID:
        return
    var at := Vector2(player.position.x, player.position.z)
    var velocity := player.get_real_velocity()
    var speed := Vector2(velocity.x, velocity.z).length()
    var input := Input.get_vector("ashfall_left", "ashfall_right", "ashfall_forward", "ashfall_back")
    if player.preferences.gamepad:
        input += Input.get_vector("ashfall_move_left", "ashfall_move_right",
            "ashfall_move_up", "ashfall_move_down", player.preferences.move_deadzone)
    if phase == Phase.READY:
        # Ignore the spawn drop, including when W is held through a retry.
        if not player.is_on_floor() or input.is_zero_approx() or not player.field_input_active():
            return
        phase = Phase.APPROACH
    if not player.field_input_active():
        cancel("Controls released")
    elif not player.is_on_floor():
        cancel("Left the ground")
    elif absf(at.x) + player.capsule.radius > Course.WIDTH * 0.5 or at.y < -Course.RUNOUT or at.y > player.spawn_position.z + 0.1:
        cancel("Outside the lane")
    elif not input.is_zero_approx():
        if phase == Phase.COAST:
            cancel("Moved before stopping")
        elif -velocity.z <= absf(velocity.x):
            cancel("Run toward the line")
        else:
            # Remember the last driven tick. The first neutral tick already
            # includes one step of braking and clears the sprint flag.
            release = at
            release_speed = speed
            gait = player.gait_name()
    else:
        phase = Phase.COAST
        ticks += 1
        elapsed += delta
        if speed < 0.01:
            phase = Phase.STOPPED
            result = {
                "speed": release_speed, "distance": at.distance_to(release),
                "time": elapsed, "ticks": ticks, "error": -at.y, "gait": gait,
            }
