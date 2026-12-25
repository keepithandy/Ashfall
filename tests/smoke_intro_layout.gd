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
        var logo := boot.get_node_or_null("Layout/Logo") as TextureRect
        if logo==null or logo.texture==null or logo.texture.get_width()<560 or logo.texture.get_height()<133:
            push_error("Intro wordmark missing or below the source resolution")
            quit(1)
            return
        if boot.find_child("Controls",true,false)!=null:
            push_error("Removed keyboard legend was restored")
            quit(1)
            return
        var bounds := Rect2(Vector2.ZERO,Vector2(dims))
        if not logo.is_visible_in_tree() or not logo.get_global_rect().has_area() or not bounds.encloses(logo.get_global_rect()):
            push_error("Intro wordmark hidden or clipped at "+str(dims))
            quit(1)
            return
        var previous_bottom := logo.get_global_rect().end.y
        for path in ["Layout/Actions/Enter","Layout/Actions/Load","Layout/Actions/Settings","Layout/Actions/Quit"]:
            var control := boot.get_node_or_null(path) as Button
            if control==null or not control.is_visible_in_tree() or control.text.is_empty():
                push_error("Intro action missing or hidden at "+str(dims)+": "+path)
                quit(1)
                return
            var rect := control.get_global_rect()
            if not rect.has_area() or not bounds.encloses(rect) or rect.position.y<previous_bottom:
                push_error("Intro action clipped or overlapping at "+str(dims)+": "+path+" "+str(rect))
                quit(1)
                return
            previous_bottom = rect.end.y
        if not (boot.get_node("Layout/Actions/Enter") as Button).disabled:
            push_error("New Game should remain disabled before loading")
            quit(1)
            return
        view.queue_free()
        await process_frame
    print("ASHFALL_INTRO_LAYOUT: PASS four viewport sizes")
    quit()
