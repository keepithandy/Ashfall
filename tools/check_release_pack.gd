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
    "scripts/player", "scenes/player", "assets/models/player", "scripts/equipment", "scenes/equipment",
]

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
    for filename in DirAccess.get_files_at("res://.godot/imported/"):
        if filename.begins_with("glove_"):
            failures.append("Unexpected glove import " + filename)

    for failure in failures:
        printerr(failure)
    # The A05 evidence reconciler consumes this marker.
    print("AF03_D152_EXPORT_EXCLUSION: ", "PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
