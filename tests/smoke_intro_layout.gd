extends SceneTree
## Layout-only regression: load actual intro scene without triggering Crossroads construction.
const BOOT := preload("res://scenes/levels/ashfall_startup.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for dims in [Vector2i(640,360),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1024,768)]:
        var view := SubViewport.new()
        view.size = dims
        root.add_child(view)
        var boot := BOOT.instantiate() as Control
        boot.set_script(null)
        view.add_child(boot)
        await process_frame
        await process_frame
        var landscape := boot.get_node("CrossroadsLandscape") as TextureRect
        if landscape.texture==null or landscape.texture.get_width()<650 or landscape.texture.get_height()<950:
            push_error("Intro landscape missing or below approved source resolution")
            quit(1)
            return
        if boot.has_node("Center/Stack/BriefingScroll/Content/Controls"):
            push_error("Removed keyboard legend was restored")
            quit(1)
            return
        var bounds := Rect2(Vector2.ZERO,Vector2(dims))
        for path in ["Center/Stack/Actions/Enter","Center/Stack/Actions/Quit","Center/Stack/Status","Center/Stack/Progress","Center/Stack/Version"]:
            var control := boot.get_node(path) as Control
            if not bounds.encloses(control.get_global_rect()):
                push_error("Intro footer clipped at "+str(dims)+": "+path+" "+str(control.get_global_rect()))
                quit(1)
                return
        if not (boot.get_node("Center/Stack/Actions/Enter") as Button).disabled:
            push_error("Entry should remain disabled before loading")
            quit(1)
            return
        view.queue_free()
        await process_frame
    print("ASHFALL_INTRO_LAYOUT: PASS four viewport sizes")
    quit()
