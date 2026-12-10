extends Node3D
## Station-specific vegetation only. The municipal grading pad and F6 lot
## both place surrounding soil 4 cm below the station's finished floor.
## No collider, navigation, physics query, input, or gameplay metadata.
const GRASS = preload("res://assets/materials/crossroads/grass_blades.tres")
const DRY = preload("res://assets/extra_dressing/dry_grass.tres")
const SEED := 824716
const GRADE := -0.042
var rng := RandomNumberGenerator.new()
var grass_triangles := 0
var dry_triangles := 0

func _ready() -> void:
    rng.seed = SEED
    var green := SurfaceTool.new()
    var dry := SurfaceTool.new()
    green.begin(Mesh.PRIMITIVE_TRIANGLES)
    dry.begin(Mesh.PRIMITIVE_TRIANGLES)
    green.set_material(GRASS)
    dry.set_material(DRY)
    # Irregular foundation-line patches, not a continuous hedge.
    # Both front and rear doors and the sidewalk access remain clear.
    for side in [-1.0,1.0]:
        for z in [-4.5,-3.4,-2.95,-1.5,-0.9,0.9,2.25,3.1,4.35]:
            _clump(green,dry,Vector3(side*rng.randf_range(7.32,7.57),GRADE,z+rng.randf_range(-0.13,0.13)))
    for z in [-5.42,5.39]:
        for x in [-6.25,-5.75,-4.45,-3.5,-2.85,2.8,3.9,5.2,6.15]:
            _clump(green,dry,Vector3(x+rng.randf_range(-0.12,0.12),GRADE,z+rng.randf_range(-0.10,0.10)))
    _finish(green,"FoundationGreen")
    _finish(dry,"FoundationDry")

func _finish(surface: SurfaceTool,node_name: String) -> void:
    var visual := MeshInstance3D.new()
    visual.name = node_name
    visual.mesh = surface.commit()
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Existing shader moves tips by at most a few centimetres.
    visual.extra_cull_margin = 0.08
    add_child(visual)

func _clump(green: SurfaceTool,dry: SurfaceTool,base: Vector3) -> void:
    for i in range(rng.randi_range(9,16)):
        var angle := rng.randf_range(0.0,TAU)
        var at := base+Vector3(cos(angle),0,sin(angle))*rng.randf_range(0.015,0.14)
        var height := rng.randf_range(0.09,0.32)
        var width := rng.randf_range(0.007,0.018)
        var fade := rng.randf_range(0.78,1.08)
        var is_dry := rng.randf()<0.30
        if is_dry:
            _blade(dry,at,height*1.22,width*0.70,angle,Color(0.81,0.78,0.64)*fade)
            dry_triangles += 3
        else:
            _blade(green,at,height,width,angle,Color(0.18,0.22,0.11)*fade)
            grass_triangles += 3
    # Broadleaf rosettes occur only in selected damp patches.
    if rng.randf()<0.43:
        for i in range(5):
            var angle := rng.randf_range(0,TAU)
            _leaf(green,base,angle,rng.randf_range(0.065,0.14))
            grass_triangles += 4

func _blade(surface: SurfaceTool,base: Vector3,height: float,width: float,angle: float,color: Color) -> void:
    var tangent := Vector3(cos(angle),0,sin(angle))
    var lean := Vector3(-sin(angle),0,cos(angle))*height*rng.randf_range(0.18,0.50)
    var middle := base+Vector3.UP*height*0.53+lean*0.32
    var tip := base+Vector3.UP*height+lean
    var a := base-tangent*width*0.5
    var b := base+tangent*width*0.5
    var c := middle-tangent*width*0.32
    var d := middle+tangent*width*0.32
    _triangle(surface,a,c,b,Vector2(0,0),Vector2(0,0.53),Vector2(1,0),color)
    _triangle(surface,b,c,d,Vector2(1,0),Vector2(0,0.53),Vector2(1,0.53),color)
    _triangle(surface,c,tip,d,Vector2(0,0.53),Vector2(0.5,1),Vector2(1,0.53),color)

func _leaf(surface: SurfaceTool,base: Vector3,angle: float,length: float) -> void:
    var forward := Vector3(cos(angle),0,sin(angle))
    var across := Vector3(-forward.z,0,forward.x)
    var root := base+Vector3.UP*0.025
    var mid := root+forward*length*0.48+Vector3.UP*0.045
    var left := mid-across*length*0.25-Vector3.UP*0.012
    var right := mid+across*length*0.25-Vector3.UP*0.012
    var tip := root+forward*length+Vector3.UP*0.02
    var color := Color(0.19,0.23,0.13)
    _triangle(surface,root,left,mid,Vector2(0.5,0),Vector2(0,0.5),Vector2(0.5,0.5),color)
    _triangle(surface,root,mid,right,Vector2(0.5,0),Vector2(0.5,0.5),Vector2(1,0.5),color)
    _triangle(surface,left,tip,mid,Vector2(0,0.5),Vector2(0.5,1),Vector2(0.5,0.5),color)
    _triangle(surface,mid,tip,right,Vector2(0.5,0.5),Vector2(0.5,1),Vector2(1,0.5),color)

func _triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ua: Vector2,ub: Vector2,uc: Vector2,color: Color) -> void:
    # Godot's clockwise front winding; the existing materials are two-sided.
    var normal := (c-a).cross(b-a).normalized()
    for i in range(3):
        surface.set_normal(normal)
        surface.set_uv([ua,ub,uc][i])
        surface.set_color(color)
        surface.add_vertex([a,b,c][i])
