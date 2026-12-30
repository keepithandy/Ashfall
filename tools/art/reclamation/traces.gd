extends RefCounted
## Inspectable remains of the three households. These have no economic or
## progression state. They use the same ray and closeable view as field notes.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Life = preload("res://scripts/levels/c07/still_life.gd")
const Metadata = preload("res://scripts/levels/crossroads_metadata.gd")
var k: Kit

func _init(kit: Kit) -> void:
    k = kit

func build() -> void:
    k.rng.seed = hash("remains-"+k.plot)
    match k.plot:
        "S04": _bowls()
        "C05": _workbench()
        "N04": _rings()
    k.hand_off("Traces",32)

func _trace(pos: Vector3, size: Vector3, label: String, title: String, detail: String) -> void:
    var trace := StaticBody3D.new()
    trace.name = "Trace"
    trace.position = pos
    trace.collision_layer = 1
    trace.collision_mask = 0
    var hit := CollisionShape3D.new()
    hit.name = "Contact"
    var box := BoxShape3D.new()
    box.size = size
    hit.shape = box
    trace.add_child(hit)
    Metadata.set_target(trace,"clue_ruin_"+k.plot.to_lower())
    trace.set_meta("trace_label",label)
    trace.set_meta(Metadata.CLUE_TITLE,title)
    trace.set_meta(Metadata.CLUE_TEXT,detail)
    k.root.add_child(trace)

func _bowls() -> void:
    var at := Vector3(6.776,.009,8.109)
    _dish(at,1.82,"navy")
    k.tint("rain","glass",Color(.428,.476,.413,.693))
    k.mat("rain").roughness = .075
    var pool := at+Vector3.UP*.106
    k.cylinder("rain",pool,.188,.003,Vector3.ZERO,36)
    for i in 2:
        var center := pool+Vector3(.064,.002,-.011)
        var r := .028+i*.035
        for j in range(3,22):
            if j%7==0:
                continue
            var a := Vector3(cos(j*TAU/24),0,sin(j*TAU/24))
            var b := Vector3(cos((j+1)*TAU/24),0,sin((j+1)*TAU/24))
            k.quad("glass",center+a*r,center+b*r,center+b*(r+.003),center+a*(r+.003),Vector3.UP)
    for j in 5:
        var point := pool+Vector3(-.104+.03*sin(1.876*j),.0021,.069*cos(j*2.33))
        k.ellipsoid("reed" if j%2 else "stain",point,Vector3(.021,.001,.008),Vector3(.02,j*2.184,-.039),6)
    for i in 16:
        var angle := k.pick(0,TAU)
        var a := Vector3(cos(angle),0,sin(angle))
        var p := at + a*.206 + Vector3.UP*k.pick(.111,.132)
        k.ellipsoid("rust",p,Vector3(.012,.005,.013),Vector3.ZERO,5)
    _trace(at+Vector3.UP*.079,Vector3(.435,.159,.435),"enamel bowl","Sunday bowls",
        "A clean circle in the dust. Someone kept moving the bowl as the leak crept across the ceiling.\n\nThere are still three places laid in the other room.")
    _rug(Vector3(5.952,.008,7.644),1.544,.761)
    var night := Vector3(7.57,.624,7.12)
    k.box("flax",night,Vector3(.338,.006,.316))
    Life._mug(k,night+Vector3(.06,.006,.036),Vector3.FORWARD,"porcelain",1.0)
    var lamp := night+Vector3(-.041,.009,-.042)
    Life._turned(k,"brass",lamp,[Vector2(74,0),Vector2(71,17),Vector2(38,29),Vector2(21,67),Vector2(58,112),Vector2(39,148)],14)
    Life._turned(k,"glass",lamp,[Vector2(38,149),Vector2(53,204),Vector2(31,285),Vector2(23,359)],14)
    var table := Vector3(1.42,.77,5.965)
    k.box("flax",table,Vector3(.668,.009,1.155))
    for side in [-1,1]:
        k.box("wine",table+Vector3(.302*side,.005,0),Vector3(.014,.003,1.143))
    for p: Vector2 in [Vector2(-.156,-.313),Vector2(-.162,.309),Vector2(.158,-.005)]:
        var v := table+Vector3(p.x,.006,p.y)
        _dish(v,.924,"teal")
        Life._spoon(k,v+Vector3(-signf(p.x)*.058,0,.154),Vector3.RIGHT*signf(p.x))
        Life._mug(k,v+Vector3(-signf(p.x)*.021,0,-.157),Vector3.RIGHT*signf(p.x),"cream",.888)
    Life._milk_can(k,Vector3(3.327,.86,.276))
    # The pendant still hangs from the last joist above the bed.
    k.span("timber",Vector3(6.833,2.624,6.748),Vector3(8.012,2.582,6.753),.112,.128)
    k.span("oak",Vector3(6.761,2.66,6.787),Vector3(7.026,2.648,6.776),.037,.055)
    _shade(Vector3(7.19,2.566,6.748))

func _shade(at: Vector3) -> void:
    k.rod("iron",at,at-Vector3.UP*.365,.008)
    var p := at-Vector3.UP*.594
    Life._turned(k,"sand",p,[Vector2(218,0),Vector2(177,147),Vector2(122,203),Vector2(26,223)],24)
    Life._turned(k,"cream",p,[Vector2(26,222),Vector2(121,201),Vector2(176,146),Vector2(216,0)],24)
    for i in 38:
        var foot := p+Vector3(.216*cos(i*TAU/38),0,.216*sin(i*TAU/38))
        k.rod("flax",foot,foot-Vector3.UP*k.pick(.043,.073),.003,4)
    k.ellipsoid("frost",p+Vector3.UP*.036,Vector3(.043,.079,.043))

func _rug(at: Vector3,w: float,d: float) -> void:
    k.box("wine",at,Vector3(w,.006,d))
    for i in 19:
        k.wash(k.pick(.44,.88))
        var key := "sand" if i%4 else "navy"
        k.box(key,at+Vector3(0,.004,d*(i-9)/20.0),Vector3(w,.003,k.pick(.006,.029)))
    k.wash()
    for end in [-1,1]:
        for j in 34:
            var p := at+Vector3(w*.499*end,0,d*(j/34.0-.5))
            k.rod("flax",p,p+Vector3(end*k.pick(.045,.09),0,.009),.003,4)

func _dish(p: Vector3,factor: float,band: String) -> void:
    Life._turned(k,"enamel",p,[Vector2(0,0),Vector2(69,0),Vector2(86,12),Vector2(101,41),Vector2(113,73)],22,factor)
    Life._turned(k,band,p,[Vector2(113,73),Vector2(117,75),Vector2(116,79),Vector2(109,79),Vector2(108,75)],22,factor)
    Life._turned(k,"porcelain",p,[Vector2(108,75),Vector2(96,43),Vector2(81,17),Vector2(68,7),Vector2(0,7)],22,factor)

func _workbench() -> void:
    var p := Vector3(3.778,.824,.508)
    # A curved back rail and its end tenons sit between the padded jaws.
    for j in 11:
        var a := j*.062-.341
        var b := a+.062
        k.span("pine",p+Vector3(a,.047,-.61*a*a),p+Vector3(b,.047,-.61*b*b),.045,.083)
    for end in [-1,1]:
        k.box("oak",p+Vector3(.36*end,.042,-.071),Vector3(.047,.047,.026))
    var jaw := p+Vector3(.066,0,.002)
    k.box("iron",jaw+Vector3(0,.01,.137),Vector3(.036,.349,.027),Vector3(.086,0,0))
    for v in [-.113,.154]:
        k.box("rust",jaw+Vector3(0,v,.059),Vector3(.053,.039,.187),Vector3(.043,0,0))
    k.box("darkwood",jaw+Vector3(0,.111,0),Vector3(.066,.04,.05))
    k.cylinder("tin",jaw+Vector3(0,-.103,0),.009,.116)
    k.cylinder("iron",jaw+Vector3(0,-.065,0),.024,.019)
    k.cylinder("walnut",jaw+Vector3(0,-.18,0),.018,.076)
    k.rod("tin",jaw+Vector3(-.076,-.194,0),jaw+Vector3(.076,-.194,0),.005)
    _trace(p+Vector3(0,.077,.023),Vector3(.744,.176,.258),"clamped rail","The clamped chair",
        "A chair rail, still held fast. One end is worn smooth. The other has fresh-cut shoulders for a joint.\n\nThere is no matching frame on the bench.")
    for i in 31:
        var curl := p+Vector3(k.pick(-.46,.394),.006,k.pick(-.392,-.171))
        var last := curl
        for j in 6:
            var to := curl+Vector3(.011*cos(j*1.31),.009+.008*sin(j*1.31),j*.006)
            k.span("pine",last,to,.005,.002)
            last = to
    k.box("iron",p+Vector3(-.234,.012,-.22),Vector3(.169,.019,.026))
    k.cylinder("oak",p+Vector3(-.369,.021,-.22),.021,.137,Vector3(0,0,PI*.5))
    var night := Vector3(6.75,.622,6.86)
    _dish(night+Vector3(-.066,.004,.02),.75,"teal")
    Life._mug(k,night+Vector3(.084,.004,-.046),Vector3.RIGHT,"enamel",1.17)
    k.box("flax",night+Vector3(-.204,-.111,0),Vector3(.017,.254,.206),Vector3(.069,0,.044))
    for i in 2:
        k.box("wine",night+Vector3(-.211,-.18-.017*i,0),Vector3(.014,.009,.198))

func _rings() -> void:
    var at := Vector3(3.71,0,7.53)
    # The foot nearest the street rests on a broken corner of kiln tile.
    var wedge := at+Vector3(.181,.023,.651)
    k.box("spall",wedge,Vector3(.167,.04,.204),Vector3(0,.192,.014))
    k.box("ochre",wedge+Vector3.UP*.023,Vector3(.146,.011,.185),Vector3(0,.19,.021))
    k.box("spall",wedge+Vector3(.116,-.008,.07),Vector3(.069,.023,.077),Vector3(.1,.54,0))
    var y := .092+(1.49-.115)*.5+.023
    var shelf := at+Vector3(.003,y,0)
    k.box("darkwood",shelf,Vector3(.39,.005,1.344))
    for i in 5:
        var p := shelf+Vector3(.068+.037*sin(i*3.02),.004,i*.219-.446)
        for j in 27:
            var a := TAU*j/27
            var b := TAU*(j+1)/27
            var u := Vector3(cos(a),0,sin(a))
            var v := Vector3(cos(b),0,sin(b))
            k.wash(k.pick(.804,1.131))
            k.quad("chalk",p+u*.051,p+v*.051,p+v*.061,p+u*.061,Vector3.UP)
        k.wash()
        for j in 21:
            var q := p+Vector3(k.pick(-.093,.091),-.0009,k.pick(-.084,.091))
            if q.distance_to(p)>.062:
                k.box("spall",q,Vector3(k.pick(.002,.011),.0014,k.pick(.002,.006)),Vector3(0,j*.52,0))
    _trace(at+Vector3(.223,y+.095,0),Vector3(.04,.265,1.324),"cup marks","The brick dust",
        "Five pale rings on the dark shelf. Brick dust has settled everywhere except where the cups stood.\n\nThe cupboard rocks a little on a chip of kiln tile.")
    Life._mug(k,Vector3(6.476,.767,4.93),Vector3.RIGHT,"teal",.972)
