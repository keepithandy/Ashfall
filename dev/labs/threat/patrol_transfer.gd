extends RefCounted
## A reversible upper-body track in chest space. Time increases from back
## to hands. Changing direction never recaptures the stride or the prop.
const RifleGrips = preload("res://scripts/equipment/rifle_grips.gd")
const DURATION := 2.42
const PICKUP := Vector3(0,-0.016,-0.318)
const TIMES := [0.65,0.84,0.99,1.13,1.26,1.43,1.565,1.755,1.94,2.11,2.42]
var time := DURATION
var slung := false
var shoulder := 0.0
var support := 1.0
var stock := 1.0
var controls: Array[Transform3D] = []
var wrists: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY]
var poles: Array[Vector3] = [Vector3.LEFT,Vector3.RIGHT]
var weights := PackedFloat32Array([1.0,1.0])

func _init() -> void:
    # Each key locates the grasp on the fore-end, not the rifle origin.
    # Lower the muzzle as the stock swings around the hip. This lets
    # the elbow pass over the barrel before the other hand takes over.
    controls = [
        Transform3D.IDENTITY,
        _key(Vector3(.206,1.273,.258),Vector3(.21,.92,-.18),Vector3(-.81,.52,.15)),
        _key(Vector3(.435,1.002,.182),Vector3(-.375,.91,-.015),Vector3(-.61,.35,.66)),
        _key(Vector3(.448,.923,-.084),Vector3(-.425,.902,-.113),Vector3(-.03,.17,.98)),
        _key(Vector3(.242,1.144,-.242),Vector3(-.107,.98,.191),Vector3(.38,-.21,.92)),
        _key(Vector3(.122,1.293,-.308),Vector3(.31,.91,.27),Vector3(.37,-.38,.85)),
        _key(Vector3(.110,1.307,-.324),Vector3(.335,.90,.29),Vector3(.35,-.41,.84)),
        _key(Vector3(.043,1.428,-.422),Vector3(-.29,.95,-.08),Vector3(.78,.33,.38)),
        _key(Vector3(-.325,1.31,-.610),Vector3(-.731,.197,-.489),Vector3(.40,.86,.135)),
        _key(Vector3(-.364,1.202,-.583),Vector3(-.774,-.254,-.526),Vector3(.04,.99,-.14)),
        Transform3D.IDENTITY
    ]

func _key(pivot: Vector3,axis: Vector3,up: Vector3) -> Transform3D:
    return Transform3D(Basis.looking_at(axis,up),pivot)

# The longest arc takes more time than the two short reaches. Integrate
# the same rate in either direction, including a reversal halfway around.
func _rate(t: float) -> float:
    return 1.0-.34*smoothstep(.52,.84,t)*(1.0-smoothstep(1.36,1.58,t))

func advance(dt: float) -> void:
    var step := -dt if slung else dt
    var mid := time+.5*step*_rate(time)
    time = clampf(time+step*_rate(mid),0.0,DURATION)
    if is_zero_approx(time) or is_equal_approx(time,DURATION):
        time = 0.0 if time<1.0 else DURATION

func label() -> String:
    if slung:
        return "Slung" if time==0.0 else "Slinging"
    return "Low carry" if time==DURATION else "Unslinging"

func _arc(back: Transform3D,low: Transform3D) -> Transform3D:
    if time<=TIMES[0]:
        return back
    if time>=DURATION:
        return low
    controls[0] = Transform3D(back.basis,back*PICKUP)
    controls[-1] = Transform3D(low.basis,low*PICKUP)
    var i := 0
    while time>TIMES[i+1]:
        i += 1
    var t := inverse_lerp(TIMES[i],TIMES[i+1],time)
    # Zero velocity at lift-off and set-down. Preserve the through-speed
    # at the other knots, including the two-handed catch.
    if i==0:
        t = t*t*(2.0-t)
    elif i==controls.size()-2:
        t = t+t*t*(1.0-t)
    var a := controls[maxi(0,i-1)]
    var b := controls[i]
    var c := controls[i+1]
    var d := controls[mini(i+2,controls.size()-1)]
    var pivot := b.origin.cubic_interpolate(c.origin,a.origin,d.origin,t)
    var q := b.basis.get_rotation_quaternion().spherical_cubic_interpolate(
        c.basis.get_rotation_quaternion(),a.basis.get_rotation_quaternion(),d.basis.get_rotation_quaternion(),t)
    var rotation := Basis(q)
    return Transform3D(rotation,pivot-rotation*PICKUP)

# Return a single transform for the whole prop. The same sampled pose
# feeds both wrists, the finger contacts and both sling attachments.
func sample(back: Transform3D,low: Transform3D,grips: RifleGrips) -> Transform3D:
    var gun := _arc(back,low)
    var pickup: Transform3D = grips.shoulder.target(gun)
    var front: Transform3D = grips.support.target(gun)
    var rear: Transform3D = grips.stock.target(gun)
    shoulder = smoothstep(.49,.635,time)*(1.0-smoothstep(1.49,1.62,time))
    support = smoothstep(1.35,1.49,time)
    stock = smoothstep(1.995,2.155,time)
    _left(front,gun.basis)
    _right(pickup,rear)
    return gun

func _left(socket: Transform3D,prop: Basis) -> void:
    weights[0] = smoothstep(.74,1.212,time)
    var catch := smoothstep(1.267,1.431,time)
    var ready := Transform3D(Basis.from_euler(Vector3(.87,-.57,-.65)),Vector3(-.183,1.08,-.274))
    var aim := socket
    # Come up underneath the wood in prop space, even as it rolls.
    aim.origin -= prop.y*.108*(1.0-smoothstep(1.316,1.444,time))
    wrists[0] = ready.interpolate_with(aim,catch)
    var across := smoothstep(1.20,1.43,time)*(1.0-smoothstep(1.922,2.22,time))
    poles[0] = Vector3(-.65,-.85,.32).lerp(Vector3(.0,-.78,-.64),across)

func _right(pickup: Transform3D,rear: Transform3D) -> void:
    weights[1] = smoothstep(0.0,.258,time)
    if time<.575:
        # Lift outside the face, lead with the elbow and fold the wrist
        # down behind the shoulder. The rifle is still resting on the vest.
        var lift := Transform3D(Basis.from_euler(Vector3(2.10,.43,.21)),Vector3(.338,1.435,-.36))
        var high := Transform3D(Basis.from_euler(Vector3(3.53,-.14,-.19)),Vector3(.36,1.72,-.044))
        var first := smoothstep(.166,.39,time)
        var last := smoothstep(.314,.575,time)
        wrists[1] = lift.interpolate_with(high,first).interpolate_with(pickup,last)
        var around := smoothstep(.25,.432,time)*(1.0-smoothstep(.432,.575,time))
        wrists[1].origin += Vector3(.117,.0,.170)*around
        var hinge := Vector3(.78,.51,.20).lerp(Vector3(.76,.05,.68),smoothstep(.179,.287,time))
        hinge = hinge.lerp(Vector3(.83,-.55,.18),smoothstep(.275,.414,time))
        var axis := (wrists[1].origin-Vector3(.207,1.438,-.004)).normalized()
        poles[1] = axis.cross(hinge).lerp(Vector3(.39,.83,.46),smoothstep(.43,.575,time))
    elif time<1.565:
        wrists[1] = pickup
        poles[1] = Vector3(.39,.83,.46).lerp(Vector3(.87,.66,.16),smoothstep(.65,1.04,time))
        poles[1] = poles[1].lerp(Vector3(.526,.596,-.61),smoothstep(1.06,1.424,time))
    else:
        # The left hand supports the whole rifle throughout this release.
        var pull := smoothstep(1.6,1.814,time)
        var settle := smoothstep(1.723,2.089,time)
        var clear := Transform3D(Basis.from_euler(Vector3(1.30,.86,.15)),Vector3(.352,1.315,-.339))
        var target := rear
        target.origin += Vector3(.085,-.032,-.014)*(1.0-smoothstep(1.907,2.089,time))
        var release := pickup
        var open := smoothstep(1.565,1.68,time)
        release.origin += Vector3(.075,.014,-.028)*open
        release.basis = release.basis.slerp(clear.basis,.40*open)
        wrists[1] = release.interpolate_with(clear,pull).interpolate_with(target,settle)
        poles[1] = Vector3(.526,.596,-.61).lerp(Vector3(1.0,.0,.0),pull)
        poles[1] = poles[1].lerp(Vector3(1.25,-.60,-.45),smoothstep(1.735,2.051,time))
