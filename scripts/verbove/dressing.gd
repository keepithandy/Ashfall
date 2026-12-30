@tool
extends Node3D
## Garden and indoor details are survey data. Only generate drawing batches
## within sight of the current camera. Gameplay storage and collision live
## in the permanently loaded buildings, independent of these decorations.
const SIDE:=23.
const RADIUS:=4
@export_storage var library: Dictionary={}
@export_storage var parcels: Dictionary={}
var active: Dictionary={}
var at:=Vector2i.MAX

func _ready() -> void:
    if DisplayServer.get_name()=="headless":
        set_process(false)
        return
    process_mode=Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
    var camera:=get_viewport().get_camera_3d()
    if not camera: return
    var p:=to_local(camera.global_position)
    var cell:=Vector2i(floori(p.x/SIDE),floori(p.z/SIDE))
    if cell==at:return
    at=cell
    for old: Vector2i in active.keys():
        var diff: Vector2i=(old-cell).abs()
        if maxi(diff.x,diff.y)>RADIUS:
            active[old].queue_free()
            active.erase(old)
    for x in range(at.x-RADIUS,at.x+RADIUS+1):
        for z in range(at.y-RADIUS,at.y+RADIUS+1):
            var key:=Vector2i(x,z)
            if parcels.has(key) and not active.has(key):
                _show(key)

func _show(cell: Vector2i) -> void:
    var sector:=Node3D.new()
    sector.position=Vector3((cell.x+.5)*SIDE,0,(cell.y+.5)*SIDE)
    active[cell]=sector
    for tag: String in parcels[cell]:
        var part: Dictionary=library[tag]
        var row: Array=parcels[cell][tag]
        var data: PackedFloat32Array=row[0]
        var bounds: AABB=row[1]
        var multi:=MultiMesh.new()
        multi.transform_format=MultiMesh.TRANSFORM_3D
        multi.mesh=part.mesh
        multi.instance_count=data.size()/12
        multi.buffer=data
        var batch:=MultiMeshInstance3D.new()
        batch.name=tag
        batch.multimesh=multi
        batch.material_override=part.material
        batch.custom_aabb=bounds.grow(.045)
        batch.visibility_range_end=part.reach+bounds.size.length()*.4
        batch.visibility_range_end_margin=3.
        if not part.shadows:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sector.add_child(batch)
    add_child(sector)
