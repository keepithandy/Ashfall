extends "res://tools/verbove/joinery.gd"
## District service buildings. Open tractor bays, a cold store and a tall
## riveted water tank give different approaches a recognisable horizon.
const Spec=preload("res://scripts/verbove/tower_spec.gd")
var site: String
var w: float
var d: float
var h: float
const PROFILE_BY_SITE := {
    "Depot":[10.1,7.36,4.84,"brick","zinc","ЗЕРНОСКЛАД"],
    "Repair":[6.47,5.96,3.9,"block","roof","МАЙСТЕРНЯ"],
    "Machinery":[8.42,6.21,4.4,"weather","roof","МТС"],
    "Dairy":[11.25,5.29,3.74,"facing","zinc","МОЛОЧНА  ФЕРМА"],
    "Winnowing barn":[10.31,6.32,5.12,"weather","roof",""]}

func build() -> void:
    site=str(root.get_meta("landmark"))
    if site=="Tower":
        _tower()
    elif site=="Substation":
        _switchgear()
    else:
        _hall()

func _hall() -> void:
    var row: Array=PROFILE_BY_SITE[site]
    w=row[0]
    d=row[1]
    h=row[2]
    var face: String=row[3]
    var is_timber:=face=="weather"
    var span:=2.096 if site=="Repair" else 2.438
    interior(w*2.,d*2.,span*2.,"concrete")
    block("grit",Vector3(0,-.374,0),Vector3(2.*w+.53,.748,2.*d+.525))
    block(face,Vector3(0,h*.5,-d),Vector3(2.*w+.25,h,.264))
    for s: float in [-1.,1.]:
        var base:=1.41 if not is_timber else .954
        var top:=2.926
        block(face,Vector3(s*w,base*.5,0),Vector3(.274,base,d*2.))
        block(face,Vector3(s*w,(h+top)*.5,0),Vector3(.274,h-top,d*2.))
        var at:=-d
        for j in 3:
            var z:=(j-1)*d*.566
            var r:=.768
            block(face,Vector3(s*w,(top+base)*.5,(z-r+at)*.5),Vector3(.275,top-base,z-r-at))
            window(Vector3(s*(w+.018),(top+base)*.5,z),r*2.,top-base,s*PI*.5,"blue" if not is_timber else "walnut",(j+int(s)+4)%3)
            at=z+r
        block(face,Vector3(s*w,(top+base)*.5,(d+at)*.5),Vector3(.275,top-base,d-at))
        var x:=s*(w+span)*.5
        block(face,Vector3(x,h*.5,d),Vector3(w-span,h,.278))
        box("grit",Vector3(x,.341,d+.162),Vector3(w-span,.682,.068))
        box("grit",Vector3(s*(w+.141),.341,0),Vector3(.064,.682,d*2.))
        # Fully drawn sliding gates, handles, wheels and track.
        var loc:=s*(span*1.52+.14)
        box("blue" if not is_timber else "walnut",Vector3(loc,1.731,d+.277),Vector3(span,3.409,.148))
        for j in range(11):
            wash(.68,.987)
            var u:=(j-5)*span/11.
            box("teal" if not is_timber else "wood",Vector3(loc+u,1.761,d+.362),Vector3(span/11.-.011,3.289,.036))
        wash()
        beam("oil",Vector3(loc-span*.488,.103,d+.397),Vector3(loc+span*.488,3.354,d+.397),.069,.101)
        for level: float in [.174,1.71,3.368]:
            box("oil",Vector3(loc,level,d+.41),Vector3(span+.086,.108,.053))
        rod("steel",Vector3(loc-s*span*.39,.838,d+.486),Vector3(loc-s*span*.39,1.422,d+.486),.032)
        for k in 5:
            var z:=lerpf(-d+.21,d-.19,k*.25)
            box("walnut" if is_timber else "grit",Vector3(s*(w+.123),h*.5,z),Vector3(.27,h+.21,.219))
            box("walnut",Vector3(s*(w-.182),h*.5,z),Vector3(.22,h,.222))
            beam("oak",Vector3(s*(w-.19),h-1.004,z),Vector3(s*(w-1.272),h-.16,z),.141,.152)
            if s<0:
                box("walnut",Vector3(0,h-.18,z),Vector3(w*2.,.208,.201))
    block(face,Vector3(0,(3.416+h)*.5,d),Vector3(span*2.,h-3.416,.245))
    box("oil",Vector3(0,3.477,d+.334),Vector3(span*4.097,.095,.16))
    gable(Vector3(0,h+.081,0),w+.391,d+.373,2.448 if is_timber else 1.785,row[4],face)
    var word: String=row[5]
    if not word.is_empty():
        box("teal" if site=="Dairy" else "crimson",Vector3(0,h+.357,d+.231),Vector3(5.201,.615,.112))
        text3(word,Vector3(0,h+.362,d+.303),.354 if word.length()<13 else .291)
    for signum: float in [-1.,1.]:
        box("oil",Vector3(signum*(span+.364),3.1,d+.512),Vector3(.24,.147,.264))
        cylinder("enamel",Vector3(signum*(span+.364),2.998,d+.522),.097,.126)
    if site=="Depot":
        for signum: float in [-1.,1.]:
            var x:=signum*6.984
            cylinder("zinc",Vector3(x,4.85,-2.313),1.381,9.74,Vector3.ZERO,22)
            for j in 8: cylinder("oil",Vector3(x,3.33+j*.883,-2.313),1.41,.081,Vector3.ZERO,22)
            for j in 8: cylinder("roof",Vector3(x,9.781+j*.09,-2.313),1.426-.158*j,.125,Vector3.ZERO,22)
            solid("Silo",Vector3(x,1.81,-2.313),Vector3(2.7,3.722,2.766))
    if site=="Repair":
        box("brick",Vector3(w-1.348,4.991,-2.188),Vector3(.825,3.45,.813))
        box("oil",Vector3(w-1.348,6.734,-2.188),Vector3(1.029,.174,1.012))
    batch("ServiceHall",469.)
    if site=="Repair":
        _inspection()
        store("work","SocketSet",-3.01,-d+.647)
        store("work","Bench",.368,-d+.647)
        store("wash","AidKit",3.238,-d+.61)
    elif site=="Dairy":
        _milk()
        store("pantry","Kitchen",0.,-d+.587)
        store("sideboard","Rations",2.762,-d+.514)
        store("linen","Aprons",-2.717,-d+.521)
    else:
        store("work","ToolChest",-1.262,-d+.59)
        store("entry","Lockup",1.036,-d+.581)
        _pallets()
    batch("FarmStores",115.)
    creeper(Vector3(w*.79,h+.108,d+.55),2.734,h*.92)
    creeper(Vector3(-w-.316,h+.103,.493),4.741,h*.879,-PI*.5)
    batch("BuriedGable",74.)

func _inspection() -> void:
    for side: float in [-1.,1.]:
        block("oil",Vector3(side*1.926,1.363,-.47),Vector3(.22,2.723,.321))
        box("ochre",Vector3(side*1.926,.67,-.47),Vector3(.313,.842,.393))
        for i in 3:
            box("black",Vector3(side*1.926,.623+.136*i,-.47),Vector3(.32,.058,.408))
        var x:=side*(w-1.348)
        for g in range(5):
            cylinder("black",Vector3(x,.141+.271*g,1.771),.522,.247,Vector3.ZERO,24)
            cylinder("rust",Vector3(x,.145+.271*g,1.771),.279,.252,Vector3.ZERO,18)
        solid("Tyres",Vector3(x,.678,1.771),Vector3(.987,1.35,1.06))
        block("oil",Vector3(x,.442,-.841),Vector3(.729,.865,3.343))
        box("oak",Vector3(x,.916,-.841),Vector3(.838,.11,3.49))
        for g in 29:
            rod("rust",Vector3(x,.997,-2.019+g*.099),Vector3(x+rand(-.22,.28),1.036,-2.1+g*.099),rand(.008,.023),5)

func _milk() -> void:
    for side: float in [-1.,1.]:
        for j in 4:
            var x:=(4.221+j*1.75)*side
            var p:=Vector3(x,1.183,-2.459)
            cylinder("steel",p,.787,2.31,Vector3.ZERO,20)
            for h2: float in [-1.,.971]:
                cylinder("oil",p+Vector3.UP*h2,.796,.054,Vector3.ZERO,20)
            cylinder("enamel",p+Vector3.UP*1.167,.279,.125)
            rod("oil",p+Vector3.UP*1.167,p+Vector3.UP*1.74,.048)
            solid("Vat",p,Vector3(1.497,2.402,1.486))
        rod("steel",Vector3(side*4.221,2.914,-2.46),Vector3(side*9.921,2.914,-2.46),.068)
        block("washed",Vector3(6.919*side,.47,1.607),Vector3(5.54,.93,1.129))
        for j in 7:
            var p:=Vector3(side*(4.78+.679*j),1.218,1.699)
            cylinder("steel",p,.223,.566)
            cylinder("oil",p+Vector3.UP*.332,.149,.117)
            rod("oil",p+Vector3(.189,0,0),p+Vector3(.189,.318,0),.019)

func _pallets() -> void:
    for s: float in [-1.,1.]:
        for j in 4:
            var x:=(3.15+(j%2)*2.428)*s
            var z:=(1.118 if j<2 else 3.664)+rand(-.164,.172)
            for i in 6:
                wash(.7,.96)
                box("wood",Vector3(x,.118,z+i*.225-.578),Vector3(1.612,.147,.193))
            wash()
            for i in 12:
                var p:=Vector3(x+(i%2-.5)*.67,.202+floori(i/4.)*.286,z+(floori(i/2.)%2-.5)*.479)
                if j%2: crate(p,rand(-.027,.07))
                else: round_box("ochre" if i%4 else "washed",p+Vector3.UP*.144,Vector3(.663,.27,.456),.069)
            solid("Freight",Vector3(x,.556,z),Vector3(1.622,1.116,1.484))

func _tower() -> void:
    # A welded standpipe on one small concrete footing, with one straight
    # ladder fixed to the shell. No shaft rooms or observation platform.
    root.set_meta("water_tower",true)
    weathered=false
    cylinder("grit",Vector3(0,-.194,0),.91,.711,Vector3.ZERO,24)
    var profile: Array[Vector2]=[Vector2(.589,.099),Vector2(.589,11.356),
        Vector2(Spec.TANK_RADIUS,11.883),Vector2(Spec.TANK_RADIUS,16.112),Vector2(1.531,16.112),
        Vector2(1.531,Spec.ROOF),Vector2(.0,Spec.ROOF)]
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var steel:=ShaderMaterial.new()
    steel.shader=preload("res://assets/shaders/verbove_tank.gdshader")
    st.set_material(steel)
    for j in range(1,profile.size()):
        var a:=profile[j-1]
        var b:=profile[j]
        for i in 40:
            var n1:=Vector3(sin(TAU*i/40.),0.,cos(TAU*i/40.))
            var n2:=n1.rotated(Vector3.UP,TAU/40.)
            var q:=n1*a.x+Vector3.UP*a.y
            var r:=n2*a.x+Vector3.UP*a.y
            var s:=n2*b.x+Vector3.UP*b.y
            var t:=n1*b.x+Vector3.UP*b.y
            var h1:=(n1*(b.y-a.y)+Vector3.UP*(a.x-b.x)).normalized()
            var h2:=(n2*(b.y-a.y)+Vector3.UP*(a.x-b.x)).normalized()
            for vertex: Array in [[q,h1],[t,h1],[r,h2],[r,h2],[t,h1],[s,h2]]:
                st.set_normal(vertex[1])
                st.add_vertex(vertex[0])
    st.index()
    var tank:=MeshInstance3D.new()
    tank.name="WeldedSteel"
    tank.mesh=st.commit()
    tank.visibility_range_end=714.
    root.add_child(tank)
    var base:=StaticBody3D.new()
    base.name="WaterColumn"
    root.add_child(base)
    for row: Array in [[.91,-.19,.71],[.611,5.761,11.382],[1.53,(Spec.ROOF+11.883)*.5,Spec.ROOF-11.883]]:
        var shape:=CylinderShape3D.new()
        shape.radius=row[0]
        shape.height=row[2]
        var body:=CollisionShape3D.new()
        body.shape=shape
        body.position=Vector3.UP*row[1]
        base.add_child(body)
    batch("Footing",203.)
    # The rails are straight and extend above the landing. Every rung
    # clears the widest part of the shell, including the lip of the lid.
    for side: float in [-1.,1.]:
        var x:=side*Spec.RAIL
        rod("oil",Vector3(x,-.131,Spec.LADDER),Vector3(x,Spec.RAIL_END,Spec.LADDER),.026,8)
        box("grit",Vector3(x,-.125,Spec.LADDER),Vector3(.198,.235,.232))
        for h2: float in [.159,3.54,7.11,10.76,12.19,15.97]:
            var z:=.516 if h2<11.2 else 1.466
            rod("oil",Vector3(x,h2,z),Vector3(x,h2,Spec.LADDER),.025,6)
            if z<1. and h2>1.:
                rod("oil",Vector3(x,h2-.567,z),Vector3(x,h2,Spec.LADDER),.019,6)
        rod("oil",Vector3(x,Spec.RAIL_END,Spec.LADDER),Vector3(x,Spec.RAIL_END,1.266),.026,8)
        rod("oil",Vector3(x,Spec.RAIL_END,1.266),Vector3(x,Spec.ROOF,1.266),.026,8)
    for i in Spec.RUNG_COUNT:
        var y:=Spec.FIRST_RUNG+i*Spec.PITCH
        rod("oil",Vector3(-Spec.RAIL,y,Spec.LADDER),Vector3(Spec.RAIL,y,Spec.LADDER),.019,8)
    # Narrow toe plate bridges the last 28 cm to the tank. Collision ends
    # at deck level, so the capsule can pass between the raised handholds.
    box("oil",Vector3(0,Spec.ROOF-.024,1.583),Vector3(.589,.048,.508))
    solid("Ladder",Vector3(0,Spec.ROOF*.5,Spec.LADDER),Vector3(.575,Spec.ROOF-.01,.055))
    solid("Threshold",Vector3(0,Spec.ROOF-.024,1.583),Vector3(.589,.048,.508))
    batch("ServiceLadder",219.)

func _switchgear() -> void:
    block("brick",Vector3(0,1.587,0),Vector3(6.135,3.869,4.571))
    box("ash",Vector3(0,3.56,0),Vector3(6.537,.219,4.953))
    for s: float in [-1.,1.]:
        box("teal",Vector3(s*1.439,1.163,2.318),Vector3(2.2,2.391,.133))
        for i in 8:
            box("oil",Vector3(s*1.437,.258+i*.082,2.389),Vector3(1.143,.044,.045))
        for z: float in [-1.81,1.781]:
            box("grit",Vector3(s*2.54,4.32,z),Vector3(.202,2.71,.218))
            rod("oil",Vector3(s*2.54,5.439,-1.877),Vector3(s*2.54,5.439,1.877),.047)
        for i in 4:
            var p:=Vector3(s*2.54,5.402,-1.427+i*.946)
            rod("rust",p,p+Vector3.UP*.792,.036)
            for j in 5: cylinder("enamel",p+Vector3.UP*(.191+j*.107),.102,.058)
            rod("oil",p+Vector3.UP*.706,Vector3(s*.311,4.271,p.z),.013,5)
    box("ochre",Vector3(.0,2.753,2.339),Vector3(1.401,.404,.044))
    text3("10 кВ",Vector3(0,2.765,2.369),.23,"25182a")
    batch("Transformers",321.)
