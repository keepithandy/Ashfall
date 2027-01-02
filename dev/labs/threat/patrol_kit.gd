extends Node3D
## Visual-only carry. No player, inventory, combat or pickup dependencies.
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const Grips = preload("res://scripts/equipment/rifle_grips.gd")
const Transfer = preload("res://dev/labs/threat/patrol_transfer.gd")
const Rifle = preload("res://assets/models/firearms/rifle.glb")
const Finish = preload("res://scripts/firearms/finish.gdshader")
const Timber = preload("res://assets/materials/architecture/wood_table_001/albedo.jpg")
const BACK_STUD := Vector3(0,-0.090,0.236)
const FRONT_STUD := Vector3(0,-0.048,-0.358)
const HIP := Vector3(0,0.9475,0.02)
var rifle: Node3D
var motion := Transfer.new()
var grips := Grips.new()
var wrists: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY]
var webbing := ImmediateMesh.new()
var strap := StandardMaterial3D.new()
var buckle: MeshInstance3D
var keeper: MeshInstance3D
var folded := ImmediateMesh.new()
var strap_point := Vector3.ZERO

func build() -> void:
    name = "PatrolCarry"
    rifle = Rifle.instantiate()
    add_child(rifle)
    for mesh: MeshInstance3D in rifle.find_children("*","MeshInstance3D",true,false):
        for i in mesh.mesh.get_surface_count():
            var original := mesh.mesh.surface_get_material(i) as StandardMaterial3D
            var finish := ShaderMaterial.new()
            finish.shader = Finish
            finish.set_shader_parameter("tint",original.albedo_color)
            finish.set_shader_parameter("timber",Timber)
            finish.set_shader_parameter("wood",original.resource_name in ["Walnut","Grip","Check"])
            finish.set_shader_parameter("paint",original.resource_name in ["Black","Shell","Canvas","Wire","Bakelite"])
            finish.set_shader_parameter("wrap",original.resource_name=="Canvas")
            mesh.set_surface_override_material(i,finish)
    var sling := MeshInstance3D.new()
    sling.name = "Webbing"
    sling.mesh = webbing
    strap.albedo_color = Color("#605b43")
    strap.albedo_texture = _weave()
    strap.cull_mode = BaseMaterial3D.CULL_DISABLED
    strap.roughness = 0.94
    add_child(sling)
    var fold := MeshInstance3D.new()
    fold.name = "SlingReturn"
    fold.mesh = folded
    add_child(fold)
    var black := StandardMaterial3D.new()
    black.albedo_color = Color("#302e2a")
    black.roughness = 0.68
    black.metallic = 0.55
    for stud: Vector3 in [BACK_STUD,FRONT_STUD]:
        var eye := MeshInstance3D.new()
        var loop := TorusMesh.new()
        loop.inner_radius = 0.010
        loop.outer_radius = 0.016
        loop.rings = 16
        loop.ring_segments = 6
        eye.mesh = loop
        eye.material_override = black
        eye.position = stud
        eye.rotation.x = PI*0.5
        eye.scale.x = 1.28
        rifle.add_child(eye)
    buckle = _bar(black,Vector3(.04,.006,.009))
    add_child(buckle)
    for side in [-1,1]:
        var edge := _bar(black,Vector3(.004,.034,.008))
        edge.position.x = .018*side
        buckle.add_child(edge)
        var rail := _bar(black,Vector3(.034,.004,.008))
        rail.position.y = .015*side
        buckle.add_child(rail)
    keeper = _bar(black,Vector3(.035,.008,.007))
    add_child(keeper)

func _bar(finish: Material,size: Vector3) -> MeshInstance3D:
    var piece := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    piece.mesh = box
    piece.material_override = finish
    return piece

func _weave() -> Texture2D:
    var tile := Image.create(64,64,false,Image.FORMAT_RGB8)
    for x in 64:
        var edge := mini(x,63-x)
        for y in 64:
            var shade := .84+.07*sin(x*PI*.5)+.06*cos(y*PI*.5)
            if edge<3:
                shade *= .67
            elif edge in [6,7] and y%16<9:
                shade = 1.0
            tile.set_pixel(x,y,Color(shade,shade,shade))
    tile.generate_mipmaps()
    return ImageTexture.create_from_image(tile)

func pose(pelvis: Vector3,chest: Basis,phase: float,weight: float,run: float,turn: float,breath: float,idle: Idle) -> void:
    var gait := sin(phase-0.48)*weight
    var impact := cos(2.0*phase-1.6)*weight
    var lag := sin(2.0*phase-0.66)*weight
    var carry := Transform3D(chest,pelvis-chest*HIP)
    var axis := Vector3(0.507+0.021*gait-0.018*turn,0.87,-0.019+0.007*lag)
    var here := Vector3(-0.119+0.006*gait,1.176+lag*(0.004+0.007*run),0.185+0.004*run+0.004*impact)
    here += Vector3(.011,.027,-.006)*idle.pull
    var back := Transform3D(Basis.looking_at(axis,Vector3(-0.87,0.485,0)),here)
    axis = Vector3(-0.753-0.041*run+0.011*gait,-0.39+0.078*run+0.017*lag,-0.54-0.009*turn)
    here = Vector3(-0.081+0.005*gait,1.235+0.003*breath+0.043*run+0.009*impact,-0.401+0.006*lag)
    var low := Transform3D(Basis.looking_at(axis)*Basis(Vector3.BACK,-0.14),here)
    # Bring the support hand closer on a run. The stock stays by the
    # ribs and the fore-end trails the shoulder rotation slightly.
    var point := Vector3(0,-.062,.265)
    var brace := low*point-Vector3.RIGHT*.045*run
    var lag_yaw := -.041*cos(phase-.22)*weight
    var cradle := Basis(Vector3.UP,run*(.066+lag_yaw*.52))
    low.basis = cradle*low.basis*Basis(Vector3.BACK,run*(.025*lag-.014*gait))
    low.origin = brace-low.basis*point
    # Raise the fore-end on the fixed stock hand. Ease the support
    # hand along the wood, briefly release pressure and close again.
    if idle.carry>0.0:
        var pivot := low*grips.stock.wrist.origin
        low.basis = low.basis*Basis(Vector3.RIGHT,.115*idle.carry)
        low.origin = pivot-low.basis*grips.stock.wrist.origin+Vector3(.003,.021,.006)*idle.carry
    var prop := motion.sample(back,low,grips)
    rifle.transform = carry*prop
    for i in 2:
        wrists[i] = carry*motion.wrists[i]
    if idle.carry>0.0:
        wrists[0].origin += rifle.basis*Vector3(0,-.006*idle.squeeze,.052*idle.slide)
    _strap(carry,prop,lag,idle.pull)

# Both ends of the sling feed around the same shoulder. In chest space
# the butt travels round the flank first and the fore-end follows it.
# Sample the guides from the pose so reversing or pausing needs no reset.
const SUBDIV := 4
const SEAT := 8
const ADJUSTER := 6*SUBDIV
const WEB_LENGTH := 2.034

func _strap(carry: Transform3D,prop: Transform3D,lag: float,tug: float) -> void:
    var rear := prop*BACK_STUD
    var fore := prop*FRONT_STUD
    var t := motion.time
    var peel := smoothstep(.70,.9,t)
    var wrap := smoothstep(.774,1.074,t)
    var reach := smoothstep(.75,1.06,t)
    var draw := smoothstep(1.13,1.48,t)
    var ready := smoothstep(1.62,2.19,t)
    var load_side := smoothstep(.783,1.03,t)*(1.0-smoothstep(1.126,1.392,t))
    var shift := Vector3(.017,-.037,-.055)*tug
    var lip := Vector3(.139,1.395,-.155)+shift
    lip += Vector3(.114,-.04,.041)*load_side
    var line: Array[Vector3] = [rear]
    # The rear loop clears the lower edge of the radio as the butt swings.
    var hip := Vector3(.197,1.101,-.104)
    line.append(Vector3(.083,.941,.213).lerp(rear.lerp(hip,.25),peel))
    line.append(Vector3(.18,.986,.161).lerp(rear.lerp(hip,.49),peel))
    line.append(Vector3(.199,1.024,.039).lerp(rear.lerp(hip,.75),peel))
    line.append(hip)
    line.append(Vector3(.176,1.241,-.142)+shift*.27)
    for j in range(1,6):
        var fraction := j/6.0
        var span := rear.lerp(lip,fraction)
        span.z -= .042*sin(PI*fraction)*(1.0-ready)
        line[j] = line[j].lerp(span,wrap)
    line.append(lip)
    line.append(Vector3(.138,1.487,-.108)+shift*.26+Vector3(.094,-.022,.012)*load_side)
    line.append(Vector3(.132,1.548,.002)+Vector3(.077,-.018,0)*load_side)
    line.append(Vector3(.126,1.531,.081)+Vector3(.106,-.035,.004)*load_side)
    line.append(Vector3(.122,1.485,.132)+Vector3(.132,-.076,.017)*load_side)
    # Feed the long leg down behind the arm before laying it under the fore-end.
    var heel := line[-1]
    var under := Vector3(.266,1.266,-.042)
    var back := Vector3(.218,1.333,.114)
    var lead := Vector3(.246,1.235,-.148)
    for j in range(1,7):
        var fraction := j/7.0
        var span := heel.lerp(fore,fraction)
        var side := heel.lerp(back,j*.5) if j<3 else back.lerp(under,(j-2)*.5)
        if j>4:
            side = under.lerp(fore,(j-4)/3.0)
        var guide := side
        if j>3:
            guide = lead.lerp(fore,(j-4)/3.0)
        elif j==3:
            guide = under
        var route := side.lerp(guide,draw)
        line.append(span.lerp(route,reach*(1.0-load_side)))
    line.append(fore)
    strap_point = carry*lip
    _drape(line,t,lag,tug)
    _ribbon(line,carry)

# The slider takes up the hanging loop as the stock seats on his back.
# Redistribute slack to the free span of the two-point sling. Keep the
# shoulder, adjuster and both swivels fixed at every step of the solve.
func _drape(line: Array[Vector3],t: float,lag: float,tug: float) -> void:
    var feed := smoothstep(.657,1.081,t)
    var length := lerpf(1.429,1.94,feed)-.018*tug
    var forward := smoothstep(.924,1.242,t)
    var swing := Vector3(.065*lag,-1.0,-.062*lag)
    var stock := Vector3(-.094,-1.0,.053).lerp(swing+Vector3(.19,0,.11),feed)
    var tip := swing+Vector3(.21*(1.0-forward),0,lerpf(-.82,-.21,forward))
    # The loose leg trails the swivel as it passes the hip.
    tip.x -= .66*smoothstep(.854,1.091,t)*(1.0-smoothstep(1.123,1.334,t))
    var fall := PackedVector3Array()
    fall.resize(line.size())
    for i in range(1,6):
        fall[i] = stock*sin(i*PI/6.0)*(1.0-.95*forward)
    for i in range(11,17):
        var pendulum := sin(PI*(i-10)/7.0)
        var free := maxf(0.0,sin(PI*(i-13)/4.0))
        fall[i] = tip*lerpf(.61*feed*pendulum,free,forward)
    var low := 0.0
    var high := .45
    for iteration in 10:
        var amount := (low+high)*.5
        var distance := 0.0
        var last := line[0]
        for i in range(1,line.size()):
            var point := line[i]+fall[i]*amount
            distance += last.distance_to(point)
            last = point
        if distance<length:
            low = amount
        else:
            high = amount
    for i in range(1,line.size()-1):
        line[i] += fall[i]*low

# Work outwards from the shoulder pad. Project the width onto each new
# tangent instead of recomputing its sign at every bend.
func _ribbon(guide: Array[Vector3],carry: Transform3D) -> void:
    var line := PackedVector3Array()
    for i in guide.size()-1:
        var a := guide[maxi(0,i-1)]
        var b := guide[i]
        var c := guide[i+1]
        var d := guide[mini(guide.size()-1,i+2)]
        # Centripetal knots prevent a loop when the forward swivel
        # comes almost flush with the back of the shoulder.
        var before := sqrt(maxf(.0001,a.distance_to(b)))
        var span := sqrt(maxf(.0001,b.distance_to(c)))
        var after := sqrt(maxf(.0001,c.distance_to(d)))
        for k in SUBDIV:
            line.append(b.cubic_interpolate_in_time(c,a,d,float(k)/SUBDIV,span,-before,span+after))
    line.append(guide[-1])
    var widths := PackedVector3Array()
    widths.resize(line.size())
    for step in [-1,1]:
        var width := Vector3.RIGHT
        var j := SEAT*SUBDIV
        while j>=0 and j<line.size():
            var along := (line[mini(j+1,line.size()-1)]-line[maxi(j-1,0)]).normalized()
            width = width.slide(along).normalized()
            widths[j] = width
            j += step
    webbing.clear_surfaces()
    webbing.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,strap)
    var length := 0.0
    var frames: Array[Transform3D] = []
    for j in line.size():
        if j>0:
            length += line[j].distance_to(line[j-1])
        var along := (line[mini(j+1,line.size()-1)]-line[maxi(j-1,0)]).normalized()
        var width := widths[j]
        var normal := along.cross(width).normalized()
        var frame := carry*Transform3D(Basis(-width,along,normal),line[j])
        _pair(webbing,frame,length)
        if j<=ADJUSTER:
            frames.append(frame)
    webbing.surface_end()
    buckle.transform = frames[-1].translated_local(Vector3(0,0,.005))
    _return_loop(frames,maxf(.022,(WEB_LENGTH-length)*.5))

func _pair(mesh: ImmediateMesh,frame: Transform3D,distance: float) -> void:
    for side in [-1,1]:
        mesh.surface_set_normal(frame.basis.z)
        mesh.surface_set_uv(Vector2(.5+.49*side,distance/.03))
        mesh.surface_add_vertex(frame.origin-frame.basis.x*(.015*side))

# Fold the unused webbing back along the chest strap. The keeper slides
# by half the change in free length because the strap doubles back here.
func _return_loop(frames: Array[Transform3D],span: float) -> void:
    folded.clear_surfaces()
    folded.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,strap)
    var distance := 0.0
    var end := ADJUSTER
    var turn := frames[end]
    while end>0:
        _pair(folded,frames[end].translated_local(Vector3(0,0,.003)),distance)
        var step := frames[end].origin.distance_to(frames[end-1].origin)
        if distance+step>=span:
            turn = frames[end].interpolate_with(frames[end-1],(span-distance)/step)
            break
        distance += step
        end -= 1
    _pair(folded,turn.translated_local(Vector3(0,0,.003)),span)
    _pair(folded,turn.translated_local(Vector3(0,0,.006)),span)
    keeper.transform = turn.translated_local(Vector3(0,0,.006))
    for i in range(end,ADJUSTER+1):
        _pair(folded,frames[i].translated_local(Vector3(0,0,.006)),distance)
        if i<ADJUSTER:
            distance -= frames[i].origin.distance_to(frames[i+1].origin)
    folded.surface_end()
