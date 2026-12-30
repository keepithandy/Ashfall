extends "res://tools/verbove/joinery.gd"
## Local +Z is the door. All field structures use metre dimensions with the
## floor at zero, so the render, collision, audio and map agree at each door.
const Sites=preload("res://scripts/terrain/verbove_farmsteads.gd")
const SIDES:=[-1.,1.]
# Wall plate, roof rise, depth of eaves, door height.
const FORM:={
    "timber":Vector4(3.86,2.73,.681,3.34),"byre":Vector4(3.17,1.66,.55,2.79),
    "thatch":Vector4(3.276,3.254,.866,2.635),"hay":Vector4(4.33,2.48,.858,3.83),
    "gable":Vector4(2.51,1.213,.469,2.16),"crib":Vector4(2.69,1.041,.583,2.29),
    "lean":Vector4(2.16,.679,.389,2.25),"stone":Vector4(2.58,.87,.429,2.14)}
var site:Dictionary
var kind:String
var big:bool
var masonry:bool
var w:float
var d:float
var gate:float
var plate:float
var rise:float
var eave:float
var lintel:float
var post:float
var plank:String
var paint:String
var mono:bool
var dip:float
var phase:float

func configure(spec:Dictionary) -> void:
    site=spec
    kind=site.kind
    phase=float(spec.get("phase",spec.get("field",0)))
    big=Sites.barn(site)
    masonry=kind in ["byre","stone"]
    mono=kind=="lean" or site.id=="Milk"
    w=spec.span.x*.5
    d=spec.span.y*.5
    gate=spec.opening*.5
    var shape:Vector4=FORM[kind]
    plate=shape.x
    rise=shape.y
    eave=shape.z
    lintel=shape.w
    post=.185 if big else .132
    dip=rand(.091,.263) if big else rand(.052,.162)
    plank="wood" if site.id in ["HighRidge","Hops","Rye","Barley","Birch"] else "oak"
    paint={"Barley":"trim","LongStubble":"wood","Bee":"teal","Milk":"blue",
        "Pear":"trim","SledWay":"teal","Birch":"wood"}.get(site.id,"oak")
    var sound:="concrete" if masonry else ("soil" if kind in ["timber","thatch"] else "wood")
    interior(w*2.,d*2.,gate*2.,sound)

func deck(x:float,z:float) -> float:
    # A racked ridge and a slope that still drains to the overhang.
    var t:=x/w
    var fall:float=(z+d)*.5/d if mono else (1.-absf(z)/d)
    if kind=="thatch":fall=minf(fall,(w-absf(x))/(d*.852))
    var sag:=dip*maxf(.0,1.-t*t)*(.68+.245*cos(4.*t+phase)+.168*z/d)
    if kind=="byre":sag+=.331*smoothstep(.377,1.,t)*smoothstep(-d,d,z)
    return plate+fall*rise-sag

func footings() -> void:
    var sound:String=root.get_meta("floor_sound")
    var base:=-.258
    for x in [-w,0.,w]:
        for z in [-d,0.,d]:base=minf(base,grade(x,z)-.127)
    # Raised rubble plinth. Its top stays below the worn floor boards.
    wash(.68,.82)
    var lip:=.282 if masonry else .062
    var size:=Vector3(2*w+lip,-base-.051,2*d+lip) if big else Vector3(2*w-.134,-base-.051,2*d-.13)
    block("brick" if masonry else "grit",Vector3(0.,(base-.051)*.5,0.),size)
    if sound=="wood":
        var count:=ceili(w*2./.235)
        var span:=w*2./count
        for i in count:
            wash(.47,.746)
            box(plank,Vector3(-w+(i+.5)*span,rand(-.045,-.042),0.),Vector3(span-.005,.083,2*d-.041))
    else:
        # The timber threshing floors are tamped earth. Cattle buildings
        # use worn concrete with a darker lip along the footings.
        wash(.716,.856)
        box("grit" if masonry else "earth",Vector3(0.,-.063,0.),Vector3(2*w-.025,.125,2*d-.023))
    solid("Floor",Vector3(0.,-.048,0.),Vector3(2*w,.096,2*d))
    wash(.653,.748)
    _threshold(sound)
    wash()

# Only a placed building knows the ground slope at its entrance.
func _threshold(sound:String) -> void:
    var length:=1.65 if big else 1.154
    var low:=minf(grade(0.,d+length),minf(grade(-gate,d+length),grade(gate,d+length)))
    var drop:=maxf(.079,-low+.044)
    var slope:=atan2(drop,length)
    var angle:=Vector3(slope,0.,0.)
    var along:=Vector2(length,drop).length()
    var center:=Vector3(0.,-.5*drop-.004,d+length*.5-.044)
    var normal:=Vector3.UP.rotated(Vector3.RIGHT,slope)
    var width:=2.*gate+.23
    box("grit" if masonry else "earth",center-normal*.109,Vector3(width,.218,along),angle)
    solid("WornThreshold",center-normal*.088,Vector3(width,.176,along),angle)
    if sound=="wood":
        for i in 5:
            wash(.53,.799)
            var at:=center+Vector3.BACK.rotated(Vector3.RIGHT,slope)*(i-2)*along*.2
            box("wood",at-normal*.016,Vector3(width+rand(-.113,.03),.043,along*.191),angle)

func _at(turn:float,u:float,y:float,v:float=0.) -> Vector3:
    var radius:=w if absf(sin(turn))>.5 else d
    return Vector3(u,y,radius+v).rotated(Vector3.UP,turn)

func _board(key:String,turn:float,u:float,y:float,v:float,length:float,height:float,thick:float,lean:=.0) -> void:
    box(key,_at(turn,u,y,v),Vector3(length,height,thick),Vector3(0,turn,lean))

func _wall_top(turn:float,u:float) -> float:
    var p:=_at(turn,u,0.)
    return deck(p.x,p.z)-.085

func _post(turn:float,u:float) -> void:
    var h:=_wall_top(turn,u)
    if kind=="hay" and turn<0. and is_zero_approx(u):h=plate+.12
    wash(.72,.986)
    _board("walnut",turn,u,h*.5,-post*.32,post,h,post)
    wash(.552,.82)
    _board("oil",turn,u,.15,-post*.32,post+.018,.262,post+.018)

func _panel(turn:float,lo:float,hi:float,side:bool) -> void:
    var span:=hi-lo
    var count:=ceili(span/(.245 if big else .203))
    var gap:=.054 if kind=="crib" else (.029 if kind=="hay" else .011)
    var u:=(lo+hi)*.5
    var upper:=_wall_top(turn,u)
    var vent:=side and not mono and kind!="thatch"
    var loading_hatch:=kind=="hay" and side and turn<0.
    var min_h:=plate-.267
    if mono and is_zero_approx(turn):min_h+=rise-.057
    # Rails pass behind the outer boards. Even the bays lost to wind still
    # have a low rail, so a visible opening is never a solid invisible wall.
    for level:float in [.235,min_h*.54,min_h-.127]:
        wash(.732,.954)
        _board("walnut",turn,u,level,-.044,span,.106 if big else .087,.105)
    var bays:=maxi(1,roundi(span/(2.78 if big else 2.34)))
    for i in range(bays+1):
        var at:=lerpf(lo,hi,float(i)/bays)
        _post(turn,at)
        if i==bays:continue
        if i%2==0 or kind in ["hay","crib"]:
            var x1:=at+post*.61
            var x2:=at+span/bays-post*.61
            var y:=min_h-.132
            var y1:=y if i%3==0 else .282
            var y2:=.282 if i%3==0 else y
            wash(.681,.96)
            beam("wood",_at(turn,x1,y1,-.162),_at(turn,x2,y2,-.162),.098,.069)
    var rot:=rand(.189,.828)
    var slats:=span/count
    var miss:=.041 if kind=="thatch" else (.156 if kind=="hay" else .089)
    for i in count:
        var t:=(i+.5)/count
        var x:=lo+t*span
        var top:=_wall_top(turn,x)+rand(-.123,.032)
        var low:=rand(.035,.108)
        var decay:float=1.-smoothstep(0.,.29,absf(t-rot))
        var vent_here:=vent and absf(x)<(.684 if loading_hatch else .58) and top>plate+.716
        if vent_here:top=plate+.12 if loading_hatch else plate+.242
        if kind=="hay" and turn==0. and lo>0. and t>.434:continue
        if i>0 and i<count-1:
            if rng.randf()<miss +.09*decay:continue
            if rng.randf()<.063+.386*decay:
                if rng.randf()<.715:low+=rand(.24,.86)*min_h
                else:top-=rand(.13,.647)*min_h
            elif rng.randf()<.231:low+=rand(.052,.476)
        if top-low<.13:continue
        wash(.62,1.064)
        var key:String=plank if i%9!=2 else ("wood" if plank=="oak" else "oak")
        var shift:=rand(-.004,.009)
        _board(key,turn,x,(top+low)*.5,.069+shift,slats-gap,top-low,.053,rand(-.005,.005))
        if low>.21:
            # Split tongues hang irregularly from water-rotted ends.
            for j in rng.randi_range(1,3):
                var front:=rand(-.36,.36)*slats
                var lost:=minf(low-.025,rand(.083,.361))
                tri(key,_at(turn,x+front-.021,low+.014,.097+shift),_at(turn,x+front+.025,low+.014,.097+shift),
                    _at(turn,x+front+rand(-.048,.048),low-lost,.09+shift),Vector3.BACK.rotated(Vector3.UP,turn))
    if vent and not loading_hatch and upper>plate+.716:
        for x:float in [-.589,.589]:
            _board("walnut",turn,x,(plate+upper)*.5,.113,.083,upper-plate,.093)
        _board("wood",turn,0.,plate+.212,.133,1.38,.093,.182)
        _board("wood",turn,.142,plate+.481,.147,1.52,.131,.042,.192)
    wash()

func _masonry(turn:float,lo:float,hi:float,flank:bool) -> void:
    var span:=hi-lo
    var bays:=maxi(1,roundi(span/(3.67 if big else 3.23)))
    var width:=span/bays
    var sill:=1.071 if big else .984
    var head:=sill+(.955 if big else .812)
    var ww:=minf(width*.525,1.42 if big else .873)
    var course:=minf(plate-.295,minf(_wall_top(turn,lo),_wall_top(turn,hi))-.079)
    var torn:bool=site.id in ["SledWay","LowerChalk"]
    for i in bays:
        var x:=lo+width*i
        var center:=x+width*.5
        var side:=(width-ww)*.5
        var ruined:bool=torn and ((is_zero_approx(turn) and i==bays-1 and lo>0.) or (turn==PI and i==0))
        var has_window:=width>2.49 and (big or flank or turn==PI)
        wash(.633,.837)
        _board("brick",turn,center,.183,0.,width,.365,.335)
        if ruined:
            # There is no flat broken-wall cut. The stepped edge follows
            # the courses and loose headers stick out of individual joints.
            var columns:=ceili(width/.239)
            for j in columns:
                var slice:=width/columns
                var u:=x+slice*(j+.5)
                var t:=float(j)/(columns-1)
                var gap:=sin(t*PI)*.784+rand(-.128,.195)
                var h:=clampf(roundf((course-gap*(course-.263))/.085)*.085,.469,course)
                var exposed:=minf(h-.365,floorf(rand(2.,6.))*.086)
                _board("lime",turn,u,(.362+h-exposed)*.5,0.,slice,h-exposed-.362 if h-exposed>.367 else .013,.285)
                wash(.58,1.)
                _board("brick",turn,u,h-.5*exposed,rand(-.021,.021),slice-.009,exposed,.278)
                if j%2:
                    _board("brick",turn,u+.027,h+.036,.012,slice-.027,.077,.174,sin(j*2.763)*.239)
            wash(.624,.898)
            var remnant:=width*.816
            _board("wood",turn,x+remnant*.5,course+.131,0.,remnant,.152,.212,-.208)
            wash()
            continue
        if not has_window:
            _board("lime",turn,center,(course+.356)*.5,0.,width,course-.356,.291)
        else:
            for s:float in SIDES:
                var u:=center+s*(width-side)*.5
                _board("lime",turn,u,(course+.356)*.5,0.,side,course-.356,.292)
            _board("lime",turn,center,(sill+.356)*.5,0.,ww,sill-.356,.291)
            _board("lime",turn,center,(head+course)*.5,0.,ww,course-head,.291)
            _board("brick",turn,center,sill-.063,.046,ww+.24,.138,.35)
            _board("grit",turn,center,head+.072,0.,ww+.397,.164,.311)
            for s:float in SIDES:
                _board("oil",turn,center+ww*.48*s,(head+sill)*.5,.055,.059,head-sill,.084)
                _board("oil",turn,center,(sill+head+s*(head-sill-.044))*.5,.055,ww,.054,.084)
            if rng.randf()<.78:
                _board("rust",turn,center+rand(-.29,.29)*ww,(head+sill)*.5,.075,.034,head-sill,.038,rand(-.081,.134))
            if rng.randf()<.46:
                _board("wood",turn,center,sill+rand(.28,.65),.173,ww+.41,.134,.037,rand(-.22,.178))
        var top:=_wall_top(turn,center)
        if top>course+.091:
            var count:=ceili(width/.202)
            for j in count:
                var u:=x+(j+.5)*width/count
                var height:=_wall_top(turn,u)-course
                if height<.044 or rand(0,1)<.126:continue
                wash(.685,.953)
                _board("wood",turn,u,course+height*.5,-.014,width/count-.012,height,.053)
        wash(.653,.957)
        _board("brick",turn,x+.164,course*.5,0.,.32,course,.357)
        wash()

func walls() -> void:
    for turn:float in [0.,PI,PI*.5,-PI*.5]:
        var flank:=absf(sin(turn))>.5
        var half:=d if flank else w
        var sections:=[Vector2(-half,-gate),Vector2(gate,half)] if turn==0. else [Vector2(-half,half)]
        for range_x:Vector2 in sections:
            if masonry:_masonry(turn,range_x.x,range_x.y,flank)
            else:_panel(turn,range_x.x,range_x.y,flank)
        if not flank:
            for i in 6:
                var a:=_at(turn,w*(i/3.-1.),0.,-.096)
                var b:=_at(turn,w*((i+1)/3.-1.),0.,-.096)
                a.y=deck(a.x,a.z)-.165
                b.y=deck(b.x,b.z)-.165
                beam("walnut",a,b,post,post)
    var top:=deck(0.,d)-.097
    if top>lintel+.166:
        _board(plank,0.,0.,(lintel+top)*.5,.019,gate*2.,top-lintel,.073)
    for s:float in SIDES:
        wash(.64,.991)
        _board("walnut",0.,s*(gate+.062),lintel*.5,.095,post+.073,lintel,post+.114)
        for y:float in [.284,lintel-.29]:
            _board("oil",0.,s*(gate+.062),y,.101,post+.097,.131,post+.139)
    wash()
    var depth:=.293 if big else .197
    _board("wood",0.,0.,lintel+.051,.097,gate*2.+.773,.223,depth)

func doors() -> void:
    # The sliding door on the south hay floor has jammed against one bay.
    # Other entrances retain one leaf or a pair turned out on the pintles.
    if kind=="hay":
        _board("rust",0.,0.,lintel+.102,.334,w*1.85,.089,.095)
        _door_leaf(-1.,.016,gate*1.571,lintel-.121,true)
        for u in [-gate*1.18,-gate*2.32]:
            _board("oil",0.,u,lintel-.098,.41,.084,.423,.062)
        return
    if kind=="crib":return
    var two:bool=kind in ["timber","thatch"] or site.id=="Rye"
    var side:=1. if site.id in ["Wagon","SledWay","Milk","Bee"] else -1.
    var length:=gate*.986 if two else minf(gate*1.72,1.469)
    _door_leaf(side,rand(.372,.87),length,lintel-.089,false)
    if two:_door_leaf(-side,rand(1.028,1.532),length,lintel-.101,false)

func _door_leaf(s:float,angle:float,length:float,h:float,sliding:bool) -> void:
    var a:=-s*angle
    var rot:=Vector3(0.,a,0.)
    var basis:=Basis(Vector3.UP,a)
    var axis:=Vector3(s*gate,.039,d+(.349 if sliding else .26))
    var boards:=ceili(length/.179)
    var size:=length/boards
    for i in boards:
        if i>1 and i<boards-1 and rng.randf()<.064:continue
        var x:=(i+.5)*size
        var top:=h-.068*x/length+rand(-.044,.053)
        var bottom:=rand(.021,.117)
        if i==boards-1 or rng.randf()<.126:bottom+=rand(.086,h*.293)
        wash(.69,1.05)
        box(paint,axis+basis*Vector3(s*x,(top+bottom)*.5,0.),Vector3(size-.008,top-bottom,.061),rot)
    wash()
    for f:float in [.127,.835]:
        var at:=Vector3(s*length*.5,h*f,.056)
        box("walnut",axis+basis*at,Vector3(length+.01,.131,.054),rot)
        if not sliding:
            box("oil",axis+basis*Vector3(s*length*.179,h*f,.093),Vector3(length*.478,.058,.021),rot)
            rod("rust",axis+Vector3(0,h*f-.068,0),axis+Vector3(0,h*f+.077,0),.035,6)
    beam("wood",axis+basis*Vector3(s*.061,h*.127+.056,.053),
        axis+basis*Vector3(s*(length-.062),h*.835-.058,.053),.114,.051)
    if big:return # The barns have their own lock plates and pulls.
    var grip:=axis+basis*Vector3(s*(length-.137),minf(h*.53,1.011),.046)
    rod("oil",grip,grip+Vector3.UP*.22,.018,6)
    for q in [grip,grip+Vector3.UP*.22]:rod("rust",q,q-basis.z*.054,.022,6)
