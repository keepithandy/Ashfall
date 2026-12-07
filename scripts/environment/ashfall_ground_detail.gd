@tool
extends Node3D
## Visual-only surface stamp; central Crossroads terrain or a local flat surface.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const DEBRIS = preload("res://scripts/environment/ashfall_property_debris.gd")
const SHADER = preload("res://assets/shaders/ashfall_ground_detail.gdshader")
@export_enum("Mud", "Tire impressions", "Shallow puddle", "Pavement cracks", "Leaf litter", "Moss", "Loose gravel", "Broken concrete", "Discarded bottles", "Rusted cans", "Scattered paper", "Broken bricks", "Damaged boards", "Mixed property debris") var preset: int = 0:
    set(value):
        preset = clampi(value, 0, 13)
        _refresh()
@export_range(0.5, 8.0, 0.25) var width: float = 3.0:
    set(value):
        width = clampf(value, 0.5, 8.0)
        _refresh()
@export_range(0.5, 8.0, 0.25) var depth: float = 2.0:
    set(value):
        depth = clampf(value, 0.5, 8.0)
        _refresh()
@export_enum("Flat local", "Crossroads terrain") var terrain_mode: int = 0:
    set(value):
        terrain_mode = clampi(value, 0, 1)
        _refresh()
@export var placement_seed: int = 1837:
    set(value):
        placement_seed = value
        _refresh()
var _profile = PROFILE.new()
var _visual: MeshInstance3D
var _queued := false

func _ready() -> void:
    set_notify_transform(true)
    _rebuild()

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSFORM_CHANGED and terrain_mode == 1 and is_node_ready() and not _queued:
        _queued = true
        call_deferred("_deferred_refresh")

func _deferred_refresh() -> void:
    _queued = false
    if is_node_ready():
        _rebuild()

func _refresh() -> void:
    if is_node_ready():
        _rebuild()

func _point(x: float, z: float) -> Vector3:
    var local := Vector3(x, 0.025, z)
    if terrain_mode == 0:
        return local
    var at := to_global(local)
    if absf(at.x) > PROFILE.WIDTH * 0.5 or absf(at.z) > PROFILE.DEPTH * 0.5:
        return Vector3.INF
    at.y = _profile.surface_height_at(at.x, at.z) + 0.025
    return to_local(at)

func _rebuild() -> void:
    if is_instance_valid(_visual):
        remove_child(_visual)
        _visual.queue_free()
        _visual = null
    var mesh: ArrayMesh
    if preset == 4:
        mesh = _leaves()
    elif preset == 6 or preset == 7:
        mesh = _fragments()
    elif preset >= 8:
        mesh = DEBRIS.build(preset,width,depth,placement_seed,_point)
    else:
        mesh = _surface()
    if mesh == null:
        return
    _visual = MeshInstance3D.new()
    _visual.name = "GroundDetailVisual"
    _visual.mesh = mesh
    _visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _visual.visibility_range_end = 55.0
    add_child(_visual)

func _surface() -> ArrayMesh:
    var nx := ceili(width / 0.20)
    var nz := ceili(depth / 0.20)
    var points := PackedVector3Array()
    var lowest := INF
    var highest := -INF
    for j in range(nz + 1):
        for i in range(nx + 1):
            var p := _point((float(i)/nx-0.5)*width, (float(j)/nz-0.5)*depth)
            if not p.is_finite():
                return null
            points.append(p)
            lowest = minf(lowest, p.y)
            highest = maxf(highest, p.y)
    # Standing water is horizontal; reject uneven terrain rather than draping it.
    if preset == 2 and highest-lowest > 0.045:
        return null
    var material := ShaderMaterial.new()
    material.shader = SHADER
    material.set_shader_parameter("preset", preset)
    material.set_shader_parameter("footprint", Vector2(width, depth))
    material.set_shader_parameter("variation", float(posmod(placement_seed, 997)))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    for j in range(nz):
        for i in range(nx):
            var a := j*(nx+1)+i
            for index in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]:
                var p := points[index]
                if preset == 2:
                    p.y = highest
                st.set_uv(Vector2(float(index%(nx+1))/nx,float(floori(float(index)/float(nx+1)))/nz))
                st.add_vertex(p)
    st.index()
    st.generate_normals()
    return st.commit()

func _leaves() -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = placement_seed
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.98
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var count := mini(1000, ceili(width*depth*38.0))
    var accepted := 0
    for i in range(count):
        var x := rng.randf_range(-width*0.5,width*0.5)
        var z := rng.randf_range(-depth*0.5,depth*0.5)
        if Vector2(x/(width*0.5),z/(depth*0.5)).length() > 0.94:
            continue
        var angle := rng.randf_range(0.0,TAU)
        var forward := Vector2(cos(angle),sin(angle))
        var side := Vector2(-forward.y,forward.x)
        var length := rng.randf_range(0.035,0.09)
        var span := length*rng.randf_range(0.25,0.48)
        var origin := Vector2(x,z)
        var offsets := [origin-forward*length,origin+side*span,origin+forward*length,origin-side*span,origin]
        var verts: Array[Vector3] = []
        for at in offsets:
            verts.append(_point(at.x,at.y))
        if verts.any(func(p): return not p.is_finite()):
            continue
        verts[4].y += 0.012
        var tint := Color(0.17,0.085,0.036).lerp(Color(0.36,0.24,0.11),rng.randf())
        for index in [0,1,4,1,2,4,2,3,4,3,0,4]:
            st.set_color(tint.darkened(0.1) if index==4 else tint)
            st.add_vertex(verts[index])
        accepted += 1
    if accepted == 0:
        return null
    st.generate_normals()
    return st.commit()

# Low-poly angular fragments in one mesh. No physical obstacles are created.
func _fragments() -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = placement_seed
    var rubble := preset == 7
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.95
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var count := mini(1400, ceili(width * depth * (8.0 if rubble else 65.0)))
    var accepted := 0
    for i in range(count):
        var x := rng.randf_range(-width*0.5,width*0.5)
        var z := rng.randf_range(-depth*0.5,depth*0.5)
        if Vector2(x/(width*0.5),z/(depth*0.5)).length() > 0.88:
            continue
        var radius := rng.randf_range(0.035,0.105) if rubble else rng.randf_range(0.009,0.028)
        var height := radius * rng.randf_range(0.35,0.70)
        var yaw := rng.randf_range(0.0,TAU)
        var tint := Color(0.26,0.25,0.22).lerp(Color(0.43,0.42,0.39),rng.randf()) if rubble else Color(0.15,0.14,0.12).lerp(Color(0.35,0.32,0.27),rng.randf())
        var center := _point(x,z)
        if not center.is_finite():
            continue
        var ring: Array[Vector3] = []
        for j in range(5):
            var angle := yaw + TAU*float(j)/5.0
            var extent := radius*rng.randf_range(0.7,1.1)
            ring.append(_point(x+cos(angle)*extent,z+sin(angle)*extent))
        if ring.any(func(p): return not p.is_finite()):
            continue
        var peak := center + Vector3(rng.randf_range(-0.25,0.25)*radius,height,rng.randf_range(-0.25,0.25)*radius)
        for j in range(5):
            st.set_color(tint.darkened(0.18))
            st.add_vertex(ring[j])
            st.set_color(tint)
            st.add_vertex(ring[(j+1)%5])
            st.set_color(tint.lightened(0.06))
            st.add_vertex(peak)
        accepted += 1
    if accepted == 0:
        return null
    st.generate_normals()
    return st.commit()
