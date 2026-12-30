extends SceneTree
## Regenerate from the project root with Godot --headless --script
## res://tools/art/bake_station_fixtures.gd. No generation runs in play.
const Model = preload("res://tools/art/fixture_mesh.gd")
const IRON := Color(0.22,0.245,0.26,0.72)
const STEEL := Color(0.61,0.64,0.65,0.42)
const CHROME := Color(0.84,0.86,0.86,0.18)
const BRASS := Color(0.81,0.64,0.40,0.38)
const INK := Color(0.12,0.145,0.18)
const BODY := Color(0.33,0.43,0.49)
const LIP := Color(0.478,0.523,0.541)
const PORCELAIN := Color(0.90,0.887,0.826,0.75)
const CREAM := Color(0.806,0.776,0.689)

func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/fixtures"))
    _surface_tile()
    _heater()
    _shelves()
    _desk("dispatch_frame",1.05,0.28)
    _desk("records_frame",0.80,0.255)
    _kitchen()
    _basin()
    _pen()
    _door("office_door",1.35,2.15,0.05,1,true)
    _door("washroom_door",1.35,2.15,0.05,1,false)
    _door("service_door",1.29,2.12,0.07,1,false)
    _door("entry_left",0.837,2.16,0.07,1,true,true)
    _door("entry_right",0.837,2.16,0.07,-1,true,true)
    _trim()
    quit()

# One small, seamless data tile. Red is paint variation, green is grain,
# blue is a distribution of hairline scuffs on painted furniture.
func _surface_tile() -> void:
    var image := Image.create(128,128,false,Image.FORMAT_RGB8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 724
    var lines := PackedFloat32Array()
    for i in 128:
        lines.append(rng.randf_range(-0.17,0.17))
    for y in 128:
        var v := TAU*y/128.0
        for x in 128:
            var u := TAU*x/128.0
            var paint := 0.5+0.11*cos(3*u+sin(2*v))+0.09*sin(4*v-u)+rng.randf_range(-0.18,0.18)
            var grain := u*10+1.1*cos(v+u)+0.6*sin(2*v+u)
            var g := 0.52+0.16*sin(grain)+0.08*cos(3.0*grain)+lines[posmod(x+roundi(sin(v+u)),128)]
            var scuff := 0.65 if rng.randf()<0.009 else 0.0
            image.set_pixel(x,y,Color(paint,g,scuff))
    image.generate_mipmaps()
    var tile := ImageTexture.create_from_image(image)
    ResourceSaver.save(tile,"res://assets/models/fixtures/finish_tile.res",ResourceSaver.FLAG_COMPRESS)

# Floor datum under the middle of the run. Back wall at Z=0, front at +Z.
func _heater() -> void:
    var m := Model.new()
    var ivory := Color(0.84,0.811,0.726)
    var shadow := Color(0.50,0.48,0.427)
    var collar := Color(0.68,0.65,0.57)
    for y: float in [0.17,0.68]:
        m.tube(Vector3(-0.813,y,0.134),Vector3(0.813,y,0.134),0.032,shadow,12)
    for i in 17:
        var x := (i-8)*0.091
        var coat := ivory.darkened([0.0,0.043,0.012,0.032,0.0][i%5])
        # Each section is a pair of cast columns joining two rounded tanks.
        for y: float in [0.17,0.68]:
            var p := Vector3(x,y,0.134)
            m.turn(p,[[-0.056,0,0],[-0.055,0.018,0.046],[-0.034,0.035,0.074],[0.0,0.04,0.082],[0.034,0.035,0.074],[0.055,0.018,0.046],[0.056,0,0]],coat,12)
            m.tube(p-Vector3.RIGHT*0.041,p+Vector3.RIGHT*0.041,0.038,collar,12)
        for z: float in [0.088,0.18]:
            m.turn(Vector3(x,0,z),[[0.166,0.033,0.03],[0.216,0.031,0.032],[0.249,0.022,0.026],[0.596,0.022,0.026],[0.632,0.031,0.032],[0.68,0.033,0.03]],coat if z>0.1 else collar,10)
        if i in [1,15]:
            for z: float in [0.075,0.193]:
                m.turn(Vector3(x,0,z),[[0,0.042,0.031],[0.017,0.042,0.031],[0.028,0.029,0.021],[0.102,0.023,0.024],[0.167,0.034,0.032]],collar,10)
        if i in [3,13]:
            m.block(Vector3(x,0.565,0.034),Vector3(0.044,0.15,0.068),IRON,0.005)
    for s: float in [-1.0,1.0]:
        var x := s*0.872
        var h := 0.68 if s>0 else 0.17
        var y := 0.85-h
        var p := Vector3(x,h,0.134)
        m.tube(Vector3(s*0.773,y,0.134),Vector3(s*0.821,y,0.134),0.041,collar,6,-1.0,true)
        m.tube(Vector3(s*0.818,y,0.134),Vector3(s*0.825,y,0.134),0.026,STEEL,8)
        m.tube(p-Vector3.RIGHT*s*0.081,p,0.021,BRASS)
        m.tube(p-Vector3.RIGHT*s*0.068,p-Vector3.RIGHT*s*0.04,0.032,BRASS,6,-1.0,true)
        m.tube(Vector3(x,0,0.134),p,0.017,collar,12)
        for at in [0.0,0.026,h-0.056,h-0.029]:
            m.tube(Vector3(x,at,0.134),Vector3(x,at+0.018,0.134),0.042 if at==0 else 0.024,IRON if at<0.04 else BRASS)
        m.tube(p-Vector3.UP*0.034,p+Vector3.UP*0.027,0.031,BRASS,8)
    # Handwheel and visible spindle on the feed side.
    var wheel := Vector3(0.872,0.68,0.208)
    var oxide := Color(0.60,0.245,0.151)
    m.tube(wheel-Vector3.BACK*0.074,wheel,0.013,STEEL)
    for i in 24:
        var p := Vector3(cos(i*TAU/24),sin(i*TAU/24),0.0)*0.06
        var q := p.rotated(Vector3.BACK,TAU/24)
        m.tube(wheel+p,wheel+q,0.009,oxide,7)
        if i%6==0:
            m.tube(wheel,wheel+p,0.0065,oxide,6)
    m.tube(wheel-Vector3.BACK*0.01,wheel+Vector3.BACK*0.016,0.016,BRASS,6,-1.0,true)
    m.save("cast_iron_radiator")

func _shelves() -> void:
    var m := Model.new()
    var frame := Color(0.42,0.45,0.47)
    var shelf := Color(0.63,0.641,0.615)
    m.block(Vector3(0,0.99,-0.234),Vector3(1.73,1.98,0.037),Color(0.31,0.349,0.367),0.005)
    for s: float in [-1.0,1.0]:
        var x := s*0.845
        m.block(Vector3(x,0.99,0),Vector3(0.044,1.98,0.488),frame,0.006)
        m.block(Vector3(x,0.99,0.23),Vector3(0.060,1.98,0.045),LIP,0.005)
        for z: float in [-0.2,0.2]:
            m.block(Vector3(x,0.024,z),Vector3(0.073,0.048,0.091),IRON,0.004)
        for i in 30:
            m.block(Vector3(x,0.097+0.062*i,0.253),Vector3(0.009,0.023,0.002),IRON)
    for i in 4:
        var y := 0.22+0.53*i
        m.block(Vector3(0,y,0),Vector3(1.65,0.056,0.486),shelf,0.005)
        m.block(Vector3(0,y-0.019,0.243),Vector3(1.64,0.021,0.009),frame,0.003)
        for s: float in [-1.0,1.0]:
            m.block(Vector3(s*0.814,y-0.025,0.251),Vector3(0.115,0.11,0.012),frame,0.004)
            for dy: float in [0.0,-0.061]:
                m.tube(Vector3(s*0.838,y+dy,0.257),Vector3(s*0.838,y+dy,0.266),0.012,STEEL,6,-1.0,true)
        if i<3:
            # Baked occlusion along the folds where the shelf meets the back.
            m.block(Vector3(0,y+0.044,-0.212),Vector3(1.644,0.037,0.019),IRON)
    m.save("archive_rack")

func _pen() -> void:
    var m := Model.new()
    var ink := Color(0.128,0.203,0.29,0.58)
    m.tube(Vector3(0,0,-0.071),Vector3(0,0,0.044),0.0058,ink)
    m.tube(Vector3(0,0,0.044),Vector3(0,0,0.055),0.006,BRASS)
    m.tube(Vector3(0,0,0.055),Vector3(0,0,0.071),0.0058,STEEL,12,0.001)
    m.tube(Vector3(0,0,-0.074),Vector3(0,0,-0.032),0.0065,ink)
    m.tube(Vector3(0,0,-0.076),Vector3(0,0,-0.071),0.0066,BRASS)
    m.block(Vector3(0,0.0066,-0.055),Vector3(0.0034,0.0021,0.036),BRASS,0.0006)
    m.save("ballpoint")

# Pedestal basin with a continuous rolled rim and sloping bowl.
func _basin() -> void:
    var m := Model.new()
    m.turn(Vector3.ZERO,[[0,0.171,0.173],[0.026,0.171,0.173],[0.045,0.158,0.159],[0.077,0.120,0.124],[0.13,0.105,0.11],[0.51,0.093,0.10],[0.59,0.115,0.128],[0.675,0.202,0.178]],PORCELAIN,20)
    m.turn(Vector3.ZERO,[
        [0.61,0.08,0.094],[0.637,0.175,0.157],[0.666,0.241,0.197,0,0.81],
        [0.707,0.306,0.23,0,0.70],[0.766,0.369,0.268,0,0.58],
        [0.813,0.39,0.28,0,0.50],[0.837,0.395,0.286,0,0.5],
        [0.86,0.395,0.286,0,0.5],[0.871,0.385,0.277,0,0.5],
        [0.871,0.352,0.217,0.034,0.65],[0.862,0.324,0.198,0.043,0.76],
        [0.844,0.31,0.185,0.044,0.82],[0.789,0.282,0.16,0.043,0.95],
        [0.733,0.23,0.13,0.04],[0.706,0.163,0.094,0.036],
        [0.694,0.091,0.062,0.028],[0.689,0.022,0.022,0.02]
    ], PORCELAIN,40)
    m.block(Vector3(0,0.884,-0.266),Vector3(0.64,0.068,0.036),PORCELAIN,0.009)
    m.tube(Vector3(0,0.68,0.02),Vector3(0,0.692,0.02),0.036,STEEL,24)
    m.tube(Vector3(0,0.692,0.02),Vector3(0,0.693,0.02),0.025,IRON,20)
    for i in 3:
        var v := Vector3.RIGHT.rotated(Vector3.UP,PI*i/3)*0.025
        var center := Vector3(0,0.694,0.02)
        m.tube(center-v,center+v,0.002,STEEL,6)
    var root_at := Vector3(0,0.871,-0.192)
    m.tube(root_at,root_at+Vector3.UP*0.018,0.04,STEEL,16,0.033)
    m.tube(root_at+Vector3.UP*0.018,root_at+Vector3.UP*0.131,0.022,CHROME,16,0.016)
    m.tube(root_at+Vector3.UP*0.106,root_at+Vector3.UP*0.126,0.019,STEEL)
    for i in 14:
        var v := Vector3.FORWARD.rotated(Vector3.RIGHT,i*PI/14.0)*0.09
        var center := root_at+Vector3(0,0.13,0.09)
        m.tube(center+v,center+v.rotated(Vector3.RIGHT,PI/14.0),0.015,CHROME,12)
    var outlet := root_at+Vector3(0,0.132,0.18)
    m.tube(outlet,outlet-Vector3.UP*0.025,0.017,STEEL,14)
    m.tube(outlet-Vector3.UP*0.025,outlet-Vector3.UP*0.03,0.014,IRON)
    for s: float in [-1.0,1.0]:
        var tap := root_at+Vector3.RIGHT*s*0.145
        m.tube(tap,tap+Vector3.UP*0.025,0.036,STEEL,16,0.023)
        m.tube(tap+Vector3.UP*0.021,tap+Vector3.UP*0.062,0.015,CHROME)
        tap.y += 0.062
        for dir in [Vector3.RIGHT,Vector3.BACK]:
            m.tube(tap-dir*0.047,tap+dir*0.047,0.0095,CHROME)
        m.tube(tap-Vector3.UP*0.014,tap+Vector3.UP*0.014,0.017,STEEL)
        m.tube(tap+Vector3.UP*0.014,tap+Vector3.UP*0.016,0.012,Color(0.61,0.21,0.12) if s<0 else BODY)
    m.save("porcelain_basin")

# A true opening in the leaf, surrounded by stepped glazing beads or a
# floating raised field. Each face has a reveal, painted edge and inner bead.
func _panel(m: Model,x: float,y: float,w: float,h: float,d: float,paint: Color,glass:=false) -> void:
    if not glass:
        m.block(Vector3(x,y,0),Vector3(w,h,d*0.49),paint.darkened(0.2),0.003)
        m.block(Vector3(x,y,0),Vector3(w-0.125,h-0.125,d*0.84),paint,0.016)
    for side: float in [-1.0,1.0]:
        var z := side*d*0.5
        for i in 3:
            var width: float = [0.016,0.016,0.009][i]
            var inset: float = [0.0,0.015,0.029][i]
            var a := w-2.0*inset
            var b := h-2.0*inset
            var color: Color = [paint.lightened(0.22),paint.lightened(0.085),paint.darkened(0.44)][i]
            var depth: float = [0.023,0.018,0.012][i]
            var cz := z+side*(0.004-i*0.005)
            for s: float in [-1.0,1.0]:
                m.block(Vector3(x+s*(a-width)*0.5,y,cz),Vector3(width,b,depth),color,0.002)
                m.block(Vector3(x,y+s*(b-width)*0.5,cz),Vector3(a-2*width,width,depth),color,0.002)

func _hardware(m: Model,w: float,h: float,d: float,hand: int,entry: bool) -> void:
    var hinge := -hand*w*0.5
    for y: float in [-0.79,0.0,0.79]:
        var p := Vector3(hinge+hand*0.004,y,0)
        m.tube(p-Vector3.UP*0.084,p+Vector3.UP*0.084,0.016,IRON)
        for j in 3:
            m.tube(p+Vector3.UP*(-0.076+0.052*j),p+Vector3.UP*(-0.031+0.052*j),0.017,STEEL)
    for s: float in [-1.0,1.0]:
        var out := Vector3.BACK*s
        var bolt := Vector3(hand*(w*0.5-(0.076 if entry else 0.092)),-0.051,s*d*0.5)
        var bar := -hand*Vector3.RIGHT
        var trim := BRASS if entry else STEEL
        m.block(bolt-Vector3.UP*0.052+out*0.004,Vector3(0.068,0.234,0.012),IRON,0.006)
        m.block(bolt-Vector3.UP*0.052+out*0.012,Vector3(0.058,0.218,0.01),trim,0.004)
        for dy: float in [0.041,-0.143]:
            m.tube(bolt+Vector3.UP*dy+out*0.016,bolt+Vector3.UP*dy+out*0.019,0.004,IRON,8)
        var key := bolt-Vector3.UP*0.093
        m.tube(key+out*0.016,key+out*0.022,0.019,IRON)
        m.tube(key+out*0.022,key+out*0.026,0.014,BRASS)
        m.block(key+out*0.0265,Vector3(0.003,0.017,0.002),INK)
        m.tube(bolt+out*0.015,bolt+out*0.026,0.023,IRON,16)
        m.tube(bolt+out*0.024,bolt+out*0.072,0.014,trim,16)
        var handle := bolt+out*0.071
        if entry:
            var top := bolt+Vector3.UP*0.348
            m.tube(top,top+out*0.021,0.032,BRASS)
            m.tube(top+out*0.021,top+out*0.072,0.014,BRASS)
            m.tube(handle-Vector3.UP*0.025,handle+Vector3.UP*0.372,0.018,trim,16)
            m.tube(handle+Vector3.UP*0.044,handle+Vector3.UP*0.304,0.019,IRON,16)
        else:
            m.tube(handle-bar*0.012,handle+bar*0.14,0.015,CHROME)
            m.tube(handle+bar*0.026,handle+bar*0.128,0.017,IRON)
            m.tube(handle+bar*0.129,handle+bar*0.144,0.016,BRASS)
        var kick := Vector3(0,0.116-h*0.5,s*(d*0.5+0.003))
        m.block(kick,Vector3(w-0.067,0.156,0.007),Color(0.44,0.468,0.477,0.6),0.003)
        for x: float in [-1.0,0.0,1.0]:
            for y: float in [-0.05,0.05]:
                var screw := kick+Vector3(x*(w*0.5-0.061),y,0)
                m.tube(screw+out*0.003,screw+out*0.006,0.006,IRON,8)

func _door(stem: String,w: float,h: float,d: float,hand: int,glazed: bool,entry:=false) -> void:
    var m := Model.new()
    var paint := Color(0.281,0.371,0.447) if entry else Color(0.401,0.468,0.508)
    if not glazed:
        paint = Color(0.385,0.446,0.51) if stem=="service_door" else Color(0.64,0.663,0.652)
    var stile := 0.128 if entry else 0.156
    var span := w-stile*2.0
    var half := h*0.5
    var top := half-0.135
    var bottom := 0.249-half
    for s: float in [-1.0,1.0]:
        m.block(Vector3(s*(w-stile)/2.0,0,0),Vector3(stile,h,d),paint,0.004)
    for r in [[top,half],[-0.17,0.106],[-half,bottom]]:
        m.block(Vector3(0,(r[0]+r[1])*0.5,0),Vector3(span,r[1]-r[0],d),paint,0.003)
    var lower := (bottom-0.17)*0.5
    if entry:
        _panel(m,0,lower,span,-0.17-bottom,d,paint)
    else:
        m.block(Vector3(0,lower,0),Vector3(0.08,-0.17-bottom,d),paint,0.003)
        for s: float in [-1.0,1.0]:
            _panel(m,s*(span+0.08)*0.25,lower,(span-0.08)*0.5,-0.17-bottom,d,paint)
    var upper := (0.106+top)*0.5
    _panel(m,0,upper,span,top-0.106,d,paint,glazed)
    if glazed:
        var panes := 2 if entry else 3
        for i in range(1,panes):
            m.block(Vector3(span*(float(i)/panes-0.5),upper,0),Vector3(0.036,top-0.16,d),paint.lightened(0.10),0.003)
        m.block(Vector3(0,top-0.222,0),Vector3(span-0.057,0.038,d+0.004),paint.lightened(0.13),0.004)
    if not entry:
        for s: float in [-1.0,1.0]:
            var p := Vector3(0,-0.017,s*(d*0.5+0.004))
            m.block(p,Vector3(0.369,0.104,0.010),BRASS,0.004)
            m.block(p+Vector3.BACK*s*0.006,Vector3(0.354,0.09,0.005),INK,0.002)
            for dx: float in [-0.157,0.157]:
                var pin := p+Vector3.RIGHT*dx
                m.tube(pin+Vector3.BACK*s*0.008,pin+Vector3.BACK*s*0.011,0.004,BRASS,8)
    _hardware(m,w,h,d,hand,entry)
    m.save(stem)

func _trim() -> void:
    var frame := Model.new()
    # Two-sided casing around a 1.35 m leaf. Origin at centre of threshold.
    for side: float in [-1.0,1.0]:
        for s: float in [-1.0,1.0]:
            frame.block(Vector3(0.721*s,1.108,0.097*side),Vector3(0.083,2.216,0.036),CREAM,0.005)
            frame.block(Vector3(0.692*s,1.104,0.116*side),Vector3(0.024,2.208,0.02),Color(0.91,0.878,0.793),0.003)
        frame.block(Vector3(0,2.252,0.097*side),Vector3(1.53,0.085,0.036),CREAM,0.005)
        frame.block(Vector3(0,2.209,0.116*side),Vector3(1.404,0.022,0.020),Color(0.91,0.878,0.793),0.003)
    frame.block(Vector3(0,2.219,0),Vector3(1.36,0.048,0.17),BODY,0.003)
    frame.save("door_casing")
    var counter := Model.new()
    for x: float in [-1.666,-0.55,0.55,1.666]:
        counter.block(Vector3(x,0.537,0.494),Vector3(0.044,0.69,0.021),LIP,0.004)
    for y: float in [0.188,0.865]:
        counter.block(Vector3(0,y,0.498),Vector3(3.38,0.04,0.019),LIP,0.003)
    counter.block(Vector3(0,0.104,0.422),Vector3(3.319,0.173,0.052),IRON,0.004)
    counter.block(Vector3(0,0.833,0.514),Vector3(3.33,0.009,0.012),BRASS,0.002)
    counter.save("counter_trim")

func _pull(m: Model,at: Vector3) -> void:
    for side: float in [-1.0,1.0]:
        var p := at+Vector3.RIGHT*side*0.065
        m.tube(p,p+Vector3.BACK*0.008,0.015,IRON,10)
        m.tube(p+Vector3.BACK*0.008,p+Vector3.BACK*0.032,0.008,STEEL,8)
    m.tube(at+Vector3(-0.073,0,0.032),at+Vector3(0.073,0,0.032),0.01,STEEL,10)

func _desk(stem: String,x: float,z: float) -> void:
    var m := Model.new()
    var graphite := Color(0.324,0.355,0.387)
    var edge := Color(0.41,0.445,0.463)
    for side: float in [-1.0,1.0]:
        for end: float in [-1.0,1.0]:
            var p := Vector3(side*x,0,end*z)
            m.block(p+Vector3.UP*0.448,Vector3(0.062,0.88,0.062),graphite,0.005)
            m.block(p+Vector3.UP*0.03,Vector3(0.068,0.06,0.068),IRON,0.004)
            m.block(p+Vector3.UP*0.064,Vector3(0.066,0.01,0.066),STEEL,0.002)
            m.block(p+Vector3.UP*0.854,Vector3(0.082,0.069,0.082),edge,0.005)
        m.block(Vector3(x*side,0.825,0),Vector3(0.054,0.13,2*z-0.053),edge,0.004)
        m.block(Vector3(0,0.854,z*side),Vector3(2*x-0.055,0.07,0.043),graphite,0.004)
        m.block(Vector3(x*side,0.25,0),Vector3(0.036,0.043,2*z-0.05),graphite,0.004)
    m.block(Vector3(0,0.731,-z),Vector3(2*x-0.052,0.184,0.034),graphite,0.006)
    var cx := x-0.269
    m.block(Vector3(cx,0.647,0),Vector3(0.441,0.358,z*2.0),graphite,0.006)
    for i in 2:
        var p := Vector3(cx,0.56+i*0.169,z+0.014)
        m.block(p, Vector3(0.416,0.158,0.028),LIP,0.006)
        _pull(m,p+Vector3(0,0.016,0.013))
    m.save(stem)

func _kitchen() -> void:
    var m := Model.new()
    var lacquer := Color(0.671,0.673,0.64)
    m.block(Vector3(0,0.049,0),Vector3(1.938,0.098,0.518),IRON,0.007)
    m.block(Vector3(0,0.489,-0.013),Vector3(2,0.79,0.577),Color(0.415,0.442,0.436),0.005)
    for i in 4:
        var x := (i-1.5)*0.496
        m.block(Vector3(x,0.489,0.289),Vector3(0.489,0.762,0.028),lacquer,0.005)
        _pull(m,Vector3(x+0.118*(1 if i%2==0 else -1),0.787,0.302))
    for side: float in [-1.0,1.0]:
        m.block(Vector3(side*1.002,0.489,-0.013),Vector3(0.012,0.78,0.568),lacquer,0.004)
    m.save("staff_cabinet")
