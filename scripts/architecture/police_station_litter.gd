extends Node3D
## Only visual floor litter; no pickup targets, collision or scene inputs.
var leaf_triangles := 0
var chip_triangles := 0
var rng := RandomNumberGenerator.new()
const PATCHES := [
    Vector4(-6.1,5.42,0.35,0.16),Vector4(5.9,5.42,0.40,0.14),
    Vector4(-7.39,1.9,0.12,0.60),Vector4(7.39,-2.8,0.12,0.62),
    Vector4(-4.8,-5.46,0.55,0.16),Vector4(4.9,-5.46,0.45,0.15)
]
func _ready() -> void:
    rng.seed = 943187
    var leaves := SurfaceTool.new()
    leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
    var leaf_mat := StandardMaterial3D.new()
    leaf_mat.vertex_color_use_as_albedo = true
    leaf_mat.roughness = 0.96
    leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    leaves.set_material(leaf_mat)
    for patch in PATCHES:
        for i in range(19):
            var a := rng.randf_range(0,TAU)
            var radius := sqrt(rng.randf())
            var p := Vector3(patch.x+cos(a)*radius*patch.z,-0.035,patch.y+sin(a)*radius*patch.w)
            _leaf(leaves,p,rng.randf_range(0.033,0.073),rng.randf_range(0,TAU))
    var chips := SurfaceTool.new()
    chips.begin(Mesh.PRIMITIVE_TRIANGLES)
    var chip_mat := StandardMaterial3D.new()
    chip_mat.vertex_color_use_as_albedo = true
    chip_mat.roughness = 0.97
    chip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    chips.set_material(chip_mat)
    # Below plaster and sill edges, with no large rubble or blocked routes.
    for patch in [Vector4(-6.50,4.45,0.16,0.24),Vector4(6.52,-3.90,0.10,0.24),Vector4(-6.55,-4.31,0.10,0.25)]:
        for i in range(10):
            var p := Vector3(patch.x+rng.randf_range(-patch.z,patch.z),0.006,patch.y+rng.randf_range(-patch.w,patch.w))
            var a := rng.randf_range(0,TAU)
            var size := rng.randf_range(0.013,0.036)
            var x := Vector3(cos(a),0,sin(a))*size
            var z := Vector3(-sin(a),0,cos(a))*size*0.65
            var c := Color(0.48,0.45,0.36).lerp(Color(0.65,0.60,0.48),rng.randf())
            _tri(chips,p-x-z,p+z+Vector3.UP*0.004,p+x-z,c)
            chip_triangles += 1
    _finish(leaves,"DryLeafBatch")
    _finish(chips,"PlasterChipBatch")

func _leaf(surface: SurfaceTool,p: Vector3,length: float,angle: float) -> void:
    var along := Vector3(cos(angle),0,sin(angle))*length
    var across := Vector3(-sin(angle),0,cos(angle))*length*0.22
    var root := p-along*0.45
    var tip := p+along*0.55+Vector3.UP*rng.randf_range(0.003,0.013)
    var mid := p+Vector3.UP*0.005
    var left := p-across
    var right := p+across
    var color := Color(0.29,0.21,0.10).lerp(Color(0.43,0.34,0.16),rng.randf())
    _tri(surface,root,left,mid,color)
    _tri(surface,root,mid,right,color.darkened(0.13))
    _tri(surface,left,tip,mid,color)
    _tri(surface,mid,tip,right,color.darkened(0.13))
    leaf_triangles += 4

func _tri(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for p in [a,b,c]:
        surface.set_normal(normal)
        surface.set_color(color)
        surface.add_vertex(p)

func _finish(surface: SurfaceTool,node_name: String) -> void:
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = surface.commit()
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
