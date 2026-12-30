extends SceneTree
## Single clumps for use along a windowsill, path edge or broken wall.
## Large groups in the field continue to use MultiMesh.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Vines = preload("res://tools/art/reclamation/climbers.gd")
const DONOR = preload("res://scenes/levels/c05_clamped_chair.scn")
const DIR := "res://scenes/nature/reclaimed/"
const CLUMPS := {
    "bent_grass":["BentGrass","BentGrassTufts"],"rye":["Rye","RyeTufts"],
    "clover":["Clover","CloverTufts"],"wild_carrot":["WildCarrot"],
    "fireweed":["Fireweed"],"burdock":["Burdock"],"fern":["LadyFern"],
    "nettles":["Nettles"],"leaves":["Drifts"]
}

func _initialize() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))!=OK:
        quit(1)
        return
    var home := DONOR.instantiate()
    var count := 0
    for key: String in CLUMPS:
        var clump := Node3D.new()
        for layer: String in CLUMPS[key]:
            var src := home.get_node(layer) as MultiMeshInstance3D
            var part := MeshInstance3D.new()
            part.name = layer
            part.mesh = src.get("prototype").duplicate()
            part.mesh.surface_set_material(0,part.mesh.surface_get_material(0).duplicate())
            part.cast_shadow = src.cast_shadow
            part.visibility_range_end = src.visibility_range_end
            part.visibility_range_begin = src.visibility_range_begin
            part.extra_cull_margin = src.extra_cull_margin
            clump.add_child(part)
        count += int(_save(key,clump))
    home.free()
    count += int(_climber("hop",true))
    count += int(_climber("ivy",false))
    print("YARD PROPS clumps=",count," donor=C05 + house climbers")
    quit(0 if count==CLUMPS.size()+2 else 1)

func _climber(id: String,hop: bool) -> bool:
    var piece := Node3D.new()
    var k := Kit.new(piece,Kit.PLANS.S04)
    k.rng.seed = hash("wall-"+id)
    var stems := Vines.new(k)
    stems.hop = hop
    # Origin on the wall, +Z faces the yard. Leave the entire rear half
    # space clear to avoid showing growth through an unbroken interior.
    if hop:
        stems._trail([Vector3(0,0,.22),Vector3(-.08,.6,.22),Vector3(.18,1.24,.24),Vector3(.12,1.81,.25),Vector3(.52,2.07,.27)],.014,.88)
        stems._trail([Vector3(.18,1.24,.24),Vector3(-.24,1.55,.25),Vector3(-.41,1.92,.256)],.009,.71)
        stems._bunch(Vector3(.141,1.74,.32))
        stems._curl(Vector3(-.27,1.58,.256),Vector3(-.36,.12,0))
    else:
        stems._trail([Vector3(0,0,.23),Vector3(.18,.571,.24),Vector3(-.19,.89,.241),Vector3(-.63,1.06,.226)],.016,.77)
        stems._trail([Vector3(.18,.571,.24),Vector3(.39,.79,.235),Vector3(.79,.704,.25)],.009,.68)
    k.hand_off("Stems",48)
    stems.green.finish("Leaves",48)
    stems.cones.finish("Cones",27)
    return _save(id,piece)

func _save(key: String,model: Node3D) -> bool:
    model.name = key.to_pascal_case()
    for child in model.find_children("*","",true,false):
        child.owner = model
    var scene := PackedScene.new()
    var ok := scene.pack(model)==OK and ResourceSaver.save(scene,DIR+key+".scn",ResourceSaver.FLAG_COMPRESS)==OK
    model.free()
    return ok
