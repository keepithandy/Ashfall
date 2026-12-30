extends RefCounted
## Hand-run vines. Wall positions are taken from the retained courses and
## casements. Towards +Z is outside, along -Z a shoot has passed through glass.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Leaves = preload("res://tools/art/reclamation/leaves.gd")
var k: Kit
var green: Leaves
var cones: Leaves
var hop := false

func _init(kit: Kit) -> void:
    k = kit
    green = Leaves.new(k)
    cones = Leaves.new(k)

func build() -> void:
    k.rng.seed = hash("shoots-"+k.plot)
    match k.plot:
        "S04": _hop()
        "C05": _bed()
        "N04": _ivy()
    _wall_creepers()
    k.hand_off("Climbers",48)
    green.finish("HopLeaves" if hop else "GroundIvy",64)
    cones.finish("HopCones",27)

func _wall_creepers() -> void:
    # Shoots follow the broken cap at different heights. Only the sheltered
    # side sprouts new leaves, with dry cords hanging down to the yard.
    if k.plot=="N04":
        _trail([Vector3(2.341,2.261,8.854),Vector3(2.127,2.569,8.623),Vector3(1.628,2.555,8.71),
            Vector3(1.435,2.311,8.85),Vector3(1.581,2.192,8.916)],.01,.642)
        _trail([Vector3(3.678,1.312,8.771),Vector3(4.082,1.073,8.655),Vector3(4.472,1.01,8.714),
            Vector3(4.833,.992,8.81),Vector3(5.283,1.324,8.716),Vector3(5.627,1.32,8.682),
            Vector3(6.219,1.021,8.726),Vector3(6.081,.499,8.822)],.012,.767)
        _trail([Vector3(5.481,.587,8.838),Vector3(5.07,.621,8.807),Vector3(4.683,.739,8.884),
            Vector3(4.627,1.017,8.766),Vector3(4.416,1.016,8.576)],.008,.751)
        _trail([Vector3(7.515,1.529,8.473),Vector3(7.601,1.352,7.785),Vector3(7.736,1.101,7.106),
            Vector3(7.782,.737,6.468),Vector3(7.633,1.092,5.823),Vector3(7.229,1.068,5.904)],.012,.941)
        _trail([k.at(-.574,8.912),Vector3(-.401,.601,8.788),Vector3(-.289,1.284,8.791),
            Vector3(-.291,2.154,8.901),Vector3(-.238,2.432,8.688),Vector3(.217,2.594,8.743)],.012,.774)
    elif k.plot=="C05":
        _trail([Vector3(3.918,2.194,8.331),Vector3(3.65,2.426,8.232),Vector3(3.387,2.621,8.167),
            Vector3(3.524,2.312,7.981),Vector3(3.406,1.915,8.01)],.009,.688)
        _trail([Vector3(7.192,2.162,6.456),Vector3(7.106,2.289,5.516),Vector3(6.493,2.166,5.432),
            Vector3(6.233,2.056,5.571),Vector3(6.14,1.576,5.782)],.013,.862)
        _trail([k.at(7.843,1.773),Vector3(7.341,1.233,1.571),Vector3(7.327,2.413,1.228),
            Vector3(7.132,2.569,.484),Vector3(6.971,2.544,.28),Vector3(6.905,1.815,.221)],.017,.961)
    elif k.plot=="S04":
        _trail([Vector3(7.966,2.403,9.346),Vector3(7.661,2.654,9.174),Vector3(7.304,2.614,9.332),
            Vector3(7.484,1.732,9.456),Vector3(7.641,1.049,9.492)],.012,.821)
        _trail([Vector3(7.658,3.193,8.612),Vector3(7.247,3.464,8.012),Vector3(6.862,3.572,7.668),
            Vector3(6.667,3.219,7.52),Vector3(6.656,2.764,7.688)],.014,.893)

func _hop() -> void:
    hop = true
    var root := k.at(6.19,9.78)
    _trail([root,Vector3(6.516,.18,9.394),Vector3(6.691,.923,9.445),Vector3(6.815,1.475,9.394),
        Vector3(6.698,2.342,9.472),Vector3(7.312,2.69,9.307),Vector3(7.658,3.193,8.612)],.031,1.16)
    _trail([Vector3(6.815,1.475,9.394),Vector3(6.567,1.718,9.397),Vector3(6.246,2.11,9.385),
        Vector3(5.747,2.121,9.294),Vector3(5.122,2.655,8.992),Vector3(4.801,2.786,8.681)],.015,.817)
    _trail([Vector3(6.691,.923,9.445),Vector3(6.146,.906,9.401),Vector3(5.441,.847,9.465),
        Vector3(5.184,.633,9.316),Vector3(4.943,.934,9.299),Vector3(4.676,1.117,9.341)],.014,.844)
    _trail([Vector3(6.691,.923,9.445),Vector3(6.14,1.212,9.116),Vector3(6.596,1.669,8.862),
        Vector3(6.817,2.096,8.89),Vector3(7.31,2.552,8.841),Vector3(7.687,2.46,8.348)],.018,1.06)
    _trail([Vector3(5.441,.847,9.465),Vector3(5.612,1.117,9.043),Vector3(5.724,.971,8.796),
        Vector3(6.183,.823,8.812),Vector3(6.36,.344,8.813)],.009,.723)
    _trail([k.at(7.964,9.441),Vector3(7.865,.56,9.327),Vector3(8.174,1.328,9.367),
        Vector3(8.031,1.769,9.35),Vector3(7.966,2.403,9.346),Vector3(7.634,2.594,9.223),
        Vector3(7.168,2.518,9.258),Vector3(6.771,2.446,9.436)],.029,1.36)
    _trail([Vector3(8.174,1.328,9.367),Vector3(8.294,1.689,8.687),Vector3(8.251,2.442,8.318),
        Vector3(8.189,2.674,7.31),Vector3(8.252,2.189,7.038)],.019,1.33)
    _trail([Vector3(7.865,.56,9.327),Vector3(7.674,1.033,9.314),Vector3(7.146,1.741,9.326),
        Vector3(7.161,2.208,9.406),Vector3(6.663,2.791,8.817)],.013,1.048)
    _trail([Vector3(6.771,2.446,9.436),Vector3(6.556,2.75,8.68),Vector3(5.758,2.641,8.418),
        Vector3(5.286,2.766,8.012),Vector3(4.631,3.31,7.581)],.018,.988)
    _trail([Vector3(7.658,3.193,8.612),Vector3(7.569,2.622,8.496),Vector3(7.742,2.257,8.297),
        Vector3(7.653,1.602,8.434),Vector3(7.546,1.104,8.504)],.015,1.13)
    for p: Vector3 in [Vector3(5.716,2.108,9.261),Vector3(6.349,2.102,9.29),Vector3(6.53,1.687,8.922),
            Vector3(7.47,2.686,9.295),Vector3(6.818,2.095,8.907),Vector3(5.741,2.673,8.42)]:
        _bunch(p)
    _curl(Vector3(6.523,1.697,8.883),Vector3(-.522,.181,-.154))
    _curl(Vector3(5.474,1.725,9.231),Vector3(.382,.146,.232))

func _bed() -> void:
    for i in [-1,1]:
        var z: float = 7.57+i*.421
        _trail([Vector3(5.95,.032,7.57),Vector3(5.729,.256,z),Vector3(5.526,.476,z),
            Vector3(5.197,.485,z),Vector3(4.968,.652,z)],.008,.579)
        _trail([Vector3(6.564,.016,z),Vector3(6.813,.366,z),Vector3(6.633,.494,z),
            Vector3(6.295,.411,z),Vector3(6.112,.524,7.624)],.009,.562)
    _trail([k.at(4.533,8.695),Vector3(4.167,.557,8.396),Vector3(3.857,1.328,8.368),
        Vector3(3.918,2.194,8.331),Vector3(3.627,2.481,8.346)],.012,.652)
    _trail([k.at(7.435,7.412),Vector3(7.366,.721,7.75),Vector3(7.289,1.743,6.917),
        Vector3(7.192,2.162,6.456),Vector3(6.959,1.365,6.31)],.015,.86)
    _trail([Vector3(5.95,.146,7.57),Vector3(6.104,.595,7.588),Vector3(5.858,.981,7.57)],.006,.396)

func _ivy() -> void:
    _trail([k.at(3.352,9.426),Vector3(3.28,.345,8.863),Vector3(3.021,.979,8.807),
        Vector3(3.218,1.477,8.779),Vector3(2.592,2.223,8.82),Vector3(2.089,2.511,8.71),
        Vector3(1.264,2.544,8.56),Vector3(.317,2.593,8.683)],.026,1.22)
    _trail([Vector3(3.021,.979,8.807),Vector3(2.624,1.024,8.777),Vector3(2.389,1.761,8.808),
        Vector3(2.341,2.261,8.854),Vector3(2.623,2.452,8.783)],.015,1.024)
    _trail([Vector3(3.28,.345,8.863),Vector3(3.521,.899,8.896),Vector3(3.678,1.312,8.771),
        Vector3(3.831,1.224,8.472),Vector3(4.578,1.021,8.369)],.014,1.08)
    _trail([k.at(5.61,9.07),Vector3(5.481,.587,8.838),Vector3(5.398,1.275,8.738),
        Vector3(5.654,1.185,8.489),Vector3(6.442,1.119,8.416),Vector3(6.32,.724,8.279)],.018,1.182)
    _trail([k.at(7.64,9.097),Vector3(7.511,.589,8.785),Vector3(7.295,1.252,8.82),
        Vector3(7.515,1.529,8.473),Vector3(7.794,1.095,7.56)],.018,1.31)
    for tree: Vector3 in k.plan.trunks:
        var p := Vector3(tree.x,.03,tree.y)
        _trail([p,p+Vector3(.104,.42,.073),p+Vector3(-.053,.94,.089),p+Vector3(.052,1.444,.055)],.009,.704)
    _trail([Vector3(4.79,.012,8.128),Vector3(4.136,.787,8.3),Vector3(3.952,1.688,8.375),
        Vector3(3.623,1.797,7.553),Vector3(3.893,1.681,6.943)],.013,1.057)
    _trail([Vector3(7.173,.012,5.511),Vector3(7.303,1.031,5.861),Vector3(7.458,1.361,5.218),
        Vector3(7.479,1.556,4.78),Vector3(7.324,1.722,4.196)],.013,1.166)

func _trail(path: Array,r: float,s: float) -> void:
    var prev: Vector3 = path[0]
    var n := 0
    var decay := 1.0
    for i in range(1,path.size()):
        var a: Vector3 = path[i-1]
        var b: Vector3 = path[i]
        var count := ceili(a.distance_to(b)/(.077*s+.017))
        for j in range(1,count+1):
            var u := float(j)/count
            var point := a.lerp(b,u)
            point += Vector3(k.pick(-.052,.052),k.pick(-.027,.027),k.pick(-.037,.045))*sin(u*PI)
            if n%2==1 or hop:
                k.branch("bark",prev,point,r*decay,r*decay*.92,5)
            else:
                green.stem(prev,point,r*decay,Color(.139,.126,.044))
            for side in [-1,1]:
                var axis := Vector3(sin(n*2.591+side*.995),k.pick(-.79,.26),cos(n*2.567+side))
                var base := point+axis*.066*s
                var x := k.pick(.068,.19)*s
                var delta := Vector3(side*x,-k.pick(.071,.229)*s,axis.z*.151*s)
                var dark := Color(.13,.218,.026) if hop else Color(.071,.162,.053)
                var sun := Color(.467,.529,.102) if hop else Color(.292,.369,.085)
                var tint := dark.lerp(sun,k.pick(.019,.838))
                green.stem(point,base,.0044,tint.darkened(.27))
                var roll := k.pick(-1.312,1.493)
                if n%4 and hop:
                    green.leaf(base,delta,k.pick(.059,.117)*s,tint,roll,2)
                elif n%3==0:
                    green.leaf(base,delta,k.pick(.056,.114)*s,tint,roll,1)
                else:
                    green.leaflet(base,delta,k.pick(.044,.104)*s,tint,roll)
            n += 1
            decay = maxf(.261,decay*.976)
            prev = point

func _bunch(p: Vector3) -> void:
    for j in 4:
        var top := p+Vector3((j-1.5)*.071,k.pick(-.144,-.052),k.pick(-.084,.075))
        cones.stem(p,top,.0026,Color(.361,.361,.081))
        var s := k.pick(.882,1.27)
        k.ellipsoid("grass",top-Vector3.UP*.051*s,Vector3(.029,.059,.029)*s,Vector3.ZERO,6)
        for i in 23:
            var theta := i*2.399
            var t := i/23.0
            var rad := .018+.014*sin(PI*t)
            var dir := Vector3(cos(theta),0,sin(theta))
            var start := top+dir*rad*s-Vector3.UP*.084*t*s
            var color := Color(.618,.633,.126).lerp(Color(.858,.844,.349),k.pick(.044,.924))
            cones.leaflet(start,(dir*.009+Vector3.DOWN*.04)*s,.017*s,color,.116)

func _curl(p: Vector3,v: Vector3) -> void:
    var last := p
    for j in 43:
        var t := j/42.0
        var angle := t*TAU*3.7
        var to := p+v*t+Vector3(0,sin(angle),cos(angle))*.028
        cones.stem(last,to,.0025,Color(.489,.428,.093))
        last = to
