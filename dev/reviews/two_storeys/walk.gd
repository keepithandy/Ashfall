extends Node3D
## F6 review only. No expedition, inventory, map registry or save profile.
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
const Player = preload("res://scripts/levels/natural_player.gd")
const HELP := "1   The Watchmaker      2   Orchard House      E   Use      F   Flashlight      N   Day / night      Esc   Release mouse"
@onready var actor: Player = $Player
var hint_seconds := 7.

func _ready() -> void:
    if DisplayServer.get_name()=="headless":
        return
    _trees()
    _visit(1)

func _visit(number: int) -> void:
    var first := number==1
    actor.set_arrival(Vector3(-11.55 if first else 8.86,-.3,8.6),-.145 if first else .145)
    actor.pitch = .185 if first else .145
    actor.head.rotation.x = actor.pitch
    hint_seconds = 5.

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.is_pressed() or event.is_echo():
        return
    if event.physical_keycode in [KEY_1,KEY_2]:
        _visit(1 if event.physical_keycode==KEY_1 else 2)
    elif event.physical_keycode==KEY_F1:
        $Overlay.visible = not $Overlay.visible
    elif event.physical_keycode==KEY_N:
        var env: Environment = $WorldEnvironment.environment
        $Sun.visible = not $Sun.visible
        env.sky.sky_material.set_shader_parameter("night_mode",not $Sun.visible)
        env.ambient_light_energy = .44 if $Sun.visible else .035
        env.fog_light_color = Color(.81,.81,.77) if $Sun.visible else Color(.025,.034,.052)

func _physics_process(delta: float) -> void:
    hint_seconds -= delta
    if not actor.field_input_active():
        $Overlay/Hint.text = "Click to resume"
        return
    var eye := actor.camera.global_position
    var query := PhysicsRayQueryParameters3D.create(eye,eye-actor.camera.global_basis.z*2.7,1)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var target = hit.get("collider")
    var use := Input.is_action_just_pressed("ashfall_interact")
    var prompt := HELP if hint_seconds>0 else ""
    if target is Doors.Leaf:
        var door := target.get_parent() as Doors.DoorController
        prompt = "E   Close door" if door.opened else "E   Open door"
        if use:
            door.request_toggle()
    elif target is Store:
        prompt = ("E   Close   " if target.opened else "E   Open   ")+target.label
        if use:
            if target.opened:
                target.shut()
            else:
                target.unseal({})
    $Overlay/Hint.text = prompt

func _trees() -> void:
    var fixtures := ["birch_1","pear_1","aspen_2","birch_2","pear_2","aspen_1"]
    var rng := RandomNumberGenerator.new()
    rng.seed = 6401
    for i in 66:
        var id: String = fixtures[rng.randi_range(0,fixtures.size()-1)]
        var tree := load("res://scenes/nature/reclaimed/"+id+".scn").instantiate() as Node3D
        var p := Vector2.from_angle(TAU*i/66.)*rng.randf_range(23.,36.)
        tree.position = Vector3(p.x,0,p.y-1.5)
        tree.rotation.y = rng.randf_range(0.,TAU)
        tree.scale *= rng.randf_range(1.17,2.1)
        $Yard.add_child(tree)
    # Fill the gaps below the tree line with a lower canopy. These are
    # scenery batches only, well outside either property's fence lines.
    var row: Array[Transform3D] = []
    for i in 184:
        var p := Vector2.from_angle(TAU*i/184.)*rng.randf_range(25.,33.)
        var rot := Basis(Vector3.UP,rng.randf()*TAU)
        var h := rng.randf_range(.56,1.08)
        row.append(Transform3D(rot.scaled(Vector3(1.,h,1.)),Vector3(p.x,-2.6*h,p.y)))
    _scatter(preload("res://scenes/nature/reclaimed/pear_1.scn"),row)
    row.clear()
    # Leave both front paths clear through the verge.
    for i in 1040:
        var x := rng.randf_range(-18.,18.)
        var z := 4.86+.32*sin(x*1.6)+rng.randf_range(-.6,.68)
        if absf(x+10.64)<1.27 or absf(x-7.94)<1.27:
            continue
        var rot := Basis(Vector3.UP,rng.randf()*TAU)
        row.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(.43,1.2)),Vector3(x,-.03,z)))
    _scatter(preload("res://scenes/nature/reclaimed/bent_grass.scn"),row)

func _scatter(plant: PackedScene,row: Array[Transform3D]) -> void:
    var donor := plant.instantiate()
    for source in donor.get_children():
        if not source is MeshInstance3D or source.name=="Outline":
            continue
        var cluster := MultiMeshInstance3D.new()
        var batch := MultiMesh.new()
        batch.transform_format = MultiMesh.TRANSFORM_3D
        batch.mesh = source.mesh
        batch.instance_count = row.size()
        for i in row.size():
            batch.set_instance_transform(i,row[i]*source.transform)
        cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        cluster.multimesh = batch
        $Yard.add_child(cluster)
    donor.free()
