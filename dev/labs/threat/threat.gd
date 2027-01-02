extends Node3D
## The carrier travels in world space. The model owns its local pose.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const Cut = preload("res://dev/labs/threat/patrol_turn.gd")
const Trail = preload("res://dev/labs/threat/patrol_trail.gd")
const PatrolSkin = preload("res://dev/labs/threat/patrol_skin.gd")
const Focus = preload("res://dev/labs/threat/patrol_focus.gd")
const Steps = preload("res://dev/labs/threat/patrol_steps.gd")
const Model = preload("res://scripts/levels/crossroads_threat_model.gd")
const SPEEDS := [0.0, Motor.RELAXED, 1.68, 2.80, Motor.RUN, 5.55]
const LABELS := ["Idle", "Walk", "Patrol", "Hurry", "Run", "Sprint"]
@onready var actor: Model = $Subject
@onready var hud := LabHud.new()
var cue := Focus.new()
var steps := Steps.new()
var cut := Cut.new()
@onready var trail := Trail.new()
var patrol := PatrolSkin.new()
var idle: Idle = patrol.idle
var carrier := Node3D.new()
## Zero keeps the inspection take repeatable. Other values stagger the
## first look, breathing and weight transfer for another actor.
@export var motion_seed := 0
var pace := 1
var previous := 1
enum Route { TREADMILL, CIRCUIT, STEER, TURNS }
const ROUTES := ["Treadmill","Figure eight","Free walk","Turn practice"]
var mode := Route.TREADMILL
var _old_title := ""
var playing := true
var slow := false
var velocity := Vector3.ZERO
var phase := 0.0
var contacts := 0
var balance_steps := 0
var route := 0.0
var _belt := 0.0
var _refresh := 0.0
var view := 0
@onready var detail := Camera3D.new()

func _ready() -> void:
    _old_title = get_window().title
    get_window().title = "NPC model Walks"
    add_child(carrier)
    add_child(trail)
    detail.name = "GripCamera"
    detail.near = .014
    add_child(detail)
    actor.reparent(carrier)
    actor.feet = steps
    actor.build()
    cue.bind(self)
    carrier.add_child(patrol)
    patrol.bind(actor)
    _reset_motion()
    $StudioStage.floor_material.shader = preload("res://dev/labs/threat/walk_floor.gdshader")
    _sync_floor()
    add_child(hud)
    hud.setup("NPC model Walks",_controls())
    hud.ui_toggled.connect(_guides)
    $Orbit.frame(Vector3(0,0.925,0),4.55,122.0,5.0)
    if "--stand-watch" in OS.get_cmdline_user_args():
        pace = 0
        $Orbit.frame(Vector3(0,.91,-.06),4.31,151.0,3.5)
    if "--turn-practice" in OS.get_cmdline_user_args():
        mode = Route.TURNS
        pace = SPEEDS.size()-1
        previous = pace
        $Orbit.frame(Vector3(0,.925,0),4.87,134.0,13.5)
    _readout()

func _reset_motion() -> void:
    cut.reset()
    trail.reset()
    idle.reset(motion_seed,patrol.kit.motion)
    patrol.smoke.reset()
    patrol.turn = 0.0
    patrol.run = 0.0
    patrol.braced = 0.0
    patrol.gaze.reset(motion_seed)
    patrol.presence.reset(motion_seed)

func _controls() -> String:
    return "1 Idle   2 Walk   3 Patrol   4 Hurry   5 Run   6 Sprint   I Stance   K Grip / sling   X Cigarette   Z Action view   C Sling   Q/E Look   H Noise   F Foley %s\nP Stop   T Route   R Turns   Arrows Steer   V View   B Face   S Slow   Space Pause   N Step   M Model   Drag / wheel   L Light   G Guides" % ("on" if cue.audible else "off")

func _exit_tree() -> void:
    get_window().title = _old_title

func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        patrol.gaze.glance(1.0,false)
        patrol.gaze.glance(-1.0,false)

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or event.echo:
        return
    if event.keycode in [KEY_Q,KEY_E]:
        patrol.gaze.glance(1.0 if event.keycode==KEY_Q else -1.0,event.pressed)
        return
    if not event.pressed:
        return
    match event.keycode:
        KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
            pace = event.keycode-KEY_1
            if pace>0:
                idle.cancel_pending()
                previous = pace
        KEY_I,KEY_K,KEY_X:
            patrol.show()
            actor.hide()
            pace = 0
            var pick := Idle.Action.STANCE if event.keycode==KEY_I else Idle.Action.KIT
            idle.request(Idle.Action.BREAK if event.keycode==KEY_X else pick)
        KEY_Z: _view(0 if view==4 else 4)
        KEY_F:
            cue.audible = not cue.audible
            hud.set_controls(_controls())
        KEY_H:
            cue.trigger(carrier)
        KEY_C:
            patrol.show()
            actor.hide()
            idle.toggle_carry(patrol.kit.motion)
            patrol.sync_pose(velocity.length())
        KEY_V: _view(0 if view==3 else (view+1)%3)
        KEY_B: _view(0 if view==3 else 3)
        KEY_M:
            _view(0)
            patrol.visible = not patrol.visible
            actor.visible = not patrol.visible
            if patrol.visible:
                patrol.sync_pose(velocity.length())
        KEY_P:
            pace = previous if pace==0 else 0
            if pace>0:
                idle.cancel_pending()
        KEY_SPACE: playing = not playing
        KEY_N:
            playing = false
            _advance(1.0/Engine.physics_ticks_per_second)
        KEY_S: slow = not slow
        KEY_T,KEY_R:
            mode = (mode+1)%3 if event.keycode==KEY_T else (Route.TREADMILL if mode==Route.TURNS else Route.TURNS)
            phase = 0.0
            contacts = 0
            balance_steps = 0
            actor.reset_pose()
            cue.reset_route()
            _reset_motion()
            route = 0.0
            _belt = 0.0
            carrier.transform = Transform3D.IDENTITY
            if mode==Route.CIRCUIT:
                carrier.rotation.y = -PI/4.0
            velocity = Vector3.ZERO
            _follow()
            _sync_floor()
        KEY_L: $StudioStage.cycle_lighting()
        KEY_G:
            $StudioStage.toggle_grid()
            _guides()
        _: return
    _readout()

# Inspection uses the actual world arms, even in the eye-level view.
# Leave Orbit alive so returning to it preserves the user's framing.
func _view(mode_index: int) -> void:
    view = mode_index
    if view==0:
        $Orbit.make_current()
    else:
        patrol.show()
        actor.hide()
        patrol.sync_pose(velocity.length())
        _update_view()
        detail.make_current()
    _guides()

func _guides(shown := true) -> void:
    trail.visible = shown and hud.visible and $StudioStage.grid_visible and view==0
    if trail.visible:
        trail.redraw()

func _update_view() -> void:
    if view==0:
        return
    if view==4:
        _action_view()
        return
    var chest := patrol.rig.get_bone_global_pose(patrol.joints.Chest)
    var body := patrol.global_transform*chest
    if view==3:
        var face: Vector3 = patrol.rig.get_bone_global_pose(patrol.joints.Head).origin
        var basis_ := carrier.global_basis*Basis(Vector3.UP,PI-.108)*Basis(Vector3.RIGHT,-.043)
        detail.near = .02
        detail.fov = 28.0
        var pivot := patrol.to_global(face+Vector3(0,-.026,-.052))
        detail.global_transform = Transform3D(basis_,pivot+basis_.z*.94)
        return
    if view==2:
        var eyes: Vector3 = patrol.rig.get_bone_global_pose(patrol.joints.Head).origin
        detail.near = .16
        detail.fov = 69.0
        detail.global_transform = Transform3D(body.basis*Basis(Vector3.RIGHT,-.935),
            patrol.global_transform*eyes+body.basis*Vector3(0,.028,-.116))
        return
    var t := patrol.kit.motion.time
    var front := smoothstep(.67,1.52,t)
    var close := smoothstep(1.68,2.38,t)
    var gun := patrol.kit.rifle.global_transform
    var center := gun*Vector3(0,-.022,lerpf(-.323,-.04,close))
    center += body.basis*Vector3(.068,.075,0)*(1.0-close)
    var yaw := lerpf(.32,2.35,front)+close*.33
    var basis_ := body.basis*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.19)
    detail.near = .014
    detail.fov = 39.0
    detail.global_transform = Transform3D(basis_,center+basis_.z*lerpf(1.045,.62,close))


# A separate inspection camera can follow both the lighting gesture and
# the floor contact. It never changes the framing of the user's orbit.
func _action_view() -> void:
    var low := 0.0
    var full := 0.0
    var close := 0.0
    if idle.action==Idle.Action.BREAK:
        var t := idle.age
        var a := idle.release_age
        close = smoothstep(.76,1.71,t)*(1.0-smoothstep(3.27,4.49,t))
        close += smoothstep(7.46,8.94,t)*(1.0-smoothstep(10.28,11.49,t))
        close += smoothstep(14.8,16.12,t)*(1.0-smoothstep(17.7,19.13,t))
        full = smoothstep(-1.03,-.13,a)*(1.0-smoothstep(.27,.73,a))
        low = smoothstep(.27,.73,a)*(1.0-smoothstep(2.26,3.0,a))
    elif idle.action==Idle.Action.STANCE:
        low = smoothstep(.0,.39,idle.age)*(1.0-smoothstep(.85,1.29,idle.age))
    var aim := Vector3(0,1.30,-.13)
    var span := 2.32
    if idle.action==Idle.Action.KIT and not idle.slung:
        aim += Vector3(-.15,-.105,-.22)*idle.carry
        span -= .55*idle.carry
    aim = aim.lerp(Vector3(.026,1.548,-.207),close)
    aim = aim.lerp(Vector3(.073,.80,-.145),full)
    aim = aim.lerp(Vector3(.043,.159,-.13),low)
    span = lerpf(lerpf(lerpf(span,1.014,close),3.52,full),1.24,low)
    var orientation := carrier.global_basis*Basis(Vector3.UP,deg_to_rad(155.0+38.0*close-19.0*low))*Basis(Vector3.RIGHT,-.069-.25*low)
    detail.fov = 32.0
    detail.near = .014
    detail.global_transform = Transform3D(orientation,carrier.to_global(aim)+orientation.z*span)

func _readout() -> void:
    var state := ("¼ speed" if slow else "Playing") if playing else "Paused"
    var support := "Left support" if actor.support_foot==0 else "Right support"
    if velocity.length()<0.03:
        support = "Standing" if actor.feet.stepping<0 else ("Turning" if actor.feet.turning else "Settling")
    elif actor.braking:
        support = "Braking"
    elif actor.feet.boots[0].planted and actor.feet.boots[1].planted:
        support = "Both feet"
    elif not actor.feet.boots[0].planted and not actor.feet.boots[1].planted:
        support = "Flight"
    var carry := patrol.kit.motion.label()
    if view!=0:
        carry += "  ·  " + ["Orbit","Grip","Eyes","Face","Action"][view]
    if cue.active:
        support = cue.label
    elif idle.action!=Idle.Action.WATCH:
        support = idle.label()
    elif pace>=3 and cut.effort>.54:
        support = "Cutting"
    elif view==3:
        support = "Watching ahead"
        if absf(patrol.gaze.focus.angle.x)>.20:
            support = "Looking left" if patrol.gaze.focus.angle.x>0 else "Looking right"
    elif support=="Standing" and absf(patrol.presence.load_side)>.45:
        support = "Weight left" if patrol.presence.load_side<0 else "Weight right"
    if trail.visible and trail.marked:
        support += "  ·  Peak overshoot %.2f m" % trail.overshoot
    hud.set_readout("%s   /   %s   /   %s   /   %s\n%.2f m/s     ·     %s     ·     %d steps" % [
        carry if patrol.visible else "Proxy",ROUTES[mode],LABELS[pace],state,velocity.length(),support,contacts+balance_steps])

func _physics_process(delta: float) -> void:
    if playing:
        _advance(delta*(0.25 if slow else 1.0))
        _refresh -= delta
        if _refresh<=0.0:
            _refresh = 0.05
            _readout()

func _follow() -> void:
    $Orbit.follow(carrier.position+Vector3.UP*0.925)

func _steer_input() -> Vector3:
    var horizontal := float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT))
    var forward := float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))
    var right: Vector3 = $Orbit.global_basis.x
    return (right*horizontal+Vector3.UP.cross(right)*forward).normalized()

# Anticipate the next segment of a known route. On free walk only the
# live input is available. This supplies a look direction, never a turn.
func _look_along(heading: Vector3, speed: float) -> Vector3:
    if cue.active or mode==Route.TREADMILL:
        return Vector3.ZERO
    if mode==Route.CIRCUIT and speed>.05:
        var arc := Vector2(3.6*cos(route),-3.6*cos(2.0*route))
        var ahead := route+.36*speed/maxf(arc.length(),.1)
        return Vector3(cos(ahead),0.0,-cos(2.0*ahead)).normalized()
    if mode==Route.TURNS and pace>=3:
        if route>1.84 and route<2.2:
            return Vector3.RIGHT
        if route>3.68 and route<4.05:
            return Vector3.FORWARD
        if route>6.83 and route<7.2:
            return Vector3.BACK
        if route>9.17 and route<9.5:
            return Vector3.FORWARD
    elif mode==Route.TURNS and pace>0:
        if route>1.84 and route<2.2:
            return Vector3.RIGHT
        if route>6.83 and route<8.81:
            return Vector3.BACK
        if (route>4.48 and route<6.0) or route>8.81:
            return Vector3.FORWARD
    return heading

func _advance(dt: float) -> void:
    var heading := Vector3.FORWARD
    var yaw := carrier.rotation.y
    if cue.active:
        heading = cue.respond(dt,carrier,velocity)
    elif mode==Route.TURNS and pace==0:
        heading = Vector3.ZERO
    elif mode==Route.TURNS and pace>=3:
        # The fast drill has two corners and a pair of running reversals.
        # Only a stand or noise command should ask for a full stop here.
        route = fposmod(route+dt,12.0)
        if route>=2.2 and route<4.05:
            heading = Vector3.RIGHT
        elif route>=7.2 and route<9.5:
            heading = Vector3.BACK
        carrier.rotation.y = Motor.facing(yaw,heading,dt)
    elif mode==Route.TURNS:
        # Repeat a moving corner, a planted turn, a reversal and a full
        # stop. The same steering and braking code drives free walk.
        route = fposmod(route+dt,10.0)
        heading = Vector3.ZERO
        if route>=0.6 and route<2.2:
            heading = Vector3.FORWARD
        elif route>=2.2 and route<3.7:
            heading = Vector3.RIGHT
        elif route>=4.8 and route<6.0:
            carrier.rotation.y = rotate_toward(yaw,0.0,1.45*dt)
        elif route>=6.0 and route<7.2:
            heading = Vector3.FORWARD
        elif route>=7.2 and route<8.9:
            heading = Vector3.BACK
        elif route>=9.0:
            carrier.rotation.y = rotate_toward(yaw,0.0,3.2*dt)
        if not heading.is_zero_approx():
            carrier.rotation.y = Motor.facing(yaw,heading,dt)
    elif mode==Route.STEER:
        heading = _steer_input()
        carrier.rotation.y = Motor.facing(yaw,heading,dt)
    elif mode==Route.CIRCUIT:
        var tangent := Vector3(3.6*cos(route),0,-3.6*cos(2.0*route))
        route = fposmod(route+velocity.length()*dt/tangent.length(),TAU)
        var point := Vector3(3.6*sin(route),0,-1.8*sin(2.0*route))
        heading = (point-carrier.position+tangent.normalized()*0.65).normalized()
        carrier.rotation.y = Motor.facing(yaw,heading,dt)
    var incoming := velocity
    var start := carrier.position
    # Walking can still use a planted pivot. An established run spends
    # momentum on a turn until the arrival of an explicit stop command.
    if pace>=3 and not cue.active and not heading.is_zero_approx() and velocity.length()>.33:
        velocity = cut.drive(velocity,heading,yaw,SPEEDS[pace],phase/Motor.CONTACT_SPACING,dt)
        carrier.rotation.y = cut.facing
        actor.braking = false
    else:
        cut.reset()
        _drive(dt,heading,yaw)
    _animate(dt,heading,yaw)
    if mode in [Route.TURNS,Route.STEER] and pace>=3 and not cue.active and not heading.is_zero_approx():
        trail.track(dt,start,carrier.position,incoming,heading)
    else:
        trail.reset()

func _drive(dt: float,heading: Vector3,yaw: float) -> void:
    # Brake in the old travel direction before pivoting into a reversal.
    if velocity.length()>0.35 and velocity.normalized().dot(heading)<-0.64:
        carrier.rotation.y = rotate_toward(yaw,carrier.rotation.y,1.5*dt)
    if velocity.length()<0.025 and not heading.is_zero_approx():
        var forward := Vector3.FORWARD.rotated(Vector3.UP,carrier.rotation.y)
        if forward.dot(heading)<0.84 or steps.stepping>=0:
            heading = Vector3.ZERO
    actor.braking = pace==0 or heading.is_zero_approx() or velocity.dot(heading)<-0.05
    var target := Motor.drive(velocity,heading,carrier.rotation.y,SPEEDS[pace],dt)
    var accel := 4.55 if target.length()>velocity.length() else 7.8
    # Easing down to patrol pace leaves another step for weight
    # acceptance. Keep the faster braking response for a stop or cut.
    if not actor.braking and velocity.length()>SPEEDS[pace] and velocity.normalized().dot(heading)>.93:
        accel = 4.15
    velocity = velocity.move_toward(target,accel*dt)
    # Lead the actual course a little. A requested turn can be far
    # ahead of the body's momentum, especially when braking to reverse.
    if not cue.active and velocity.length()>.15:
        var course := atan2(-velocity.x,-velocity.z)
        var lead := lerpf(.42,.14,smoothstep(.12,2.1,velocity.length()))
        var steering := rotate_toward(course,carrier.rotation.y,lead)
        carrier.rotation.y = rotate_toward(yaw,steering,5.3*dt)
    # Give a wide stopping step time to land before the pivot accelerates.
    if velocity.length()<.25 and not cue.active:
        var extent := maxf(steps.boots[0].anchor.length(),steps.boots[1].anchor.length())
        var limit := lerpf(5.3,1.36,smoothstep(.2,.364,extent))
        carrier.rotation.y = rotate_toward(yaw,carrier.rotation.y,limit*dt)

func _animate(dt: float,intended: Vector3,yaw: float) -> void:
    if mode!=Route.TREADMILL:
        carrier.position += velocity*dt
        _follow()
    else:
        _belt = fposmod(_belt+velocity.length()*dt,1.0)
    var speed := velocity.length()
    var turn := angle_difference(yaw,carrier.rotation.y)
    phase = steps.advance_phase(phase,speed,turn,dt,actor.braking)
    contacts += floori(phase/Motor.CONTACT_SPACING)
    phase = fmod(phase,Motor.CONTACT_SPACING)
    var parked := speed<.015 and absf(turn)<.0001 and (pace==0 or intended.is_zero_approx())
    idle.advance(dt,steps,patrol.kit.motion,parked,cue.active)
    var load := cut.brace*smoothstep(.4,1.48,speed)
    steps.bracing = move_toward(steps.bracing,load,dt*4.55)
    steps.prepare_pose(actor)
    actor.animate(dt,speed,pace>=4,false,contacts,phase,false,-1.0,0.0,
        turn,carrier.basis.transposed()*velocity*dt)
    patrol.kit.motion.advance(dt)
    var handling := patrol.kit.motion.time>0.0 and patrol.kit.motion.time<patrol.kit.motion.DURATION
    var settled := speed<.015 and (steps.stepping<0 or steps.stationed) and not steps.turning and absf(turn)<.0001
    patrol.presence.advance(dt,speed,turn/dt,settled,cue.active or handling,
        actor.support_foot,patrol.gaze.ribs.angle.x)
    steps.adjust_height(actor,phase/Motor.CONTACT_SPACING,dt,patrol.presence.offset)
    patrol.gaze.advance(dt,carrier.global_transform,speed,turn,_look_along(intended,speed),
        cue.target,cue.active or handling,idle.attention)
    patrol.braced = steps.bracing
    # The legs can take two short, grounded steps under a still-running
    # upper body. Do not unwind the elbows until the pace recovers or
    # the user actually asks for a stop.
    var drive := maxf(steps.running,.88*steps.bracing)
    if pace>=3 and not actor.braking and speed>.85:
        drive = maxf(drive,minf(.88,patrol.run))
    patrol.run = maxf(drive,patrol.run-5.75*dt)
    patrol.turn = lerpf(patrol.turn,clampf(turn/dt,-3.0,3.0),1.0-exp(-dt*9.0))
    cue.contacts(actor,speed,idle.action==Idle.Action.BREAK and idle.release_age>0.0 and idle.release_age<1.36)
    cue.gesture(idle,carrier.global_transform)
    if actor.feet.landed>=0:
        balance_steps += 1
    _sync_floor()
    patrol.smoke.advance(dt,idle,steps,carrier.global_transform)

func _sync_floor() -> void:
    if patrol.visible or idle.action==Idle.Action.BREAK:
        patrol.sync_pose(velocity.length())
    _update_view()
    $StudioStage.floor_mesh.position = carrier.position
    var floor_mat: ShaderMaterial = $StudioStage.floor_material
    floor_mat.set_shader_parameter("circuit",mode==Route.CIRCUIT)
    floor_mat.set_shader_parameter("belt",_belt)
    floor_mat.set_shader_parameter("left_boot",actor.ankles[0].global_position)
    floor_mat.set_shader_parameter("right_boot",actor.ankles[1].global_position)
