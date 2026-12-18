extends SceneTree
## Regression for the treeless Crossroads bank/valley naturalization.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var ok := true
    var samples := 0
    # The central village, including its river and both bridges, is unchanged.
    for z in [-210.0,-150.0,-20.0,79.0,150.0,210.0]:
        for x in [-180.0,-140.0,-130.0,-115.0,-80.0,0.0,180.0]:
            ok = ok and is_equal_approx(land.outer_height_at(x,z),land.height_at(x,z))
            samples += 1
    # A softened outer-country riverbank must not cut below the bed,
    # create abrupt one-cell ledges, or lift the protected road profile.
    for z in [-290.0,-255.0,255.0,290.0]:
        var center := land.creek_x(z)
        var water := land.creek_water_y(z)
        for sign_value in [-1.0,1.0]:
            var previous := NAN
            for step in range(11):
                var x := center+float(sign_value)*(20.0+float(step)*7.0)
                var y := land.outer_height_at(x,z)
                ok = ok and is_finite(y) and y>water-2.0
                if is_finite(previous):
                    ok = ok and absf(y-previous)<8.0
                previous = y
                samples += 1
        var road := land.main_road_x(z)
        for offset in [-10.0,0.0,10.0]:
            ok = ok and is_equal_approx(land.background_relief(road+offset,z),0.0)
    # The former dry endpoints must have a continuous west slope
    # with no extra channels between the bank and the hillside.
    for z in [-390.0,-350.0,-320.0,320.0,350.0,390.0]:
        var last := land.outer_height_at(-150.0,z)
        for x in range(-152,-201,-2):
            var height := land.outer_height_at(x,z)
            ok = ok and height>=last-0.05 and height-last<3.0
            last = height
            samples += 1
    print("CROSSROADS_NATURAL_TERRAIN: ","PASS" if ok else "FAIL"," samples=",samples)
    quit(0 if ok else 1)
