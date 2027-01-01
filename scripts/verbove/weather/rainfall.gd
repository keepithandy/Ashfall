extends Node3D
## World rain for the compatibility renderer. The outer volume is analytic.
## Near the listener each primary drop has a finite flight and emits a cluster
## of child particles when it hits. All buffers are reused across showers.
const Cover = preload("res://scenes/terrain/verbove_rain_cover.res")
const Streak = preload("res://assets/shaders/verbove/rain_streaks.gdshader")
const Drop = preload("res://assets/shaders/verbove/raindrop.gdshader")
const Spray = preload("res://assets/shaders/verbove/impacts.gdshader")
const PRIMARY_COUNT := 384
const IMPACT_COUNT := 480
const VOLUMES := [18500,32000]
var sheets: Array[MultiMeshInstance3D] = []
var primary: MultiMeshInstance3D
var impacts: MultiMeshInstance3D
var cover_texture: ImageTexture
var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()
var _size := PackedFloat32Array()
var _active := 0
var _next := 0
var _budget := 0.
var _runoff := 0.
var _rng := RandomNumberGenerator.new()
var _flow := Vector2.ZERO
var _scan := Vector2.INF
var _lips: Array[Vector3] = []
var _step := 0
var _clock := 0.
var _land
var _last_hit := -1.
var _last_step := -1.
var step_gain := 0.
var left_wake := Vector4.ZERO
var right_wake := Vector4.ZERO
var _contact_count := 0
var _drip_count := 0
var nearest_drip := Vector3.INF

static func ceiling(p: Vector2) -> float:
    var cell := Vector2i((p/16.).floor())+Vector2i(64,64)
    if cell.x<0 or cell.y<0 or cell.x>=128 or cell.y>=128: return -16.
    var page := int(Cover.get_pixelv(cell).r)
    if page==0: return -16.
    var s := Vector2i((p*8.).floor())
    return Cover.get_pixel((page%16)*128+(s.x&127),(page>>4)*128+(s.y&127)).r-16.

static func shelter(eye: Vector3) -> float:
    var p := Vector2(eye.x,eye.z)
    var amount := .44 if ceiling(p)>eye.y else 0.
    for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
        if ceiling(p+d*.74)>eye.y: amount+=.14
    return minf(1.,amount)

func install(world) -> void:
    _land=world.land
    _rng.seed=18267
    cover_texture=ImageTexture.create_from_image(Cover)
    _positions.resize(PRIMARY_COUNT)
    _velocities.resize(PRIMARY_COUNT)
    _size.resize(PRIMARY_COUNT)
    for i in 2:
        var sheet:=_batch("NearRain" if i==0 else "DistantRain",QuadMesh.new(),Streak,VOLUMES[i])
        sheet.material_override.set_shader_parameter("span",20. if i==0 else 47.)
        sheet.material_override.set_shader_parameter("rain_cover",cover_texture)
        for j in VOLUMES[i]:
            sheet.multimesh.set_instance_transform(j,Transform3D.IDENTITY)
            sheet.multimesh.set_instance_custom_data(j,Color(_rng.randf(),_rng.randf(),_rng.randf(),_rng.randf()))
        sheets.append(sheet)
    primary=_batch("ContactDrops",QuadMesh.new(),Drop,PRIMARY_COUNT)
    impacts=_batch("SplashSubEmitter",_cluster(),Spray,IMPACT_COUNT)
    for i in IMPACT_COUNT:
        impacts.multimesh.set_instance_custom_data(i,Color(-1,0,0,0))
    impacts.multimesh.visible_instance_count=IMPACT_COUNT

func _batch(label:String, mesh:Mesh, shader:Shader, capacity:int) -> MultiMeshInstance3D:
    var node:=MultiMeshInstance3D.new()
    node.name=label
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=mesh
    mm.instance_count=capacity
    mm.visible_instance_count=0
    node.multimesh=mm
    var mat:=ShaderMaterial.new()
    mat.shader=shader
    mat.render_priority=20 if shader==Spray else 21
    node.material_override=mat
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    node.custom_aabb=AABB(Vector3(-800,-80,-800),Vector3(1600,400,1600))
    node.hide()
    add_child(node)
    return node

func _cluster() -> ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 5:
        for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
            st.set_uv(uv)
            st.set_uv2(Vector2(i,0))
            st.add_vertex(Vector3(uv.x-.5,uv.y-.5,0))
    return st.commit()

func _surface(p:Vector2) -> float:
    return maxf(_land.ground(p.x,p.y),_land.creek_water_y(p.y))

func _road(p:Vector2) -> float:
    match _land.Roads.surface(p):
        "asphalt":return 1.
        "gravel":return .59
        "soil":return .31
        _:return 0.

# Find gutter lips near the player by looking for drops in the roof survey.
# A fixed world grid means streams stay attached to their corner as we walk.
func _find_lips(eye:Vector3) -> void:
    var center:=Vector2(eye.x,eye.z)
    if center.distance_squared_to(_scan)>2.25:
        _scan=center
        _lips.clear()
        var anchor:=Vector2i(center.floor())
        for z in range(anchor.y-8,anchor.y+9):
            for x in range(anchor.x-8,anchor.x+9):
                var p:=Vector2(x+.375,z+.375)
                var h:=ceiling(p)
                if h<eye.y+.25 or h>eye.y+8.: continue
                for dir: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
                    if ceiling(p+dir) > h-1.7: continue
                    var edge:=p
                    for i in 8:
                        edge+=dir*.125
                        var here:=ceiling(edge)
                        if here<h-1.7:
                            var lip:=edge+dir*.054
                            if ceiling(lip)<h-1.7:
                                _lips.append(Vector3(lip.x,h-.05,lip.y))
                            break
                        h=here
    nearest_drip=Vector3.INF
    var best:=81.
    for p in _lips:
        var dist:=eye.distance_squared_to(p)
        if dist<best:
            best=dist
            nearest_drip=p

func _spawn(at:Vector3, v:Vector3, size:float) -> void:
    if _active==PRIMARY_COUNT:return
    _positions[_active]=at
    _velocities[_active]=v
    _size[_active]=size
    _active+=1

func _emit(at:Vector3, scale:float, wet:float, surface:float, normal:Vector3, age:=0., travel:=Vector3.ZERO) -> void:
    var mm:=impacts.multimesh
    var frame:=Basis(Quaternion(Vector3.UP,normal))
    if travel.length_squared()>.001:
        # Reserve negative scale for a boot contact. Its local -Z points in
        # the direction of travel and gives the spray forward momentum.
        frame=Basis.looking_at(travel.slide(normal).normalized(),normal)
        scale=-scale
    mm.set_instance_transform(_next,Transform3D(frame,at+Vector3.UP*.012))
    mm.set_instance_custom_data(_next,Color(_clock-age,_rng.randf(),scale,wet*surface))
    _next=(_next+1)%IMPACT_COUNT
    _last_hit=_clock
    _contact_count+=1

func _hit(pos:Vector3, power:float, soaked:float, age:float, roof:bool) -> void:
    var p:=Vector2(pos.x,pos.z)
    var liquid:bool=not roof and absf(pos.y-_land.creek_water_y(pos.z))<.006
    var road:=1. if liquid or roof else _road(p)
    var normal:=Vector3.UP
    if not roof and not liquid:
        normal=Vector3(pos.y-_surface(p+Vector2(.16,0)),.16,pos.y-_surface(p+Vector2(0,.16))).normalized()
    var rebound:=lerpf(.44,1.,smoothstep(.1,.55,road))
    _emit(pos,power*rebound,1. if liquid else soaked,road,normal,age)

func _advance_contacts(eye:Vector3,dt:float,rain:float,film:float,wind:Vector2) -> void:
    _budget+=dt*rain*570.
    while _budget>=1.:
        _budget-=1.
        var d:=Vector2.from_angle(_rng.randf()*TAU)*sqrt(_rng.randf())*8.2
        var p:=Vector2(eye.x,eye.z)+d
        var y:=maxf(_surface(p),ceiling(p))
        if y>eye.y+3.5:continue
        var v:=Vector3(wind.x*.85,-_rng.randf_range(6.3,9.2),wind.y*.85)
        _spawn(Vector3(p.x,y,p.y)-v*_rng.randf_range(.12,.36),v,_rng.randf_range(.64,1.12))
    if not _lips.is_empty():
        _runoff+=minf(76.,_lips.size()*3.5)*dt*film*(.14+.86*rain)
        while _runoff>=1.:
            _runoff-=1.
            var e:=_lips[_rng.randi_range(0,_lips.size()-1)]
            var drift:=wind*_rng.randf_range(.007,.042)
            _spawn(e,Vector3(drift.x,-.6,drift.y),1.45)
            _drip_count+=1
    var live:=0
    for i in _active:
        var a:=_positions[i]
        var v:=_velocities[i]
        var size:=_size[i]
        if size>1.2: v.y-=9.81*dt
        var b:=a+v*dt
        if eye.distance_squared_to(b)>196.:continue
        var p:=Vector2(b.x,b.z)
        var roof:=ceiling(p)
        var floor_y:=_surface(p)
        var y:=maxf(floor_y,roof)
        if b.y<=y:
            # Entering the underside of an overhang kills the parent silently.
            if a.y>=y-.028:
                var age:=clampf((y-b.y)/-v.y,0.,dt)
                b-=age*v
                b.y=y
                _hit(b,size,film,age,roof>floor_y)
            continue
        _positions[live]=b
        _velocities[live]=v
        _size[live]=size
        primary.multimesh.set_instance_transform(live,Transform3D(Basis.IDENTITY,b))
        primary.multimesh.set_instance_custom_data(live,Color(v.x,v.y,v.z,size))
        live+=1
    _active=live
    primary.multimesh.visible_instance_count=live
    primary.visible=live>0
    impacts.visible=_clock-_last_hit<.5
    impacts.material_override.set_shader_parameter("seconds",_clock)
    impacts.material_override.set_shader_parameter("wind",wind)

func settling() -> bool:
    return _active>0 or impacts.visible

func footfall(audio,film:float,seconds:float,reduced:bool) -> bool:
    if audio.played_steps==_step:return false
    _step=audio.played_steps
    if audio.inside or film<.21 or not audio.player.is_on_floor():return false
    var actor:CharacterBody3D=audio.player
    var travel:=actor.get_real_velocity()
    travel.y=0.
    var pace:=smoothstep(.35,5.6,travel.length())
    var left:=_step%2==0
    var point:=actor.global_position+actor.global_basis.x*(-.115 if left else .115)
    var p:=Vector2(point.x,point.z)
    point.y=maxf(_land.surface_height_at(p.x,p.y),_land.creek_water_y(p.y))
    # Reject steps on elevated walkways without a matching surveyed surface.
    if ceiling(p)>point.y+.09 or absf(actor.global_position.y-point.y)>.46:return false
    var water:bool=audio.current_surface=="shallow_water"
    var road:=1. if water else _road(p)
    if audio.current_surface=="wood":road=.43
    if road<.26:return false
    var force:=film*(.46+.54*pace)*road
    step_gain=sqrt(force)*(.42 if water else 1.)
    _last_step=_clock
    if reduced:return true
    var normal:=Vector3.UP if water else actor.get_floor_normal()
    if normal.y<.5: normal=Vector3.UP
    var scale:=.81+1.88*sqrt(force)
    _emit(point,scale,film,road,normal,0.,travel)
    if force>.45:
        _emit(point+travel.normalized().slide(normal)*.096,scale*.78,0.,0.,normal,0.,travel)
    # Keep both feet alive independently so the waves can cross.
    var wake:=Vector4(p.x,p.y,seconds,force)
    if left:left_wake=wake
    else:right_wake=wake
    return true

func update_rain(dt:float,eye:Vector3,wet:float,film:float,wind:Vector2,light:float,flash:float,beam:SpotLight3D,reduced:bool) -> void:
    _clock+=dt
    _flow+=wind*dt
    var amount:=wet*(.32 if reduced else 1.)
    for i in 2:
        var sheet:=sheets[i]
        var count:=roundi(VOLUMES[i]*amount)
        sheet.visible=count>0
        if not sheet.visible:continue
        sheet.multimesh.visible_instance_count=count
        var mat:ShaderMaterial=sheet.material_override
        mat.set_shader_parameter("seconds",_clock)
        mat.set_shader_parameter("travel",_flow)
        mat.set_shader_parameter("wind",wind)
        mat.set_shader_parameter("strength",wet)
    if film>.0:
        _find_lips(eye)
    else:
        nearest_drip=Vector3.INF
    _advance_contacts(eye,dt,amount,film,wind)
    var lamp:=beam.is_visible_in_tree() and beam.light_energy>.0 and beam.light_cull_mask!=0
    for batch in [sheets[0],sheets[1],primary,impacts]:
        if not batch.visible:continue
        var mat:ShaderMaterial=batch.material_override
        mat.set_shader_parameter("wet_light",light)
        mat.set_shader_parameter("backlight",flash)
        if batch==primary:continue
        mat.set_shader_parameter("lamp_range",beam.spot_range if lamp else 0.)
        if lamp:
            mat.set_shader_parameter("lamp_origin",beam.global_position)
            mat.set_shader_parameter("lamp_direction",-beam.global_basis.z.normalized())
            mat.set_shader_parameter("lamp_cos",cos(deg_to_rad(beam.spot_angle)))
