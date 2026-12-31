extends "res://scripts/levels/natural_player.gd"
## The steelwork, the grip animation and the capsule share tower-local coordinates.
## Every transition sweeps the standing player shape, including the step over the lip.
const Rack = preload("res://scripts/verbove/tower_spec.gd")
const Kit = preload("res://scripts/player/field_grip.gd")
const Sleeves = preload("res://scripts/player/crossroads_arms.gd")
const Steel = [
    preload("res://assets/audio/field_foley/metal_1.ogg"),
    preload("res://assets/audio/field_foley/metal_2.ogg"),
    preload("res://assets/audio/field_foley/metal_3.ogg"),
    preload("res://assets/audio/field_foley/metal_4.ogg")]
enum Step {WALK, MOUNT, ON_RUNGS, TO_ROOF, TO_GROUND}
@onready var tower: Node3D = $"../VillageDestinations/Tower"
@onready var expedition = $"../FieldExpedition"
var climbing: bool:
    get: return _step != Step.WALK
var _step := Step.WALK
var _mount_end := 0
var _return_down := false
var _release_direction := 0
var _last_rung := -1
var _old_slot := -1
var _old_stow := false
var _old_light := false
var _ring: AudioStreamPlayer3D
var _hands: Array[Node3D] = []
var _coats: Array[Node3D] = []
var _limbs: Node3D

func _ready() -> void:
    super._ready()
    arrival_reset.connect(_leave_ladder.bind(true))
    _ring = AudioStreamPlayer3D.new()
    _ring.name="BootOnSteel"
    _ring.bus=preload("res://scripts/levels/production_audio_mix.gd").INTERACTIONS
    _ring.volume_db=-10.
    _ring.max_polyphony=3
    add_child(_ring)
    _limbs = Node3D.new()
    _limbs.name="LadderGrips"
    _limbs.hide()
    add_child(_limbs)
    if DisplayServer.get_name()!="headless":
        for i in 2:
            _hands.append(Kit.hand(0))
            _coats.append(Kit.sleeve())
            _limbs.add_child(_hands[i])
            _limbs.add_child(_coats[i])
        Sleeves.prepare_visual(_limbs)

func _near_end() -> int:
    if not is_on_floor() or _teleported or not is_instance_valid(tower):
        return 0
    var p:=tower.to_local(global_position)
    if absf(p.x)<.94 and p.z>Rack.LADDER+.10 and p.z<3.64 and absf(p.y-Rack.BASE)<.46:
        return -1
    if absf(p.y-Rack.ROOF)<.17 and absf(p.x)<1.16 and p.z>-.51 and p.z<2.01:
        return 1
    return 0

func ladder_prompt() -> String:
    var interact: String=expedition.interact_hint
    if _step==Step.ON_RUNGS:
        if _return_down: return interact+"  Stop descent"
        var stick:="RS" if preferences.swap_sticks else "LS"
        var up: String=stick+" ↑" if expedition.gamepad_hints else expedition._binding_name("forward")
        var down: String=stick+" ↓" if expedition.gamepad_hints else expedition._binding_name("back")
        return "[%s]  Climb     [%s]  Descend     %s  Return to ground"%[up,down,interact]
    if climbing: return ""
    match _near_end():
        -1: return interact+"  Climb water tower"
        1: return interact+"  Take ladder down"
    return ""

func use_ladder() -> bool:
    if climbing:
        if _step==Step.ON_RUNGS:
            var y:=tower.to_local(global_position).y
            if y<=Rack.BASE+.32:
                _step=Step.TO_GROUND
            elif y>=Rack.TOP-.32:
                _step=Step.TO_ROOF
            else:
                _return_down=not _return_down
        return true
    # Commit stance/space queries on the next physics frame.
    _mount_end=_near_end()
    return _mount_end!=0

func _mount() -> void:
    if _near_end()!=_mount_end or not set_crouched(false):
        _mount_end=0
        return
    _release_actions()
    _release_direction=0
    _last_rung=-1
    _return_down=false
    _step=Step.MOUNT
    _old_slot=expedition.weapons.slot
    _old_stow=expedition.arms.stowed
    _old_light=flashlight.visible
    expedition.weapons.put_away()
    expedition.arms.set_stowed(true)
    $Head/FieldWatch.set_glancing(false)
    flashlight.hide()
    _reset_motion()
    _coyote=0.
    _takeoff_speed=0.
    _dip=0.
    _dip_vel=0.
    _step_follow_left=0.
    _was_on_floor=false
    _held_crouch=false
    jog_requested=false
    sprinting=false
    velocity=Vector3.ZERO
    _ring_at(0)

func _leave_ladder(reset:=false) -> void:
    _mount_end=0
    _release_direction=0
    if not climbing: return
    if not reset:
        _release_direction=1 if _step==Step.TO_ROOF else -1
        _ring_at(3)
    if _old_slot>=0 and not reset:
        expedition.weapons.select(_old_slot)
    else:
        expedition.arms.set_stowed(_old_stow)
        flashlight.visible=_old_light
    _step=Step.WALK
    _limbs.hide()
    _release_actions()
    _wait_for_jump_release=Input.is_action_pressed("ashfall_jump")
    _reset_motion()
    _follow_y=global_position.y
    velocity=Vector3.ZERO

func _axis() -> float:
    var amount:=Input.get_axis("ashfall_back","ashfall_forward")
    if preferences.gamepad:
        amount-=Input.get_vector("ashfall_move_left","ashfall_move_right","ashfall_move_up","ashfall_move_down",preferences.move_deadzone).y
    return clampf(amount,-1.,1.)

func _physics_process(delta: float) -> void:
    if _mount_end!=0 and not climbing and field_input_active(): _mount()
    if not climbing and _release_direction!=0:
        # Holding W through the transition must never walk the player off the roof.
        if _axis()*_release_direction>.05:
            if preferences.gamepad and field_input_active(): _pad_look(delta)
            _previous_feet=global_position
            velocity=Vector3.DOWN*1.5
            move_and_slide()
            if is_on_floor():
                _last_grounded_position=position
                _was_on_floor=true
            _follow_y=global_position.y
            return
        _release_direction=0
    if not climbing:
        super._physics_process(delta)
        return
    _previous_feet=global_position
    if not field_input_active(): return
    if preferences.gamepad: _pad_look(delta)
    if preferences.key_look:
        var aim:=Input.get_vector("ashfall_look_left","ashfall_look_right","ashfall_look_up","ashfall_look_down")
        _turn_view(aim*deg_to_rad(preferences.key_speed)*delta)
    var p:=tower.to_local(global_position)
    var face:=tower.global_rotation.y
    var rate:=1.-exp(-10.*delta)
    if _step==Step.MOUNT:
        rotation.y=lerp_angle(rotation.y,face,rate)
        pitch=lerpf(pitch,.15 if _mount_end<0 else -.42,rate)
        head.rotation.x=pitch
        var end:=Vector3(0,Rack.BASE if _mount_end<0 else Rack.TOP,Rack.FEET)
        if _toward(end,delta*2.08) and absf(angle_difference(rotation.y,face))<.095:
            _step=Step.ON_RUNGS
            _mount_end=0
    elif _step==Step.ON_RUNGS:
        rotation.y=face+clampf(angle_difference(face,rotation.y),-1.37,1.37)
        var axis:=_axis()
        if absf(axis)>.04: _return_down=false
        if _return_down: axis=-1.
        var speed:=Rack.SPEED if axis>0. else Rack.DESCENT
        var y:=clampf(p.y+axis*speed*delta*lerpf(1.,.82,_burden()),Rack.BASE,Rack.TOP)
        var rung:=int(floor((p.y-Rack.BASE)/Rack.PITCH))
        if rung!=_last_rung:
            _ring_at(rung)
            _last_rung=rung
        if _toward(Vector3(0,y,Rack.FEET),delta*2.1):
            if axis>0. and y>=Rack.TOP: _step=Step.TO_ROOF
            elif axis<0. and y<=Rack.BASE: _step=Step.TO_GROUND
    else:
        var roof:=_step==Step.TO_ROOF
        var exit:=Vector3(0,Rack.TOP if roof else Rack.BASE,Rack.LANDING if roof else 2.78)
        if _toward(exit,delta*2.07):
            _leave_ladder()
    _follow_y=global_position.y
    _update_grip()

func _toward(local: Vector3,distance: float) -> bool:
    var dest:=tower.to_global(local)
    move_and_collide((dest-global_position).limit_length(distance))
    return global_position.distance_squared_to(dest)<.000009

func _ring_at(i: int) -> void:
    _ring.stream=Steel[posmod(i,Steel.size())]
    _ring.pitch_scale=1.1 if i%2 else .95
    _ring.play()
    noise_made.emit(global_position,8.)

func _update_grip() -> void:
    if _hands.is_empty(): return
    var p:=tower.to_local(global_position)
    _limbs.visible=climbing and absf(p.z-Rack.FEET)<.14 and absf(p.x)<.2
    if not _limbs.visible: return
    # Each glove rests in world space while its partner reaches two rungs up.
    var cycle:=(p.y+1.18-Rack.FIRST_RUNG)/Rack.PITCH
    for i in 2:
        var side:=-1. if i==0 else 1.
        var anchor:=floorf((cycle-i)*.5)*2.+i
        var swing:=smoothstep(.38,1.38,cycle-anchor)
        var level:=Rack.FIRST_RUNG+Rack.PITCH*(anchor+2.*swing)
        var rail:=smoothstep(Rack.ROOF-.38,Rack.ROOF+.08,level)
        var grip:=Vector3(side*lerpf(Rack.GRIP,Rack.RAIL,rail),minf(level,Rack.RAIL_END-.06),Rack.LADDER+.084*sin(PI*swing)*(1.-rail))
        var pose:=Basis(Vector3.RIGHT,-.85)*Basis(Vector3.BACK,lerpf(-PI*.5,0.,rail))
        if i==0: pose=Basis.FLIP_X*pose
        _hands[i].global_transform=tower.global_transform*Transform3D(pose,grip)
        var wrist: Vector3=grip+pose*Kit.Equipment.WRISTS[0]
        var elbow:=p+Vector3(side*.267,1.016,.059)
        var reach:=Basis(Quaternion(Vector3.UP,wrist.direction_to(elbow))).scaled_local(Vector3(1.,wrist.distance_to(elbow)/.326,1.))
        _coats[i].global_transform=tower.global_transform*Transform3D(reach,wrist)
