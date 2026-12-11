extends SceneTree
## Verify the actual global theme and preserve the original font source bytes.
const FONT_SOURCE := "res://assets/ui/fonts/BarlowSemiCondensed-Medium.ttf"
const FONT_RESOURCE := "res://assets/ui/fonts/BarlowSemiCondensed-Medium.tres"

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var theme_path := str(ProjectSettings.get_setting("gui/theme/custom",""))
    var theme := load(theme_path) as Theme
    var embedded := load(FONT_RESOURCE) as FontFile
    var original := FileAccess.get_file_as_bytes(FONT_SOURCE)
    var ok := theme!=null and embedded!=null and original.size()==105560
    if ok:
        ok = theme.default_font==embedded and embedded.data==original
        ok = ok and embedded.has_char(65) and embedded.has_char(48)
        ok = ok and embedded.get_string_size("ASHFALL",HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>0.0
    print("ASHFALL_FIELD_THEME: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
