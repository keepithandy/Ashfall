extends SceneTree
## Exercise the actual F5 entry path and reject a black/uniform world frame.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var boot := BOOT.instantiate()
    root.add_child(boot)
    current_scene = boot
    var deadline := Time.get_ticks_msec()+180000
    while current_scene == null or current_scene.name != "Crossroads":
        if Time.get_ticks_msec()>deadline:
            push_error("Startup did not reach Crossroads")
            quit(1)
            return
        await process_frame
    for i in range(30):
        await physics_frame
    if root.get_camera_3d()==null:
        push_error("Startup has no active camera")
        quit(1)
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image==null or image.is_empty():
        push_error("Startup produced no rendered frame")
        quit(1)
        return
    var light := 0
    var low := 1.0
    var high := 0.0
    # Interior screen region excludes HUD and window edges.
    for row in range(1,9):
        for col in range(1,13):
            var p := image.get_pixel(int(image.get_width()*float(col)/13.0),int(image.get_height()*float(row)/9.0))
            var value := p.r*0.2126+p.g*0.7152+p.b*0.0722
            low=minf(low,value)
            high=maxf(high,value)
            if value>0.055:
                light+=1
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if not output.is_empty():
        if image.save_png(output.path_join("00-startup.png"))!=OK:
            push_error("Could not save startup screenshot")
            quit(1)
            return
    print("ASHFALL_STARTUP_FRAME: lit_samples=",light,"/96 range=",high-low)
    if light<48 or high-low<0.045:
        push_error("Startup frame is black or nearly uniform")
        quit(1)
        return
    print("ASHFALL_STARTUP_FRAME: PASS")
    quit(0)
