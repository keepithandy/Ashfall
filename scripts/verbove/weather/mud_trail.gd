extends MultiMeshInstance3D
## The same short trail drives the visible marks and patrol observations.
## Player gait advances only on grounded movement, regardless of sound or FX.
const Puddles = preload("res://scripts/verbove/weather/puddles.gd")
const Rain = preload("res://scripts/verbove/weather/rainfall.gd")
const Front = preload("res://scripts/verbove/weather/front.gd")
const Tread = preload("res://assets/shaders/verbove/bootprint.gdshader")
const CAPACITY := 48
const STEPS := 8
const MIN_POOL := .20

class Mark:
    var serial:int
    var pose:Transform3D
    var side:float
    var ink:float
    var created:float
    var washed:float

var marks:Array[Mark]=[]
var remaining:=0
var _serial:=0
var _contact:=0
var _wash:=0.
var _loaded_at:=-INF
var _material:ShaderMaterial
@onready var _front:Front=get_parent().weather_front
@onready var _actor=$"../Player"
@onready var _field=$"../FieldExpedition"
@onready var _terrain:Node3D=$"../Terrain"

func _ready() -> void:
    _actor.arrival_reset.connect(_clear)
    _clear()
    if DisplayServer.get_name()=="headless":return
    var sole:=PlaneMesh.new()
    sole.size=Vector2(.21,.39)
    multimesh=MultiMesh.new()
    multimesh.transform_format=MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data=true
    multimesh.mesh=sole
    multimesh.instance_count=CAPACITY
    multimesh.visible_instance_count=0
    _material=ShaderMaterial.new()
    _material.shader=Tread
    _material.render_priority=8
    material_override=_material
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF

func _clear() -> void:
    _contact=floori(_actor.gait_phase)
    remaining=0
    marks.clear()
    if multimesh:multimesh.visible_instance_count=0

func _physics_process(delta:float) -> void:
    var step:=floori(_actor.gait_phase)
    var planted:=step>_contact
    _contact=step
    if not _field.field_time_active():return
    if not marks.is_empty():
        # About 20 field seconds in a downpour. Store time as accumulated
        # erosion so a change in rain never makes an old print reappear.
        _wash+=delta*(.022+.030*_front.rain)
        var removed:=false
        while not marks.is_empty() and _wash-marks[0].washed>=1.:
            marks.pop_front()
            removed=true
        if removed:_sync()
        if _material:_material.set_shader_parameter("wash",_wash)
    if _front.rain<=.001 or _front.seconds-_loaded_at>18.:
        remaining=0
    if planted and _front.rain>.001 and _actor.is_on_floor() and (_front.film>=MIN_POOL or remaining>0):
        _plant(step)

func _plant(step:int) -> void:
    var side:=-1. if step%2==0 else 1.
    var boot:Vector3=_actor.global_position+_actor.global_basis.x*(side*.115)
    var ray:=PhysicsRayQueryParameters3D.create(boot+Vector3.UP*.19,boot-Vector3.UP*.24,1,[_actor.get_rid()])
    var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
    # Only the surveyed ground has this water film. No bridge decks, indoor
    # floors, river water or floating prints off the side of a step.
    if hit.is_empty() or hit.collider.get_parent()!=_terrain or hit.normal.y<.72:return
    var point:Vector3=hit.position
    var p:=Vector2(point.x,point.z)
    if Rain.ceiling(p)>=point.y+.25 or point.y<=get_parent().land.creek_water_y(p.y):return
    # The toe or heel can clip a pool even when the arch misses its edge.
    var axis:Vector2=Vector2(_actor.global_basis.z.x,_actor.global_basis.z.z)*.105
    if Puddles.standing_water(p,_front.film)>=MIN_POOL \
      or Puddles.standing_water(p-axis,_front.film)>=MIN_POOL \
      or Puddles.standing_water(p+axis,_front.film)>=MIN_POOL:
        remaining=STEPS
        _loaded_at=_front.seconds
        return
    if remaining==0:return
    var normal:Vector3=hit.normal
    var forward:Vector3=(-_actor.global_basis.z).slide(normal).normalized()
    var out_toe:=forward.rotated(normal,-side*.075)
    var mark:=Mark.new()
    _serial+=1
    mark.serial=_serial
    mark.pose=Transform3D(Basis(out_toe.cross(normal),normal,-out_toe),point+normal*.003)
    mark.side=side
    mark.ink=.22+.78*remaining/STEPS
    mark.created=_front.seconds
    mark.washed=_wash
    remaining-=1
    if marks.size()==CAPACITY:marks.pop_front()
    marks.append(mark)
    _sync()

func clarity(mark:Mark) -> float:
    return mark.ink*(1.-smoothstep(.23,1.,_wash-mark.washed))

func _sync() -> void:
    if not multimesh:return
    for i in marks.size():
        var mark:=marks[i]
        multimesh.set_instance_transform(i,mark.pose)
        multimesh.set_instance_custom_data(i,Color(mark.side,mark.ink,mark.washed,mark.serial%113))
    multimesh.visible_instance_count=marks.size()
