extends SceneTree
## Real Crossroads daylight and camera settings. No lights or postprocessing added.
## Pass -- --out=C:/... [--before] [--quick] [--distance] after the engine options.
const WORLD = preload("res://scenes/levels/crossroads.tscn")
const PLANS = preload("res://tools/art/reclamation/plans.gd")

const STREET := {
    "S04": [Vector3(6.66,1.56,19.12),Vector3(3.82,1.8,8.34),38.0,9.3],
    "C05": [Vector3(3.95,1.41,16.94),Vector3(3.52,1.87,7.71),41.0,11.65],
    "N04": [Vector3(3.21,1.37,17.45),Vector3(3.58,1.68,8.05),42.0,11.9],
    "C07": [Vector3(10.95,1.52,19.25),Vector3(3.25,1.86,5.42),32.0,16.25],
}
const INTERIOR := {
    "S04": [Vector3(4.97,1.383,6.898),Vector3(6.94,1.084,8.224),70.0,14.5],
    "C05": [Vector3(5.535,1.286,6.285),Vector3(5.977,.965,7.735),72.0,10.19],
    "N04": [Vector3(4.075,1.49,3.957),Vector3(5.65,1.397,7.62),64.0,12.2],
}

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var folder := ProjectSettings.globalize_path("res://receipts/abandoned/")
    for s in args:
        if s.begins_with("--out="):
            folder = s.trim_prefix("--out=")
    if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(folder) != OK:
        push_error("Capture needs graphics and an output directory.")
        quit(1)
        return
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    var level := WORLD.instantiate() as Node3D
    level.set("sky_cycle_minutes",0.0)
    root.add_child(level)
    current_scene = level
    var end := Time.get_ticks_msec()+120000
    while not bool(level.get_meta("play_ready",false)):
        if Time.get_ticks_msec() >= end or level.get_node("FieldExpedition").get("installation_failed"):
            quit(1)
            return
        await process_frame
    level.process_mode = Node.PROCESS_MODE_DISABLED
    for layer: CanvasLayer in level.find_children("*","CanvasLayer",true,false):
        layer.hide()
    var eye := level.get_node("Player/Head/Camera3D") as Camera3D
    var camera := Camera3D.new()
    camera.near = eye.near
    camera.far = eye.far
    camera.cull_mask = eye.cull_mask
    root.add_child(camera)
    camera.make_current()
    for id: String in STREET:
        var house := level.get_node_or_null("Houses/"+id) as Node3D
        var pose: Transform3D
        if not house:
            if not "--before" in args:
                push_error("Missing "+id)
                quit(1)
                return
            var info: Dictionary = {"S04":PLANS.S04, "C05":PLANS.C05, "N04":PLANS.N04}[id]
            pose = Transform3D(Basis(Vector3.UP,info.yaw),info.origin)
        else:
            pose = house.global_transform
        var shots := {"street":STREET[id]}
        if id != "C07" and not "--before" in args:
            shots["room"] = INTERIOR[id]
            if not "--quick" in args:
                var traces := {
                    "S04": [Vector3(3.132,1.55,5.115),Vector3(1.368,.889,5.906),54.0,14.16],
                    "C05": [Vector3(3.177,1.472,1.62),Vector3(3.814,.938,.46),52.0,12.38],
                    "N04": [Vector3(4.582,1.16,7.621),Vector3(3.73,.66,7.683),66.0,10.15],
                }
                shots["trace"] = traces[id]
                shots["yard"] = [Vector3(1.57,1.35,-8.0),Vector3(3.52,1.72,0.15),42.0,14.4]
                shots["roof"] = [Vector3(9.5,13.7,12.4),Vector3(3.42,1.51,4.28),50.0,13.12]
                shots["gate"] = [Vector3(3.6,1.32,13.29),Vector3(3.75,1.75,8.05),64.0,15.5]
        if "--distance" in args:
            if id=="C07":
                continue
            shots = {
                "near": [Vector3(12.355,21.3,99.0),Vector3(3.85,2.17,5.14),5.69,13.0],
                "far": [Vector3(15.76,28.956,136.54),Vector3(3.85,2.17,5.14),4.06,13.0]
            }
        for key: String in shots:
            var s: Array = shots[key]
            camera.global_position = pose * s[0]
            camera.look_at(pose * s[1])
            camera.fov = s[2]
            level.set("sky_hour",s[3])
            for n in 5:
                await RenderingServer.frame_post_draw
            var frame := root.get_texture().get_image()
            var file := folder.path_join(id+"-"+key+".png")
            if frame.is_empty() or frame.save_png(file) != OK:
                push_error("Could not save "+file)
                quit(1)
                return
            print("CAPTURE ",id," ",key," ",frame.get_size()," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    level.get_node("FieldExpedition").cues.shutdown()
    var player_sound = level.get_node("FieldExpedition").interface_player
    if is_instance_valid(player_sound):
        player_sound.stop()
        player_sound.stream = null
    await _drain()
    current_scene = null
    level.queue_free()
    camera.queue_free()
    await process_frame
    await physics_frame
    await process_frame
    await _drain()
    quit(0)

func _drain() -> void:
    var until := Time.get_ticks_msec()+350
    while Time.get_ticks_msec()<until:
        await process_frame
