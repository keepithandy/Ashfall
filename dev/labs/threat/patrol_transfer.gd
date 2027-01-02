extends RefCounted
## A reversible upper-body track in chest space. Time increases from back
## to hands. Changing direction never recaptures the stride or the prop.
const RifleGrips = preload("res://scripts/equipment/rifle_grips.gd")
const DURATION := 2.42
const PICKUP := Vector3(0,-0.016,-0.318)
const TIMES := [.65,.713,.838,.975,1.111,1.261,1.406,1.555,1.731,1.927,2.113,2.31,DURATION]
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
    # Chest-space fore-end track. Keep the stock under the hand through
    # the sweep past the hip, then tip into the waiting support palm.
    controls = [
        Transform3D.IDENTITY, Transform3D.IDENTITY,
        _key(Vector3(.199,1.371,.241),Vector3(.15,.965,-.115),Vector3(-.84,.34,.21)),
        _key(Vector3(.406,.984,.187),Vector3(-.235,.955,.053),Vector3(-.62,.28,.69)),
        _key(Vector3(.412,.903,-.086),Vector3(-.259,.95,-.09),Vector3(-.01,.1,1.0)),
        _key(Vector3(.255,1.129,-.277),Vector3(.012,.98,.112),Vector3(.46,-.17,.91)),
        _key(Vector3(.130,1.294,-.318),Vector3(.244,.93,.231),Vector3(.40,-.39,.84)),
        _key(Vector3(.092,1.334,-.339),Vector3(.357,.91,.32),Vector3(.325,-.40,.86)),
        _key(Vector3(.052,1.372,-.403),Vector3(-.29,.95,-.08),Vector3(.78,.33,.38)),
        _key(Vector3(-.278,1.307,-.533),Vector3(-.731,.267,-.47),Vector3(.40,.86,.135)),
        _key(Vector3(-.337,1.185,-.551),Vector3(-.774,-.254,-.526),Vector3(.04,.99,-.14)),
        Transform3D.IDENTITY, Transform3D.IDENTITY
    ]

func _key(pivot: Vector3,axis: Vector3,up: Vector3) -> Transform3D:
    return Transform3D(Basis.looking_at(axis,up),pivot)

# Give the elbow lift and handover more time than the settling motion.
func _rate(t: float) -> float:
    var reach := 1.0-smoothstep(.418,.60,t)
    var fold := smoothstep(.094,.21,t)*(1.0-smoothstep(.222,.31,t))
    var turn := smoothstep(.347,.442,t)*(1.0-smoothstep(.475,.583,t))
    var close := smoothstep(.49,.605,t)*(1.0-smoothstep(.658,.766,t))
    var roll := smoothstep(1.41,1.66,t)*(1.0-smoothstep(1.97,2.29,t))
    var sweep := smoothstep(.62,.815,t)*(1.0-smoothstep(1.12,1.34,t))
    return .951-.188*reach-.139*(fold+turn)+.15*close-.15*roll-.169*sweep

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
    controls[1] = controls[0]
    controls[-2] = controls[-1]
    var i := 0
    while time>TIMES[i+1]:
        i += 1
    # Cubic B-spline with nonuniform knots. Repeated end poses match
    # the moving shoulder and cradle with zero relative velocity.
    var blend := Vector4(1,0,0,0)
    for degree in range(1,4):
        var remainder := 0.0
        for j in degree:
            var left: float = time-TIMES[maxi(0,i+1+j-degree)]
            var right: float = TIMES[mini(TIMES.size()-1,i+1+j)]-time
            var scale := blend[j]/(left+right)
            blend[j] = remainder+right*scale
            remainder = left*scale
        blend[degree] = remainder
    var pivot := Vector3.ZERO
    var rotation := Quaternion(0,0,0,0)
    var ref_q := controls[i].basis.get_rotation_quaternion()
    for j in 4:
        var key := controls[clampi(i+j-1,0,controls.size()-1)]
        var q := key.basis.get_rotation_quaternion()
        pivot += key.origin*blend[j]
        rotation += q*(blend[j] if q.dot(ref_q)>0.0 else -blend[j])
    var orientation := Basis(rotation.normalized())
    return Transform3D(orientation,pivot-orientation*PICKUP)

# Return a single transform for the whole prop. The same sampled pose
# feeds both wrists, the finger contacts and both sling attachments.
func sample(back: Transform3D,low: Transform3D,grips: RifleGrips) -> Transform3D:
    var gun := _arc(back,low)
    var pickup: Transform3D = grips.shoulder.target(gun)
    var front: Transform3D = grips.support.target(gun)
    var rear: Transform3D = grips.stock.target(gun)
    shoulder = smoothstep(.52,.64,time)*(1.0-smoothstep(1.49,1.593,time))
    support = smoothstep(1.35,1.49,time)
    stock = smoothstep(1.995,2.155,time)
    _left(front,gun.basis)
    _right(pickup,rear)
    return gun

func _left(socket: Transform3D,prop: Basis) -> void:
    weights[0] = smoothstep(.785,1.227,time)
    var catch := smoothstep(1.221,1.446,time)
    var ready := Transform3D(Basis.from_euler(Vector3(.87,-.57,-.65)),Vector3(-.194,1.109,-.287))
    var aim := socket
    # Come up underneath the wood in prop space, even as it rolls.
    aim.origin -= prop.y*.108*(1.0-smoothstep(1.316,1.444,time))
    # Turn the palm before bringing it up to the wood.
    wrists[0] = Transform3D(ready.basis.slerp(aim.basis,smoothstep(1.14,1.446,time)),
        ready.origin.lerp(aim.origin,catch))
    var across := smoothstep(1.20,1.43,time)*(1.0-smoothstep(1.922,2.22,time))
    poles[0] = Vector3(-.65,-.85,.32).lerp(Vector3(.0,-.78,-.64),across)

# Arc from the side of the ribs past the temple. The palm travels
# inside the elbow on the way up and closes only at the moving socket.
const REACH := [
    Vector3(.322,1.280,-.330), Vector3(.297,1.412,-.328),
    Vector3(.272,1.564,-.232), Vector3(.294,1.663,-.072),
    Vector3(.322,1.686,.102), Vector3(.216,1.615,.238)
]
const ELBOW := [
    Vector3(.41,-.85,-.22), Vector3(.4,-.72,-.55),
    Vector3(.38,-.54,-.78), Vector3(.37,-.06,-.95),
    Vector3(.38,.63,-.68), Vector3(.4,.94,-.14)
]
const OVER_SHOULDER := Vector3(.44,.92,.23)

func _reach(path: Array,last: Vector3) -> Vector3:
    # Mirror the first and final tangents to meet both poses at rest.
    var end := path.size()-1
    var u := clampf((time-.115)/.08,0.0,path.size())
    var i := mini(floori(u),end)
    var a: Vector3 = path[absi(i-1)]
    var b: Vector3 = path[i]
    var c: Vector3 = last if i==end else path[i+1]
    var d: Vector3 = last if i==end-1 else path[mini(i+2,end)]
    return b.cubic_interpolate(c,a,d,u-i)

func _right(pickup: Transform3D,rear: Transform3D) -> void:
    weights[1] = smoothstep(0.0,.278,time)
    if time<.595:
        var palm := Basis.from_euler(Vector3(1.89,.26,.10))
        wrists[1] = Transform3D(palm.slerp(pickup.basis,smoothstep(.23,.54,time)),
            _reach(REACH,pickup.origin))
        poles[1] = _reach(ELBOW,OVER_SHOULDER)
    elif time<1.503:
        wrists[1] = pickup
        poles[1] = OVER_SHOULDER.lerp(Vector3(.88,.58,.22),smoothstep(.65,1.04,time))
        poles[1] = poles[1].lerp(Vector3(.49,.65,-.54),smoothstep(1.06,1.424,time))
    else:
        # The left hand supports the whole rifle throughout this release.
        var pull := smoothstep(1.54,1.819,time)
        var settle := smoothstep(1.748,2.096,time)
        var clear := Transform3D(Basis.from_euler(Vector3(1.30,.86,.15)),Vector3(.327,1.313,-.325))
        var target := rear
        target.origin += Vector3(.085,-.032,-.014)*(1.0-smoothstep(1.907,2.089,time))
        var release := pickup
        var open := smoothstep(1.565,1.732,time)
        release.origin += Vector3(.073,.012,-.041)*open
        release.basis = release.basis.slerp(clear.basis,.47*smoothstep(1.503,1.732,time))
        wrists[1] = release.interpolate_with(clear,pull).interpolate_with(target,settle)
        poles[1] = Vector3(.49,.65,-.54).lerp(Vector3(1.0,.0,.0),pull)
        poles[1] = poles[1].lerp(Vector3(1.25,-.60,-.45),smoothstep(1.735,2.051,time))
