extends SceneTree
## Opens only the synthetic review scene. Optional argument is a PNG destination.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var review := preload("res://dev/reviews/ui/field_showcase.tscn").instantiate()
    root.add_child(review)
    await process_frame
    for index in 5:
        review._show_state(index)
        if review.alert.text != review.HEADLINES[index]:
            quit(1)
            return
    review._show_state(0)
    await process_frame
    await process_frame
    var visible_area := root.get_visible_rect()
    for button in review.find_children("*","BaseButton",true,false):
        var bounds: Rect2 = button.get_global_rect()
        if bounds.position.x < -1 or bounds.end.x > visible_area.end.x+1:
            push_error("Horizontal clipping: "+button.text)
            quit(1)
            return
    print("Window ",root.size,"  /  canvas ",visible_area.size)
    var args := OS.get_cmdline_user_args()
    if not args.is_empty():
        await RenderingServer.frame_post_draw
        var shot := root.get_texture().get_image()
        if shot == null or shot.save_png(args[0]) != OK:
            quit(1)
            return
    print("ASHFALL_FIELD_REVIEW: five simulated states passed")
    quit()
