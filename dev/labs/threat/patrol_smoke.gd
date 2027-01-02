extends Node3D
## Lab props and effects. Physics time drives the lighter, smoke, release,
## bounce and boot contact. No timers, shader TIME or gameplay items.
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const Hands = preload("res://dev/labs/threat/patrol_hands.gd")
const Steps = preload("res://dev/labs/threat/patrol_steps.gd")
const MAX_PUFFS := 232
const RADIUS := .00445
const GRAVITY := 9.81
var cigarette := Node3D.new()
var lighter := Node3D.new()
var lit := false
var dropped := false
var crushed := false
var burn := 0.0
var tip := Vector3.ZERO
var _paper: MeshInstance3D
var _coal := Node3D.new()
var _wheel: MeshInstance3D
var _ember: StandardMaterial3D
var _flame: MeshInstance3D
var _lamp := OmniLight3D.new()
var _mouth := Vector3.ZERO
var _forward := Vector3.FORWARD
var _out := 0.0
var _drop_age := 0.0
var _flight := 0.0
var _from := Transform3D.IDENTITY
var _rest := Vector3.ZERO
var _length := .084
var _strength := 0.0
var _particles := MultiMesh.new()
var _trail: Array[Vector3] = []
var _motion: Array[Vector3] = []
var _life := PackedFloat32Array()
var _scale := PackedFloat32Array()
var _opacity := PackedFloat32Array()
var _curl := PackedFloat32Array()
var _embers := 0.0
var _last_tip := Vector3.INF
var _puff := 0.0
var _random := RandomNumberGenerator.new()

func _paint(value: String, metal := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(value)
    m.metallic = metal
    m.roughness = .81-.48*metal
    return m

func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, finish: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = at
    node.material_override = finish
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    return node

func _tube(parent: Node3D,a: float,b: float,radius: float,finish: Material) -> MeshInstance3D:
    var tube := CylinderMesh.new()
    tube.top_radius = radius
    tube.bottom_radius = radius
    tube.height = b-a
    tube.radial_segments = 20
    tube.rings = 1
    var node := _mesh(parent,tube,Vector3.RIGHT*(a+b)*.5,finish)
    node.rotation.z = -PI*.5
    return node

func _box(size: Vector3,at: Vector3,finish: Material) -> void:
    var box := BoxMesh.new()
    box.size = size
    _mesh(lighter,box,at,finish)

func build() -> void:
    name = "WatchBreak"
    add_child(cigarette)
    cigarette.name = "Cigarette"
    _tube(cigarette,0,.024,RADIUS,_paint("#ba7a41"))
    _tube(cigarette,-.0001,.0002,.0039,_paint("#dac694"))
    _tube(cigarette,.021,.022,RADIUS+.0001,_paint("#f8d576",.33))
    _tube(cigarette,.0225,.023,RADIUS+.0001,_paint("#80362b"))
    _paper = _tube(cigarette,.024,.080,RADIUS,_paint("#f2eedb"))
    cigarette.add_child(_coal)
    _ember = _paint("#482b23")
    _ember.emission_enabled = true
    _ember.emission = Color("#ff4818")
    _tube(_coal,-.004,.0001,RADIUS+.0001,_ember)
    _tube(_coal,-.0046,-.0039,RADIUS+.00008,_paint("#513529"))
    _tube(_coal,-.0019,-.0007,.00461,_paint("#79726a"))
    _tube(_coal,-.0002,.00021,.00281,_paint("#928b81"))

    lighter.name = "PocketLighter"
    add_child(lighter)
    var steel := _paint("#b1aca2",.81)
    var charcoal := _paint("#292826",.61)
    _box(Vector3(.026,.056,.018),Vector3(-.002,-.042,0),_paint("#695634",.27))
    _box(Vector3(.0268,.016,.0189),Vector3(-.002,-.009,0),steel)
    _box(Vector3(.025,.002,.019),Vector3(-.002,-.071,0),charcoal)
    _box(Vector3(.012,.003,.011),Vector3(.003,-.001,0),charcoal)
    for i in 3:
        for side: float in [-1.0,1.0]:
            _box(Vector3(.002,.005,.00061),Vector3(.001+i*.0034,-.006,.00943*side),charcoal)
    _wheel = _tube(lighter,-.009,.009,.0051,charcoal)
    _wheel.rotation = Vector3(PI*.5,0,0)
    _wheel.position = Vector3(-.010,-.0003,0)
    var fire := SphereMesh.new()
    fire.radius = .006
    fire.height = .032
    fire.radial_segments = 16
    fire.rings = 14
    var flame := ShaderMaterial.new()
    flame.shader = Shader.new()
    flame.shader.code = """
shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never;
uniform float flicker;
void vertex() {
    float f = 1.0-UV.y;
    VERTEX.xz *= 1.06-0.69*f;
    VERTEX.x += .003*f*f*sin(flicker+f*3.);
}
void fragment() {
    float f = 1.-UV.y;
    vec3 warm = mix(vec3(2.,.37,.035),vec3(3.,1.63,.51),smoothstep(.17,.36,f));
    ALBEDO = mix(vec3(.26,.45,1.18),warm,smoothstep(.01,.24,f));
    ALPHA = (1.-smoothstep(.52,1.,f))*.94;
}"""
    _flame = _mesh(lighter,fire,Vector3.UP*.016,flame)
    add_child(_lamp)
    _lamp.light_color = Color("#ff9b43")
    _lamp.omni_range = .342
    _lamp.shadow_enabled = false
    _build_trail()
    reset()

func reset() -> void:
    crushed = false
    _random.seed = 224
    _finish()

# Reuse the props next time. The contact flag blocks a fresh cigarette
# from appearing on a redraw while the boot steps back.
func _finish() -> void:
    dropped = false
    lit = false
    _ember.emission_energy_multiplier = 0.0
    burn = 0.0
    _drop_age = 0.0
    _strength = 0.0
    _embers = 0.0
    _last_tip = Vector3.INF
    _puff = 0.0
    cigarette.hide()
    lighter.hide()
    _flame.hide()
    _lamp.hide()
    _life.clear()
    _scale.clear()
    _opacity.clear()
    _trail.clear()
    _motion.clear()
    _curl.clear()
    _particles.visible_instance_count = 0

func _window(t: float,a: float,b: float,c: float,d: float) -> float:
    return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t))

func pose(idle: Idle, hands: Hands, left: Transform3D, right: Transform3D) -> void:
    var t := idle.age
    var active := idle.action==Idle.Action.BREAK and not idle.cancel
    _mouth = to_global(hands.mouth)
    _forward = global_basis*hands.forward
    _out = hands.exhale
    lighter.visible = active and t>=1.11 and t<3.986 and idle.influence>.19
    if lighter.visible:
        lighter.transform = Transform3D(Basis(-left.basis.y,-left.basis.z,left.basis.x),left*Hands.WICK)
        _wheel.rotation.y = hands.wheel*2.5
    var spark := _window(t,2.048,2.108,2.746,2.813) if lighter.visible else 0.0
    _flame.visible = spark>.01
    var intensity := .93+.056*sin(54.0*t)+.064*sin(39.2*t)
    if _flame.visible:
        # Even when the lighter is tilted, the flame rises vertically.
        _flame.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*intensity*spark),
            lighter.global_position+Vector3.UP*.016*intensity*spark)
        _flame.material_override.set_shader_parameter("flicker",t*24.51)
    if active and t<.60:
        crushed = false
    if active and t>=.781 and not dropped and not crushed:
        cigarette.show()
        var hold := right.basis
        if t<1.27:
            # Pivot the loose end up and out of the pouch around the
            # pinch point. The fingers keep the same part of the filter.
            var direction := Vector3(.025,-1,.535).normalized()
            var swivel := Quaternion(hold.x,direction)
            hold = Basis(Quaternion.IDENTITY.slerp(swivel,1.0-smoothstep(.971,1.27,t)))*hold
        cigarette.transform = Transform3D(hold,right*Hands.PINCH-hold.x*.026)
        lit = t>=Idle.LIGHT
        burn = clampf((t-Idle.LIGHT)/Idle.HOLD,0.0,1.0)
        _length = .084-.031*burn
        _coal.position.x = _length
        _paper.scale.y = (_length-.004-.024)/.056
        _paper.position.x = (_length-.004+.024)*.5
        _strength = _window(t,2.3,2.74,3.13,3.62)+_window(t,9.0,9.67,10.28,10.84)+_window(t,16.26,16.93,17.61,18.18)
        tip = _coal.global_position
    if not active and not dropped:
        cigarette.hide()
        lit = false
    _lamp.visible = spark>.01 or lit
    if spark>.01:
        _lamp.global_position = lighter.global_position+Vector3.UP*.021
        _lamp.light_energy = .019*intensity*spark
    elif lit:
        _lamp.global_position = tip
        _lamp.light_energy = .0015+.0048*_strength
    _glow()

func _glow() -> void:
    _ember.emission_energy_multiplier = 1.67+3.4*_strength if lit else 0.0
    if not lit and not _flame.visible:
        _lamp.hide()

func _release(body: Transform3D) -> void:
    dropped = true
    _drop_age = 0.0
    _from = cigarette.global_transform
    # Integrate the centre of the cigarette. The impact point is under
    # the ball of the right foot, clear of its current resting toe.
    _from.origin += _from.basis.x*_length*.5
    _rest = body*Idle.landing
    _rest.y = body.origin.y+RADIUS
    # The hand is already descending at release. Solve for the first
    # impact from that height so the trajectory has no upward hitch.
    var down := .96
    _flight = (sqrt(down*down+2.0*GRAVITY*maxf(.02,_from.origin.y-_rest.y))-down)/GRAVITY

func _fall(dt: float,steps: Steps) -> void:
    _drop_age += dt
    var t := _drop_age
    var u := clampf(t/_flight,0.0,1.0)
    var final := Basis(Vector3.UP,-.41)
    var spin := 2.0*PI*u
    var orient := Basis(Vector3.BACK,spin)*_from.basis.slerp(final,u)
    var center := _from.origin.lerp(_rest,u)
    center.y += .5*GRAVITY*_flight*_flight*u*(1.0-u)
    var since := maxf(0.0,t-_flight)
    if since>0.0:
        var a := minf(since/.131,1.0)
        var b := clampf((since-.131)/.073,0.0,1.0)
        var bounce := a*(1.0-a)+b*(1.0-b)*.32
        center.y += .084*bounce
        orient = orient*Basis(Vector3.BACK,.68*bounce)
    center += final*Vector3(.023,0,.018)*(1.0-smoothstep(0.0,.218,since))*u
    cigarette.global_transform = Transform3D(orient,center-orient.x*(_length*.5))
    tip = _coal.global_position
    var boot := steps.boots[1]
    if since>.2 and boot.planted and boot.anchor.distance_to(Idle.STAMP_AT)<.006:
        crushed = true
        _finish()
    elif lit:
        _lamp.global_position = tip

func _build_trail() -> void:
    var smoke := MultiMeshInstance3D.new()
    smoke.name = "Smoke"
    smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(smoke)
    smoke.top_level = true
    smoke.global_transform = Transform3D.IDENTITY
    var mat := ShaderMaterial.new()
    mat.shader = Shader.new()
    mat.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec4 puff;
void vertex() {
    puff = INSTANCE_CUSTOM;
    MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
        INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
    VERTEX.xy *= puff.x;
}
float hash(vec2 a) {return fract(sin(dot(a,vec2(46.17,71.97)))*273.45);}
float noise(vec2 q) {
    vec2 p = floor(q);
    vec2 f = smoothstep(vec2(0.),vec2(1.),fract(q));
    return mix(mix(hash(p),hash(p+vec2(1.,0.)),f.x),
        mix(hash(p+vec2(0.,1.)),hash(p+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
    vec2 p = UV*2.-1.;
    float cloud = noise(p*2.07+vec2(puff.w,puff.y*1.3))*.69+noise(p*4.1+puff.w)*.31;
    float falloff = 1.-smoothstep(.09,.91,length(p)+.37*(.5-cloud));
    ALBEDO = vec3(.68,.737,.79)*(.74+.34*cloud);
    ALPHA = puff.z*falloff*(.25+cloud);
}"""
    var quad := QuadMesh.new()
    quad.material = mat
    _particles.transform_format = MultiMesh.TRANSFORM_3D
    _particles.use_custom_data = true
    _particles.mesh = quad
    _particles.instance_count = MAX_PUFFS
    _particles.visible_instance_count = 0
    smoke.multimesh = _particles

func _emit(at: Vector3,velocity: Vector3,radius: float,opacity := .084) -> void:
    if _life.size()>=MAX_PUFFS:
        return
    _trail.append(at)
    _motion.append(velocity)
    _life.append(0.0)
    _opacity.append(opacity)
    _scale.append(radius*_random.randf_range(.86,1.16))
    _curl.append(_random.randf()*TAU)

func advance(dt: float,idle: Idle,steps: Steps,body: Transform3D) -> void:
    if idle.action!=Idle.Action.BREAK:
        return
    if idle.cancel:
        _finish()
        return
    if crushed:
        return
    if dropped:
        _fall(dt,steps)
        if crushed:
            return
    elif idle.release_age>=0.0 and cigarette.visible:
        _release(body)
    if lit:
        if not _last_tip.is_finite():
            _last_tip = tip
        # Fill the path between samples when the cigarette moves faster
        # than the smoke rises. Motion cannot leave a chain of dots.
        var count := maxf(dt*45.0,_last_tip.distance_to(tip)/.010)
        if dropped:
            count = dt*34.0
        _embers += count
        while _embers>=1.0:
            _embers -= 1.0
            var origin := tip.lerp(_last_tip,clampf(_embers/maxf(count,.001),0.0,1.0))
            var thinning := smoothstep(.16,.58,_last_tip.distance_to(tip)/maxf(.0001,dt))
            _emit(origin,Vector3(.013,.169,-.02),.062,lerpf(.093,.024,thinning))
        _last_tip = tip
    else:
        _last_tip = Vector3.INF
    _puff += _out*dt*43.0
    while _puff>=1.0:
        _puff -= 1.0
        _emit(_mouth+_forward*.012,_forward*(.35+.43*_out)+Vector3.UP*.031,.174)
    if _life.is_empty():
        return
    for i in range(_life.size()-1,-1,-1):
        _life[i] += dt
        var v := _life[i]/1.48
        if v>=1.0:
            _life.remove_at(i)
            _trail.remove_at(i)
            _motion.remove_at(i)
            _scale.remove_at(i)
            _opacity.remove_at(i)
            _curl.remove_at(i)
            continue
        var flow := Vector3(.068+.056*sin(_curl[i]+v*7.9),.216,.035*cos(_curl[i]-v*7.4))
        _motion[i] = _motion[i].lerp(flow,1.0-exp(-dt*2.24))
        _trail[i] += _motion[i]*dt
        var size := _scale[i]*(.244+1.55*pow(v,.69))
        var opacity := _opacity[i]*(1.0-smoothstep(.0,.93,v))
        _particles.set_instance_transform(i,Transform3D(Basis.IDENTITY,_trail[i]))
        _particles.set_instance_custom_data(i,Color(size,v,opacity,_curl[i]))
    _particles.visible_instance_count = _life.size()
