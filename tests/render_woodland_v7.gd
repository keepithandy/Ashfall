extends SceneTree
const REVIEW = preload("res://scenes/nature/woodland/woodland_story_review.tscn")
const ART = preload("res://scripts/environment/woodland/woodland_story_geometry.gd")
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        push_error("Real renderer and screenshot directory required")
        quit(1)
        return
    var scene := REVIEW.instantiate() as Node3D
    root.add_child(scene)
    current_scene = scene
    var camera := scene.get_node("Camera3D") as Camera3D
    var flashlight := SpotLight3D.new()
    flashlight.light_color = Color(0.96,0.93,0.84)
    flashlight.light_energy = 3.4
    flashlight.spot_range = 15.0
    flashlight.spot_attenuation = 2.0
    flashlight.spot_angle = 33.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)
    var ok := true
    for kind in range(ART.LABELS.size()):
        var landmark := scene.get_node(ART.LABELS[kind]) as Node3D
        var at := landmark.global_position
        camera.global_position = at+Vector3(3.6,1.8,4.7)
        camera.look_at(at+Vector3.UP*0.45,Vector3.UP)
        for torch in [false,true]:
            flashlight.visible = torch
            await process_frame
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            var name := "%s-%s.png" % [ART.LABELS[kind],"torch" if torch else "moon"]
            if img==null or img.is_empty():
                push_error("Missing renderer capture "+name)
                ok = false
                continue
            var low := 1.0
            var high := 0.0
            for y in range(0,img.get_height(),8):
                for x in range(0,img.get_width(),8):
                    var l := img.get_pixel(x,y).get_luminance()
                    low = minf(low,l)
                    high = maxf(high,l)
            if high-low<0.004 or img.save_png(output.path_join(name))!=OK:
                push_error("Uniform or unwritable capture "+name)
                ok = false
    current_scene = null
    scene.queue_free()
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    print("ASHFALL_WOODLAND_PRODUCTION_RENDER: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
