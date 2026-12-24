extends Node3D
## Inventory lab only. Reuse the fitted production art and its wrist frame.
const EQUIPMENT = preload("res://scripts/player/player_equipment.gd")
const SKIN = preload("res://scripts/player/player_skin_builder.gd")
const LEATHER = preload("res://scripts/player/grip_leather.gdshader")
const FOOD_IDS := ["canned_beans", "smoked_sprats", "buckwheat", "juice", "pickled_cucumbers"]
# X/Z grip envelope in the existing bean glove's frame, plus profile exponent/yaw.
const FITS := {
    "smoked_sprats": Vector4(0.014, 0.037, 4.4, 0.0),
    "buckwheat": Vector4(0.016, 0.046, 2.4, 0.0),
    "juice": Vector4(0.030, 0.023, 5.0, -0.47),
    "pickled_cucumbers": Vector4(0.037, 0.037, 2.0, 0.0),
}
var camera: Camera3D
var equipment := EQUIPMENT.new()
var item_id := ""
var cuff: Node3D
var glove_root: Node3D
var held_model: Node3D
var fitted_meshes := {}
var motion := {"phase":0.0,"strength":0.0,"breath":0.0,"landing":0.0,"run_blend":0.0}
var inspect := false
var raised := 0.0

func show_item(id: String, path: String) -> void:
    if id == item_id:
        return
    item_id = id
    for child in get_children():
        remove_child(child)
        child.queue_free()
    cuff = null
    glove_root = null
    held_model = null
    if id.is_empty():
        return
    var flashlight := id == "flashlight"
    equipment.index = 0 if flashlight else 1
    equipment.attached = true
    var packed: PackedScene = equipment.PROPS[0] if flashlight else load(path) as PackedScene
    held_model = packed.instantiate() as Node3D
    add_child(held_model)
    match id:
        "flashlight":
            held_model.rotation.z = deg_to_rad(-34.0)
            held_model.get_node("Emitter").visible = true
            var collider := held_model.find_child("WorldCollision", true, false) as CollisionObject3D
            if collider != null:
                collider.collision_layer = 0
                collider.collision_mask = 0
        "canned_beans":
            held_model.rotation.y = -0.95
        "smoked_sprats":
            held_model.transform = Transform3D(Basis(Vector3.BACK, PI/2.0), Vector3(0.013,0,0))
        "buckwheat":
            # The paper flexes across the grasp, but the shelf mesh is unchanged.
            var axes := Basis(Vector3.BACK*0.76, Vector3.LEFT, Vector3.DOWN)
            held_model.transform = Transform3D(axes, Vector3(0.016,0,0))
        "juice":
            held_model.rotation.y = -0.47
        "pickled_cucumbers":
            held_model.position.y = -0.056
            held_model.rotation.y = -0.30
    glove_root = equipment.GLOVES[equipment.index].instantiate() as Node3D
    add_child(glove_root)
    glove_root.basis = equipment.glove_basis()
    var leather := ShaderMaterial.new()
    leather.shader = LEATHER
    for child in glove_root.find_children("*", "MeshInstance3D", true, false):
        var skin := child as MeshInstance3D
        if FITS.has(id):
            if not fitted_meshes.has(id):
                fitted_meshes[id] = _fit_mesh(skin.mesh, FITS[id])
            skin.mesh = fitted_meshes[id]
        skin.material_override = leather
    cuff = SKIN.build_cuff()
    add_child(cuff)
    cuff.position = equipment.wrist_offset()
    var sleeve := MeshInstance3D.new()
    var sleeve_mesh := CylinderMesh.new()
    sleeve_mesh.bottom_radius = 0.031
    sleeve_mesh.top_radius = 0.056
    sleeve_mesh.height = 0.26
    sleeve_mesh.radial_segments = 20
    var fabric := ShaderMaterial.new()
    fabric.shader = SKIN.SLEEVE
    sleeve_mesh.material = fabric
    sleeve.mesh = sleeve_mesh
    sleeve.position.y = 0.153
    cuff.add_child(sleeve)
    for child in find_children("*", "MeshInstance3D", true, false):
        (child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func update_view(delta: float, moving: float) -> void:
    if not is_instance_valid(cuff):
        return
    raised = move_toward(raised, 1.0 if inspect else 0.0, delta * 5.0)
    motion.phase += delta * 9.0
    motion.breath += delta * 2.0
    motion.strength = move_toward(motion.strength, moving, delta * 6.0)
    transform = equipment.target(Basis.IDENTITY, motion, smoothstep(0.0,1.0,raised))
    cuff.global_basis = camera.global_basis * Basis(Quaternion(Vector3.UP, Vector3(0.46,-0.65,0.65).normalized()))

func _fit_mesh(source: Mesh, fit: Vector4) -> ArrayMesh:
    var result := ArrayMesh.new()
    for i in source.get_surface_count():
        var surfaces := source.surface_get_arrays(i)
        var vertices: PackedVector3Array = surfaces[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = surfaces[Mesh.ARRAY_NORMAL]
        for j in vertices.size():
            var p := vertices[j]
            var distance := Vector2(p.x,p.z).length()
            if distance < 0.0001:
                continue
            var dir := (Vector3(p.x,0,p.z)/distance).rotated(Vector3.UP,-fit.w)
            var power := pow(absf(dir.x)/fit.x,fit.z)+pow(absf(dir.z)/fit.y,fit.z)
            var fitted := pow(power,-1.0/fit.z)
            # Move the contact pads, but taper toward the original wrist and cuff.
            var weight := 1.0-smoothstep(0.049,0.080,distance)
            var factor := maxf(0.35,1.0+(fitted-0.042)*weight/distance)
            p.x *= factor
            p.z *= factor
            vertices[j] = p
            if j < normals.size():
                var n := normals[j]
                normals[j] = Vector3(n.x/factor,n.y,n.z/factor).normalized()
        surfaces[Mesh.ARRAY_VERTEX] = vertices
        surfaces[Mesh.ARRAY_NORMAL] = normals
        result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surfaces)
    return result
