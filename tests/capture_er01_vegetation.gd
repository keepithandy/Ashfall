extends SceneTree
## Isolated asset review: controlled night and flashlight illumination, plus
## actual Crossroads terrain. Timings are renderer samples, not gameplay FPS.
const GrassPatch = preload("res://dev/reviews/vegetation/ashfall_grass_patch.gd")
const LABELS := ["verge", "meadow", "dry", "overgrown", "woodland"]
# Keep each reference view at its original footprint using one review fixture.
const FOOTPRINTS := [Vector2(8, 3), Vector2(8, 6), Vector2(6, 4), Vector2(8, 3), Vector2(8, 6)]
const TERRAIN = preload("res://scenes/terrain/crossroads_terrain.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var output: String
var stage: Node3D
var camera: Camera3D
var torch: SpotLight3D
var records: Array[Dictionary] = []
var failed := false

func _initialize() -> void:
    call_deferred("_run")

func _new_patch(preset: int) -> GrassPatch:
    var patch := GrassPatch.new()
    patch.preset = preset
    patch.width = FOOTPRINTS[preset].x
    patch.depth = FOOTPRINTS[preset].y
    return patch

func _view(at: Vector3, target: Vector3) -> void:
    camera.global_position = at
    camera.look_at(target)

func _capture(label: String, patch: Node3D, flashlight: bool) -> void:
    torch.visible = flashlight
    for i in range(4):
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.is_empty() or image.save_png(output.path_join(label + ".png")) != OK:
        push_error("ER-01 capture failed: " + label)
        failed = true
        return
    var frames: Array[float] = []
    var last := Time.get_ticks_usec()
    for i in range(20):
        await RenderingServer.frame_post_draw
        var now := Time.get_ticks_usec()
        frames.append(float(now - last) / 1000.0)
        last = now
    frames.sort()
    var batches := 0
    var plants := 0
    for child in patch.get_children():
        var batch := child as MultiMeshInstance3D
        if batch != null and batch.multimesh != null:
            batches += 1
            plants += batch.multimesh.instance_count
    if plants == 0:
        push_error("ER-01 empty review patch: " + label)
        failed = true
    records.append({
        "view": label, "flashlight": flashlight, "vegetation_visible": patch.visible,
        "batches": batches, "instances": plants, "frames": frames.size(),
        "median_ms": frames[10], "p95_ms": frames[18],
        "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
        "primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
    })
    print("ER01_REVIEW: ", label, " instances=", plants, " batches=", batches)

func _run() -> void:
    output = OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name() == "headless":
        push_error("ER-01 review requires a real renderer and output directory")
        quit(1)
        return
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        push_error("ER-01 review output unavailable")
        quit(1)
        return
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    stage = Node3D.new()
    root.add_child(stage)
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.035, 0.044, 0.065)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.48, 0.53, 0.60)
    env.ambient_light_energy = 0.32
    environment.environment = env
    stage.add_child(environment)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-37.0, -35.0, 0.0)
    moon.light_color = Color(0.66, 0.76, 1.0)
    moon.light_energy = 0.45
    stage.add_child(moon)
    camera = Camera3D.new()
    camera.fov = 65.0
    stage.add_child(camera)
    camera.make_current()
    torch = SpotLight3D.new()
    torch.light_energy = 3.0
    torch.light_color = Color(1.0, 0.94, 0.82)
    torch.spot_range = 18.0
    torch.spot_angle = 38.0
    camera.add_child(torch)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(36.0, 36.0)
    ground.mesh = plane
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.19, 0.16, 0.12)
    soil.roughness = 1.0
    ground.material_override = soil
    stage.add_child(ground)
    for i in range(LABELS.size()):
        var patch := _new_patch(i)
        stage.add_child(patch)
        _view(Vector3(0.0, 1.65, 5.0), Vector3(0.0, 0.35, 0.0))
        await _capture(LABELS[i] + "-moon", patch, false)
        await _capture(LABELS[i] + "-torch", patch, true)
        if i == 1:
            patch.hide()
            await _capture("meadow-baseline", patch, true)
            patch.show()
            patch.set("low_detail", true)
            await _capture("meadow-low-detail", patch, true)
        stage.remove_child(patch)
        patch.queue_free()
        await process_frame
    ground.hide()
    var terrain := TERRAIN.instantiate() as Node3D
    stage.add_child(terrain)
    var profile = PROFILE.new()
    var slope_patch := _new_patch(4)
    slope_patch.position = Vector3(75.0, 0.0, 120.0)
    slope_patch.set("terrain_mode", 1)
    stage.add_child(slope_patch)
    var eye := Vector3(75.0, float(profile.surface_height_at(75.0, 125.0)) + 1.65, 125.0)
    var target := Vector3(75.0, float(profile.surface_height_at(75.0, 120.0)) + 0.4, 120.0)
    _view(eye, target)
    await _capture("hillside-woodland-moon", slope_patch, false)
    await _capture("hillside-woodland-torch", slope_patch, true)
    var manifest := FileAccess.open(output.path_join("er01-review.json"), FileAccess.WRITE)
    if manifest == null:
        push_error("ER-01 review manifest unavailable")
        quit(1)
        return
    manifest.store_string(JSON.stringify({
        "revision": OS.get_environment("ASHFALL_REVIEW_REVISION"),
        "engine": Engine.get_version_info().string,
        "renderer": RenderingServer.get_current_rendering_method(),
        "scope": "isolated asset review; controlled night lighting, not shipped gameplay FPS",
        "resolution": [root.size.x, root.size.y], "vsync": "disabled", "views": records,
    }, "  "))
    manifest.close()
    if failed or records.size() != 14:
        quit(1)
        return
    print("ASHFALL_ER01_REVIEW: PASS views=", records.size())
    quit(0)
