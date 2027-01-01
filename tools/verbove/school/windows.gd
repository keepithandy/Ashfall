extends RefCounted
## The same three-light joinery repeats along the hall and classroom walls.
## In each opening z=0 is the outer plaster, negative z faces the room.

const LOW := 1.097
const RAIL := 2.49
const HIGH := 3.043
const GLASS := -.145

func build(k) -> void:
    for x: float in [-11., -8.25, -5.5, -2.75, 2.75, 5.5, 8.25, 11.]:
        var broken := {-8.25:[2], 5.5:[0], 11.:[1, 2]}.get(x, []) as Array
        _window(k, Vector3(x, 0, 6), 0., 1.76, broken, x == -5.5, x == 11.)
    for x: float in [-11.18, -8.84, -6.50, -2.5, 6.50, 8.84, 11.18]:
        var broken := {-11.18:[1], -6.5:[3], 6.5:[0, 1], 8.84:[2, 5], 11.18:[0]}.get(x, []) as Array
        _window(k, Vector3(x, 0, -6), PI, 2.25 if x == -2.5 else 1.84,
            broken, x == -8.84, x > 0.)
    _window(k, Vector3(-13, 0, 4.12), -PI*.5, 1.78, [], false, true)
    _window(k, Vector3(13, 0, 4.12), PI*.5, 1.78, [2], false, true)
    k.wash()

func _window(k, at: Vector3, yaw: float, width: float, broken: Array, vent: bool, damp: bool) -> void:
    var wall := Transform3D(Basis(Vector3.UP, yaw), at)
    var turn := Vector3(0, yaw, 0)
    var half := width*.5
    var stile := width*.194
    var age := .78 if damp else 1.

    # Deep painted stool indoors and a pitched, folded metal drip outdoors.
    k.wash(.76*age, .92*age)
    k.box("trim", wall*Vector3(0,.984,-.252), Vector3(width,.052,.30), turn)
    k.box("zinc", wall*Vector3(0,.985,-.024), Vector3(width-.005,.019,.18), Vector3(.117,yaw,0))
    k.box("zinc", wall*Vector3(0,.96,.061), Vector3(width-.005,.031,.01), turn)
    for side: float in [-1., 1.]:
        k.wash(.88*age, age)
        k.box("teal", wall*Vector3((half-.031)*side,2.07,GLASS), Vector3(.062,2.12,.154), turn)
        k.box("teal", wall*Vector3(0,2.07+side*1.029,GLASS), Vector3(width-.124,.062,.154), turn)
        # A shallow second shoulder in the old green paint around the sash.
        k.wash(.84*age, .98*age)
        k.box("trim", wall*Vector3((half-.0745)*side,2.07,GLASS), Vector3(.025,1.996,.097), turn)
        k.box("trim", wall*Vector3(0,2.07+side*.9855,GLASS), Vector3(width-.174,.025,.097), turn)
        k.box("trim", wall*Vector3(stile*side,(LOW+HIGH)*.5,GLASS), Vector3(.072,HIGH-LOW,.114), turn)
        # Retain the oxidised catches on the inward-opening side lights.
        k.box("oil", wall*Vector3(stile*side,1.76,-.208), Vector3(.031,.093,.014), turn)
        k.box("brass", wall*Vector3((stile+.035)*side,1.76,-.224), Vector3(.091,.018,.023), turn)

    var left := [.087-half, .036-stile, stile+.036]
    var right := [-stile-.036, stile-.036, half-.087]
    for i in 3:
        var span: float = right[i]-left[i]
        var x: float = (left[i]+right[i])*.5
        k.wash(.82*age, .96*age)
        k.box("trim", wall*Vector3(x,RAIL,GLASS), Vector3(span,.084,.134), turn)
        _pane(k, wall.translated_local(Vector3(x,LOW,GLASS)), span, RAIL-.042-LOW, i in broken, damp)
        var top := wall.translated_local(Vector3(x,RAIL+.042,GLASS))
        var height := HIGH-RAIL-.042
        if vent and i == 1:
            # Two bottom-hinged transoms have been left tipped into the room.
            top = top.rotated_local(Vector3.RIGHT, -.28)
            k.wash(.8, .97)
            for s: float in [-1., 1.]:
                k.box("teal", top*Vector3(s*(span-.034)*.5,height*.5,0),
                    Vector3(.034,height,.05), top.basis.get_euler())
                k.box("teal", top*Vector3(0,height*.5+s*(height-.034)*.5,0),
                    Vector3(span-.068,.034,.05), top.basis.get_euler())
            top = top.translated_local(Vector3(0,.034,0))
            span -= .068
            height -= .068
        _pane(k, top, span, height, (i+3) in broken, damp)

func _pane(k, p: Transform3D, width: float, height: float, broken: bool, damp: bool) -> void:
    # One transparent surface per sheet. The kit excludes these from the
    # shadow mesh, leaving the real opening between the opaque muntins.
    if damp: k.wash(.39, .58)
    else: k.wash(.73, .96)
    var a := p.origin - p.basis.x*width*.5
    var across := p.basis.x*width
    var up := p.basis.y*height
    if not broken:
        k.quad("glass", a, a+across, a+across+up, a+up, p.basis.z)
        return
    # Jagged remnants embedded in the upper and lower putty, never loose
    # triangles suspended in the opening. Opposite edges cannot overlap.
    for edge in 2:
        if edge == 0 and k.rand(0.,1.) < .4: continue
        var base := a+up*edge
        var inward := up*(1.-2.*edge)
        var start := base
        var cuts: int = k.rng.randi_range(3, 6)
        var tip: Vector3 = base+inward*k.rand(.045,.43)
        for j in cuts:
            var t: float = 1. if j == cuts-1 else (j+1+k.rand(-.34,.34))/cuts
            var end := base+across*t
            var depth: float = k.rand(.019,.13) if k.rand(0.,1.) < .63 else k.rand(.15,.41)
            var next := end+inward*depth
            k.quad("glass", start, end, next, tip, p.basis.z)
            start = end
            tip = next
