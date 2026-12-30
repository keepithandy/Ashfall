@tool
extends Node3D
## Shared blade meshes. Tile origins never move relative to their terrain cell.
## Root elevation and the grass, track and crop masks all use the playable grid.
const SIZE:=20.
const Roots=preload("res://scenes/terrain/verbove_roots.res")
const Grass=preload("res://assets/shaders/verbove_meadow.gdshader")
@export var near_distance:=16.
@export var mid_distance:=36.
@export var render_distance:=74.
var material:=ShaderMaterial.new()
var dense: ArrayMesh
var sparse: ArrayMesh
var _pool: Array[MeshInstance3D]=[]
var ears: ArrayMesh
var _grain: Array[MeshInstance3D]=[]
var _rye: Dictionary={}
var _at:=Vector2i.MAX
var _ranges:=Vector3.ZERO

func _ready() -> void:
    if DisplayServer.get_name()=="headless":
        set_process(false)
        return
    process_mode=Node.PROCESS_MODE_ALWAYS
    material.shader=Grass
    material.set_shader_parameter("ground",ImageTexture.create_from_image(Roots))
    var soil: MeshInstance3D=$"../Terrain".get_child(0).get_node("Soil")
    material.set_shader_parameter("mask_map",soil.mesh.surface_get_material(0).get_shader_parameter("street_field"))
    dense=_blades(false)
    sparse=_blades(true)
    ears=_ears()
    for lot:Dictionary in preload("res://scripts/terrain/verbove_cropland.gd").farms:
        if lot.crop!=0:continue
        var box:Rect2=lot.bounds
        var a:=Vector2i((box.position/SIZE).floor())
        var b:=Vector2i((box.end/SIZE).floor())
        for j in range(a.y,b.y+1):
            for i in range(a.x,b.x+1):
                _rye[Vector2i(i,j)]=true

func _blades(far: bool) -> ArrayMesh:
    var random:=RandomNumberGenerator.new()
    random.seed=628919
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(material)
    var index:=0
    # Build the same root stations for both resolutions. The distant patch
    # keeps the first few blades in each tuft with a slightly broader base.
    for tuft in 2310:
        var root:=Vector2(random.randf(),random.randf())*SIZE
        var rank:=random.randf()
        var vigor:=random.randf_range(.112,.364)
        var color:=Color(random.randf(),random.randf(),random.randf())
        surface.set_uv2(root)
        surface.set_color(color)
        var spin:=random.randf()*TAU
        var blades:=random.randi_range(7,12)
        for i in blades:
            var ray:=Vector2.from_angle(spin+2.4*i)
            var h:=vigor*random.randf_range(.48,1.23)
            var width:=random.randf_range(.007,.018)
            var offset:=ray*random.randf_range(.004,.095)
            var lean:=ray*h*random.randf_range(.16,.76)
            if far and (rank>.79 or i>=5): continue
            var across:=Vector3(-ray.y,0,ray.x)*width*(1.68 if far else 1.)
            var base:=Vector3(root.x+offset.x,0.,root.y+offset.y)
            var tip:=base+Vector3(lean.x,h,lean.y)
            surface.set_normal(Vector3(ray.x,.78,ray.y).normalized())
            surface.set_uv(Vector2(rank,0.))
            surface.add_vertex(base-across)
            surface.add_vertex(base+across)
            if not far and h>.154:
                var knee:=base.lerp(tip,.37)+Vector3.UP*h*.246
                surface.set_uv(Vector2(rank,.56))
                surface.add_vertex(knee-across*.59)
                surface.add_vertex(knee+across*.59)
                for j: int in [0,1,2,2,1,3]: surface.add_index(index+j)
                index+=2
            surface.set_uv(Vector2(rank,1.))
            surface.add_vertex(tip)
            for j in 3: surface.add_index(index+j)
            index+=3
    return surface.commit()

func _process(_delta: float) -> void:
    var camera:=get_viewport().get_camera_3d()
    if camera==null: return
    var eye:=camera.global_position
    visible=eye.y<102.
    if not visible: return
    var ranges:=Vector3(near_distance,mid_distance,render_distance)
    var p:=Vector2(eye.x,eye.z)
    var at:=Vector2i((p/4.).floor())
    if at==_at and ranges==_ranges: return
    material.set_shader_parameter("ranges",ranges)
    _ranges=ranges
    _at=at
    var cell:=Vector2i((p/SIZE).floor())
    var span:=ceili(render_distance/SIZE)+1
    var index:=0
    var heads:=0
    for z in range(cell.y-span,cell.y+span+1):
        for x in range(cell.x-span,cell.x+span+1):
            var origin:=Vector2(x,z)*SIZE
            var d:=p.distance_to(origin+Vector2.ONE*SIZE*.5)-SIZE*.708
            if d>render_distance+5.: continue
            if index==_pool.size():
                var patch:=MeshInstance3D.new()
                patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                patch.custom_aabb=AABB(Vector3(-1,-9,-1),Vector3(SIZE+2,54.,SIZE+2))
                add_child(patch)
                _pool.append(patch)
            var tile:=_pool[index]
            tile.position=Vector3(origin.x,0,origin.y)
            tile.mesh=dense if d<near_distance+5. else sparse
            tile.show()
            index+=1
            if d>=minf(render_distance,31.) or not _rye.has(Vector2i(x,z)):continue
            if heads==_grain.size():
                var stems:=MeshInstance3D.new()
                stems.mesh=ears
                stems.custom_aabb=tile.custom_aabb
                stems.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                _grain.append(stems)
                add_child(stems)
            _grain[heads].position=tile.position
            _grain[heads].show()
            heads+=1
    for k in range(index,_pool.size()): _pool[k].hide()
    for k in range(heads,_grain.size()): _grain[k].hide()


# Ripened ears hang off the arched stem. They are only drawn in grain
# parcels on the nearest tiles. A UV tag distinguishes them from grass.
func _ears() -> ArrayMesh:
    var random:=RandomNumberGenerator.new()
    random.seed=1095478
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(material)
    var first:=0
    for bunch in 2147:
        var centre:=Vector2(random.randf(),random.randf())*SIZE
        var angle:=random.randf()*TAU
        var vigor:=random.randf_range(.244,.392)
        for shoot in (2 if bunch%3 else 1):
            var ray:=Vector2.from_angle(angle+shoot*2.39)
            var root:=centre+ray*random.randf_range(.019,.109)
            var forward:=Vector3(ray.x,0.,ray.y)
            var side:=forward.cross(Vector3.UP)
            var lean:=random.randf_range(.051,.174)
            var height:=vigor*random.randf_range(.847,1.082)
            var hue:=random.randf()
            var tip:=Vector3(root.x,height,root.y)+forward*lean
            var arc:=random.randf_range(.661,1.21)
            var drop:=random.randf_range(.014,.066)
            var tag:=2.+random.randf()*.5
            surface.set_uv2(root)
            surface.set_normal((forward+Vector3.UP*.51).normalized())
            var run:=[Vector3(root.x,0,root.y),tip-forward*.48*lean-Vector3.UP*.039,
                tip-forward*.039,tip+forward*.009,
                tip+forward*.048*arc-Vector3.UP*drop*.19,
                tip+forward*.071*arc-Vector3.UP*drop*.55,
                tip+forward*.086*arc-Vector3.UP*drop]
            for j in run.size():
                var off:Vector3=side*[.0025,.00176,.00161,.0043,.00613,.00471,.0006][j]
                if j>=3:off+=Vector3.UP*.0022
                surface.set_uv(Vector2(tag,[0.,.83,.951,.977,.982,.991,1.][j]))
                surface.set_color(Color(.75 if j>=3 else .44,hue,float(j>=3)))
                surface.add_vertex(run[j]-off)
                surface.set_uv(Vector2(tag+.5,[0.,.83,.951,.977,.982,.991,1.][j]))
                surface.add_vertex(run[j]+off)
                if j>0:
                    for k:int in [0,1,2,2,1,3]:surface.add_index(first-2+k)
                first+=2
            for j in range(3,6):
                var barb:Vector3=run[j]
                var across:=side*(.0052 if j%2 else -.00481)
                surface.add_vertex(barb)
                surface.add_vertex(barb+across)
                surface.add_vertex(barb.lerp(run[j+1],1.77)+across*2.)
                for k in 3:surface.add_index(first+k)
                first+=3
    return surface.commit()
