extends Node3D
## Sparse decorative leaves, pooled nodes, no collision/physics/audio events.
const MAX_LEAVES := 12
const SOURCE_RANGE := 26.0
const LIFE := 5.5
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var terrain_check := true
var land = PROFILE.new()
var anchors: Array[Vector3] = []
var nearby: Array[Vector3] = []
var pool: Array[MeshInstance3D] = []
var ages: Array[float] = []
var origins: Array[Vector3] = []
var phases: Array[float] = []
var rng := RandomNumberGenerator.new()
var refresh := 0.0
var next_spawn := 0.8

static func leaf_mesh() -> ArrayMesh:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.29,0.23,0.115)
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var center := Vector3(0,0.009,0)
    var rim: Array[Vector3] = [Vector3(-0.055,0,0),Vector3(-0.016,0,-0.025),Vector3(0.025,0,-0.019),Vector3(0.052,0,0),Vector3(0.019,0,0.024),Vector3(-0.021,0,0.022)]
    for i in range(rim.size()):
        for p in [rim[i],center,rim[(i+1)%rim.size()]]:
            st.set_normal(Vector3.UP)
            st.add_vertex(p)
    return st.commit()

func install(points: Array[Vector3]) -> void:
    if not pool.is_empty():
        return
    anchors = points.duplicate()
    rng.seed = 661983
    var mesh := leaf_mesh()
    for i in range(MAX_LEAVES):
        var leaf := MeshInstance3D.new()
        leaf.mesh = mesh
        leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        leaf.hide()
        add_child(leaf)
        pool.append(leaf)
        ages.append(LIFE)
        origins.append(Vector3.ZERO)
        phases.append(0.0)

static func trajectory(origin: Vector3,age: float,phase: float) -> Vector3:
    var drift := Vector3(0.819152,0,0.573576)*age*0.36
    return origin+drift+Vector3(sin(age*1.7+phase)-sin(phase),-age*0.66,0.6*(cos(age*1.3+phase)-cos(phase)))*Vector3(0.32,1.0,0.32)

func advance(delta: float,listener: Vector3,inside: bool) -> void:
    refresh -= delta
    if refresh<=0.0:
        refresh = 1.0
        nearby.clear()
        for at in anchors:
            if Vector2(at.x-listener.x,at.z-listener.z).length()<SOURCE_RANGE:
                nearby.append(at)
    for i in range(pool.size()):
        if ages[i]>=LIFE:
            continue
        ages[i]+=delta
        if inside or ages[i]>=LIFE or pool[i].global_position.distance_to(listener)>SOURCE_RANGE+8.0:
            ages[i] = LIFE
            pool[i].hide()
            continue
        var at := trajectory(origins[i],ages[i],phases[i])
        if terrain_check and at.y<=land.surface_height_at(at.x,at.z)+0.05:
            ages[i] = LIFE
            pool[i].hide()
            continue
        pool[i].global_position = at
        pool[i].rotation = Vector3(ages[i]*1.7+phases[i],ages[i]*0.83, sin(ages[i]*2.2+phases[i])*0.8)
    next_spawn -= delta
    if next_spawn>0.0 or inside or nearby.is_empty():
        return
    next_spawn = rng.randf_range(0.75,1.9)
    for i in range(pool.size()):
        if ages[i]<LIFE:
            continue
        var at := nearby[rng.randi_range(0,nearby.size()-1)]
        origins[i] = at+Vector3(rng.randf_range(-1.1,1.1),rng.randf_range(3.8,5.2),rng.randf_range(-1.1,1.1))
        phases[i] = rng.randf_range(0.0,TAU)
        ages[i] = 0.0
        pool[i].global_position = origins[i]
        pool[i].show()
        break
