extends SceneTree
## Export only the editable mesh layers of the standalone Godot scenes.
## Run from the repository root after Godot has imported the assets.

const SOURCES := {
    "props/ground_clutter": ["bank_stones", "birch_fall", "brush_heap", "cold_fire", "flood_line", "gutter_leaves", "leaf_drift", "mossy_rubble", "rotting_logs"],
    "nature/reclaimed": ["bent_grass", "burdock", "clover", "fern", "fireweed", "leaves", "nettles", "rye", "wild_carrot"],
}

static func scene_path(folder: String, key: String) -> String:
    return "res://scenes/".path_join(folder).path_join(key + ".scn")

func _initialize() -> void:
    var output: String = get_script().resource_path.get_base_dir()
    output = ProjectSettings.globalize_path(output)
    for folder in SOURCES:
        var directory := output.path_join("groups" if folder == "props/ground_clutter" else "plants")
        if DirAccess.make_dir_recursive_absolute(directory) != OK:
            quit(1)
            return
        for key: String in SOURCES[folder]:
            var source_path := scene_path(folder, key)
            var packed := load(source_path) as PackedScene
            if packed == null:
                push_error("Missing or invalid export scene " + source_path)
                quit(1)
                return
            var scene := packed.instantiate() as Node3D
            var triangles := 0
            var scans := {}
            for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
                if part.name == &"GroundMarks":
                    # Terrain contact stamps are alpha-shaded quads, not scenery.
                    part.free()
                    continue
                var source := part.get_active_material(0) as ShaderMaterial
                var label := key + "_" + str(part.name)
                part.name = label
                if scans.has(source):
                    part.mesh = scans[source]
                    triangles += part.mesh.get_faces().size() / 3
                    continue
                var arrays := part.mesh.surface_get_arrays(0)
                var mat := StandardMaterial3D.new()
                mat.cull_mode = BaseMaterial3D.CULL_DISABLED
                mat.resource_name = label + "_finish"
                mat.roughness = 0.91
                if source.shader.resource_path.ends_with("/salvage.gdshader"):
                    mat.albedo_texture = original(source, "base_map")
                    mat.albedo_color = source.get_shader_parameter("tint")
                    mat.normal_enabled = true
                    mat.normal_texture = original(source, "bump_map")
                    mat.normal_scale = 0.685
                    mat.roughness_texture = original(source, "arm_map")
                    mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
                    mat.metallic_texture = mat.roughness_texture
                    mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
                    mat.metallic = 0.258
                    mat.ao_enabled = true
                    mat.ao_texture = mat.roughness_texture
                else:
                    mat.vertex_color_use_as_albedo = true
                    if source.shader.resource_path.ends_with("/remains.gdshader"):
                        # This shader uses sRGB and alpha selects a finish, not opacity.
                        var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
                        for i in colors.size():
                            colors[i] = Color(colors[i].srgb_to_linear(), 1.0)
                        arrays[Mesh.ARRAY_COLOR] = colors
                var mesh := ArrayMesh.new()
                mesh.resource_name = label + "_mesh"
                mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
                mesh.surface_set_material(0, mat)
                part.mesh = mesh
                part.material_override = null
                if mat.albedo_texture:
                    scans[source] = mesh
                triangles += mesh.get_faces().size() / 3
            var doc := GLTFDocument.new()
            doc.image_format = "JPEG"
            doc.lossy_quality = 0.94
            var state := GLTFState.new()
            var path := directory.path_join(key + ".glb")
            if doc.append_from_scene(scene, state) != OK or doc.write_to_filesystem(state, path) != OK:
                push_error("Failed to export " + key)
                quit(1)
                return
            print(key, " ", triangles)
            scene.free()
    quit()

func original(source: ShaderMaterial, param: String) -> ImageTexture:
    var tex: Texture2D = source.get_shader_parameter(param)
    if tex is ImageTexture:
        return tex
    var image := Image.load_from_file(ProjectSettings.globalize_path(tex.resource_path))
    return ImageTexture.create_from_image(image)
