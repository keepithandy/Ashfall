extends RefCounted
## Outward-opening doors. Both pairs hang outside the wall so that neither
## the corridor nor the turn through the cloakroom loses any floor area.

func build(k) -> void:
    _frame(k,0.,1.,1.28,2.92)
    _frame(k,2.5,-1.,.81,2.47)
    _canopy(k)
    k.wash()

func _frame(k,x: float,out: float,half: float,h: float) -> void:
    var front:=out>0.
    var clear:=half-.084
    var head:=h-.09
    k.box("blue",Vector3(x,h-.045,out*5.84),Vector3(2.*half,.09,.356))
    k.box("teal",Vector3(x,h-.014,out*6.028),Vector3(2.*half+.14,.112,.056))
    k.box("trim",Vector3(x,h-.014,out*5.65),Vector3(2.*half+.14,.112,.05))
    for side: float in [-1.,1.]:
        var jamb:=x+side*(half-.042)
        k.box("blue",Vector3(jamb,head*.5,out*5.84),Vector3(.084,head,.356))
        var casing:=x+side*(half+.014)
        k.box("teal",Vector3(casing,head*.5+.01,out*6.028),Vector3(.112,head+.02,.056))
        k.box("trim",Vector3(casing,head*.5+.01,out*5.65),Vector3(.112,head+.02,.05))
        k.box("teal",Vector3(x+side*(clear-.01),1.19,out*5.966),Vector3(.02,2.38,.043))
        var hinge:=Vector3(x+side*(clear-.016),0,out*6.073)
        var angle:=125. if side<0. else 106.
        if not front: angle=111. if side<0. else 101.
        _leaf(k,hinge,side,out,clear-.021,angle)
    if front:
        # A low four-light fanlight lines up with the meeting stiles below.
        k.box("blue",Vector3(0,2.43,5.923),Vector3(2.*clear,.10,.184))
        for i in range(-1,2):
            k.box("teal",Vector3(i*clear*.5,2.655,5.918),Vector3(.048,.35,.099))
        k.quad("glass",Vector3(-clear,2.48,5.913),Vector3(clear,2.48,5.913),
            Vector3(clear,head,5.913),Vector3(-clear,head,5.913),Vector3.BACK)

func _leaf(k,hinge: Vector3,side: float,out: float,w: float,angle: float) -> void:
    var front:=out>0.
    var rot:=Vector3(0,side*out*deg_to_rad(angle),0)
    var turn:=Basis.from_euler(rot)
    var across:=-side*turn.x
    var face:=out*turn.z
    var mid:=hinge+across*w*.5
    var title:="StreetDoor" if front else "ServiceDoor"
    k.solid(title+("South" if side<0. else "North"),mid+Vector3.UP*1.19,Vector3(w,2.34,.068),rot)
    # Stiles run the full height. Recess the panels between the three rails.
    var paint:="teal" if front else "blue"
    k.wash(.88,.99)
    for dx: float in [.059,w-.059]:
        k.box(paint,hinge+across*dx+Vector3.UP*1.19,Vector3(.118,2.34,.068),rot)
    var span:=w-.236
    for rail: Vector2 in [Vector2(.02,.21),Vector2(.872,1.028),Vector2(2.22,2.36)]:
        k.box(paint,mid+Vector3.UP*((rail.x+rail.y)*.5),Vector3(span,rail.y-rail.x,.068),rot)
    k.wash(.73,.88)
    k.box(paint,mid+Vector3.UP*.541,Vector3(span,.662,.035),rot)
    k.wash()
    if front:
        k.box("teal",mid+Vector3.UP*.541,Vector3(.065,.662,.056),rot)
        k.box("teal",mid+Vector3.UP*1.624,Vector3(.043,1.192,.049),rot)
        for pane in 2:
            var a:=mid+across*(pane-1)*span*.5+Vector3.UP*1.028
            var b:=a+across*span*.5
            var rise:=Vector3.UP*1.192
            if side>0. and pane==1:
                # Only the edges still catch the light in the outer pane.
                k.quad("glass",a,b,b+rise*.17,a+rise*.031,face)
                k.tri("glass",a+rise,b+rise,a+rise*.718,face)
            else:
                k.quad("glass",a,b,b+rise,a+rise,face)
    else:
        k.box("blue",mid+Vector3.UP*1.624,Vector3(span,1.192,.035),rot)
    for y: float in [.267,2.079]:
        var pin:=hinge+Vector3.UP*y
        k.box("oil",pin+Vector3(side*.044,0,-out*.014),Vector3(.091,.117,.021))
        k.cylinder("rust",pin,.019,.148,Vector3.ZERO,7)
    if front or side<0.:
        var latch:=hinge+across*(w-.066)+Vector3.UP*1.008
        for s: float in [-1.,1.]:
            var grip:=latch+face*s*.104
            for y: float in [-.13,.13]:
                k.rod("oil",latch+Vector3.UP*y,grip+Vector3.UP*y,.016,6)
            k.rod("brass" if front else "oil",grip-Vector3.UP*.14,grip+Vector3.UP*.14,.014,7)

func _canopy(k) -> void:
    # Folded sheet on two welded wall brackets. Keep the upper seam below
    # the lettering and the knees clear of the swung-out leaf corners.
    var pitch:=Vector3(.132,0,0)
    k.box("roof",Vector3(0,2.906,6.844),Vector3(3.58,.036,1.72),pitch)
    for i in range(-2,3):
        k.box("oil",Vector3(.703*i,2.928,6.844),Vector3(.017,.019,1.708),pitch)
    for side: float in [-1.,1.]:
        var x:=side*1.657
        k.box("oil",Vector3(x,2.545,6.033),Vector3(.096,.864,.078))
        k.box("oil",Vector3(x,2.855,6.841),Vector3(.068,.074,1.65),pitch)
        k.beam("copper",Vector3(x,2.2,6.043),Vector3(x,2.773,7.408),.05,.067)
        k.box("oil",Vector3(side*1.78,2.879,6.844),Vector3(.032,.069,1.716),pitch)
    k.box("teal",Vector3(0,2.713,7.652),Vector3(3.59,.141,.079))
    k.box("oil",Vector3(0,2.791,7.697),Vector3(3.612,.046,.039))
    k.box("rust",Vector3(0,2.77,7.718),Vector3(3.606,.013,.015))
