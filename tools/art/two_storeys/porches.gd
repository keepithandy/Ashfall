extends "res://tools/art/reclamation/village/roof.gd"
## The watchmaker has a pitched porch. At the orchard the upstairs
## landing opens onto a timber gallery, sheltering the stone flags below.
func _hood() -> void:
    if k.plot=="T01":
        _porch()
        _rear_canopy()
    else:
        _balcony()

func _rear_canopy() -> void:
    var rot := Vector3(-.225,0,0)
    k.solid_box("DoorCanopy","roof",Vector3(3.36,2.446,-.649),Vector3(2.35,.077,.923),rot)
    k.box("blue",Vector3(3.36,2.342,-1.08),Vector3(2.392,.105,.071))
    if k.far:
        return
    for x: float in [2.34,4.38]:
        k.span("iron",Vector3(x,1.87,-.26),Vector3(x,2.318,-1.02),.057,.038)
        k.span("frame",Vector3(x,2.468,-.26),Vector3(x,2.311,-1.02),.074,.086)

func _post(x: float,z: float,h: float) -> void:
    k.solid_box("RailPorch","frame",Vector3(x,h*.5,z),Vector3(.143,h,.143))
    if k.far:
        return
    k.box("stone",Vector3(x,.111,z),Vector3(.218,.222,.218))
    for y: float in [.27,.38,h-.227,h-.155]:
        k.box("sky",Vector3(x,y,z),Vector3(.18,.055,.18))
    k.span("timber",Vector3(x,h-.62,z),Vector3(x,h-.046,z-.619),.095,.086)
    for y: float in [.57,1.435]:
        k.cylinder("iron",Vector3(x,y,z+.074),.023,.022,Vector3(PI*.5,0,0),8)

func _porch() -> void:
    var x := 1.36
    var z := k.depth+k.wall
    var end := z+1.716
    var peak := Vector3(x,3.038,end+.179)
    var back := Vector3(x,3.038,z-.061)
    k.span("tin",back,peak,.13,.092)
    for s: int in [-1,1]:
        var u := x+s*1.244
        _post(u,end,2.318)
        var low := Vector3(x+s*1.557,2.34,end+.179)
        var foot := Vector3(low.x,low.y,back.z)
        var normal := Vector3(s*.698,1.557,0)
        _sheet("roof",back,foot,low,normal)
        _sheet("roof",back,low,peak,normal)
        k.span("frame",peak,low,.129,.135,-.013)
        k.span("blue",foot,low,.112,.13)
        k.span("oak",Vector3(u,2.302,z),Vector3(u,2.302,end),.133,.141)
        if k.far:
            continue
        k.span("sky",low+Vector3(0,-.054,.074),peak+Vector3(0,-.054,.074),.027,.042)
        for i in 10:
            var move := Vector3.FORWARD*(.115+i*.192)
            k.span("tin",peak+move+Vector3.UP*.018,low+move+Vector3.UP*.018,.026,.026)
            if i%3==0:
                k.span("plank",peak+move-Vector3.UP*.147,low+move-Vector3.UP*.147,.082,.087)
        var joint := Vector3(u,2.235,end)
        k.span("frame",joint-Vector3.UP*.524,joint-Vector3.RIGHT*s*.551,.072,.09)
        var corner := Vector3(u,.789,end)
        k.solid_box("RailPorch","frame",corner-Vector3.BACK*.838,Vector3(.096,.087,1.68))
        for i in 9:
            var p := corner-Vector3.BACK*(.16+i*.174)
            k.box("blue",p-Vector3.UP*.396,Vector3(.051,.727,.076))
            k.box("sky",p-Vector3.UP*.172,Vector3(.068,.053,.099),Vector3(.771,0,0))
        k.solid("RailPorch",corner-Vector3(0,.42,.838),Vector3(.055,.75,1.675))
    var mid := Vector3(x,2.298,end)
    k.box("frame",mid,Vector3(2.76,.148,.14))
    if not k.far:
        # Open fretwork in the small pediment.
        k.box("sky",mid+Vector3(0,.012,.076),Vector3(2.718,.033,.022))
        for j in range(-4,5):
            var h := .526-absf(j)*.105
            k.box("blue",mid+Vector3(j*.236,.067+h*.5,0),Vector3(.063,h,.073))
        for s: int in [-1,1]:
            k.span("sky",mid+Vector3(0,.088,.052),mid+Vector3(s*.568,.41,.052),.047,.053)
        k.box("sky",mid+Vector3(0,.047,.118),Vector3(.173,.173,.04),Vector3(0,0,PI*.25))
        k.box("frame",mid+Vector3(0,.047,.143),Vector3(.097,.097,.02),Vector3(0,0,PI*.25))

func _balcony() -> void:
    var near := k.depth+k.wall
    var z := near+1.718
    var x1 := 3.64
    var x2 := 8.64
    var mid := (x1+x2)*.5
    for x: float in [x1,6.13,x2]:
        _post(x,z,2.59)
        for s in [-1,1]:
            if (x==x1 and s<0) or (x==x2 and s>0):
                continue
            k.span("oak",Vector3(x,2.026,z),Vector3(x+.54*s,2.586,z),.109,.103)
    k.box("frame",Vector3(mid,2.638,z),Vector3(5.217,.196,.172))
    k.box("blue",Vector3(mid,2.74,z+.098),Vector3(5.25,.128,.047))
    var deck := Vector3(mid,2.754,near+.923)
    if k.far:
        k.box("plank",deck,Vector3(5.219,.092,1.846))
    else:
        k.solid("GalleryDeck",deck,Vector3(5.219,.092,1.846))
        k.root.gallery = Rect2(mid-5.219*.5,k.depth,5.219,1.846+k.wall)
        for i in 12:
            k.wash(k.pick(.72,.96))
            k.box("plank",Vector3(mid,2.754,near+.077+.154*i),Vector3(5.213,.092,.151))
        k.wash()
        for i in 11:
            k.box("oak",Vector3(x1+i*.5,2.646,near+.808),Vector3(.107,.15,1.615))
        k.box("sky",Vector3(mid,2.639,z+.132),Vector3(5.235,.036,.028))
    for i in 4:
        var a := Vector3(x1+1.25*i,2.8,z)
        _panel(a,a+Vector3.RIGHT*1.25)
    for x in [x1,x2]:
        _panel(Vector3(x,2.8,near+.079),Vector3(x,2.8,z))
    _finial(Vector3(x2,2.8,z))

func _finial(p: Vector3) -> void:
    k.box("frame",p+Vector3.UP*.532,Vector3(.105,1.064,.105))
    if not k.far:
        k.box("sky",p+Vector3.UP*1.067,Vector3(.137,.061,.137))
        k.round_box("blue",p+Vector3.UP*1.109,Vector3(.152,.058,.152),.018)

func _panel(a: Vector3,b: Vector3) -> void:
    _finial(a)
    k.span("frame",a+Vector3.UP*.98,b+Vector3.UP*.98,.104,.093)
    k.span("frame",a+Vector3.UP*.16,b+Vector3.UP*.16,.075,.081)
    for s in [0,1]:
        k.span("blue",a+Vector3.UP*(.19+.761*s),b+Vector3.UP*(.951-.761*s),.058,.059)
    if k.far:
        return
    var delta := (a-b).abs()
    k.solid("RailGallery",(a+b)*.5+Vector3.UP*.511,delta+Vector3(.087,1.022,.087))
    var yaw := 0. if delta.x>.1 else PI*.5
    k.box("sky",(a+b)*.5+Vector3.UP*.57,Vector3(.238,.238,.092),Vector3(0,yaw,PI*.25))
    k.box("frame",(a+b)*.5+Vector3.UP*.57,Vector3(.147,.147,.108),Vector3(0,yaw,PI*.25))
    for t: float in [.15,.85]:
        var p := a.lerp(b,t)
        k.box("blue",p+Vector3.UP*.56,Vector3(.044,.747,.041))
