extends Node3D
const ART = preload("res://scripts/environment/woodland/woodland_story_geometry.gd")

func _ready() -> void:
    for kind in range(ART.LABELS.size()):
        var site := ART.build_production(kind)
        site.position = Vector3(-4.5+float(kind%2)*9.0,0,-4.5+float(floori(float(kind)/2.0))*9.0)
        add_child(site)
    $Camera3D.look_at(Vector3(0,0.5,0),Vector3.UP)
    print("ASHFALL_WOODLAND_STORY_PREVIEW: READY")
