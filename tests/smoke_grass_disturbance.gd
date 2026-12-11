extends SceneTree
const FIELD = preload("res://scripts/environment/grass/grass_disturbance.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var f = FIELD.new()
    var ok := FIELD.gait_strength(FIELD.Gait.SPRINT)>FIELD.gait_strength(FIELD.Gait.WALK) and FIELD.gait_strength(FIELD.Gait.WALK)>FIELD.gait_strength(FIELD.Gait.CROUCH)
    var dt: float = FIELD.UPDATE_INTERVAL
    var p := Vector3.ZERO
    # Stationary and airborne samples cannot create a trail.
    for i in range(30):
        f.observe(p,Vector3.ZERO,FIELD.Gait.WALK,true,dt)
    ok = ok and int(f.stats()["trail_count"])==0
    for i in range(30):
        p.x += dt*3.0
        f.observe(p,Vector3(3.0,0.0,0.0),FIELD.Gait.SPRINT,false,dt)
    ok = ok and int(f.stats()["trail_count"])==0
    # Sustained grounded movement creates bounded segments.
    for i in range(900):
        p.x += dt*5.0
        f.observe(p,Vector3(5.0,0.0,0.0),FIELD.Gait.SPRINT,true,dt)
    var data: Dictionary = f.payload()
    ok = ok and int(data["count"])>0 and int(data["count"])<=FIELD.MAX_TRAIL
    ok = ok and data["starts"].size()==FIELD.MAX_TRAIL and data["weights"].size()==FIELD.MAX_TRAIL
    ok = ok and float(f.stats()["strength"])>0.9
    var starts: PackedVector4Array = data["starts"]
    var ends: PackedVector4Array = data["ends"]
    for i in range(int(data["count"])):
        ok = ok and Vector3(starts[i].x,starts[i].y,starts[i].z).distance_to(Vector3(ends[i].x,ends[i].y,ends[i].z))<4.0
    # Teleport must not stamp a connecting segment.
    p.x += 200.0
    f.observe(p,Vector3(5.0,0.0,0.0),FIELD.Gait.SPRINT,true,dt)
    data = f.payload()
    ok = ok and float(f.stats()["strength"])==0.0
    ends = data["ends"]
    for i in range(int(data["count"])):
        ok = ok and ends[i].x<p.x-100.0
    # Existing history is world-space and persists independently of chunks.
    var before: Dictionary = f.payload()
    var same: Dictionary = f.payload()
    ok = ok and before["starts"]==same["starts"] and before["ends"]==same["ends"]
    for i in range(180):
        f.observe(p,Vector3.ZERO,FIELD.Gait.WALK,true,dt)
    data = f.payload()
    var weights: PackedVector4Array = data["weights"]
    for i in range(int(data["count"])):
        ok = ok and weights[i].x<=0.0001 and weights[i].y>=0.0
    for i in range(300):
        f.observe(p,Vector3.ZERO,FIELD.Gait.WALK,true,dt)
    ok = ok and int(f.stats()["trail_count"])==0 and float(f.stats()["strength"])==0.0
    f.clear()
    ok = ok and int(f.stats()["trail_peak"])==0 and not f.has_effect()
    # A right-angle turn closes the first segment at the corner.
    p = Vector3.ZERO
    for i in range(7):
        p.x += dt*3.0
        f.observe(p,Vector3(3,0,0),FIELD.Gait.WALK,true,dt)
    var corner := p
    for i in range(7):
        p.z += dt*3.0
        f.observe(p,Vector3(0,0,3),FIELD.Gait.CROUCH,true,dt)
    f.observe(p,Vector3.ZERO,FIELD.Gait.CROUCH,true,dt)
    data = f.payload()
    starts = data["starts"]
    ends = data["ends"]
    ok = ok and int(data["count"])==2
    if int(data["count"])==2:
        ok = ok and is_equal_approx(ends[0].x,corner.x) and is_equal_approx(ends[0].z,corner.z)
        ok = ok and is_equal_approx(starts[1].x,corner.x) and is_equal_approx(starts[1].z,corner.z)
        ok = ok and starts[0].w>starts[1].w
    var remote: Dictionary = f.payload(Vector2(1000,1000),32.0)
    var local: Dictionary = f.payload(Vector2.ZERO,32.0)
    ok = ok and int(remote["count"])==0 and int(local["count"])==int(data["count"])
    ok = ok and int(f.stats()["trail_count"])==int(data["count"])
    # Zero/invalid elapsed values cannot advance or create history.
    f.observe(Vector3(100,0,100),Vector3(5,0,0),FIELD.Gait.SPRINT,true,0.0)
    ok = ok and f.payload()["starts"]==data["starts"]
    f.observe(p,Vector3.ZERO,FIELD.Gait.WALK,true,16.0)
    ok = ok and not f.has_effect()
    f.observe(Vector3.INF,Vector3.ZERO,FIELD.Gait.WALK,false,dt)
    ok = ok and not f.has_effect()
    print("ASHFALL_GRASS_DISTURBANCE: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
