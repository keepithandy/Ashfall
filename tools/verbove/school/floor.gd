extends RefCounted
## The plinth closes the underside. All boards and door saddles finish at zero.

func build(k) -> void:
    k.solid("SchoolFloor",Vector3(0,-.065,0),Vector3(26,.13,12))
    var rim:=[Vector3(-13,0,-6),Vector3(13,0,-6),Vector3(13,0,6),Vector3(-13,0,6)]
    var down:=Vector3.DOWN*.13
    k.wash(.82,.87)
    for i in 4:
        var a: Vector3=rim[i]
        var b: Vector3=rim[(i+1)%4]
        k.quad("grit",a,b,b+down,a+down,Vector3.UP.cross(b-a))
    # One dark bed visible through the narrow joints. Only board tops are drawn.
    k.pigment=Color(.32,.27,.22)
    var bed:=Vector3.DOWN*.005
    k.quad("grit",rim[0]+bed,rim[1]+bed,rim[2]+bed,rim[3]+bed,Vector3.UP)

    _room(k,-12.68,-4.99,-5.68,2.4,14)
    _room(k,-4.81,-.09,-5.68,2.4,9)
    _room(k,.09,4.81,-5.68,2.4,9)
    _room(k,4.99,12.68,-5.68,2.4,14)
    _room(k,-12.68,12.68,2.6,5.68,48)

    for x: float in [-6.6,-2.5,2.5,6.6]:
        _saddle(k,x-.69,x+.69,2.4,2.6)
    _saddle(k,4.81,4.99,-4.42,-2.98)
    _saddle(k,-1.28,1.28,5.68,5.84)
    _saddle(k,-1.28,1.28,5.84,6.)
    _saddle(k,1.69,3.31,-6.,-5.84)
    _saddle(k,1.69,3.31,-5.84,-5.68)
    k.wash()


func _saddle(k,x0: float,x1: float,z0: float,z1: float) -> void:
    k.wash(.84,.95)
    k.quad("wood",Vector3(x0,0,z0+.001),Vector3(x1,0,z0+.001),
        Vector3(x1,0,z1-.001),Vector3(x0,0,z1-.001),Vector3.UP)


func _room(k,left: float,right: float,rear: float,front: float,bays: int) -> void:
    var courses:=roundi((front-rear)/.164)
    var pitch:=(front-rear)/courses
    var joist:=(right-left)/bays
    var previous: Array[int]=[]
    for row in courses:
        var z:=rear+pitch*row
        var joints: Array[int]=[]
        var start:=0
        # Stock ends share the hidden joists, with staggered butt joints.
        while start<bays:
            var stop:=bays
            if bays-start>10:
                stop=start+k.rng.randi_range(5,mini(10,bays-start-4))
                if stop in previous: stop-=1
                joints.append(stop)
            _plank(k,left+start*joist+.0015,left+stop*joist-.0015,z+.002,z+pitch-.002)
            start=stop
        previous=joints


func _plank(k,x0: float,x1: float,z0: float,z1: float) -> void:
    var x:=(x0+x1)*.5
    var z:=(z0+z1)*.5
    # Faded paint along the central walk. Damp under the damaged end windows.
    var wear:=(1.-smoothstep(.18,1.34,absf(z-4.07)))*(1.-smoothstep(6.6,11.7,absf(x)))
    var wet:=smoothstep(8.1,12.25,x)*smoothstep(2.85,5.53,z)
    wet+=smoothstep(5.25,8.3,x)*(1.-smoothstep(-5.68,-4.21,z))*.54
    var gain: float=k.rand(.83,.97)
    k.pigment=Color(gain,.78*gain,.54*gain).lerp(Color(.99,.89,.72),wear*.42)
    k.pigment=k.pigment.lerp(Color(.45,.46,.37),wet*.91)
    var a:=Vector3(x0,0,z0)
    var b:=Vector3(x1,0,z0)
    var c:=Vector3(x1,0,z1)
    var d:=Vector3(x0,0,z1)
    if k.rand(0.,1.)>.047+wear*.18+wet*.24:
        k.quad("washed",a,b,c,d,Vector3.UP)
        return
    # Rubbed corners replace a piece of the face instead of overlaying it.
    if k.rng.randi()%2:
        a=Vector3(x1,0,z1)
        b=Vector3(x0,0,z1)
        c=Vector3(x0,0,z0)
        d=Vector3(x1,0,z0)
    var tip:=a.lerp(b,k.rand(.042,.18))
    var heel:=a.lerp(d,k.rand(.068,.24))
    k.quad("washed",tip,b,c,d,Vector3.UP)
    k.tri("washed",tip,d,heel,Vector3.UP)
    k.pigment=k.pigment.lerp(Color(1.,.95,.82),.63)
    k.tri("washed",tip,heel,a,Vector3.UP)
