extends RefCounted
## Bake one shared, LOD-equipped mesh for each rigid prop. Keep all pieces
## of the original scans in the same frame, including the open toolbox.
const Original = preload("res://tools/verbove/salvage.gd")
const OUT := "res://scenes/props/ground_clutter/"
const DIR := OUT+"shared/"
const LEAVES := "res://assets/materials/verbove/brown_mud_leaves_01/Diffuse.jpg"
const KEYS := ["tin","clay","pot","milk","pail","oil","water","spade","twig","drum",
    "seat","saw","stool","oiler","basket","fuel","hammer","pitcher","bin","tools"]
const NEW := {"basket":"wicker_basket_01","fuel":"metal_jerrycan_green",
    "hammer":"cross_pein_hammer","pitcher":"jug_01","bin":"metal_trash_can","tools":"metal_toolbox"}
const FADE := {"pot":"b3a88c","seat":"938e7b","oiler":"b09771","tin":"c5b9a3","drum":"ac967b",
    "tools":"a39682","oil":"b6a484","fuel":"b0b39a","bin":"bfb09b","stool":"ada48e"}
const OXIDE := ["oiler","tin","oil","saw","spade","water","pot","bin","drum","tools","fuel","milk"]
var meshes := {}
var vertices := {}
var remains: ShaderMaterial
var marks: ShaderMaterial

func bake() -> void:
    DirAccess.make_dir_recursive_absolute(DIR)
    for key in KEYS:
        var id: String = NEW.get(key,Original.NAMES.get(key,""))
        var scene: Node3D = load(Original.ROOT+id+"/"+id+".gltf").instantiate()
        var batch := SurfaceTool.new()
        batch.begin(Mesh.PRIMITIVE_TRIANGLES)
        var material: StandardMaterial3D
        for node in scene.find_children("*","MeshInstance3D",true,false):
            var piece := node as MeshInstance3D
            if key == "bin" and not piece.name.begins_with("metal_trash_can_rust"):
                continue
            var pose := piece.transform
            var parent := piece.get_parent()
            while parent != scene:
                pose = parent.transform*pose
                parent = parent.get_parent()
            for i in piece.mesh.get_surface_count():
                var source := piece.mesh.surface_get_material(i)
                assert(not material or source.albedo_texture == material.albedo_texture)
                material = source
                batch.append_from(piece.mesh,i,scene.transform*pose)
            if key == "twig":
                break # The others are different branches on the contact sheet.
        var paint := ShaderMaterial.new()
        paint.shader = preload("res://scenes/props/ground_clutter/salvage.gdshader")
        paint.set_shader_parameter("base_map",material.albedo_texture)
        paint.set_shader_parameter("bump_map",material.normal_texture)
        paint.set_shader_parameter("arm_map",material.roughness_texture)
        paint.set_shader_parameter("tint",Color(FADE.get(key,"dbcfb8")))
        paint.set_shader_parameter("oxide",.69 if key in OXIDE else .026)
        var importer := ImporterMesh.new()
        importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,batch.commit_to_arrays(),[],{},paint,key)
        importer.generate_lods(60.,25.,[])
        var mesh := importer.get_mesh()
        paint.set_shader_parameter("height",mesh.get_aabb().size.y)
        save_asset(mesh,key)
        scene.free()
    var finish := ShaderMaterial.new()
    finish.shader = preload("res://scenes/props/ground_clutter/remains.gdshader")
    finish.set_shader_parameter("flecks",load(LEAVES))
    finish.set_shader_parameter("pulp",load("res://assets/materials/shared/reclaimed_wood.res"))
    save_asset(finish,"offcuts")
    var imprint := ShaderMaterial.new()
    imprint.shader = preload("res://scenes/props/ground_clutter/imprint.gdshader")
    imprint.set_shader_parameter("flecks",load(LEAVES))
    save_asset(imprint,"soil")

func save_asset(asset: Resource,key: String) -> void:
    var err := ResourceSaver.save(asset,DIR+key+".res",ResourceSaver.FLAG_COMPRESS)
    if err != OK:
        push_error("Could not save "+key+": "+error_string(err))

func read() -> void:
    for key in KEYS:
        var mesh := load(DIR+key+".res") as ArrayMesh
        meshes[key] = mesh
        vertices[key] = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    remains = load(DIR+"offcuts.res")
    marks = load(DIR+"soil.res")

# Find real contact after rotation. Rotating the axis-aligned bounds would
# leave the spade and the loose handles hanging in midair.
func bounds(key: String,frame: Basis) -> AABB:
    var points: PackedVector3Array = vertices[key]
    var b := AABB(frame*points[0],Vector3.ZERO)
    for p in points:
        b = b.expand(frame*p)
    return b
