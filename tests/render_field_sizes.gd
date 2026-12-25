extends SceneTree
## Render actual framebuffers independently of desktop work-area limits.
const REVIEW = preload("res://dev/reviews/ui/field_showcase.tscn")
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var surface := SubViewport.new()
    surface.disable_3d = true
    surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(surface)
    var review := REVIEW.instantiate()
    surface.add_child(review)
    for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160)]:
        surface.size = dimensions
        var scale_factor := minf(dimensions.x/1280.0,dimensions.y/720.0)
        surface.size_2d_override = Vector2i(Vector2(dimensions)/scale_factor)
        surface.size_2d_override_stretch = true
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw
        var shot := surface.get_texture().get_image()
        if shot==null or shot.get_size()!=dimensions or shot.get_pixel(dimensions.x/2,dimensions.y/2).a<0.99:
            push_error("Missing rendered surface at "+str(dimensions))
            quit(1)
            return
        var bounds := Rect2(Vector2.ZERO,Vector2(surface.size_2d_override))
        for button in review.find_children("*","BaseButton",true,false):
            if not bounds.encloses(button.get_global_rect()):
                push_error("Clipped control at "+str(dimensions)+": "+button.text)
                quit(1)
                return
        print("Rendered ",shot.get_size())
    quit()
