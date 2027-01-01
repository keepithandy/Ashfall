extends Node3D
## The carrier travels in world space. The model owns its local pose.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const PatrolSkin = preload("res://dev/labs/threat/patrol_skin.gd")
const Focus = preload("res://dev/labs/threat/patrol_focus.gd")
const Steps = preload("res://dev/labs/threat/patrol_steps.gd")
const Model = preload("res://scripts/levels/crossroads_threat_model.gd")
const SPEEDS := [0.0, Motor.RELAXED, 1.68, 2.80, Motor.RUN]
const LABELS := ["Idle", "Walk", "Patrol", "Hurry", "Run"]
@onready var actor: Model = $Subject
@onready var hud := LabHud.new()
var cue := Focus.new()
var steps := Steps.new()
var patrol := PatrolSkin.new()
var carrier := Node3D.new()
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
    detail.name = "GripCamera"
    detail.near = .014
    add_child(detail)
    actor.reparent(carrier)
    actor.feet = steps
    actor.build()
    cue.bind(self)
    carrier.add_child(patrol)
    patrol.bind(actor)
    $StudioStage.floor_material.shader = preload("res://dev/labs/threat/walk_floor.gdshader")
    _sync_floor()
    add_child(hud)
    hud.setup("NPC model Walks",_controls())
    $Orbit.frame(Vector3(0,0.925,0),4.55,122.0,5.0)
    if "--turn-practice" in OS.get_cmdline_user_args():
        mode = Route.TURNS
    _readout()

func _controls() -> String:
    return "1–5 Pace   C Sling   V View   H Noise   F Steps %s   P Stop   T Route   R Turns   Arrows   S Slow   Space Pause   N Step   M Model   Drag / Wheel Camera   L Light   G Grid" % ("on" if cue.audible else "off")

func _exit_tree() -> void:
    get_window().title = _old_title

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.keycode:
        KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
            pace = event.keycode-KEY_1
            if pace>0:
                previous = pace
        KEY_F:
            cue.audible = not cue.audible
            hud.set_controls(_controls())
        KEY_H:
            cue.trigger(carrier)
        KEY_C:
            patrol.show()
            actor.hide()
            patrol.kit.motion.slung = not patrol.kit.motion.slung
            patrol.sync_pose(velocity.length())
        KEY_V: _view((view+1)%3)
        KEY_M:
            _view(0)
            patrol.visible = not patrol.visible
            actor.visible = not patrol.visible
            if patrol.visible:
                patrol.sync_pose(velocity.length())
        KEY_P: pace = previous if pace==0 else 0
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
            patrol.turn = 0.0
            patrol.run = 0.0
            patrol.attention = 0.0
            patrol.listening = 0.0
            route = 0.0
            _belt = 0.0
            carrier.transform = Transform3D.IDENTITY
            if mode==Route.CIRCUIT:
                carrier.rotation.y = -PI/4.0
            velocity = Vector3.ZERO
            _follow()
            _sync_floor()
        KEY_L: $StudioStage.cycle_lighting()
        KEY_G: $StudioStage.toggle_grid()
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

func _update_view() -> void:
    if view==0:
        return
    var chest := patrol.rig.get_bone_global_pose(patrol.joints.Chest)
    var body := patrol.global_transform*chest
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
        carry += "  ·  " + ("Grip" if view==1 else "Eyes")
    if cue.active:
        support = cue.label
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

func _advance(dt: float) -> void:
    var heading := Vector3.FORWARD
    var yaw := carrier.rotation.y
    if cue.active:
        heading = cue.respond(dt,carrier,velocity)
    elif mode==Route.TURNS and pace==0:
        heading = Vector3.ZERO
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
    velocity = velocity.move_toward(target,accel*dt)
    if mode!=Route.TREADMILL:
        carrier.position += velocity*dt
        _follow()
    else:
        _belt = fposmod(_belt+velocity.length()*dt,1.0)
    var speed := velocity.length()
    var turn := angle_difference(yaw,carrier.rotation.y)
    phase = steps.advance_phase(phase,speed,turn,dt)
    contacts += floori(phase/Motor.CONTACT_SPACING)
    phase = fmod(phase,Motor.CONTACT_SPACING)
    actor.animate(dt,speed,pace==4,false,contacts,phase,false,-1.0,0.0,
        turn,carrier.basis.transposed()*velocity*dt)
    steps.adjust_height(actor,phase/Motor.CONTACT_SPACING,dt)
    patrol.attention = cue.gaze
    patrol.listening = move_toward(patrol.listening,1.0 if cue.active else 0.0,dt*4.6)
    patrol.run = steps.running
    patrol.turn = lerpf(patrol.turn,clampf(turn/dt,-3.0,3.0),1.0-exp(-dt*9.0))
    patrol.kit.motion.advance(dt)
    cue.contacts(actor,speed)
    if actor.feet.landed>=0:
        balance_steps += 1
    _sync_floor()

func _sync_floor() -> void:
    if patrol.visible:
        patrol.sync_pose(velocity.length())
    _update_view()
    $StudioStage.floor_mesh.position = carrier.position
    var floor_mat: ShaderMaterial = $StudioStage.floor_material
    floor_mat.set_shader_parameter("circuit",mode==Route.CIRCUIT)
    floor_mat.set_shader_parameter("belt",_belt)
    floor_mat.set_shader_parameter("left_boot",actor.ankles[0].global_position)
    floor_mat.set_shader_parameter("right_boot",actor.ankles[1].global_position)
