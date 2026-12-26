extends SceneTree
## Run the editor headlessly with --path pointing at the package directory,
## --main-pack pointing at Ashfall.pck and --script pointing at this file.
## Godot can fall back to loose files if launched from the source checkout.

const STARTUP := "res://scenes/levels/ashfall_startup.tscn"
const CREDITS := "res://assets/audio/field_foley/CREDITS.txt"
const EXCLUDED := [
    "dev", "tests", "docs", "tools", "receipts", "concept-art",
    "authoring_output", "tmp_export", "scripts/authoring", "scripts/diagnostics",
    "scenes/prototypes", "scripts/prototypes", "assets/audio/recordings",
    "scenes/player",
]
# The field arms, their fitted grips and wristwatch ship without the full rig.
const ARM_ASSETS := {
    "scripts/player": [
        "crossroads_arms.gd", "field_food_grip.gd", "field_watch.gd",
        "player_skin_builder.gd", "field_sleeve.gdshader", "grip_leather.gdshader",
    ],
    "assets/models/player": ["glove_flashlight.glb", "glove_beans.glb"],
    "scenes/equipment": ["flashlight.tscn", "wristwatch.tscn"],
    "scripts/equipment": ["wristwatch.gd"],
}

func _initialize() -> void:
    var failures := PackedStringArray()
    if FileAccess.file_exists("res://project.godot") or not FileAccess.file_exists("res://".path_join("project.binary")):
        printerr("Run against an exported PCK from an isolated package directory.")
        quit(1)
        return

    var main := str(ProjectSettings.get_setting("application/run/main_scene", ""))
    if main.begins_with("uid://"):
        main = ResourceUID.get_id_path(ResourceUID.text_to_id(main))
    if main != STARTUP:
        failures.append("Unexpected game entry point " + main)
    for path in [STARTUP, "res://scenes/levels/crossroads.tscn", "res://scenes/items/saucepan.tscn",
            "res://scenes/items/water_bottle.tscn", "res://scenes/food/canned_beans.tscn"]:
        var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
        if scene == null or not scene.can_instantiate():
            failures.append("Cannot load gameplay scene " + path)
    if not ResourceLoader.exists("res://scripts/levels/crossroads_threat.gd"):
        failures.append("Missing threat controller")
    if FileAccess.get_file_as_string(CREDITS).strip_edges().is_empty():
        failures.append("Missing field foley credits")

    if FileAccess.get_file_as_string("res://assets/ui/fonts/OFL.txt").strip_edges().is_empty():
        failures.append("Missing Barlow font license")

    # A nonempty directory also catches compiled scripts and .remap files.
    for folder in EXCLUDED:
        if DirAccess.dir_exists_absolute("res://".path_join(folder)):
            failures.append("Unexpected package directory " + folder)
    _check_arm_assets(failures)

    for failure in failures:
        printerr(failure)
    # The A05 evidence reconciler consumes this marker.
    print("AF03_D152_EXPORT_EXCLUSION: ", "PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _check_arm_assets(failures: PackedStringArray) -> void:
    if not _loadable_arm_asset("res://scripts/items/field_item_visuals.gd"):
        failures.append("Missing or invalid field item catalog")
    for folder: String in ARM_ASSETS:
        var directory := "res://".path_join(folder)
        if not DirAccess.dir_exists_absolute(directory):
            failures.append("Missing arm asset directory " + directory)
            continue
        var allowed: Array = ARM_ASSETS[folder]
        for filename: String in allowed:
            var path := directory.path_join(filename)
            if not _loadable_arm_asset(path):
                failures.append("Cannot load arm asset " + path)

        # Check physical pack entries too. Godot compiles .gd to .gdc and
        # may store the public resource path as a .remap or .import file.
        for filename in DirAccess.get_files_at(directory):
            var source := filename.trim_suffix(".remap").trim_suffix(".import")
            if source.ends_with(".gdc"):
                source = source.trim_suffix(".gdc") + ".gd"
            if source not in allowed:
                failures.append("Unexpected player asset " + directory.path_join(filename))
        for child in DirAccess.get_directories_at(directory):
            failures.append("Unexpected player directory " + directory.path_join(child))

    # An orphaned compiled glove can survive without its source path.
    for filename in DirAccess.get_files_at("res://.godot/imported/"):
        if not filename.begins_with("glove_"):
            continue
        if not filename.ends_with(".scn") or filename.get_slice("-", 0) not in ARM_ASSETS["assets/models/player"]:
            failures.append("Unexpected glove import " + filename)

func _loadable_arm_asset(path: String) -> bool:
    var asset := ResourceLoader.load(path)
    match path.get_extension():
        "tscn", "glb": return asset is PackedScene and (asset as PackedScene).can_instantiate()
        "gd": return asset is GDScript and (asset as GDScript).can_instantiate()
        "gdshader": return asset is Shader
    return false
