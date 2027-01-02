extends RefCounted
## Extra contacts for this model. Like the rifle, every prop is fitted in
## wrist space once, then follows the visible hand after two-link IK.
const Grip = preload("res://scripts/equipment/hand_grip.gd")
const Kit = preload("res://dev/labs/threat/patrol_kit.gd")
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const MOUTH := Vector3(.006,-.0336,-.1115)
const PINCH := Vector3(-.023,-.179,-.024)
const FILTER := PINCH-Vector3.RIGHT*.026
const WICK := Vector3(.037,-.108,-.072)
const WEB := Vector3(-.041,-.112,-.005)
var influence := Vector2.ZERO
var targets: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY]
var poles := PackedVector3Array([Vector3.LEFT,Vector3.RIGHT])
var mouth := Vector3.ZERO
var forward := Vector3.FORWARD
var drag := 0.0
var wheel := 0.0
var pickup := Vector2.ZERO
var inhale := 0.0
var exhale := 0.0
var _pinch: Grip.Pose
var _flick: Grip.Pose
var _lighter: Grip.Pose
var _strike: Grip.Pose
var _strap: Grip.Pose
var _right: Grip
var _left: Grip

# Each row describes four joints measured from the wrist in mm. The
# cigarette sits between the two extended distal phalanges, with the
# other fingers tucked away from the face.
func _build(hand: Grip, left: bool, row: PackedVector3Array) -> Grip.Pose:
    row = row.duplicate()
    for i in row.size():
        row[i] *= .001
    return hand.prepare(Grip.Contact.new(left,Transform3D.IDENTITY,row))

func bind(left: Grip, right: Grip) -> void:
    _right = right
    _left = left
    var fingers := PackedVector3Array([
        Vector3(-5,-41,-31), Vector3(-28,-66,-38), Vector3(-53,-94,-30), Vector3(-60,-120,-13),
        Vector3(-11,-114,-39), Vector3(-13,-144,-37), Vector3(-23,-169,-36), Vector3(-39,-195,-34),
        Vector3(-5,-116,-9), Vector3(-11,-155,-12), Vector3(-25,-182,-12), Vector3(-46,-206,-14),
        Vector3(-5,-111,13), Vector3(-18,-142,11), Vector3(-44,-154,9), Vector3(-72,-142,5),
        Vector3(-11,-102,35), Vector3(-20,-123,33), Vector3(-39,-129,29), Vector3(-58,-117,26)])
    _pinch = _build(right,false,fingers)
    fingers[6] = Vector3(-11,-170,-47)
    fingers[7] = Vector3(-12,-199,-55)
    fingers[10] = Vector3(-17,-185,.0)
    fingers[11] = Vector3(-24,-216,7)
    _flick = _build(right,false,fingers)
    fingers = PackedVector3Array([
        Vector3(5,-41,-31), Vector3(23,-61,-52), Vector3(37,-88,-73), Vector3(37,-118,-74),
        Vector3(11,-114,-39), Vector3(36,-130,-39), Vector3(57,-115,-39), Vector3(58,-86,-39),
        Vector3(5,-116,-9), Vector3(36,-139,-10), Vector3(60,-118,-11), Vector3(58,-87,-13),
        Vector3(5,-111,13), Vector3(36,-127,15), Vector3(57,-107,16), Vector3(53,-78,16),
        Vector3(11,-102,35), Vector3(32,-112,35), Vector3(48,-101,35), Vector3(47,-79,35)])
    _lighter = _build(left,true,fingers)
    fingers[2] = Vector3(44,-88,-68)
    fingers[3] = Vector3(45,-116,-58)
    _strike = _build(left,true,fingers)
    _strap = _build(right,false,PackedVector3Array([
        Vector3(-5,-41,-31), Vector3(-31,-61,-39), Vector3(-53,-89,-32), Vector3(-65,-115,-19),
        Vector3(-11,-114,-39), Vector3(-25,-140,-34), Vector3(-47,-136,-20), Vector3(-56,-108,-14),
        Vector3(-5,-116,-9), Vector3(-29,-147,-6), Vector3(-54,-129,-3), Vector3(-55,-97,-3),
        Vector3(-5,-111,13), Vector3(-27,-138,16), Vector3(-53,-126,17), Vector3(-56,-96,15),
        Vector3(-11,-102,35), Vector3(-26,-119,36), Vector3(-44,-115,36), Vector3(-53,-95,30)]))

func _frame(outward: Vector3, back: Vector3) -> Basis:
    var x := outward.normalized()
    var y := back.slide(x).normalized()
    return Basis(x,y,x.cross(y))

func _beat(t: float, a: float,b: float,c: float,d: float) -> float:
    return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

func sample(idle: Idle, kit: Kit, body: Transform3D, face: Transform3D) -> void:
    influence = Vector2.ZERO
    mouth = face*MOUTH
    forward = -face.basis.z
    drag = 0.0
    wheel = 0.0
    inhale = 0.0
    pickup = Vector2.ZERO
    exhale = 0.0
    if idle.action==Idle.Action.KIT and idle.slung:
        var palm := body.basis*_frame(Vector3(.31,.07,-.95),Vector3(.69,-.69,.04))
        var wrist := kit.strap_point-palm*WEB
        wrist += body.basis*Vector3(.074,-.045,-.142)*(1.0-idle.reach)
        targets[1] = Transform3D(palm,wrist)
        influence.y = idle.reach
        poles[1] = body.basis*Vector3(.61,-1.0,.17)
        _right.apply(_strap,idle.squeeze,idle.reach*.26,idle.reach*.59)
    elif idle.action==Idle.Action.BREAK:
        _smoking(idle,body,face)

func _smoking(idle: Idle, body: Transform3D, face: Transform3D) -> void:
    var t := idle.age
    var after := idle.release_age
    influence.y = _beat(t,.09,.78,idle.release_at+.23,idle.release_at+.87)*idle.influence
    influence.x = _beat(t,.44,1.14,3.94,4.61)*idle.influence
    var pinch := _beat(t,.52,.84,idle.release_at+.19,idle.release_at+.62)*idle.influence
    if idle.release_at<Idle.RELEASE:
        t = minf(t,idle.release_at-.88)
    var open := smoothstep(-.057,.08,after)
    var loose := _pinch
    if open>0.0:
        loose = _transition(_pinch,_flick,open)
    _right.apply(loose,pinch,.29*influence.y)
    wheel = _beat(t,1.95,2.082,2.56,2.95)
    var thumb := _transition(_lighter,_strike,wheel) if wheel>0.0 else _lighter
    _left.apply(thumb,_beat(t,.85,1.15,3.83,4.12)*idle.influence,.25*influence.x)
    drag = _beat(t,1.001,1.79,3.15,4.32)+_beat(t,8.00,8.98,10.32,11.42)+_beat(t,15.23,16.22,17.66,18.95)
    inhale = smoothstep(.76,1.0,drag)*idle.influence
    exhale = (1.0-smoothstep(-1.04,-.56,after))*(_beat(t,3.57,3.98,4.69,5.31)+_beat(t,11.02,11.38,12.2,12.74)+_beat(t,18.36,18.81,19.53,20.17))*idle.influence
    var palm := face.basis*_frame(Vector3(-.38,-.051,-.93),Vector3(.646,-.774,-.24))
    var lips := Transform3D(palm,mouth-palm*FILTER)
    # The filter and striker start just inside the two pouch openings.
    # Withdraw vertically before either hand arcs toward the face.
    var angle := _frame(Vector3(.045,-.477,-.884),Vector3(.985,-.154,.112))
    var pocket := Transform3D(angle,Vector3(.075,1.241,-.191)-angle*PINCH)
    pocket.origin += Vector3(.018,.105,-.031)*smoothstep(.818,1.073,t)
    pickup.y = _beat(t,.41,.749,.978,1.326)
    var s := sin(t*1.29)
    var sway := Vector3(.016*sin(.69*t),.034*s,.017*sin(1.54*t))
    var rest := Transform3D(_frame(Vector3(.73,-.18,-.68),Vector3(.49,.27,.61)),Vector3(.257,1.14,-.306)+sway)
    var low := _beat(t,5.47,6.68,7.03,8.04)+_beat(t,12.14,13.40,14.13,15.32)+_beat(t,18.95,20.02,20.92,21.51)
    rest = rest.interpolate_with(Transform3D(_frame(Vector3(.86,-.03,-.51),Vector3(.04,.98,.24)),Vector3(.307,.976,-.197)),low)
    var hand := body*pocket.interpolate_with(rest,smoothstep(1.89,3.12,t))
    hand = hand.interpolate_with(lips,drag)
    # A curving path keeps the extended fingers clear of the pouches.
    hand.origin += body.basis*Vector3(.02,-.026,-.133)*sin(PI*drag)
    var windup := _beat(after,-.68,-.28,-.27,.01)
    hand.origin += body.basis*Vector3(.04,.083,.054)*windup
    var toss := smoothstep(-.265,.094,after)
    var finish := Transform3D(_frame(Vector3(.69,.04,-.72),Vector3(.34,.83,.39)),Vector3(.221,1.005,-.292))
    targets[1] = hand.interpolate_with(body*finish,toss)
    var right_lock := 1.0-smoothstep(.992,1.546,t)
    poles[1] = body.basis*Vector3(.49,-1.0,.18).lerp(Vector3(.529,-.447,-.082),right_lock)
    angle = _frame(Vector3(.382,-.124,.917),Vector3(-.928,-.028,.38))
    var left := Transform3D(angle,Vector3(-.112,1.239,-.197)-angle*WICK)
    left.origin += Vector3(-.046,.105,-.041)*_beat(t,1.135,1.463,3.497,3.87)
    pickup.x = _beat(t,.796,1.08,1.27,1.56)+_beat(t,3.44,3.81,3.94,4.36)
    var raise := _beat(t,1.248,1.986,2.84,3.81)
    var at := mouth+palm.x*.082+Vector3.DOWN*.024
    var lighter := body.basis*_frame(Vector3(.5,.0,.866),Vector3(-.75,-.05,.62))
    lighter *= Basis(Vector3.RIGHT,.557)
    targets[0] = (body*left).interpolate_with(Transform3D(lighter,at-lighter*WICK),raise)
    targets[0].origin += body.basis*Vector3(-.038,-.024,-.112)*sin(PI*raise)
    poles[0] = body.basis*Vector3(-.51,-.51,-.108).lerp(Vector3(-.41,-.97,.16),raise)

func _transition(from: Grip.Pose, to: Grip.Pose, amount: float) -> Grip.Pose:
    var pose := Grip.Pose.new()
    pose.binding = from.binding
    for i in from.local.size():
        pose.local.append(from.local[i].interpolate_with(to.local[i],amount))
    return pose
