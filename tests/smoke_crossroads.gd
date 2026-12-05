extends SceneTree
## Independent scene startup, grounding, collision, scene structure and screenshot receipt.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func require(value: bool, message: String) -> void:
    if not value:
        failures.append(message)

func _run() -> void:
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    for i in range(30):
        await physics_frame
    var player := level.get_node("Player") as CharacterBody3D
    var houses := level.get_node("Houses")
    var terrain := PROFILE.new()
    require(houses.get_child_count() == 12, "Expected twelve residences")
    for site in PROFILE.HOMES:
        var house := houses.get_node_or_null(str(site["name"])) as Node3D
        if house == null:
            failures.append("Missing residence: " + str(site["name"]))
            continue
        require(absf(house.position.y - (terrain.site_floor_height(site) + 0.04)) < 0.02, "House not grounded: " + str(site["name"]))
    require(int(level.get("route_meshes")) == 15, "Expected three roads plus twelve approaches")
    require(int(level.get("trees_placed")) >= 40, "Local woodland generation insufficient")
    require(int(level.get("vegetation_placed")) >= 100, "Local vegetation generation insufficient")
    require(player.is_on_floor(), "Player did not settle on terrain collision")
    var expected: float = terrain.surface_height_at(player.position.x, player.position.z)
    require(absf(player.position.y - expected) < 0.20, "Player does not match terrain height")
    require(root.get_camera_3d() != null, "First-person camera missing")
    var shot := OS.get_environment("ASHFALL_SCREENSHOT")
    if not shot.is_empty():
        await process_frame
        await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        require(image != null and not image.is_empty(), "No rendered screenshot")
        if image != null and not image.is_empty():
            require(image.save_png(shot) == OK, "Screenshot write failed")
    print("Crossroads: houses=", houses.get_child_count(), " routes=", level.get("route_meshes"), " trees=", level.get("trees_placed"), " plants=", level.get("vegetation_placed"), " on_floor=", player.is_on_floor())
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() else 1)
