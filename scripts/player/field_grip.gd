extends RefCounted
## The same fitted grips and jacket are used on the Movement course and in
## Crossroads. Positions are relative to the prop's handle, in meters.
const Equipment = preload("res://scripts/player/player_equipment.gd")
const SkinBuilder = preload("res://scripts/player/player_skin_builder.gd")
const Leather = preload("res://scripts/player/grip_leather.gdshader")

static func hand(index: int) -> Node3D:
    var glove := Equipment.GLOVES[index].instantiate() as Node3D
    glove.name = "Glove"
    var material := ShaderMaterial.new()
    material.shader = Leather
    for mesh: MeshInstance3D in glove.find_children("*","MeshInstance3D",true,false):
        mesh.material_override = material
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return glove

static func sleeve() -> MeshInstance3D:
    var cuff := SkinBuilder.build_cuff()
    var cloth := ShaderMaterial.new()
    cloth.shader = SkinBuilder.SLEEVE
    var arm := CylinderMesh.new()
    arm.bottom_radius = 0.032
    arm.top_radius = 0.063
    arm.height = 0.31
    arm.rings = 32
    arm.material = cloth
    var jacket := MeshInstance3D.new()
    jacket.name = "FieldSleeve"
    jacket.mesh = arm
    jacket.position.y = 0.18
    cuff.add_child(jacket)
    return cuff

static func fit(item: String, glove: Node3D, cuff: Node3D) -> void:
    var index := grip_index(item)
    glove.transform = Transform3D.IDENTITY
    if item.is_empty():
        glove.basis = Equipment.new().glove_basis()
    elif index==0:
        # Narrow cans and packets sit upright in the smaller grip.
        glove.position.x = -0.005
        glove.scale = Vector3(0.94,1.0,1.15)
    elif item=="instant_noodles":
        glove.position.y = 0.004
        glove.scale = Vector3(1.07,1.0,1.07)
    elif item=="pickled_cucumbers":
        glove.position.x = -0.006
    cuff.position = glove.transform * Equipment.WRISTS[index]

static func grip_index(item: String) -> int:
    return 0 if item in ["","smoked_sprats","buckwheat","juice"] else 1

static func follow(cuff: Node3D, pose: Transform3D) -> void:
    var elbow := Vector3(0.37,-0.50,-0.07)
    var axis := (elbow - pose * cuff.position).normalized()
    cuff.basis = pose.basis.inverse() * Basis(Quaternion(Vector3.UP,axis))

static func watch_arm(root: Node3D) -> void:
    # Mirror only the closed grip. The dial and its text must remain upright.
    var hand_l := hand(0)
    hand_l.basis = Basis(Vector3.UP,0.28)*Basis(Vector3.BACK,-0.60)*Basis.FLIP_X
    var wrist := Vector3(0.056,0.0,0.0)
    hand_l.position = wrist-hand_l.basis*Equipment.WRISTS[0]
    root.add_child(hand_l)
    var cuff := sleeve()
    cuff.position = wrist
    cuff.basis = Basis(Vector3.BACK,PI*0.5).scaled_local(Vector3(0.91,1,0.91))
    root.add_child(cuff)
