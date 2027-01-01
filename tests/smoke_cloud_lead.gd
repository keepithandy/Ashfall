extends SceneTree

const Front = preload("res://scripts/verbove/weather/front.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func _initialize() -> void:
    var f := Front.new()
    f.rng.seed = 99
    for kind in [Front.Mode.LIGHT, Front.Mode.RAIN, Front.Mode.HEAVY, Front.Mode.STORM]:
        for duration in [6., 24., 26.]:
            f = Front.new()
            f.change(kind,duration)
            for i in 55:
                f.advance(duration*.01,Vector3.ZERO,true)
                check(f.rain==0. and f.gust==0. and f.film==0. and f.strikes==0,"premature weather")
            check(is_equal_approx(f.state.x,Front.TARGETS[kind].x),"missing cloud deck")
            f.advance(duration*.46,Vector3.ZERO,true)
            check(f.rain>0. and f.film>0. and f.gust>0.,"no rainfall")
            f.change(Front.Mode.DRY)
            for i in 61:
                f.advance(.1,Vector3.ZERO,true)
                check(f.rain==0. or f.state.x>.60,"rain under clearing sky")
            check(f.state.is_zero_approx() and f.rain==0.,"failed to clear")
    f=Front.new()
    f.change(Front.Mode.STORM)
    f.advance(1.,Vector3.ZERO,true)
    check(f.phase.length()>0. and f.state.x>.0 and f.rain==0.,"clouds need a head start")
    f.change(Front.Mode.DRY)
    f.advance(3.4,Vector3.ZERO,true)
    f.advance(6.,Vector3.ZERO,true)
    check(f.strikes==0 and f.film==0. and f.rain==0.,"cancelled storm")
    f.change(Front.Mode.STORM)
    f.advance(13.,Vector3.ZERO,true)
    f.strike(Vector3.ZERO,Vector3.FORWARD,500.,true)
    check(f.rain==0. and f.strikes==0 and not f.can_test_strike(),"hitch or manual lightning bypassed clouds")
    f.advance(.1,Vector3.ZERO,false)
    check(f.rain>0. and f.flash==0. and f.strikes==1,"reduced flash")
    f=Front.new()
    f.rng.seed=42
    f.change(Front.Mode.DRY,0.,true)
    var cycles:=0
    for frame in 90000:
        var before:=f.state
        var previous:=f.mode
        f.advance(.1,Vector3.ZERO,true)
        if previous!=f.mode: cycles+=1
        if f.state.y>before.y:
            check(is_equal_approx(before.x,Front.TARGETS[f.mode].x),"automatic transition")
        if f.rain>0.:check(f.state.x>.60,"automatic rain without clouds")
    check(cycles>=10,"automatic cycles")
    print("CLOUD LEAD transitions=",cycles," failures=",failures)
    quit(1 if failures else 0)
