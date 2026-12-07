extends SceneTree
## Load and instantiate every reusable scene, including environment generators.
var failures: Array[String] = []
var checked := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    await _scan("res://scenes")
    _scan_resources("res://assets")
    if checked != 44:
        failures.append("Expected 44 reusable scenes, got " + str(checked))
    print("Environment assets checked: ", checked)
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() and checked > 0 else 1)

func _scan(folder: String) -> void:
    var dir := DirAccess.open(folder)
    if dir == null:
        failures.append("Missing directory: " + folder)
        return
    for child in dir.get_directories():
        if folder == "res://scenes" and child == "levels":
            continue
        await _scan(folder.path_join(child))
    for file in dir.get_files():
        if not file.ends_with(".tscn"):
            continue
        var path := folder.path_join(file)
        print("Checking scene: ", path)
        var packed := load(path) as PackedScene
        if packed == null:
            failures.append("Unable to load: " + path)
            continue
        var instance := packed.instantiate()
        if instance == null:
            failures.append("Unable to instantiate: " + path)
            continue
        root.add_child(instance)
        if not (instance is MeshInstance3D or instance is MultiMeshInstance3D) and instance.find_children("*", "MeshInstance3D", true, false).is_empty() and instance.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
            failures.append("No generated or authored meshes: " + path)
        await process_frame
        if path=="res://scenes/nature/ashfall_grass_clump.tscn":
            var grass := instance as MeshInstance3D
            for variant in range(5):
                grass.set("variant",variant)
                if grass.mesh==null or grass.mesh.get_aabb().size.y<0.07:
                    failures.append("Grass variant has no valid geometry: "+str(variant))
        if path.get_file().begins_with("ashfall_grass_patch_"):
            _check_patch(instance, path)
        root.remove_child(instance)
        await process_frame
        instance.queue_free()
        await process_frame
        checked += 1

func _scan_resources(folder: String) -> void:
    var dir := DirAccess.open(folder)
    if dir == null:
        failures.append("Missing asset directory: " + folder)
        return
    for child in dir.get_directories():
        if child != "source":
            _scan_resources(folder.path_join(child))
    for file in dir.get_files():
        if not file.ends_with(".res"):
            continue
        var path := folder.path_join(file)
        if ResourceLoader.load(path) == null:
            failures.append("Unable to load binary resource: " + path)

func _check_patch(instance: Node, path: String) -> void:
    var before := _patch_transforms(instance, path)
    if before.is_empty() or before.size() > 500:
        failures.append("Unexpected patch instance count: " + path)
    var seed_value: int = instance.get("placement_seed")
    instance.set("placement_seed", seed_value + 1)
    var changed := _patch_transforms(instance, path)
    if changed == before:
        failures.append("Seed did not change patch: " + path)
    instance.set("placement_seed", seed_value)
    if _patch_transforms(instance, path) != before:
        failures.append("Patch seed is not deterministic: " + path)
    instance.set("low_detail", true)
    if _patch_transforms(instance, path) != before:
        failures.append("LOD changed placement: " + path)
    instance.set("density", 0.5)
    var thinner := _patch_transforms(instance, path)
    if thinner.size() >= before.size():
        failures.append("Density did not reduce patch: " + path)
    for transform in thinner:
        if not before.has(transform):
            failures.append("Density reshuffled patch: " + path)
    instance.set("density", 1.0)
    var masks: Array[Rect2] = [Rect2(-20.0, -20.0, 40.0, 40.0)]
    instance.set("exclusion_rects", masks)
    if not _patch_transforms(instance, path).is_empty():
        failures.append("Fully masked patch contains plants: " + path)
    masks = []
    instance.set("exclusion_rects", masks)
    if _patch_transforms(instance, path) != before:
        failures.append("Clearing mask did not restore patch: " + path)
    if path.get_file() == "ashfall_grass_patch_woodland.tscn":
        if not instance.has_node("Grass_Fern") or not instance.has_node("Grass_Sedge"):
            failures.append("Woodland is missing mixed understory: " + path)
    if path.get_file() == "ashfall_grass_patch_meadow.tscn":
        _check_terrain_patch(instance as Node3D, path)

func _patch_transforms(instance: Node, path: String) -> Array[Transform3D]:
    var result: Array[Transform3D] = []
    for child in instance.get_children():
        var batch := child as MultiMeshInstance3D
        if batch == null or batch.multimesh == null:
            failures.append("Invalid patch batch: " + path)
            continue
        var mm := batch.multimesh
        if mm.mesh == null or mm.mesh.get_aabb().size.y < 0.07:
            failures.append("Invalid patch geometry: " + path)
        for i in range(mm.instance_count):
            var transform := mm.get_instance_transform(i)
            if absf(transform.origin.x) > float(instance.get("width")) * 0.5 or absf(transform.origin.z) > float(instance.get("depth")) * 0.5:
                failures.append("Patch placement outside footprint: " + path)
            result.append(transform)
    return result

func _check_terrain_patch(patch: Node3D, path: String) -> void:
    var profile = preload("res://scripts/terrain/crossroads_profile.gd").new()
    patch.position = Vector3(75.0, 0.0, 0.0)
    patch.set("terrain_mode", 1)
    var placements := _patch_transforms(patch, path)
    if placements.is_empty():
        failures.append("Terrain meadow unexpectedly empty")
    for transform in placements:
        var at := patch.to_global(transform.origin)
        if absf(at.y - float(profile.surface_height_at(at.x, at.z)) + 0.025) > 0.002:
            failures.append("Grass does not match triangulated terrain")
        if profile.is_thoroughfare(at.x, at.z, 0.65):
            failures.append("Grass inside road exclusion")
    patch.set("width", 1.0)
    patch.set("depth", 1.0)
    patch.position = Vector3(profile.main_road_x(0.0), 0.0, 0.0)
    patch.set("placement_seed", 7)
    if not _patch_transforms(patch, path).is_empty():
        failures.append("Road exclusion failed for fully excluded patch")
