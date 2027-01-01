extends "res://tools/verbove/traffic_mesh.gd"
## Front faces look along local +Z. The graphics are raised, opaque geometry.
## Original Studio meshes remain white and usable in the prop browser.

func gateway() -> void:
    for x in [-.9,.9]:
        pole(x,2.41,.048)
        for y in [.79,1.215]:sleeve(x,y,y+.18,.052,DARK)
        box(Vector3(x,2.131,0),Vector3(.124,.494,.152),BACK)
    for side in [0.,PI]:
        frame=Transform3D(Basis(Vector3.UP,side),Vector3.ZERO)
        rect(0,2.13,2.68,.756,.092,WHITE,.032,0.,.082)
        rect(0,2.13,2.64,.716,.094,INK,0.,0.,.062)
        rect(0,2.13,2.58,.656,.096,WHITE,0.,0.,.04)
        text("ВЕРБОВЕ",0,2.13,.102,2.25,.382,INK)
        if side!=0.:line(Vector2(-1.29,1.803),Vector2(1.29,2.457),.088,.11,RED)
        for x in [-1.213,1.213]:
            for y in [1.96,2.3]:disc(x,y,.012,.102,BACK,8)

func blades(lower:String,upper:String,skew:float) -> void:
    prop("street_name_sign",{"Trim":ENAMEL,"Porcelain":WHITE},false,skew)
    sleeve(0,-.25,.37,.046,DARK)
    solid(Vector3(0,1.30,0),Vector3(.102,2.60,.102))
    for i in 2:
        for side in [0.,PI]:
            frame=Transform3D(Basis(Vector3.UP,side+(PI*.5+skew)*i),Vector3.ZERO)
            var y:=2.25+i*.243
            text(lower if i==0 else upper,0,y,.071,1.285,.109,WHITE)
            for x in [-.686,.686]:disc(x,y,.009,.069,ZINC,8)

func _priority(y:float) -> void:
    rect(0,y,.608,.608,.076,WHITE,.032,PI*.25,.027)
    rect(0,y,.586,.586,.078,INK,0.,PI*.25,.018)
    rect(0,y,.568,.568,.08,WHITE,0.,PI*.25,.014)
    rect(0,y,.406,.406,.082,YELLOW,0.,PI*.25,.009)

func end_priority(y:float,advance:=false) -> void:
    sleeve(0,2.31,y+.07,.037,POST)
    _priority(y)
    for i in range(-2,3):
        var centre:=Vector2(-.022*i,y+.022*i)
        line(centre-Vector2(.204,.204),centre+Vector2(.204,.204),.017,.086,INK)
    if advance:
        rect(0,y-.607,.596,.27,.078,WHITE,.024,0.,.02)
        rect(0,y-.607,.572,.247,.081,INK,0.,0.,.016)
        rect(0,y-.607,.544,.218,.083,WHITE,0.,0.,.012)
        text("30 м",0,y-.607,.087,.45,.149,INK)

func fork_plate(side:float) -> void:
    # Diagram of the priority route bending past the quarry turn.
    sleeve(0,2.31,3.21,.037,POST)
    _priority(3.163)
    var y:=2.38
    rect(0,y,.62,.62,.078,WHITE,.028,0.,.031)
    rect(0,y,.599,.599,.081,INK,0.,0.,.025)
    rect(0,y,.577,.577,.083,WHITE,0.,0.,.019)
    line(Vector2(0,y),Vector2(-.104*side,y+.254),.041,.085,INK)
    line(Vector2(0,y-.24),Vector2(0,y-.072),.097,.086,INK)
    line(Vector2(0,y-.095),Vector2(.093*side,y+.038),.095,.087,INK)
    line(Vector2(.066*side,y+.013),Vector2(.244*side,y+.077),.096,.088,INK)

func _livestock(y:float) -> void:
    _triangle_face(y)
    var silhouette:=PackedVector2Array()
    for v in [Vector2(-.159,-.025),Vector2(-.105,.026),Vector2(-.061,.065),
            Vector2(.084,.057),Vector2(.123,.035),Vector2(.153,-.047),Vector2(.121,-.031),
            Vector2(.101,-.097),Vector2(.132,-.152),Vector2(.098,-.152),Vector2(.056,-.091),
            Vector2(.054,-.065),Vector2(-.046,-.079),Vector2(-.083,-.15),Vector2(-.111,-.15),
            Vector2(-.096,-.041),Vector2(-.155,-.075),Vector2(-.176,-.061)]:
        silhouette.append(v+Vector2(0,y))
    polygon(silhouette,.086,INK)
    line(Vector2(-.128,y-.01),Vector2(-.153,y+.035),.017,.089,INK)
    line(Vector2(.084,y-.075),Vector2(.047,y-.143),.019,.088,INK)

func _triangle_face(y:float,inverted:=false) -> void:
    var phase:float=-PI*.5 if inverted else PI*.5
    disc(0,y,.524,.076,WHITE,3,phase,.032)
    disc(0,y,.496,.078,RED,3,phase)
    disc(0,y,.365,.08,WHITE,3,phase)

func _panel(y:float,h:=.704,w:=.704) -> void:
    rect(0,y,w,h,.076,WHITE,.032,0.,.037)
    rect(0,y,w-.026,h-.026,.078,BLUE,0.,0.,.026)

func _arrow(x:float,y:float,dy:float,w:float,c:Color) -> void:
    var tip:=y+dy*.5
    var neck:=tip-signf(dy)*w*1.48
    line(Vector2(x,y-dy*.5),Vector2(x,neck),w,.088,c)
    polygon(PackedVector2Array([Vector2(x,tip),Vector2(x-w*1.28,neck),Vector2(x+w*1.28,neck)]),.089,c)

func _bridge(y:float,first:bool) -> void:
    if first:
        _panel(y)
        _arrow(-.142,y+.036,-.411,.062,RED)
        _arrow(.128,y,.536,.091,WHITE)
    else:
        disc(0,y,.362,.076,WHITE,40,0.,.032)
        disc(0,y,.348,.078,RED,40)
        disc(0,y,.284,.08,WHITE,40)
        _arrow(-.105,y,-.424,.066,INK)
        _arrow(.109,y-.034,.342,.056,RED)

func _walking(y:float,d:float) -> void:
    _panel(y)
    disc(0,y-.093,.386,.081,WHITE,3,PI*.5)
    for i in 5:
        rect((i-2)*.104,y-.229,.07,.022,.085,INK)
    # The figure on each face steps into the roadway.
    disc(-.036*d,y+.103,.037,.086,INK,12)
    line(Vector2(-.027*d,y+.056),Vector2(.018*d,y-.064),.047,.086,INK)
    line(Vector2(.014*d,y-.05),Vector2(-.101*d,y-.206),.032,.087,INK)
    line(Vector2(.014*d,y-.058),Vector2(.109*d,y-.201),.034,.087,INK)
    line(Vector2(-.019*d,y+.03),Vector2(-.116*d,y-.045),.027,.088,INK)
    line(Vector2(-.012*d,y+.04),Vector2(.087*d,y-.014),.027,.088,INK)
    line(Vector2(.086*d,y-.012),Vector2(.103*d,y-.077),.023,.089,INK)

func _bus(y:float) -> void:
    _panel(y,.90,.6)
    rect(0,y+.081,.494,.494,.081,WHITE,0.,0.,.019)
    rect(0,y+.075,.402,.165,.084,INK,0.,0.,.021)
    for i in 5:rect(.149-.074*i,y+.104,.06,.069,.086,WHITE)
    for x in [-.124,.124]:
        disc(x,y-.013,.035,.086,INK,12)
        disc(x,y-.013,.012,.088,WHITE,10)
    text("ВЕРБОВЕ",0,y-.303,.086,.484,.089,WHITE)

func _service(y:float) -> void:
    _panel(y,.9,.60)
    rect(0,y+.081,.494,.494,.081,WHITE,0.,0.,.019)
    line(Vector2(-.115,y-.055),Vector2(.106,y+.173),.061,.084,INK)
    disc(-.115,y-.055,.051,.085,INK,16)
    disc(-.115,y-.055,.023,.087,WHITE,10)
    disc(.087,y+.168,.095,.085,INK,16)
    rect(.141,y+.222,.134,.076,.087,WHITE,0.,.79)
    text("РЕМОНТ",0,y-.302,.086,.462,.084,WHITE)

func _signal(y:float,main:bool) -> void:
    prop("traffic_light",{"Trim":ZINC,"Porcelain":DARK})
    sleeve(0,-.24,.095,.129,BACK)
    sleeve(0,.1,.68,.078,INK)
    sleeve(0,3.43,y+.12,.038,ZINC)
    if main:_priority(y)
    else:_triangle_face(y+.089,true)

func _guide(y:float,word:String,direction:float) -> void:
    var w:=1.72
    rect(0,y,w,.484,.076,WHITE,.032,0.,.043)
    rect(0,y,w-.026,.458,.078,INK,0.,0.,.03)
    rect(0,y,w-.061,.423,.08,WHITE,0.,0.,.017)
    text(word,-.185*direction,y,.086,1.08,.192,INK)
    var x:=direction*.57
    line(Vector2(x-.162*direction,y),Vector2(x+.146*direction,y),.05,.087,INK)
    for s in [-1.,1.]:
        line(Vector2(x+.16*direction,y),Vector2(x+.046*direction,y+s*.112),.049,.089,INK)

func _chevron(direction:float) -> void:
    for x in [-.81,.81]:pole(x,1.49)
    rect(0,1.326,2.21,.553,.075,WHITE,.03,0.,.018)
    rect(0,1.326,2.188,.533,.078,RED)
    for i in 5:
        var x:float=.427*(i-2)
        var pts:=PackedVector2Array()
        for v in [Vector2(-.18,.266),Vector2(.046,.266),Vector2(.20,0),Vector2(.046,-.266),Vector2(-.18,-.266),Vector2(-.026,0)]:
            pts.append(Vector2(x+v.x*direction,1.326+v.y))
        polygon(pts,.081,WHITE)

func sign(kind:String,caption:="",direction:=1.) -> void:
    match kind:
        "stop":
            frame.origin.y=.137
            prop("stop_sign",{"Trim":POST,"Porcelain":WHITE})
            text("STOP",0,2.259,.068,.59,.19,WHITE)
            frame.origin.y=0.
            sleeve(0,-.32,.53,.04,DARK)
        "signal_main","signal_side":
            _signal(3.978,kind=="signal_main")
        "chevron":
            _chevron(direction)
        _:
            pole(0,2.54)
            match kind:
                "priority":_priority(2.47)
                "priority_turn":fork_plate(direction)
                "priority_end":end_priority(2.84,true)
                "yield":_triangle_face(2.547,true)
                "speed":
                    disc(0,2.405,.373,.076,WHITE,40,0.,.032)
                    disc(0,2.405,.36,.078,RED,40)
                    disc(0,2.405,.292,.081,WHITE,40)
                    text(caption,0,2.405,.088,.469,.302,INK)
                "livestock":_livestock(2.323)
                "uneven":
                    _triangle_face(2.323)
                    var pts:=PackedVector2Array()
                    for i in 21:
                        var h:=sin(i*PI*.1)
                        pts.append(Vector2((i-10)*.021,2.187+.126*h*h+(.008 if i==10 else 0.)))
                    polygon(pts,.087,INK)
                "bridge_first","bridge_wait":_bridge(2.316,kind=="bridge_first")
                "crossing":
                    _walking(2.41,1.)
                    frame.basis=Basis(Vector3.UP,PI)
                    _walking(2.41,-1.)
                "bus":_bus(2.48)
                "repair":_service(2.48)
                "direction":_guide(2.314,caption,direction)
                "dead_end":
                    _panel(2.41)
                    rect(0,2.41,.44,.487,.082,WHITE)
                    rect(-.157,2.325,.199,.368,.084,BLUE)
                    rect(.157,2.325,.199,.368,.085,BLUE)
                    rect(0,2.574,.401,.122,.087,RED)
                "signal_ahead":
                    _triangle_face(2.323)
                    rect(0,2.369,.102,.338,.084,INK,0.,0.,.034)
                    for i in 3:disc(0,2.478-.109*i,.041,.089,[RED,YELLOW,Color("28734a")][i],16)
                "works":
                    _triangle_face(2.323)
                    disc(-.018,2.483,.042,.083,INK,12)
                    line(Vector2(-.025,2.428),Vector2(-.114,2.317),.054,.084,INK)
                    line(Vector2(-.114,2.328),Vector2(-.169,2.188),.04,.086,INK)
                    line(Vector2(-.117,2.331),Vector2(.013,2.19),.042,.087,INK)
                    line(Vector2(-.034,2.413),Vector2(.076,2.335),.024,.086,INK)
                    line(Vector2(-.158,2.416),Vector2(.156,2.249),.015,.088,INK)
                    polygon(PackedVector2Array([Vector2(.076,2.179),Vector2(.159,2.276),Vector2(.231,2.179)]),.089,INK)
                _:assert(false,"Unknown traffic sign "+kind)
