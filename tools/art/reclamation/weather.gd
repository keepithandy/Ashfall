extends RefCounted
## The only runtime work here is the material shader. Occlusion and all
## surface remapping happen at bake time, scoped to this home's instances.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const WallShader = preload("res://assets/shaders/reclaimed_plaster.gdshader")
const Surface = preload("res://scripts/levels/c07/palette.gd")
const WeatherShader = preload("res://assets/shaders/reclaimed_surface.gdshader")
const Wood = preload("res://assets/materials/production/wood_floor_worn/albedo.jpg")
const Finish := {
    "brick":0,"lime":1,"plaster":2,"ceiling":9,"roof":3,
    "blue":4,"frame":4,"sky":4,"paint":4,"attic":4,
    "tile":5,"concrete":5,"stone":5,"ash":5,"spall":5,"bone":5,
    "parquet":6,"sand":7,"teal":7,"flax":7,"leather":7,"wine":7,
    "rust":8,"iron":8,"tin":11,"silvering":12,
    "enamel":10,"porcelain":10
}
var geometry := TriangleMesh.new()
var sources: Array[MeshInstance3D] = []
var cache := {}
var k: Kit
var samples := PackedVector3Array()

func _init(kit: Kit) -> void:
    k = kit

func run(quick: bool) -> void:
    var triangles := PackedVector3Array()
    for child in k.root.get_children():
        if not child is MeshInstance3D:
            continue
        if child.name in ["Twigs","BarkScars","GroundIvy","HopLeaves","HopCones","Web","LeafMould"]:
            continue
        if child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or child.name.ends_with("Glass"):
            continue
        sources.append(child)
        if not quick:
            triangles.append_array(child.mesh.get_faces())
    if not quick:
        geometry.create_from_faces(triangles)
        for i in 24:
            var r := sqrt((i+.5)/24.0)
            var phi := i*2.39996323
            samples.append(Vector3(r*cos(phi),r*sin(phi),sqrt(1-r*r))*.746)
    for child in sources:
        if not quick and child.name not in ["Splinters","Climbers","Trunks"]:
            _shade(child)
        _weather(child.mesh)
    for spec: Dictionary in k.leaf_bank:
        for model: Array in spec.models:
            for part: Array in model:
                if part[0]=="Leaf":
                    _weather(part[1])

func _weather(mesh: ArrayMesh) -> void:
    for i in mesh.get_surface_count():
        var key := mesh.surface_get_name(i)
        if not Finish.has(key):
            continue
        if key in ["plaster","lime","brick","ceiling"] and not cache.has(key):
            cache[key] = _masonry(key)
        if not cache.has(key):
            var old := mesh.surface_get_material(i) as StandardMaterial3D
            var m := ShaderMaterial.new()
            m.shader = WeatherShader
            m.resource_name = k.plot+" / "+key
            var finish: int = Finish[key]
            m.set_shader_parameter("finish",finish)
            m.set_shader_parameter("tint",old.albedo_color)
            m.set_shader_parameter("rough",old.roughness)
            m.set_shader_parameter("metal",minf(.329,old.metallic))
            m.set_shader_parameter("paint",old.albedo_texture)
            m.set_shader_parameter("bump",old.normal_texture)
            m.set_shader_parameter("grit",k.mat("soil").albedo_texture)
            m.set_shader_parameter("backing",Wood if finish==4 else k.mat("brick").albedo_texture)
            m.set_shader_parameter("relief",old.normal_scale if finish in [7,10,11,12] else maxf(.41,old.normal_scale))
            m.set_shader_parameter("repeat",Vector2(old.uv1_scale.x,old.uv1_scale.y))
            m.set_shader_parameter("exposure",float(k.plan.get("wear",.806 if k.plot=="S04" else 1.0)))
            cache[key] = m
        mesh.surface_set_material(i,cache[key])

# World-relative leak centres in the house frame (X, Y, Z and radius).
# Each is tied to a breach, damaged sill, or seam in the measured shell.
const LEAKS := {
    "S04":[Vector4(6.76,2.18,8.92,1.14),Vector4(7.78,.21,7.95,.89),Vector4(4.23,2.62,6.76,.92),
        Vector4(.02,.31,3.42,.67),Vector4(7.56,2.51,5.81,1.17)],
    "C05":[Vector4(4.12,1.66,8.03,1.31),Vector4(6.94,.47,6.57,1.36),Vector4(2.95,2.27,1.91,.95),
        Vector4(0,.15,3.48,1.22),Vector4(6.98,2.11,1.05,1.1)],
    "N04":[Vector4(3.32,1.22,7.71,.93),Vector4(6.17,.13,8.36,1.41),Vector4(7.39,1.56,2.72,1.31),
        Vector4(1.88,2.16,4.65,.92),Vector4(.04,.032,1.14,1.19)]
}
const WALL_TONES := {
    "S04":["fff4df","b6b198",.288,1.069],
    "C05":["efe9d8","a2b2af",.419,1.193],
    "N04":["f3e7d0","c0b390",.56,.933]
}

func _masonry(key: String) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = WallShader
    m.resource_name = k.plot+" / "+key
    var grade: Array = WALL_TONES.get(k.plot,k.plan.get("grade",[]))
    var background := Color(grade[0])
    if key=="brick":
        background = k.mat("brick").albedo_color
    elif key=="lime":
        background = k.mat("lime").albedo_color if k.plan.has("layers") else Color("fcf5e0")
    elif key=="ceiling":
        background = Color("fff6e7")
    m.set_shader_parameter("finish",Finish[key])
    m.set_shader_parameter("colour",Vector3(background.r,background.g,background.b))
    var lower := Color(grade[1])
    m.set_shader_parameter("lower_paint",Vector3(lower.r,lower.g,lower.b))
    m.set_shader_parameter("tide",grade[2])
    m.set_shader_parameter("rail_height",grade[3])
    m.set_shader_parameter("limewash",Surface.SKIM.albedo_texture)
    m.set_shader_parameter("coat_normal",Surface.SKIM.normal_texture)
    m.set_shader_parameter("recess",Surface.SKIM.ao_texture)
    m.set_shader_parameter("roughness_map",Surface.GRIT.roughness_texture)
    m.set_shader_parameter("plaster",Surface.GRIT.albedo_texture)
    m.set_shader_parameter("base_normal",Surface.GRIT.normal_texture)
    m.set_shader_parameter("masonry",Surface.MASONRY.albedo_texture)
    m.set_shader_parameter("brick_normal",Surface.MASONRY.normal_texture)
    m.set_shader_parameter("failures",PackedVector4Array(LEAKS.get(k.plot,k.plan.get("failures",[]))))
    var sills := PackedVector4Array()
    for w: Array in k.plan.windows:
        var u: float = w[2]*.01
        var p: Vector2 = {"N":Vector2(u,0),"S":Vector2(u,k.depth),
            "W":Vector2(0,u),"E":Vector2(k.width,u)}[w[1]]
        sills.append(Vector4(p.x,w[4]*.01,p.y,w[3]*.005))
    while sills.size()<7:
        sills.append(Vector4(0,-4,0,.04))
    m.set_shader_parameter("sills",sills)
    return m

func _shade(part: MeshInstance3D) -> void:
    var src := part.mesh as ArrayMesh
    var mesh := ArrayMesh.new()
    for j in src.get_surface_count():
        var arrays := src.surface_get_arrays(j)
        var key := src.surface_get_name(j)
        # Long ceiling triangles only have vertices along the perimeter.
        # Cap their darkening so the whole ceiling does not inherit a
        # corner's shade. Keep handles and shelf contents legible too.
        var weight := .515
        if key=="ceiling":
            weight = .201
        elif key in ["plaster","lime"]:
            weight = .416
        elif part.name in ["Household","HouseholdDetails","Traces"]:
            weight = .392
        var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
        for i in points.size():
            var n := normals[i]
            var u := n.cross(Vector3.UP if absf(n.y)<.94 else Vector3.RIGHT).normalized()
            var t := Basis(u,n.cross(u),n)
            var p := points[i]+n*.0032
            var amount := 0.0
            for delta in samples:
                var hit := geometry.intersect_segment(p,p+t*delta)
                if not hit.is_empty():
                    var f := 1.0-p.distance_to(hit.position)/.746
                    amount += f*(.47+.53*f)
            var shade := (1.0-weight*amount/samples.size())*(.955+.063*n.y)
            colors[i] = colors[i]*Color(shade,shade,shade,1)
        arrays[Mesh.ARRAY_COLOR] = colors
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_name(j,src.surface_get_name(j))
        mesh.surface_set_material(j,src.surface_get_material(j))
    part.mesh = mesh
