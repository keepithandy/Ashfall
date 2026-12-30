@tool
extends Node3D
## This file is the Verbove placement layer. Each PackedScene in catalogue
## is also usable directly in a different level with no terrain dependency.
const SIDE := 28.
const RADIUS := 2
const DRIFT := preload("res://assets/materials/verbove/brown_mud_leaves_01/Diffuse.jpg")

@export_storage var catalogue: Dictionary = {}
@export_storage var cells: Dictionary = {}
@export_storage var footprint: Image

var active := {}
var _parts := {}
var _at := Vector2i.MAX
var _pressed: Texture2D

func _ready() -> void:
    if DisplayServer.get_name()=="headless":
        set_process(false)
        return
    process_mode = Node.PROCESS_MODE_ALWAYS
    var terrain := get_node_or_null("../Terrain")
    if terrain and terrain.get_child_count():
        var soil := terrain.get_child(0).get_node_or_null("Soil") as MeshInstance3D
        if soil:
            var surface := soil.mesh.surface_get_material(0) as ShaderMaterial
            surface.set_shader_parameter(&"drift",DRIFT)
    var grass := get_node_or_null("../AshfallGrassCoverage")
    if grass and footprint:
        _pressed = ImageTexture.create_from_image(footprint)
        grass.material.set_shader_parameter(&"footprint",_pressed)

func _process(_delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    if camera:
        refresh(to_local(camera.global_position))

# One update per cell crossing. No per-prop physics, frame loop or random
# rolls on entry. High map views never instantiate the little objects.
func refresh(p: Vector3) -> void:
    var cell := Vector2i(floori(p.x/SIDE),floori(p.z/SIDE)) if p.y<105. else Vector2i.MAX
    if cell==_at:
        return
    _at = cell
    for old: Vector2i in active.keys():
        if cell==Vector2i.MAX or maxi(absi(old.x-cell.x),absi(old.y-cell.y))>RADIUS:
            active[old].queue_free()
            active.erase(old)
    if cell==Vector2i.MAX:
        return
    for x in range(cell.x-RADIUS,cell.x+RADIUS+1):
        for z in range(cell.y-RADIUS,cell.y+RADIUS+1):
            var slot := Vector2i(x,z)
            if cells.has(slot) and not active.has(slot):
                _open(slot)

# Extract templates once. The reusable scenes never need to enter the
# tree here. Batch identical surfaces per cell, including repeated cans,
# to avoid reserving a global shader slot per object on Compatibility.
func _template(key: String) -> Array:
    if not _parts.has(key):
        var cluster: Node3D = catalogue[key].instantiate()
        var list := []
        for part in cluster.get_children():
            if part is MeshInstance3D:
                list.append([part.mesh,part.transform,part.name,part.visibility_range_end,part.cast_shadow])
        _parts[key] = list
        cluster.free()
    return _parts[key]

func _open(slot: Vector2i) -> void:
    var layer := Node3D.new()
    layer.name = "Patch_%d_%d" % [slot.x,slot.y]
    layer.position = Vector3((slot.x+.5)*SIDE,0.,(slot.y+.5)*SIDE)
    active[slot] = layer
    var buckets := {}
    for item: Array in cells[slot]:
        var pose: Transform3D = item[1]
        pose.origin -= layer.position
        var wear := Color(float(item[2]),item[3],item[4],.625)
        for part: Array in _template(item[0]):
            if (part[2]==&"Regrowth" and not item[5]) or (part[2]==&"Windblown" and not item[6]):
                continue
            var mesh: Mesh = part[0]
            if not buckets.has(mesh):
                buckets[mesh] = [part[3],part[4],[],[]]
            var batch: Array = buckets[mesh]
            batch[0] = maxf(batch[0],part[3])
            batch[1] = maxi(batch[1],part[4])
            batch[2].append(pose*part[1])
            batch[3].append(wear)
    for mesh: Mesh in buckets:
        var batch: Array = buckets[mesh]
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.use_colors = true
        multi.use_custom_data = true
        multi.mesh = mesh
        multi.instance_count = batch[2].size()
        var bounds := AABB()
        for i in multi.instance_count:
            var transform_in_cell: Transform3D = batch[2][i]
            multi.set_instance_transform(i,transform_in_cell)
            multi.set_instance_color(i,Color.WHITE)
            multi.set_instance_custom_data(i,batch[3][i])
            var box := transform_in_cell*mesh.get_aabb()
            bounds = box if i==0 else bounds.merge(box)
        var draw := MultiMeshInstance3D.new()
        draw.multimesh = multi
        draw.custom_aabb = bounds.grow(.015)
        draw.visibility_range_end = batch[0]+bounds.size.length()*.5
        draw.visibility_range_end_margin = 1.73
        draw.cast_shadow = batch[1]
        draw.lod_bias = .674
        layer.add_child(draw)
    add_child(layer,true)
