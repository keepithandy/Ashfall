extends RefCounted
## Salvage the AF06 exposed springs and torn seat as independent variants.
## These parts use the same floor pivot and +Z front as the intact stock.
const Kit = preload("res://scripts/levels/c07/kit.gd")
var k: Kit
var w := .62
var d := .62
var rng := RandomNumberGenerator.new()

func _init(kit: Kit) -> void:
    k = kit
    rng.seed = 47921
    k.tint("rust","iron",Color("905736"))

func _box(key: String, at: Vector3, size: Vector3, bevel := 0.0, tilt := Vector3.ZERO) -> void:
    if bevel==0.0:
        k.box(key,at,size,tilt)
    else:
        k.round_box(key,at,size,bevel,tilt)

func _post(key: String, a: Vector3,b: Vector3,r: float,sides := 7) -> void:
    k.rod(key,a,b,r,sides)

func _ball(key: String,point: Vector3,r: Vector3,n := 8) -> void:
    k.ellipsoid(key,point,r,Vector3.ZERO,n)

func _legs(h: float, inset: float, r: float, key: String) -> void:
    for i in [-1,1]:
        for j in [-1,1]:
            var a := Vector3((w*.5-inset)*i,0,(d*.5-inset)*j)
            _post(key,a,a+Vector3.UP*h,r*.87,6)

# Sagging rusty link mesh. Break around the root flare, not through the trunk.
func wire_bed() -> void:
    var x := .438
    for j in range(-9,10):
        var p := Vector3.ZERO
        for i in range(-5,6):
            var a := Vector3(x*i/5,.328,.104*j)
            var dist := Vector2(a.x,a.z).length()
            a.y += .009*sin(i*PI*.5+j*2)-.112*(1-absf(a.x)/x)*(1-absf(a.z))
            a.z += rng.randf_range(-.018,.019)
            if i>-5 and dist>.152 and Vector2(p.x,p.z).length()>.152:
                _post("rust",p,a,.0037,4)
            p = a
    for i in range(-4,5):
        var p := Vector3.ZERO
        for j in range(-9,10):
            var a := Vector3(x*i/5+rng.randf_range(-.012,.012),.329,.104*j)
            a.y -= .112*(1-absf(a.x)/x)*(1-absf(a.z))
            if j>-9 and Vector2(a.x,a.z).length()>.162 and Vector2(p.x,p.z).length()>.162:
                _post("iron",p,a,.0045,4)
            p = a
    for j in 22:
        var a := Vector3(rng.randf_range(-x+.08,x-.08),.337,rng.randf_range(-.85,.85))
        if Vector2(a.x,a.z).length()<.19:
            continue
        var last := a
        for i in 13:
            var angle := i*.94
            var h := .006*i-.073
            var to := a+Vector3(.059*sin(angle),h,.058*cos(angle))
            _post("rust",last,to,.0037,4)
            last = to

func split_seat() -> void:
    var color := "sand"
    var frame := w*.5-.056
    _legs(.189,.074,.042,"walnut")
    _box("plank",Vector3(0,.19,0),Vector3(w-.074,.13,d-.067),.03)
    _box(color,Vector3(0,.574,-d*.5+.117),Vector3(w-.142,.747,.203),.059,Vector3(-.092,0,0))
    for side in [-1,1]:
        _box(color,Vector3(side*frame,.406,0),Vector3(.113,.444,d-.022),.039)
        _box("walnut",Vector3(side*frame,.63,.005),Vector3(.083,.026,d-.036),.011)
    for j in 3:
        for h in [.59,.79]:
            _ball("darkwood",Vector3(lerpf(-frame+.12,frame-.12,float(j)/2.),h,-d*.5+.223-(h-.58)*.089),Vector3(.015,.016,.01))
    _box("shadow",Vector3(0,.263,0),Vector3(.409,.014,.437))
    for i in 4:
        for j in 3:
            var start := Vector3(-.147+i*.096,.265,-.064+j*.113)
            var last := start
            for n in 23:
                var q := start+Vector3(.043*cos(n*.917),n*.006,.044*sin(.917*n))
                _post("rust",last,q,.0039,4)
                last = q
    for i in 26:
        var p := Vector3(rng.randf_range(-.221,.217),.406,rng.randf_range(-.115,-.054))
        if i%2:
            p = Vector3(.187*signf(p.x),.412,rng.randf_range(-.08,.203))
        var drop := p+Vector3(rng.randf_range(-.056,.064),-.038,rng.randf_range(.046,.138))
        k.tri("sand",p,p+Vector3(.045,0,0),drop,Vector3.UP)
        _post("flax",drop,drop+Vector3(.01,-rng.randf_range(.032,.19),0),.004,4)
