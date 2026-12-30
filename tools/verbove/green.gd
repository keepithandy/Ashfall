extends "res://tools/verbove/joinery.gd"
## Field references are indexed by asset in docs/VERBOVE_REFERENCES.md.
## Each site has a local datum. +Z faces the approach.

func bench(at: Vector3, w:=2.21,paint:="teal",backrest:=true) -> void:
    for side: float in [-1.,1.]:
        var leg:=at+Vector3(side*(w*.5-.24),0,0)
        box("oil",leg+Vector3(0,.174,0),Vector3(.068,.51,.077))
        box("oil",leg+Vector3(0,.383,0),Vector3(.075,.058,.45))
        if backrest:
            beam("oil",leg+Vector3(0,.35,-.178),leg+Vector3(0,.876,-.266),.051,.044)
    for i in 4:
        wash(.77,1.)
        box(paint,at+Vector3(0,.44,-.166+i*.111),Vector3(w,.048,.102))
    if backrest:
        for i in 2: box(paint,at+Vector3(0,.678+i*.125,-.189-i*.015),Vector3(w,.101,.046),Vector3(-.125,0,0))
    solid("Bench",at+Vector3(0,.231,0),Vector3(w,.46,.436))
    wash()

func stop() -> void:
    var height:=.176
    for x: float in [-3.5,3.5]:
        for z: float in [-1.55,1.55]: height=maxf(height,grade(x,z)+.038)
    var y:=height
    block("grit",Vector3(0,y-.4,0),Vector3(7.37,.8,3.37))
    # A low boarding kerb and short intermediate step on the road side.
    for i in 9:
        var x:=(i-4)*.811
        var lip:=lerpf(grade(x,2.21),y,.51)
        block("ash" if i%2 else "grit",Vector3(x,lip-.231,1.936),Vector3(.799,.462,.532))
    block("ash",Vector3(0,y+1.216,-1.285),Vector3(6.61,2.432,.21))
    block("coat",Vector3(-3.202,y+1.216,-.29),Vector3(.21,2.432,2.09))
    block("ash",Vector3(-2.361,y+1.216,.824),Vector3(1.908,2.432,.214))
    block("coat",Vector3(3.188,y+1.216,-.611),Vector3(.204,2.432,1.384))
    block("grit",Vector3(0,y+2.493,.014),Vector3(7.1,.192,3.201))
    box("tar",Vector3(0,y+2.616,0),Vector3(7.14,.059,3.25))
    box("lime",Vector3(0,y+2.52,1.613),Vector3(7.104,.149,.053))
    for i in 4: box("grit",Vector3(-2.65+i*1.77,y+2.527,1.641),Vector3(.021,.15,.008))
    rod("blue",Vector3(2.585,y,1.156),Vector3(2.585,y+2.48,1.156),.058,10)
    solid("Column",Vector3(2.585,y+1.23,1.156),Vector3(.136,2.46,.137))
    for i in 3:
        cylinder("rust",Vector3(2.585,y+.21+i*.63,1.156),.061,.082)
    box("ink",Vector3(-.12,y+2.914,1.197),Vector3(3.657,.57,.086))
    for sy: float in [-1.,1.]:
        box("steel",Vector3(-.12,y+2.914+sy*.265,1.245),Vector3(3.662,.02,.021))
        beam("oil",Vector3(-.12+sy*1.488,y+2.96,1.16),Vector3(-.12+sy*1.488,y+2.62,.375),.056,.046)
    text3("В Е Р Б О В Е",Vector3(-.12,y+2.928,1.254),.369,"efe9cc",0.,124.)
    bench(Vector3(.855,y,-.709),3.9,"oak",false)
    batch("WaitingRoom",235.)
    _mosaic(Vector3(-3.08,y+.098,-1.173),87,32,true)
    _mosaic(Vector3(-3.249,y+.098,.937),25,32,false)
    # Printed timetable and chipped bin at the end of the bench.
    box("oil",Vector3(-1.85,y+1.4,.977),Vector3(.556,.764,.049))
    box("enamel",Vector3(-1.85,y+1.4,1.008),Vector3(.484,.688,.022))
    text3("АВТОБУС",Vector3(-1.85,y+1.622,1.024),.053,"2b413d",0.,16.)
    text3("06·30   08·15\n12·00   14·40\n16·15   19·25",Vector3(-1.85,y+1.33,1.024),.039,"313e36",0.,13.)
    cylinder("ochre",Vector3(3.,y+.26,.816),.196,.52)
    cylinder("rust",Vector3(3.,y+.523,.816),.202,.034)
    cylinder("black",Vector3(3.,y+.542,.816),.163,.006)
    for i in 14:
        var p:=Vector3(rand(-1.38,1.18),y+.009,rand(-.76,1.25))
        wash(.44,.99)
        box("enamel",p,Vector3(rand(.023,.141),.006,rand(.045,.159)),Vector3(0,rand(-PI,PI),0))
    creeper(Vector3(-2.89,y+2.55,.999),.857,2.411)
    creeper(Vector3(-3.35,y+2.561,-.743),1.351,2.526,-PI*.5)
    creeper(Vector3(3.316,y+2.551,-.906),.613,1.347,PI*.5)
    # An old bench repair and the broken curb lip left near the windbreak.
    var a:=Vector3(-3.051,y+.062,.221)
    var b:=Vector3(-2.75,y+1.04,-1.071)
    beam("oak",a,b,.123,.068)
    beam("teal",a+Vector3(.159,0,.05),b+Vector3(.331,.12,0),.093,.051)
    for i in 17:
        var p:=Vector3(rand(-3.51,-2.6),y+.018,rand(1.046,1.652))
        wash(.551,.941)
        box("grit" if i%3 else "ochre",p,Vector3(rand(.055,.224),rand(.014,.063),rand(.042,.134)),Vector3(rand(-.22,.23),rand(-PI,PI),rand(-.162,.132)))
    for i in 6:
        var r:=Vector3(-3.353,y+.559+i*.193,-.096+rand(-.319,.216))
        box("washed" if i%3 else "oak",r,Vector3(.009,rand(.14,.266),rand(.102,.282)),Vector3(rand(-.19,.293),0,0))
        for j in rng.randi_range(3,7):
            box("oil",r+Vector3(-.006,.046-j*.014,0),Vector3(.003,.006,rand(.046,.101)))
    batch("LastService",54.)

func _mosaic(origin: Vector3,columns: int,rows: int,willow: bool) -> void:
    # A chipped riverbank mural laid in individual coloured tile faces.
    var pitch:=.0705
    for j in rows:
        for i in columns:
            var u:=(i+.5)/columns
            var v:=(j+.5)/rows
            var line:=.31+.082*sin(u*10.86+1.37)+.084*u
            var tint:="b0c8b1" if v>.809 else "82aaa0"
            if v<line: tint="437886" if fmod(v-line+.9,.122)>.036 else "d0d2ae"
            if absf(v-line)<.044: tint="e4bf76"
            if lower_sun(u,v,willow): tint="da733f" if v<.76 else "e9ac55"
            if willow:
                var root_u:=.301+.057*sin(v*6.08)
                if v>.335 and v<.798 and absf(u-root_u)<.014+.035*(.8-v): tint="594639"
                var crown:=Vector2((u-.272)*3.59,(v-.726)*3.105)
                if crown.length()<.812 or (absf(crown.x)<.78 and v>.43+.124*sin(u*112.) and v<.738):
                    tint="1d494b" if sin(u*118.+v*4.)>.28 else "467260"
                if absf(u-.772)<.21 and v<.3 and absf(v-.17-.023*sin(u*25.))<.019: tint="83c2be"
            else:
                var d:=Vector2(u-.48,(v-.59)*1.296)
                if d.length()<.222+.085*cos(atan2(d.y,d.x)*8.): tint="995035"
                if d.length()<.128: tint="ebbe63"
                if d.length()<.062: tint="654c3b"
            if rand(0,1)<.017+.09*float(j<3): continue
            var tile:=Color(tint)
            var value:=rand(.81,1.08)
            pigment=Color(tile.r*value,tile.g*value,tile.b*value)
            var a:=origin+Vector3(i*pitch,j*pitch,.001)
            var x:=Vector3.RIGHT*(pitch-.0035)
            var y:=Vector3.UP*(pitch-.0035)
            quad("enamel",a,a+x,a+x+y,a+y,Vector3.BACK)
    wash()

func lower_sun(u: float,v: float,willow: bool) -> bool:
    return willow and Vector2((u-.733)*2.7,v-.658).length()<.217

func well() -> void:
    cylinder("grit",Vector3(0,-.104,0),.966,.424,Vector3.ZERO,16)
    cylinder("facing",Vector3(0,.43,0),.779,.809,Vector3.ZERO,16)
    cylinder("black",Vector3(0,.837,0),.603,.012,Vector3.ZERO,18)
    for k in 16:
        var a:=k*PI/8.
        wash(.73,1.)
        box("ash",Vector3(sin(a)*.681,.882,cos(a)*.681),Vector3(.26,.127,.231),Vector3(0,a,0))
    solid("Lining",Vector3(0,.405,0),Vector3(1.438,1.06,1.43))
    for s: float in [-1.,1.]:
        block("walnut",Vector3(s*.819,1.035,0),Vector3(.156,2.266,.174))
        for t: float in [-1.,1.]:
            beam("oak",Vector3(s*.819,1.686,0),Vector3(s*.819,2.1,t*.575),.087,.079)
    gable(Vector3(0,2.13,0),1.044,.63,.57,"zinc","board")
    rod("oak",Vector3(-.804,1.44,0),Vector3(.81,1.44,0),.124,14)
    rod("oil",Vector3(1.076,1.44,0),Vector3(1.076,1.264,.209),.024)
    rod("oil",Vector3(.781,1.44,0),Vector3(1.076,1.44,0),.029)
    rod("walnut",Vector3(1.076,1.264,.209),Vector3(1.345,1.264,.209),.043)
    for i in 8: cylinder("oil",Vector3(-.21+.027*i,1.44,0),.133,.021,Vector3(0,0,PI/2.))
    rod("rust",Vector3(0,1.444,.122),Vector3(0,.837,.122),.012)
    cylinder("steel",Vector3(-.168,1.078,.615),.142,.281)
    cylinder("black",Vector3(-.168,1.221,.615),.126,.003)
    for s: float in [-1.,1.]:
        rod("oil",Vector3(-.168+.141*s,1.209,.615),Vector3(-.168,1.392,.615),.008)
    batch("WellHouse",138.)

func stall(closed:=false) -> void:
    for s: float in [-1.,1.]:
        for t: float in [-1.,1.]:
            var x:=s*1.536
            var z:=t*.725
            var foot:=grade(x,z)-.18
            var top:=2.154+.138*t
            block("walnut",Vector3(x,(top+foot)*.5,z),Vector3(.113,top-foot,.138))
            beam("oak",Vector3(x,top-.441,z),Vector3(x-.394*s,top,z),.092,.069)
        beam("wood",Vector3(-1.725,2.154+.138*s,s*.725),Vector3(1.725,2.154+.138*s,s*.725),.088,.133)
    for i in 5:
        wash(.71,1.)
        if i==3 and closed: continue
        box("zinc" if closed else "roof",Vector3((i-2)*.713,2.286,0),Vector3(.718,.072,2.369),Vector3(-.18,0,0))
    box("teal",Vector3(0,2.395,1.129),Vector3(3.644,.223,.061))
    for j in 8:
        wash(.716,1.)
        if closed and j in [3,4]:continue
        box("weather" if closed else "board",Vector3(0,.063+.101*j,.739),Vector3(3.022,.092,.041))
    wash()
    block("wood",Vector3(0,.91,.526),Vector3(3.21,.11,.797))
    solid("Counter",Vector3(0,.406,.693),Vector3(3.03,.921,.145))
    for t: float in [-1.,1.]:
        box("walnut",Vector3(t*.86,.379,.305),Vector3(.118,1.04,.161))
    batch("ProduceStand",149.)
    crate(Vector3(-.81,.978,.638),.06,not closed)
    crate(Vector3(.537,.978,.519),-.094)
    if closed: creeper(Vector3(1.346,2.49,1.173),.871,1.51)
    else:
        box("ink",Vector3(-.269,2.33,1.176),Vector3(1.676,.296,.049))
        text3("С А Д О В И Н А",Vector3(-.269,2.343,1.208),.129,"ede1c3")
        for j in 3: cylinder("bottle",Vector3(.936+j*.15,1.1,.715-j*.036),.06,.27)
    batch("LeftBehind",61.)


func pole(lamp: bool) -> void:
    var base:=Vector3(0,-.41,0)
    var top:=Vector3(0,7.64,0)
    rod("walnut",base,top,.118,9)
    block("grit",Vector3(.139,.61,0),Vector3(.165,1.906,.214))
    solid("Pole",Vector3(0,3.594,0),Vector3(.207,8.105,.207))
    # Crossarm and porcelain cap at each conductor, with a splinted foot.
    box("oil",Vector3(0,7.197,0),Vector3(.127,.108,2.126))
    for side: float in [-1.,1.]:
        rod("oil",Vector3(0,6.694,0),Vector3(0,7.18,side*.831),.026,6)
    for y: float in [.276,1.221,1.465]:
        box("oil",Vector3(.068,y,0),Vector3(.342,.053,.258))
    for t: float in [-.91,0.,.91]:
        var h:=7.651 if t==0. else 7.237
        cylinder("oil",Vector3(0,h+.063,t),.031,.162,Vector3.ZERO,6)
        for i in 2: cylinder("enamel",Vector3(0,h+.134+i*.067,t),.079-i*.012,.062,Vector3.ZERO,8)
    if lamp:
        rod("steel",Vector3(0,5.753,0),Vector3(0,6.062,1.784),.032)
        rod("oil",Vector3(0,5.186,0),Vector3(0,6.017,1.584),.019)
        ellipsoid("oil",Vector3(0,6.014,1.824),Vector3(.209,.099,.444))
        ellipsoid("enamel",Vector3(0,5.936,1.95),Vector3(.149,.089,.234))
        root.set_meta("lamp",Vector3(0,5.797,1.971))
    batch("LinePost",223.)

func conductors(a: Vector3,b: Vector3,na: Vector2,nb: Vector2) -> void:
    var delta:=b-a
    var droop:=minf(delta.length()*.039,1.677)
    for t: float in [-.91,0.,.91]:
        var h:=(7.651 if t==0. else 7.237)+.196
        var pa:=a+Vector3(t*na.x,h,t*na.y)
        var pb:=b+Vector3(t*nb.x,h,t*nb.y)
        var prev:=pa
        for n in range(1,9):
            var f:=n*.125
            var p:=pa.lerp(pb,f)-Vector3.UP*(4.*f*(1.-f)*droop)
            rod("black",prev,p,.014,4)
            prev=p
    batch("Span",202.)

func village_limit() -> void:
    for s: float in [-1.,1.]:
        block("steel",Vector3(s*.936,.83,0),Vector3(.072,2.762,.079))
        box("oil",Vector3(s*.936,.379,0),Vector3(.081,.73,.087))
    box("ink",Vector3(0,1.981,0),Vector3(2.776,.799,.103))
    box("enamel",Vector3(0,1.981,.058),Vector3(2.71,.73,.024))
    text3("ВЕРБОВЕ",Vector3(0,1.987,.079),.361,"172525",0.,116.)
    box("enamel",Vector3(0,1.981,-.058),Vector3(2.71,.73,.024))
    text3("ВЕРБОВЕ",Vector3(0,1.987,-.076),.361,"172525",PI,116.)
    box("red",Vector3(0,1.976,-.087),Vector3(2.689,.074,.013),Vector3(0,0,-.236))
    batch("VillageSign",174.)

func address(id: String) -> void:
    # The plot code is the same on the map, metadata and enamel gate plate.
    box("walnut",Vector3(0,.579,0),Vector3(.103,1.616,.099))
    box("ink",Vector3(0,1.223,.081),Vector3(.398,.23,.046))
    for i: float in [-1.,1.]:
        box("enamel",Vector3(0,1.223+i*.097,.109),Vector3(.365,.009,.008))
        box("enamel",Vector3(i*.181,1.223,.109),Vector3(.009,.202,.008))
    text3(id,Vector3(0,1.223,.114),.107,"f0ebd1",0.,25.)
    batch("Address",57.)

func split_rail(length: float,paint: String,low: bool) -> void:
    var qty:=ceili(length/2.418)
    var y:=.73 if low else 1.09
    var last:=Vector3.ZERO
    for i in qty+1:
        var x:=length*(i/float(qty)-.5)
        var p:=Vector3(x,grade(x,0),0)
        wash(.729,1.)
        box("grit" if low else "walnut",p+Vector3.UP*(y*.5-.026),Vector3(.139,y+.324,.145))
        box("steel",p+Vector3.UP*(y+.149),Vector3(.167,.046,.178))
        if i>0:
            for rise: float in [.26,y-.061]:
                beam(paint,last+Vector3.UP*rise,p+Vector3.UP*rise,.058,.117)
            var tilt:=atan2(p.y-last.y,p.x-last.x)
            solid("Railing",(p+last)*.5+Vector3.UP*y*.52,Vector3((p-last).length(),y,.117),Vector3(0,0,tilt))
            if not low:
                for j in range(1,13):
                    if rand(0.,1.)<.103: continue
                    wash(.691,1.04)
                    var pos:=last.lerp(p,j/13.)+Vector3(0,.618,.072)
                    box(paint,pos,Vector3(.117,rand(.982,1.186),.041),Vector3(0,0,rand(-.087,.082)))
        last=p
    batch("Boundary",119.)

func bulletin() -> void:
    for side: float in [-1.,1.]:
        block("walnut",Vector3(side*.768,.962,0),Vector3(.141,2.341,.128))
        box("trim",Vector3(side*.768,.405,0),Vector3(.149,.942,.136))
    block("teal",Vector3(0,1.489,.029),Vector3(1.849,1.212,.123))
    box("walnut",Vector3(0,1.473,.108),Vector3(1.683,.94,.068))
    box("roof",Vector3(0,2.226,.026),Vector3(2.197,.064,.933),Vector3(.12,0,0))
    text3("О Г О Л О Ш Е Н Н Я",Vector3(0,2.013,.109),.073)
    for i in 5:
        var x:=(i-2)*.296
        var y:=rand(1.452,1.636)
        var col:="lime" if i%2==0 else "enamel"
        box(col,Vector3(x,y,.149),Vector3(.277,.461,.009),Vector3(0,0,rand(-.051,.077)))
        box("ink" if i!=2 else "red",Vector3(x,y+.186,.157),Vector3(.211,.039,.005))
        for j in 7: box("ink",Vector3(x-.018,y+.12-j*.043,.157),Vector3(rand(.092,.182),.008,.005))
    batch("VillageNews",83.)

func chalk() -> void:
    # One traversable chalk bank with exposed bands around the quarry floor.
    # Its inner cut, broken rim and grassy backslope share the collision mesh.
    tint("seam","grit",Color("e3d3af"))
    tint("marl","ash",Color("f1e8cd"))
    tint("sod","grit",Color("878151"))
    var last:=PackedVector3Array()
    var rng_rock:=FastNoiseLite.new()
    rng_rock.seed=1981
    rng_rock.frequency=.16
    var bands: Array[float]=[-.14,.06,.22,.27,.49,.52,.72,.77,.92,1.,.941,.751,.58,.39,.225,.063,-.25]
    var span: Array[float]=[.0,.9,1.8,2.3,2.58,3.29,3.68,4.14,4.29,4.93,6.84,8.9,10.95,13.4,15.45,18.1,21.]
    for i in 103:
        var a:=-.145+3.844*i/102.
        var ray:=Vector2(-cos(a),-sin(a))
        var edge:=smoothstep(0.,13.,i)*smoothstep(0.,12.,102-i)
        var height:=(6.23+1.08*sin(a*3.2)+rng_rock.get_noise_1d(i*.531)*1.917)*edge
        var radius:=12.6+2.02*sin(a*4.5)+rng_rock.get_noise_1d(i*.785)*1.58
        var column:=PackedVector3Array()
        var shade:=rand(.877,1.)
        for j in bands.size():
            var p:=ray*(radius+span[j]+rng_rock.get_noise_2d(i*1.43,j*1.4)*.947+rand(-.167,.167))
            var y:=grade(p.x,p.y)+height*bands[j]-.11+rand(-.12,.12)
            if j==0 or j==bands.size()-1 or i==0 or i==102: y=grade(p.x,p.y)-.52
            column.append(Vector3(p.x,y,p.y))
            if j==0 or i==0: continue
            var key:="marl"
            if j in [1,3,5,7,9]: key="seam"
            if j>9: key="sod"
            var tint_value:=shade*rand(.811,1.09)
            pigment=Color(tint_value,tint_value,tint_value)
            var e:=last[j-1]
            var f:=column[j-1]
            var g:=column[j]
            var h:=last[j]
            tri(key,e,f,g,(f-e).cross(g-e).normalized())
            tri(key,e,g,h,(g-e).cross(h-e).normalized())
        last=column
    batch("ChalkBank",397.)
    var face:=root.get_node("ChalkBank") as MeshInstance3D
    face.create_trimesh_collision()
    for i in 146:
        var a:=rand(-.09,3.27)
        var p:=Vector2(-cos(a),-sin(a))*rand(8.14,13.9)
        var w:=rand(.055,.382)
        wash(.59,1.)
        ellipsoid("marl",Vector3(p.x,grade(p.x,p.y),p.y),Vector3(w*1.427,w*.565,w*.683),Vector3(.139,a,.231),6)
    batch("ChalkSpill",115.)
