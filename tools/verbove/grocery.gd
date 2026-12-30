extends "res://tools/verbove/joinery.gd"
## Two independent shops. A newer tiled self-service grocery at the bus
## turn, and the low timber shop by the mill that still served over a counter.
var market:=true
var w:=7.9
var d:=5.15
var height:=3.54
var tone:="tile"
var paint:="teal"

func build() -> void:
    market=root.name=="Market"
    if not market:
        w=6.88
        d=4.45
        height=3.18
        tone="ochre"
        paint="crimson"
    interior(w*2.,d*2.,2.28,"concrete" if market else "wood")
    _shell()
    if market: _frontage()
    else: _cooperative()
    batch("FoodStore",449.)
    _shopfloor()
    batch("ShopFittings",116.)
    _produce()
    _counter()
    _decay()
    batch("LastDelivery",65.)

func _shell() -> void:
    block("grit",Vector3(0,-.394,0),Vector3(2*w+.23,.784,2*d+.23))
    for s: float in [-1.,1.]:
        # Plaster fragments on the display frontage leave real openings.
        var span:=w-1.13
        var x:=s*(w+1.13)*.5
        var sill:=.723 if market else .954
        var head:=height-.79
        block("facing" if market else "weather",Vector3(x,sill*.5,d),Vector3(span,sill,.31))
        block("lime",Vector3(x,(height+head)*.5,d),Vector3(span,height-head,.31))
        block("lime",Vector3(s*1.372,(head+sill)*.5,d),Vector3(.475,head-sill,.31))
        block("facing" if market else "weather",Vector3(s*(w-.478),(head+sill)*.5,d),Vector3(.965,head-sill,.31))
        var pane:=(w-2.96)*.5
        for j in 2:
            var cx:=s*(1.594+pane*.5+j*(pane+.371))
            window(Vector3(cx,(head+sill)*.5,d+.034),pane,head-sill,0.,paint,2 if (s<0 and j==0) or (s>0 and j==1 and not market) else 1)
        block("lime",Vector3(s*(1.596+pane+.183),(head+sill)*.5,d),Vector3(.37,head-sill,.309))
        box(tone,Vector3(x,sill*.5,d+.172),Vector3(span-.14,sill-.07,.054))
        box("grit",Vector3(x,.16,d+.202),Vector3(span,.306,.066))
        box(paint,Vector3(s*1.136,1.25,d+.071),Vector3(.119,2.517,.259))
        # A pair of doors left open into the store.
        box(paint,Vector3(s*1.18,1.217,d-.752),Vector3(.07,2.45,1.198))
        box("washed",Vector3(s*1.135,1.19,d-.762),Vector3(.03,1.95,.866))
        box("ink",Vector3(s*1.107,1.548,d-.762),Vector3(.029,1.079,.776))
        rod("brass",Vector3(s*1.085,.804,d-1.13),Vector3(s*1.085,1.206,d-1.13),.023,8)
        solid("Door",Vector3(s*1.179,1.217,d-.752),Vector3(.109,2.45,1.198))
        var back:="facing" if market else "weather"
        block(back,Vector3(s*w,height*.5,-1.667),Vector3(.361,height,2*d-3.334))
        var left:=d-3.334
        var z:=d-1.633
        block(back,Vector3(s*w,.537,z),Vector3(.361,1.074,3.336))
        block(back,Vector3(s*w,(height+2.55)*.5,z),Vector3(.361,height-2.55,3.336))
        block(back,Vector3(s*w,1.812,left+.29),Vector3(.361,1.48,.647))
        block(back,Vector3(s*w,1.812,d-.389),Vector3(.361,1.48,.88))
        window(Vector3(s*(w+.088),1.812,d-1.77),1.91,1.481,PI*.5*s,paint,2 if s<0 else 1)
        box(tone,Vector3(s*(w+.194),.36,.03),Vector3(.056,.712,2*d+.13))
        box("grit",Vector3(s*(w+.211),.124,.04),Vector3(.078,.244,2*d+.22))
        rod("oil",Vector3(s*(w+.252),-.23,-d+.53),Vector3(s*(w+.252),height+.19,-d+.53),.062)
    block("lime",Vector3(0,(height+2.51)*.5,d),Vector3(2.34,height-2.51,.324))
    box(paint,Vector3(0,2.517,d+.135),Vector3(2.381,.127,.098))
    block("brick",Vector3(0,height*.5,-d),Vector3(2*w+.28,height,.361))
    box("coat",Vector3(0,height*.5,-d+.195),Vector3(2*w-.25,height,.053))
    box("ceiling",Vector3(0,height-.04,0),Vector3(w*2,.097,d*2))
    block("ash",Vector3(0,-.087,d+1.066),Vector3(w*1.898,.174,2.077))
    for j in 9:
        var a:=-w*.94+2*w*.94*j/9.
        box("grit",Vector3(a,.001,d+1.088),Vector3(.016,.008,2.052))

func _frontage() -> void:
    box("oil",Vector3(0,height+.082,0),Vector3(2*w+.57,.21,d*2+.63))
    box("block",Vector3(0,height+.33,-d),Vector3(w*2+.63,.563,.5))
    for s: float in [-1.,1.]:
        box("ash",Vector3(s*(w+.06),height+.28,.127),Vector3(.46,.524,2*d+.72))
        box("oil",Vector3(s*(w+.06),height+.565,.127),Vector3(.505,.067,2*d+.72))
        box("tile",Vector3(s*(w-1.427),height+.712,d+.158),Vector3(3.12,1.434,.497))
        for i in 9:
            var x:=s*(w-.183-i*.325)
            if (i==5 and s>0.) or (i==2 and s<0.): continue
            box("jade" if i%2 else "ochre",Vector3(x,height+.754,d+.429),Vector3(.201,.201,.052),Vector3(0,0,PI*.25))
            for y: float in [-.323,.323]:
                box("washed",Vector3(x,height+.754+y,d+.43),Vector3(.124,.124,.054),Vector3(0,0,PI*.25))
    box("facing",Vector3(0,height+.716,d+.141),Vector3(10.18,1.41,.602))
    box("oil",Vector3(0,height+1.429,d+.16),Vector3(w*2+.484,.067,.69))
    box("jade",Vector3(0,height+.727,d+.465),Vector3(9.801,1.156,.128))
    text3("П Р О Д У К Т И",Vector3(0,height+.72,d+.542),.778,"f2dfaf",0.,118.)
    # Flat concrete brow and soffit vents on the approach.
    box("grit",Vector3(0,3.063,d+1.12),Vector3(14.61,.198,2.361))
    box("jade",Vector3(0,3.073,d+2.3),Vector3(14.781,.288,.15))
    box("washed",Vector3(0,3.235,d+2.32),Vector3(14.856,.052,.18))
    for x: float in [-6.216,-1.645,1.645,6.216]:
        block("tile",Vector3(x,1.526,d+1.937),Vector3(.237,3.066,.239))
        box("grit",Vector3(x,.192,d+1.937),Vector3(.338,.378,.34))
        box("lime",Vector3(x,2.805,d+1.937),Vector3(.319,.178,.321))
    for x: float in [-4.67,4.67]:
        box("teal",Vector3(x,3.38,d+.223),Vector3(3.775,.353,.124))
        text3("МОЛОКО" if x<0 else "ХЛІБ",Vector3(x,3.37,d+.298),.229,"f6f1d0")
    for x: float in [-4.828,2.81,5.873]:
        box("block",Vector3(x,height+.572,-2.588),Vector3(.836,.969,.747))
        box("oil",Vector3(x,height+1.107,-2.588),Vector3(.97,.112,.896))
        for j in 4:
            box("black",Vector3(x,height+.63+j*.102,-2.195),Vector3(.611,.032,.035))

func _cooperative() -> void:
    gable(Vector3(0,height+.067,0),w+.316,d+.279,2.56,"zinc","weather")
    box("brick",Vector3(4.741,4.813,-1.013),Vector3(.648,3.34,.653))
    box("grit",Vector3(4.741,6.465,-1.013),Vector3(.723,.18,.718))
    box("crimson",Vector3(0,4.058,d+.377),Vector3(6.31,.881,.18))
    for s: float in [-1.,1.]:
        box("ochre",Vector3(0,4.056+.363*s,d+.48),Vector3(6.108,.05,.039))
        box("oak",Vector3(s*2.145,1.539,d+2.084),Vector3(.152,3.132,.168))
        solid("Post",Vector3(s*2.145,1.539,d+2.084),Vector3(.166,3.132,.172))
        beam("washed",Vector3(s*2.145,2.202,d+2.064),Vector3(s*1.5,2.932,d+2.064),.145,.108)
        for j in 5:
            box("crimson",Vector3(s*(w-.125),.348+j*.51,d+.196),Vector3(.16,.35,.077))
    box("roof",Vector3(0,3.054,d+1.333),Vector3(5.412,.113,2.776),Vector3(.146,0,0))
    box("crimson",Vector3(0,2.821,d+2.69),Vector3(5.437,.215,.133))
    text3("СІЛЬМАГ",Vector3(0,4.073,d+.49),.523,"f8e3b7",0.,96.)
    text3("ВЕРБОВЕ",Vector3(0,2.825,d+2.761),.13,"f4d8a7")

func _shopfloor() -> void:
    is_inside=true
    if market:
        var x_count:=ceili(w*2/.399)
        var z_count:=ceili(d*2/.399)
        var dx:=w*2/x_count
        var dz:=d*2/z_count
        for i in x_count:
            for j in z_count:
                if rand(0,1)<.013: continue
                var border:=i==2 or i==x_count-3 or j==2 or j==z_count-3
                wash(.731,1.01)
                box("jade" if border or (i+j*2)%13==0 else "ash",Vector3((i+.5)*dx-w,.002,(j+.5)*dz-d),Vector3(dx-.006,.014,dz-.006))
        wash()
    else:
        for i in 61:
            wash(.692,.957)
            box("oak",Vector3((i-30)*.221,.002,0),Vector3(.218,.013,d*2-.1))
        wash()
    for s: float in [-1.,1.]:
        var z:=-d+.511
        var x:=s*(w-1.484)
        _rack(x,z,0.,1.462,5)
        _rack(s*(w-3.44),z,0.,1.969,5)
        _rack(s*(w-.612),-.535,-s*PI*.5,3.717,5)
        if market:
            _rack(s*2.816,.066,s*PI*.5,3.037,4)
            _rack(s*2.379,.066,-s*PI*.5,3.037,4)
        for j in 2:
            var p:=Vector3(s*(w*.52),height-.168,-2.26+4.56*j)
            if market and s<0. and j==0:
                _fallen_light(p)
                continue
            box("oil",p,Vector3(2.17,.143,.368))
            for i in range(-1,2):
                rod("enamel",p+Vector3(-.962,-.082,i*.105),p+Vector3(.962,-.082,i*.105),.032,7)
    if not market:
        block("teal",Vector3(-2.664,.506,-.519),Vector3(4.79,1.01,.688))
        box("walnut",Vector3(-2.664,1.037,-.519),Vector3(4.997,.109,.761))
        for i in 8:
            box("washed",Vector3(-4.666+i*.575,.511,-.166),Vector3(.051,.84,.036))
    store("pantry","Bread",-.825,-d+.684,.082)
    store("pantry","Preserves",.817,-d+.593,-.155)
    store("sideboard","Receiving",-w+.582,2.688,PI*.5)
    store("entry","Till",w-.74,2.819,-PI*.5)
    if market:
        store("work","Dispatch",4.911,4.321,PI)
        store("wash","FirstAid",-5.325,4.315,PI)
    is_inside=false

func _rack(x: float,z: float,yaw: float,span: float,count: int) -> void:
    var p:=Vector3(x,0,z)
    var rot:=Vector3(0,yaw,0)
    var f:=Basis.from_euler(rot)
    var h:=count*.375+.07
    solid("StockRack",p+Vector3.UP*h*.5,Vector3(span,h,.442),rot)
    box("teal" if market else "wood",p+f*Vector3(0,h*.5,-.194),Vector3(span,h,.051),rot)
    for signum: float in [-1.,1.]:
        box("oil",p+f*Vector3(.487*span*signum,h*.5,.185),Vector3(.053,h,.052),rot)
    for i in count:
        var pt:=p+Vector3.UP*(.169+i*.373)
        if (i==2 and x<0. and span>1.6) or (i==1 and x>2.44 and span>2.7):
            if z<-3. or x>0.:
                var a:=pt+f*Vector3(-span*.476,-.335,.064)
                var b:=pt+f*Vector3(span*.464,-.001,0)
                beam("oak",a,b,.044,.421)
                beam("rust",a+f*Vector3(0,0,.217),b+f*Vector3(0,0,.217),.063,.024)
            continue
        box("washed" if market else "oak",pt,Vector3(span,.045,.471),rot)
        box("teal" if market else "crimson",pt+f*Vector3(0,0,.23),Vector3(span,.067,.031),rot)
        for j in ceili(span/.31):
            if rand(.0,1.)<.31:
                box("enamel",pt+f*Vector3(-span*.42+j*.27,.003,.252),Vector3(.127,.041,.004),rot)
        if rand(.0,1.)<.681: continue
        # Remnants of stock. Most of the shelves have been stripped.
        var start:=rand(-.401,-.028)*span
        var amount:=mini(5,floori((span*.46-start)/.115))
        for j in rng.randi_range(1,amount):
            var where:=pt+f*Vector3(start+.114*j,.023,rand(-.112,.115))
            if i%2==1: _tin(where)
            else: _bottle(where)

func _tin(p: Vector3) -> void:
    cylinder("steel",p+Vector3.UP*.067,.048,.134,Vector3.ZERO,9)
    cylinder("rust" if rand(0,1)<.5 else "ochre",p+Vector3.UP*.063,.049,.101,Vector3.ZERO,9)
    cylinder("washed",p+Vector3.UP*.074,.05,.025,Vector3.ZERO,9)

func _bottle(p: Vector3) -> void:
    cylinder("bottle",p+Vector3.UP*.097,.039,.192,Vector3.ZERO,8)
    ellipsoid("bottle",p+Vector3.UP*.19,Vector3(.039,.039,.039),Vector3.ZERO,7)
    cylinder("bottle",p+Vector3.UP*.218,.019,.087,Vector3.ZERO,7)
    cylinder("rust",p+Vector3.UP*.267,.021,.014,Vector3.ZERO,7)
    cylinder("enamel",p+Vector3.UP*.114,.041,.078,Vector3.ZERO,8)

func _counter() -> void:
    var x:=2.917
    var z:=2.85
    block("teal",Vector3(x,.468,z),Vector3(2.237,.935,.761))
    box("walnut",Vector3(x,.965,z),Vector3(2.385,.065,.866))
    box("washed",Vector3(x,.512,z+.401),Vector3(1.999,.678,.031))
    var p:=Vector3(x-.361,.997,z)
    round_box("ink",p+Vector3.UP*.08,Vector3(.676,.151,.468),.026)
    round_box("enamel",p+Vector3.UP*.268,Vector3(.53,.344,.424),.033)
    box("oil",p+Vector3(0,.347,.205),Vector3(.354,.133,.037))
    for j in 5:
        for i in 3:
            box("black",p+Vector3(-.178+j*.087,.446,.054-i*.079),Vector3(.057,.026,.045))
        box("wax",p+Vector3(-.126+j*.061,.348,.229),Vector3(.029,.06,.007))
    var scale_p:=Vector3(x+.589,1.01,z-.031)
    box("enamel",scale_p+Vector3.UP*.061,Vector3(.394,.13,.34))
    cylinder("jade",scale_p+Vector3.UP*.289,.204,.115,Vector3(.5*PI,0,0),20)
    cylinder("enamel",scale_p+Vector3.UP*.289,.183,.126,Vector3(.5*PI,0,0),20)
    rod("red",scale_p+Vector3(0,.283,.071),scale_p+Vector3(.082,.398,.071),.008,5)
    box("steel",scale_p+Vector3.UP*.523,Vector3(.49,.041,.367))
    for i in 3: _tin(Vector3(x-.934+i*.12,1.,z-.14))

func _produce() -> void:
    for j in 6:
        var p:=Vector3(-w+2.33+(j%3)*.731,.01,d+.612+floori(j/3.)*.481)
        crate(p,rand(-.157,.14),j==4)
        if j==0: crate(p+Vector3.UP*.284,.031)
    solid("Deliveries",Vector3(-w+3,.198,d+.844),Vector3(2.148,.394,.937))
    var x:=-w+1.939 if market else w-2.052
    var z:=2.111 if market else -.546
    for i in 4:
        crate(Vector3(x,.284*(i%2)+.011,z+floori(i/2.)*.453),rand(-.087,.1),i==3)
    solid("Crates",Vector3(x,.299,z+.242),Vector3(.668,.568,.966))

func _decay() -> void:
    _lost_stock()
    for i in 43:
        var x:=rand(-w+.572,w-.572)
        var z:=rand(d-1.788,d+1.803)
        wash(.54,.95)
        box("enamel" if i%4 else "ochre",Vector3(x,rand(.012,.019),z),Vector3(rand(.021,.17),.005,rand(.047,.22)),Vector3(0,rand(0,TAU),0))
    wash()
    for i in 3:
        _tin(Vector3(rand(-w+1.731,-w+4.438),.017,rand(-3.2,-2.12)))
    creeper(Vector3(-w+.582,height+.15,d+.322),1.61,3.121)
    creeper(Vector3(w+.369,height+.06,1.066),3.43,3.27,PI*.5)
    creeper(Vector3(-w-.289,height+.06,-.884),2.83,3.332,-PI*.5)
    # Split boards, missing fascia tiles and a loose gutter at the weather side.
    for side: float in [-1.,1.]:
        var a:=Vector3(side*(w-.183),height+.058,d+.574)
        var b:=Vector3(side*(w-.213),1.119,d+.722)
        rod("rust",a,b,.064)
        rod("rust",b,b+Vector3(.143*side,-.531,.199),.059)
        for j in 4:
            wash(.541,.96)
            var q:=Vector3(side*rand(w-1.417,w-.58),rand(.02,.076),d+rand(.815,2.68))
            box("grit" if j%2 else tone,q,Vector3(.278,.073,.223),Vector3(.12,rand(-3.,3.),rand(-.27,.24)))
    if market:
        for j in 3:
            box("weather",Vector3(4.676,1.054+j*.32,d+.257),Vector3(2.57,.177,.06),Vector3(0,0,[-.14,.041,.247][j]))
        box("walnut",Vector3(4.51,1.387,d+.357),Vector3(2.271,.132,.058),Vector3(0,0,-.711))
        creeper(Vector3(-6.17,4.39,d+.574),1.78,3.514)
        creeper(Vector3(-6.232,3.236,d+2.46),1.07,2.975)
        creeper(Vector3(5.433,3.204,d+2.451),1.891,1.614)
        a_board()
    else:
        creeper(Vector3(-2.165,3.09,d+2.773),1.299,2.53)

func a_board() -> void:
    var p:=Vector3(-2.711,.681,d+1.448)
    box("walnut",p,Vector3(.812,1.218,.111),Vector3(-.08,0,0))
    box("ink",p+Vector3.BACK*.066,Vector3(.713,1.093,.031),Vector3(-.08,0,0))
    text3("ХЛІБ",p+Vector3(0,.284,.112),.162)
    text3("16 коп.",p+Vector3(0,-.036,.116),.127)
    text3("08 — 19",p+Vector3(0,-.339,.135),.08)
    solid("Board",p,Vector3(.812,1.34,.203))


func _fallen_light(at: Vector3) -> void:
    var a:=at+Vector3(-1.08,-.113,.038)
    var b:=at+Vector3(.761,-1.039,.418)
    var left:=a+Vector3(0,-.082,.0)
    var right:=b+Vector3(0,-.082,.0)
    beam("oil",a,b,.313,.071)
    rod("rust",at+Vector3(-.953,.082,.0),a,.027,6)
    var link:=at+Vector3(.718,-.488,.262)
    rod("black",at+Vector3(.985,.082,-.121),link,.013,6)
    rod("black",link,b,.014,6)
    for s: float in [-1.,1.]:
        rod("washed",left+Vector3(.0,.0,.093*s),right+Vector3(.0,.0,.093*s),.023,7)
    var base:=b+Vector3(.105,-.27,.04)
    rod("black",b,base,.009,6)
    rod("black",base,base+Vector3(-.042,-.135,-.017),.007,6)

func _lost_stock() -> void:
    # Ghost marks of the missing supports. Nothing crosses the route to
    # either cupboard. The surviving enamel sign hangs from two steel drops.
    var rear:=-d+.246
    for i in 4:
        var x:=-3.266+i*.446
        var top:=2.176 if i!=2 else 1.317
        box("rust",Vector3(x,top*.5,rear),Vector3(.062,top,.044))
        for j in range(1,9):
            if .237*j>top: continue
            box("oil",Vector3(x,j*.237,rear+.023),Vector3(.016,.068,.005))
    var strip_a:=Vector3(-3.263,1.959,rear+.126)
    var strip_b:=Vector3(-1.789,.345,rear+.356)
    beam("weather",strip_a,strip_b,.057,.268)
    beam("rust",strip_a+Vector3.BACK*.146,strip_b+Vector3.BACK*.146,.054,.036)
    var width:=2.375 if market else 1.816
    var header:=Vector3(-2.244 if market else 2.121,height-.759,rear+.664)
    var tilt:=-.093 if market else .047
    var f:=Basis(Vector3.BACK,tilt)
    for s: float in [-1.,1.]:
        var hook:=header+f*Vector3(s*(width*.5-.182),.183,0)
        rod("rust",hook,Vector3(hook.x,height-.065,hook.z),.011,6)
        box("washed",header+f*Vector3(0,s*.172,.031),Vector3(width-.035,.016,.01),f.get_euler())
    box("ink" if market else "crimson",header,Vector3(width,.371,.052),f.get_euler())
    var lettering:=text3("К О Н С Е Р В И" if market else "К Р У П И",header+Vector3.BACK*.039,.167,"cabd99",0.,26.)
    lettering.rotation.z=tilt
    var track:=Vector3(-w+.459,height-.252,rear+.187)
    for i in 15:
        var t:=(i+1.)/15.
        var end:=Vector3(lerpf(-w+.459,w-.461,t),height-.252-.631*pow(sin(2.*PI*t),2.)-.21*t,rear+.187+.151*sin(PI*t))
        rod("black",track,end,.017,6)
        track=end
    # Wood shavings and shards of fallen render below the exposed backing.
    for j in 46:
        var center:=Vector3(-2.627,.019,-d+1.042)
        var a:=rand(-PI,PI)
        var r:=rand(.019,1.046)
        var at:=center+Vector3(cos(a)*r,.019*(1.-r),sin(a)*r*.628)
        wash(.554,.892)
        box("brick" if j%4==0 else "ash",at,Vector3(rand(.036,.282),rand(.012,.047),rand(.042,.123)),Vector3(rand(-.25,.32),a,rand(-.16,.13)))
    wash()
    if market:
        # Timber from a stripped gondola. One stile still hangs on its brackets.
        var a:=Vector3(-2.132,1.091,-1.316)
        var b:=Vector3(-1.498,.072,.371)
        beam("oak",a,b,.166,.061)
        rod("rust",a+Vector3(.065,0,0),b+Vector3(.065,0,0),.014,6)
        box("washed",Vector3(-1.659,.046,-.91),Vector3(.106,.052,1.376),Vector3(.011,-.419,.036))
        box("steel",Vector3(-1.739,.074,-.949),Vector3(.044,.053,1.136),Vector3(.068,.11,-.041))
        creeper(Vector3(-w+.19,height-.86,d-1.712),2.153,2.081,PI*.5)
    else:
        creeper(Vector3(w-.17,height-.63,d-1.519),1.129,2.31,-PI*.5)
