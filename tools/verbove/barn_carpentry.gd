extends "res://tools/verbove/barn_model.gd"
## Permanent changes to the shell are added before collision is made.
## Give these details an independent stream so a new piece of metalwork
## cannot move a doorway, an old fence or the props already on the floor.

func sheet_roof() -> void:
    super()
    var old:=rng.state
    rng.seed=hash("eaves/"+kind)
    match kind:
        "byre":
            _extractor(-w*.371,1.238,false)
            _extractor(w*.316,.914,true)
            _window_surrounds()
        "timber":
            _gable_vent(-1.,false)
            _gable_vent(1.,true)
            _cladding_repair(-PI*.5,-d*.45,1.201)
            _cladding_repair(PI,w*.487,.91)
        "hay":
            _hay_hatch(-1.)
            _gable_vent(1.,false)
            _loading_rail()
    wash()
    rng.state=old

func _cladding_repair(turn:float,u:float,height:float) -> void:
    # Pieced-in weatherboards protect the rotted feet of the vertical pales.
    # Each end overlaps the lower board like a short run of clapboard.
    var count:=floori(height/.159)
    for i in count:
        var span:=rand(1.38,2.046)
        var x:=u+rand(-.13,.123)+.135*sin(i*1.47)
        wash(.57,.821)
        var centre:=_at(turn,x,.164+i*.151,.13+.002*i)
        var rotation:=Vector3(-.136,turn,rand(-.031,.023))
        box("wood" if i%4 else "oak",centre,Vector3(span,.168,.049),rotation)
        for s:float in SIDES:
            var nail:=centre+Basis.from_euler(rotation)*Vector3(s*(span*.5-.081),-.033,.021)
            rod("oil",nail,nail+Vector3.BACK.rotated(Vector3.UP,turn)*.018,.013,5)
    _board("walnut",turn,u-.658,height*.439,.163,.085,height,.036,-.071)

func _gable_vent(side:float,shut:bool) -> void:
    var turn:=side*PI*.5
    var start:=plate+.252
    var top:=deck(w*side,.59)-.107
    var height:=top-start
    var n:=floori(height/.181)
    for j in n:
        if not shut and (j==1 or j==4 or j>n-3):continue
        wash(.534,.763)
        var at:=_at(turn,.0,start+(j+.5)*height/n,-.039)
        box("wood",at,Vector3(1.188,.046,.197),Vector3(.833,turn,.04 if j==5 else 0.))
    _board("walnut",turn,.0,top,.117,1.35,.107,.135)
    # A single shutter leaf hangs from one side of the opening.
    if not shut:
        var tilt:=-.118
        var wide:=.677
        var ht:=height*.827
        var centre:=_at(turn,-.963,start+.481*ht,.161)
        var facing:=Basis.from_euler(Vector3(0,turn,tilt))
        for i in 4:
            wash(.534,.812)
            var q:=centre+facing*Vector3((i-1.5)*wide*.25,.0,0.)
            box("teal" if kind=="timber" else "oak",q,Vector3(wide*.239,ht+rand(-.146,.07),.056),facing.get_euler())
        for s:float in SIDES:
            box("walnut",centre+facing*Vector3(0.,s*.327*ht,.047),Vector3(wide+.041,.068,.046),facing.get_euler())
        beam("wood",centre+facing*Vector3(-.309,-ht*.287,.047),centre+facing*Vector3(.303,ht*.304,.047),.049,.054)
    wash()

func _hay_hatch(side:float) -> void:
    var turn:=side*PI*.5
    var y:=plate+.21
    var high:=deck(w*side,.636)-.137
    var height:=high-y
    _board("walnut",turn,0.,high,.169,1.773,.133,.176)
    _board("oak",turn,.0,y-.097,.217,1.873,.16,.389)
    for s:float in SIDES:
        var a:=_at(turn,s*.717,y,.18)
        beam("wood",a,_at(turn,s*.717,high,.18),.126,.122)
        beam("wood",a-Vector3.UP*.46,a+Vector3.RIGHT*side*.181,.097,.094)
        var swing:=-s*(.44 if s>0 else 1.026)
        var face:=Basis(Vector3.UP,turn+swing)
        var foot:=a+Vector3.RIGHT*side*.101
        for i in 4:
            if i==3 and s<0:continue
            wash(.673,.952)
            var at:=foot+face*Vector3(s*(.08+i*.174),height*.48,.0)
            box("trim",at,Vector3(.168,height-.071-rand(.012,.191),.061),face.get_euler())
        for t:float in [.179,.778]:
            var at:=foot+face*Vector3(s*.346,height*t,.047)
            box("walnut",at,Vector3(.7,.085,.045),face.get_euler())
    # A timber jib is carried through two trusses, far enough out to
    # clear the eaves. Its block and rope are in the near detail mesh.
    var tip:=_at(turn,0.,high+.087,1.64)
    beam("oak",tip,_at(turn,0.,high+.087,-2.411),.174,.195)
    for s:float in SIDES:
        beam("walnut",_at(turn,s*.716,high-.215,.267),_at(turn,0.,high+.049,1.17),.081,.091)
    _board("iron",turn,0.,high+.087,1.422,.211,.228,.141)

func _loading_rail() -> void:
    # The track is bolted back to the wall rather than suspended over air.
    var y:=lintel+.106
    for i in 7:
        var u:=lerpf(-w*.887,w*.883,i/6.)
        _board("iron",0.,u,y+.133,.123,.098,.37,.056)
        _board("iron",0.,u,y+.183,.256,.07,.053,.33)
        _board("iron",0.,u,y+.083,.404,.069,.237,.038)
    for s:float in SIDES:
        _board("iron",0.,s*w*.906,y,.359,.144,.284,.14)
    for x in [-gate*1.18,-gate*2.32]:
        # Two retained trolleys with a rim, axle and fork.
        var centre:=Vector3(x,y+.147,d+.339)
        rod("iron",centre-Vector3.BACK*.098,centre+Vector3.BACK*.082,.109,12)
        rod("oil",centre-Vector3.BACK*.126,centre+Vector3.BACK*.134,.038,7)
        _board("iron",.0,x,y-.079,.447,.089,.526,.037)
        _board("oil",.0,x,y-.371,.421,.149,.193,.055)
    _cladding_repair(PI,-w*.47,.791)

func _extractor(x:float,height:float,bent:bool) -> void:
    # Farm ventilation stack, open below the cap. Short boards and a
    # folded metal apron close the junction with the ridge.
    var y:=deck(x,.0)
    var c:=Vector3(x,y,0.)
    var hw:=.486
    var hd:=.384
    var lift:=.082 if bent else .0
    for s:float in SIDES:
        for t:float in SIDES:
            var post_at:=c+Vector3(s*hw,0.,t*hd)
            beam("walnut",post_at-Vector3.UP*.328,post_at+Vector3.UP*(height+lift*s),.092,.091)
        for i in 6:
            wash(.644,.964)
            var pos:=c+Vector3((i-2.5)*.159,height*.235-.058,s*hd)
            box("wood",pos,Vector3(.155,.468*height+.478,.076))
        box("roof",c+Vector3(.0,.008,s*(hd+.115)),Vector3(hw*2.+.187,.055,.345),Vector3(.29*s,0.,0.))
        box("wood",c+Vector3(s*hw,.235*height-.08,0.),Vector3(.058,.468*height+.431,hd*2.))
        box("iron",c+Vector3(0.,height*.495,s*(hd+.059)),Vector3(1.141,.069,.049))
        for i in 4:
            var h:=height*(.57+i*.11)
            wash(.581,.967)
            if not bent or i!=2:
                box("zinc",c+Vector3(0.,h,s*hd),Vector3(2*hw,.037,.164),Vector3(.558*s,0.,lift))
            if not bent or i!=1:
                box("roof",c+Vector3(s*hw,h+s*lift,.0),Vector3(.164,.035,2*hd),Vector3(.0,0.,-.608*s))
        var a:=c+Vector3(-.658,height+.237-lift,.0)
        var b:=c+Vector3(.658,height+.237+lift,.0)
        var delta:=Vector3(.0,-.225,s*.57)
        quad("zinc",a,b,b+delta,a+delta,Vector3(-lift,1.,s*.37))
        distant.metal("zinc",a,b,b+delta,a+delta,pigment)
        beam("iron",a+delta,b+delta,.059,.048)
        var top:=a if s<0. else b
        tri("walnut",top,top+delta,top+delta*Vector3(1.,1.,-1.),Vector3.RIGHT*s)
    wash()

func _window_surrounds() -> void:
    # A few fixed muntins are still intact, with the lowest openings
    # left clear for line of sight through the former cattle stalls.
    for turn:float in [0.,PI,PI*.5,-PI*.5]:
        var across:=absf(sin(turn))>.5
        var half:=d if across else w
        var sections:=[Vector2(-half,-gate),Vector2(gate,half)] if turn==0. else [Vector2(-half,half)]
        for pair:Vector2 in sections:
            var span:=pair.y-pair.x
            var bays:=maxi(1,roundi(span/3.67))
            var width:=span/bays
            for i in bays:
                if (turn==0. and i==bays-1 and pair.x>0.) or (turn==PI and i==0):continue
                var centre:=pair.x+width*(i+.5)
                var ww:=minf(width*.525,1.42)
                _board("iron",turn,centre,1.747,.086,ww,.036,.056)
                _board("teal",turn,centre,1.056,.197,ww+.215,.053,.097)
                if (i+roundi(2.*turn))%3!=1:
                    _board("iron",turn,centre-.233,1.57,.088,.037,.899,.046)
                if i%2==0:
                    _board("iron",turn,centre+.246,1.876,.086,.028,.261,.047)
                _board("lime",turn,centre,2.179,.131,ww+.456,.062,.088)
    wash()


func _hip_point(direction:float,side:bool,u:float,v:float) -> Vector3:
    var p:=super(direction,side,u,v)
    # Lumpy straw carried across the hip on both faces. The skirt
    # rolls up at the centre over the path through the double doors.
    var brow:=1.-smoothstep(gate*.626,gate+.337,absf(p.x))
    p.y+=.247*brow*smoothstep(d-.7,d+eave,p.z)
    p.y+=smoothstep(.062,1.,v)*(.048*sin(p.x*2.318+p.z*.631)+.08*sin(p.x*.842-p.z*2.156))
    return p

func thatched_hip() -> void:
    super()
    var old:=rng.state
    rng.seed=hash("hip sheaves")
    # The four hip seams are dressed with overlapping bundles of straw.
    # Irregular, partially slipped courses break up the sharp silhouette.
    for sx:float in SIDES:
        for sz:float in SIDES:
            for i in 11:
                var low:=i/11.
                var high:=(i+1.)/11.
                var p:=_hip_point(sz,false,sx,low)
                var q:=_hip_point(sz,false,sx,high)
                var dir:=(q-p).normalized()
                var across:=dir.cross(Vector3.UP).normalized()
                var lift:=across.cross(dir).normalized()
                var sag:=rand(.052,.137)
                if i==7 and sz>0. and sx<0.:sag=-.031
                var a:=p+lift*(sag-.072)
                var b:=q+lift*sag+dir*rand(.012,.105)
                wash(.807,.977)
                rod("reed",a,b,rand(.136,.193),8)
                for j in 14:
                    var t:=rand(-1.,1.)
                    var stem:=b+across*(.142*t)+lift*(.151-.079*absf(t))
                    var tip:=stem+dir*rand(.061,.188)+across*.017*t-Vector3.UP*rand(.012,.114)
                    wash(.619,.984)
                    tri("reed",stem+across*.027-dir*.181,stem-across*.021-dir*.158,tip,lift)
                if i%2==0:
                    var bound:=a.lerp(b,.33)
                    var first:=bound+across*.206
                    for j in range(1,7):
                        var at:=bound+across*.207*cos(j*PI/6.)+lift*.207*sin(j*PI/6.)
                        rod("fibre",first,at,.018,4)
                        first=at
    wash()
    rng.state=old
