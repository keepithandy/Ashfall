extends SceneTree
## Load and instantiate every reusable scene, including environment generators.
## Run with a renderer. The headless dummy driver returns identity transforms
## for MultiMesh and cannot validate grass placement against the terrain.
var failures: Array[String] = []
var checked := 0
var seen: Array[String] = []
const SURVEY = preload("res://scripts/diagnostics/performance_survey.gd")
const INVENTORY := "res://tests/reusable_scene_inventory.json"
const GrassPatch = preload("res://dev/reviews/vegetation/ashfall_grass_patch.gd")
const PRIMARY_BATCH := ["ShortVerge", "Meadow", "DryGrass", "FenceEdge", "Fern"]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    await _scan("res://scenes")
    # Include the isolated reviews that exercise the same assets as Crossroads.
    for folder in ["res://dev/reviews/ui", "res://dev/reviews/vegetation"]:
        await _scan(folder)
    _scan_resources("res://assets")
    _check_patch_presets()
    _check_ground_dressing()
    await _check_performance_survey()
    var inventory = JSON.parse_string(FileAccess.get_file_as_string(INVENTORY))
    if not inventory is Array:
        failures.append("Missing reviewed reusable scene inventory")
    else:
        seen.sort()
        var expected: Array[String] = []
        for path in inventory:
            expected.append(str(path))
        expected.sort()
        if seen!=expected or checked!=expected.size():
            failures.append("Reusable scene inventory differs: expected "+str(expected.size())+" got "+str(checked))
            for path in expected:
                if not path in seen:
                    failures.append("Missing checked scene: "+path)
            for path in seen:
                if not path in expected:
                    failures.append("Unreviewed scene: "+path)
    await process_frame
    await RenderingServer.frame_post_draw
    await create_timer(0.5).timeout
    print("Environment assets checked: ", checked)
    for failure in failures:
        push_error(failure)
    if failures.is_empty() and checked>0:
        print("ASHFALL_REUSABLE_LIBRARY: PASS scenes=",checked)
    call_deferred("quit",0 if failures.is_empty() and checked>0 else 1)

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
        # Streamed coverage is not a static prop. Exercise an actual bounded
        # chunk on flat ground; the separate grass suite owns full coverage.
        if path=="res://scenes/nature/grass/ashfall_grass_coverage.tscn":
            instance.set_process(false)
            instance.set("terrain_mode",0)
            instance.set("width",64.0)
            instance.set("depth",64.0)
            instance.set("density",1)
            instance.set("patch_variation",0.0)
            instance.call("_reset")
            instance.call("_build_chunk",Vector2i.ZERO,0)
            var stats: Dictionary = instance.call("stats")
            if int(stats["resident"])!=1 or int(stats["instances"])<=0:
                failures.append("Standalone streamed grass did not build a chunk")
        elif path=="res://dev/reviews/ui/field_showcase.tscn":
            # A UI scene is not expected to contain a 3D mesh.
            for index in range(5):
                instance.call("_show_state",index)
                var alert := instance.get("alert") as Label
                if alert==null or alert.text!=str(instance.HEADLINES[index]):
                    failures.append("Field showcase state missing: "+str(index))
        elif not (instance is MeshInstance3D or instance is MultiMeshInstance3D) and instance.find_children("*", "MeshInstance3D", true, false).is_empty() and instance.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
            failures.append("No generated or authored meshes: " + path)
        if path=="res://dev/reviews/vegetation/grass_coverage_review.tscn":
            var coverage := instance.get_node_or_null("AshfallGrassCoverage")
            if coverage==null or not instance.get_node_or_null("Camera3D") is Camera3D:
                failures.append("Grass review dependencies missing")
            else:
                coverage.set_process(false)
        await process_frame
        if path.get_file() == "ashfall_ground_detail.tscn":
            _check_ground_detail(instance as Node3D)
        instance.process_mode = Node.PROCESS_MODE_DISABLED
        var audio := false
        for kind in ["AudioStreamPlayer3D","AudioStreamPlayer2D","AudioStreamPlayer"]:
            for voice in instance.find_children("*",kind,true,false):
                audio = audio or voice.playing
                voice.stop()
                voice.stream = null
        if audio:
            await create_timer(0.5).timeout
        instance.queue_free()
        await process_frame
        if audio:
            await create_timer(0.5).timeout
        checked += 1
        seen.append(path.trim_prefix("res://"))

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

func _check_patch_presets() -> void:
    # Exercise the production grass meshes in a bounded review fixture.
    var patch := GrassPatch.new()
    root.add_child(patch)
    for preset in range(PRIMARY_BATCH.size()):
        patch.preset = preset
        var label := "ER01 " + str(PRIMARY_BATCH[preset])
        if not patch.has_node(NodePath("Grass_" + PRIMARY_BATCH[preset])):
            failures.append("Missing primary grass batch: " + label)
        if preset == 4 and not patch.has_node("Grass_Sedge"):
            failures.append("Woodland is missing mixed understory: " + label)
        _check_patch(patch, label)
        patch.low_detail = false
    patch.preset = 1
    _check_terrain_patch(patch, "ER01 meadow")
    patch.queue_free()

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

func _check_ground_detail(detail: Node3D) -> void:
    for preset in range(14):
        detail.set("preset",preset)
        var visual := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if visual == null or visual.mesh == null or visual.mesh.get_surface_count() == 0:
            failures.append("Ground detail preset missing geometry: "+str(preset))
        if not detail.find_children("*","CollisionObject3D",true,false).is_empty():
            failures.append("Ground detail unexpectedly added collision")
    for preset in [4,6,7,8,9,10,11,12,13]:
        detail.set("preset",preset)
        var first := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if first == null:
            continue
        var original: PackedVector3Array = first.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var seed_value: int = detail.get("placement_seed")
        detail.set("placement_seed",seed_value+1)
        var changed := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if changed == null or changed.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == original:
            failures.append("Ground fragment seed did not change geometry")
        detail.set("placement_seed",seed_value)
        var restored := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if restored == null or restored.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] != original:
            failures.append("Ground fragment seed is not repeatable")
    detail.set("preset",13)
    var mixed := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
    if mixed == null or mixed.mesh.get_surface_count() != 5:
        failures.append("Mixed property debris missing material groups")
    detail.set("preset",0)
    detail.position = Vector3(75.0,0.0,120.0)
    detail.set("terrain_mode",1)
    var visual := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
    if visual == null:
        failures.append("Crossroads ground detail missing")
        return
    var profile = preload("res://scripts/terrain/crossroads_profile.gd").new()
    var arrays := visual.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    for vertex in vertices:
        var at := visual.to_global(vertex)
        if absf(at.y-float(profile.surface_height_at(at.x,at.z))-0.025)>0.002:
            failures.append("Ground detail terrain vertex mismatch")
            break
    detail.position = Vector3(300.0,0.0,0.0)
    detail.set("placement_seed",17)
    if detail.has_node("GroundDetailVisual"):
        failures.append("Out-of-bounds terrain detail was generated")

func _check_ground_dressing() -> void:
    var dressing = preload("res://scripts/levels/crossroads_ground_dressing.gd")
    var profile = preload("res://scripts/terrain/crossroads_profile.gd").new()
    var holder := Node3D.new()
    root.add_child(holder)
    var reject := func(_x: float,_z: float,_radius: float) -> bool: return false
    if dressing.build(holder,profile,reject) != 0:
        failures.append("ER-02 dressing ignored clearance callback")
    var layer := holder.get_node("ER02GroundDressing")
    holder.remove_child(layer)
    layer.queue_free()
    var accept := func(_x: float,_z: float,_radius: float) -> bool: return true
    var count: int = dressing.build(holder,profile,accept)
    # MP-04 retired the legacy homes, leaving six verge and four woodland stamps.
    if count != 10:
        failures.append("ER-02 dressing pilot expected 10 candidates, got "+str(count))
    if dressing.build(holder,profile,accept) != count:
        failures.append("ER-02 dressing is not idempotent")
    if not holder.find_children("*","CollisionObject3D",true,false).is_empty():
        failures.append("ER-02 dressing added gameplay collision")
    root.remove_child(holder)
    holder.queue_free()

# Small deterministic rendered fixture: no performance threshold or driver-specific
# VRAM assumption. Repeated teardown checks for leaked nodes, not total RAM growth.
func _check_performance_survey() -> void:
    # Drain earlier library fixtures before taking the baseline.
    await process_frame
    await process_frame
    var initial_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
    var initial_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    for cycle in range(10):
        var holder := Node3D.new()
        root.add_child(holder)
        var group := Node3D.new()
        group.name = "SurveyGroup"
        holder.add_child(group)
        var mesh := BoxMesh.new()
        var visual := MeshInstance3D.new()
        visual.mesh = mesh
        group.add_child(visual)
        var hidden := MeshInstance3D.new()
        hidden.mesh = mesh
        hidden.visible = false
        group.add_child(hidden)
        var batch := MultiMeshInstance3D.new()
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = mesh
        multi.instance_count = 3
        multi.visible_instance_count = 2
        multi.set_instance_transform(0,Transform3D.IDENTITY)
        multi.set_instance_transform(1,Transform3D(Basis.IDENTITY,Vector3(2,0,0)))
        batch.multimesh = multi
        group.add_child(batch)
        var body := StaticBody3D.new()
        group.add_child(body)
        var shape := CollisionShape3D.new()
        shape.shape = BoxShape3D.new()
        body.add_child(shape)
        var lamp := OmniLight3D.new()
        lamp.shadow_enabled = true
        group.add_child(lamp)
        var survey := SURVEY.capture(holder)
        var counts: Dictionary = survey["groups"]["SurveyGroup"]
        if counts["visible_mesh_nodes"]!=1 or counts["multimesh_nodes"]!=1 or counts["multimesh_instances"]!=2 or counts["triangle_estimate"]!=36 or counts["enabled_shapes"]!=1 or counts["collision_objects"]!=1 or counts["shadow_lights"]!=1 or survey["unique_meshes_sampled"]!=1:
            failures.append("Performance census mismatch on fixture cycle "+str(cycle))
        holder.queue_free()
        await process_frame
        await process_frame
    if int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))!=initial_nodes or int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))!=initial_orphans:
        failures.append("Performance survey fixture leaked scene nodes")
    print("PERF_SURVEY_FIXTURE: cycles=10")
