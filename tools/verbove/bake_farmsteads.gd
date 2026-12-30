extends SceneTree
## Bake the outlying farm buildings independently of the village destinations.
const Barn=preload("res://tools/verbove/barn_details.gd")
const Building=preload("res://tools/verbove/field_building.gd")
const Sites=preload("res://scripts/terrain/verbove_farmsteads.gd")
const DEST:="res://scenes/levels/verbove_farmsteads.scn"

func _initialize() -> void:
    var district:=Node3D.new()
    district.name="FieldBuildings"
    var palette:=Building.palette()
    _finishes(palette)
    var straw:=preload("res://tools/verbove/hay.gd").new().thatch
    straw.albedo_color=Color("a7a18e")
    straw.vertex_color_is_srgb=true
    straw.uv1_scale=Vector3(.382,.382,1.)
    palette["straw"]=straw
    var earth:=StandardMaterial3D.new()
    earth.albedo_texture=load("res://assets/materials/verbove/farm_soil/Diffuse.jpg")
    earth.normal_enabled=true
    earth.normal_texture=load("res://assets/materials/verbove/farm_soil/nor_gl.jpg")
    earth.normal_scale=.532
    earth.roughness=.97
    earth.metallic_specular=.075
    earth.vertex_color_use_as_albedo=true
    earth.vertex_color_is_srgb=true
    earth.uv1_scale=Vector3(.327,.327,1.)
    palette["earth"]=earth
    var library:=Barn.finishes(palette)
    var models:={}
    var states:={}
    for key:String in Barn.MODELS:
        var spec:Dictionary=Barn.MODELS[key]
        var neutral:=Node3D.new()
        neutral.name=spec.name
        var builder:=Barn.new(neutral,library)
        builder.author(spec)
        states[key]=builder.yard_state
        var asset:=PackedScene.new()
        if asset.pack(neutral)!=OK or ResourceSaver.save(asset,Barn.path(key),ResourceSaver.FLAG_COMPRESS)!=OK:
            push_error("Cannot publish the barn "+key)
            quit(1)
            return
        neutral.free()
        models[key]=load(Barn.path(key))
    if "--barns-only" in OS.get_cmdline_user_args():
        district.free()
        quit()
        return
    var land:=Building.Land.new()
    var triangles:=0
    var barns:=0
    for site:Dictionary in Sites.SITES:
        var main:=Sites.barn(site)
        var node:Node3D
        if main:
            var model:PackedScene=models[site.kind]
            node=model.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
            if node.get_meta("interior_size")!=site.span or not is_equal_approx(node.get_meta("entry_opening"),site.opening):
                push_error("Map footprint disagrees with barn "+str(site.id))
                quit(1)
                return
            barns+=1
        else:
            node=Node3D.new()
            node.set_meta("construction",site.kind)
        node.name=site.id
        node.set_meta("farm_name",site.title)
        node.set_meta("parcel",site.field)
        node.transform=Sites.foundation(site,land)
        district.add_child(node)
        node.owner=district
        if main:
            # Keep the terrain fit out of the original prefab.
            # Author in the same frame, then parent locally under its instance.
            var context:=Node3D.new()
            context.name="SiteGrade"
            context.transform=node.transform
            Building.new(context,palette).surround(site,states[site.kind])
            context.transform=Transform3D.IDENTITY
            node.add_child(context)
            context.owner=district
            for child in context.find_children("*","",true,false):child.owner=district
        else:
            Building.new(node,palette).build(site)
            for child in node.find_children("*","",true,false):child.owner=district
        var tri:=0
        for item in node.find_children("*","MeshInstance3D",true,false):
            if not str(item.name).ends_with("Shadow"):
                tri+=item.mesh.get_faces().size()/3
        triangles+=tri
        print("  ",site.title,"  faces ",tri," instance ",node.scene_file_path)
    var pack:=PackedScene.new()
    var ok:=pack.pack(district)==OK and ResourceSaver.save(pack,DEST,ResourceSaver.FLAG_COMPRESS)==OK
    print("FARMSTEADS ",barns," barns, ",district.get_child_count()-barns," sheds, ",triangles," triangles, ",district.find_children("*","CollisionShape3D",true,false).size()," collision shapes, saved=",ok)
    district.free()
    quit(0 if ok else 1)

func _finishes(palette:Dictionary) -> void:
    # Override only this kit's shared finishes. Keep ordinary houses, civic
    # buildings and the lab on their own patina libraries.
    var cache:={}
    for key:String in ["oak","wood","walnut","trim","blue","teal","roof","zinc","rust"]:
        var skin:=ShaderMaterial.new()
        skin.resource_name="Field building / "+key
        skin.shader=preload("res://assets/shaders/verbove_farm_finish.gdshader")
        var sample:StandardMaterial3D=palette[key]
        var coat:=0
        if key in ["trim","blue","teal"]:coat=1
        if key in ["zinc","roof","rust"]:coat=3 if key=="rust" else 2
        if coat<2:sample=palette["wood"]
        skin.set_shader_parameter("coating",coat)
        skin.set_shader_parameter("scan",sample.albedo_texture)
        skin.set_shader_parameter("relief",sample.normal_texture)
        skin.set_shader_parameter("dust",palette["grit"].albedo_texture)
        var tints:={"wood":"968b79","oak":"aea18b","walnut":"79695a","roof":"757974",
            "zinc":"918c7d","rust":"756353","teal":"586e69","blue":"455a63","trim":"b0a586"}
        skin.set_shader_parameter("pigment",Color(tints[key]))
        cache[key]=skin
    palette["_weathered"]=cache
    palette["lime"].albedo_color=Color("968e79")
    palette["brick"].albedo_color=Color("b7a590")
    palette["grit"].metallic=0.
