@tool
extends RefCounted
## Handmade details of the dairy household. No added storage, scripts on
## objects, walk obstacles, light sources or changes to the plan's openings.

static func build(kit) -> void:
    _weaving(kit)
    _runner(kit)
    _clock(kit)
    _picture(kit)
    _splashback(kit)
    _number(kit)

static func _diamond(kit, yarn: String, p: Vector3, w: float, h: float) -> void:
    var across := Vector3.BACK * w
    var up := Vector3.UP * h
    kit.quad(yarn,p-across,p+up,p+across,p-up,Vector3.RIGHT)

static func _weaving(kit) -> void:
    # The kilim hangs on a thin rod above the divan. Three eight-point stars
    # repeat the diamonds of the carpenter's front door in different yarns.
    var c := Vector3(0.018,1.527,6.965)
    kit.rod("walnut",c+Vector3(0,0.592,-1.081),c+Vector3(0,0.592,1.081),0.013)
    for side: float in [-1.0,1.0]:
        var hook := c+Vector3(0,0.592,side*1.02)
        kit.rod("brass",hook-Vector3.RIGHT*0.018,hook+Vector3.RIGHT*0.019,0.007)
        kit.ellipsoid("oak",hook+Vector3.BACK*(side*0.062),Vector3.ONE*0.024,Vector3.ZERO,8)
    for index in 10:
        kit.box("wine",c+Vector3(0.006,0.567,-0.945+index*0.21),Vector3(0.023,0.078,0.045))
    kit.box("navy",c,Vector3(0.008,1.100,2.0))
    for band in [["sand",0.005,0.970,0.520],["wine",0.006,0.957,0.507],
            ["sand",0.007,0.873,0.426],["navy",0.008,0.861,0.414],["wine",0.009,0.837,0.390]]:
        var p := c+Vector3.RIGHT*float(band[1])
        var d := Vector3.BACK*float(band[2])
        var h := Vector3.UP*float(band[3])
        kit.quad(band[0],p-d-h,p+d-h,p+d+h,p-d+h,Vector3.RIGHT)
    for side: float in [-1.0,1.0]:
        for i in range(-9,10):
            var p := c+Vector3(0.008,side*0.466,i*0.10)
            _diamond(kit,"flax",p,0.043,0.028)
            _diamond(kit,"navy" if i%2 else "teal",p+Vector3.RIGHT*0.001,0.023,0.016)
        for i in range(-4,5):
            _diamond(kit,"flax",c+Vector3(0.008,i*0.095,side*0.914),0.028,0.036)
        for i in [-1,1]:
            _diamond(kit,"navy",c+Vector3(0.010,side*0.265,i*0.27),0.132,0.104)
            _diamond(kit,"sand",c+Vector3(0.011,side*0.265,i*0.27),0.071,0.062)
    for i in range(-1,2):
        var p := c+Vector3(0.010,0,i*0.536)
        _diamond(kit,"navy",p,0.264,0.362)
        _diamond(kit,"sand",p+Vector3.RIGHT*0.001,0.235,0.322)
        _diamond(kit,"teal" if i == 0 else "wine",p+Vector3.RIGHT*0.002,0.205,0.282)
        for j in 8:
            var tip := Vector3.UP.rotated(Vector3.RIGHT,j*PI/4.0)*0.162
            var across := Vector3.RIGHT.cross(tip)*0.305
            var at := p+Vector3.RIGHT*0.003
            kit.quad("flax",at,at+tip*0.51-across,at+tip,at+tip*0.51+across,Vector3.RIGHT)
        _diamond(kit,"navy",p+Vector3.RIGHT*0.004,0.069,0.077)
        _diamond(kit,"wine",p+Vector3.RIGHT*0.005,0.039,0.045)
    for i in 81:
        var p := c+Vector3(0,-0.545,0.0245*(i-40))
        var fall := Vector3(0.003,-0.054-0.009*sin(float(i)),0.007*sin(i*1.82))
        kit.quad("sand" if i%3 else "flax",p,p+Vector3.BACK*0.011,p+fall+Vector3.BACK*0.01,p+fall,Vector3.RIGHT)

static func _runner(kit) -> void:
    # Broad and narrow strips from old shirts sewn into a flat rag runner.
    var end := 0.182
    var strip := 0
    while end < 2.08:
        var finish := minf(end + [0.029,0.063,0.025,0.029,0.076,0.020][strip%6],2.08)
        var c := Vector3((finish+end)*0.5,0.004,1.594)
        var x := Vector3.RIGHT*(finish-end)*0.5
        var z := Vector3.BACK*0.342
        var yarn: String = ["wine","sand","navy","flax","wine","teal","sand","wine","sand","navy","sand","flax"][strip%12]
        kit.quad(yarn,c-x-z,c+x-z,c+x+z,c-x+z,Vector3.UP)
        strip += 1
        end = finish
    for side: float in [-1.0,1.0]:
        kit.box("wine",Vector3(1.131,0.002,1.594+side*0.35),Vector3(1.898,0.004,0.016))
        var x := 0.182 if side < 0 else 2.08
        for i in 32:
            var tab := Vector3(x,0.003,1.258+i*0.021)
            var tip := tab+Vector3(side*0.044,-0.001,0.005*sin(i))
            kit.quad("flax",tab,tab+Vector3.BACK*0.011,tip+Vector3.BACK*0.014,tip,Vector3.UP)

static func _clock(kit) -> void:
    # The stopped clock reads 05:10, when the first cup was poured.
    var p := Vector3(0,1.76,4.77)
    var turn := Vector3(0,0,PI*0.5)
    kit.round_box("walnut",p+Vector3(0.04,-0.065,0),Vector3(0.078,0.536,0.384),0.023)
    kit.round_box("darkwood",p+Vector3(0.081,-0.239,0),Vector3(0.010,0.137,0.205),0.004)
    kit.rod("brass",p+Vector3(0.09,-0.18,0),p+Vector3(0.09,-0.26,0),0.006)
    kit.cylinder("brass",p+Vector3(0.09,-0.254,0),0.040,0.012,turn,20)
    kit.cylinder("brass",p+Vector3.RIGHT*0.083,0.177,0.020,turn,36)
    kit.cylinder("cream",p+Vector3.RIGHT*0.093,0.164,0.008,turn,36)
    for index in 12:
        var angle := -TAU*index/12.0
        var d := Vector3.UP.rotated(Vector3.RIGHT,angle)
        var size := 0.029 if index%3 == 0 else 0.016
        kit.box("darkwood",p+Vector3.RIGHT*0.098+d*(0.15-size*0.5),Vector3(0.002,size,0.009),Vector3(angle,0,0))
    p += Vector3.RIGHT*0.103
    kit.rod("black",p,p+Vector3.UP.rotated(Vector3.RIGHT,-PI/3)*0.130,0.004)
    kit.rod("black",p,p+Vector3.UP.rotated(Vector3.RIGHT,-31*PI/36)*0.085,0.007)
    kit.cylinder("brass",p,0.015,0.012,turn)

static func _picture(kit) -> void:
    # A small framed block print of the valley, centred between the pillows.
    var p := Vector3(0.021,1.59,1.607)
    kit.round_box("walnut",p,Vector3(0.037,0.492,0.782),0.009)
    kit.box("brass",p+Vector3.RIGHT*0.020,Vector3(0.005,0.435,0.725))
    kit.box("paper",p+Vector3.RIGHT*0.023,Vector3(0.004,0.424,0.714))
    kit.box("sky",p+Vector3.RIGHT*0.026,Vector3(0.003,0.32,0.609))
    kit.cylinder("cream",p+Vector3(0.028,0.064,0.13),0.048,0.002,Vector3(0,0,PI/2),20)
    var slopes := [
        ["teal",[-0.032,0.002,0.034,-0.036,-0.013,0.049,0.030,0.091,0.04]],
        ["navy",[0.053,0.047,0.017,-0.061,-0.070,-0.030,-0.058,0.002,-0.006]],
        ["sand",[-0.051,-0.079,-0.085,-0.082,-0.094,-0.090,-0.080,-0.063,-0.045]],
        ["ochre",[-0.083,-0.098,-0.119,-0.122,-0.102,-0.104,-0.121,-0.099,-0.104]]
    ]
    for i in slopes.size():
        var line: Array = slopes[i][1]
        for j in 8:
            var a := p+Vector3(0.030+i*0.001,-0.160,0.076*(j-4))
            var b := a+Vector3.BACK*0.076
            kit.quad(slopes[i][0],a,b,b+Vector3.UP*(0.16+line[j+1]),a+Vector3.UP*(0.16+line[j]),Vector3.RIGHT)
    p += Vector3(0.034,-0.075,0.143)
    kit.box("cream",p,Vector3(0.002,0.045,0.084))
    kit.tri("wine",p+Vector3(0.002,0.021,-0.057),p+Vector3(0.002,0.021,0.057),
            p+Vector3(0.002,0.058,0.012),Vector3.RIGHT)
    kit.box("walnut",p+Vector3(0.002,-0.008,-0.02),Vector3(0.002,0.029,0.014))
    kit.box("blue",p+Vector3(0.002,0.003,0.019),Vector3(0.002,0.016,0.016))

static func _splashback(kit) -> void:
    # A strip of inexpensive set tiles. Stop before the curtain, the timber
    # sill and the rear of the cooker. The enamel lid can still stand upright.
    kit.box("concrete",Vector3(6.997,1.27,2.451),Vector3(0.006,0.824,0.968))
    for i in 7:
        var z := 2.037 + i*0.138
        for j in 6:
            var y := 0.927+j*0.138
            var tile := "c07_sage" if j == 5 else "c07_mist" if (i+3*j)%5 == 1 else "tile"
            kit.box(tile,Vector3(6.991,y,z),Vector3(0.006,0.135,0.135))
            if j == 5 and i%2 == 1:
                var p := Vector3(6.987,y,z)
                kit.quad("cream",p-Vector3.UP*0.047,p-Vector3.BACK*0.047,p+Vector3.UP*0.047,p+Vector3.BACK*0.047,Vector3.LEFT)
                p.x -= 0.001
                kit.quad("blue",p-Vector3.UP*0.026,p-Vector3.BACK*0.026,p+Vector3.UP*0.026,p+Vector3.BACK*0.026,Vector3.LEFT)
    kit.rod("iron",Vector3(6.91,1.76,2.043),Vector3(6.91,1.76,2.86),0.010)
    for z: float in [2.063,2.84]:
        kit.rod("iron",Vector3(6.905,1.76,z),Vector3(7.0,1.76,z),0.012)
    # Two nested saucepan lids, a long ladle and a beech spoon.
    for i in 2:
        var z := 2.446+i*0.235
        var p := Vector3(6.889,1.544,z)
        var turn := Vector3(0,0,PI*0.5)
        kit.rod("iron",p,p+Vector3(0.012,0.226,0),0.008)
        kit.cylinder("blue",p,0.095+0.012*i,0.020,turn,24)
        kit.ellipsoid("enamel",p,Vector3(0.027,0.091+0.012*i,0.091+0.012*i),Vector3.ZERO,16)
        kit.cylinder("black",p-Vector3.RIGHT*0.037,0.022,0.028,turn)
    for i in 2:
        var z := 2.128+i*0.142
        var metal := "oak" if i == 0 else "tin"
        var p := Vector3(6.908,1.769,z)
        kit.rod("iron",p,p-Vector3.RIGHT*0.022,0.006)
        kit.rod(metal,p-Vector3.RIGHT*0.022,p+Vector3(-0.021,-0.269,0.026),0.009)
        var size := Vector3(0.015,0.056,0.031) if i == 0 else Vector3(0.046,0.052,0.054)
        kit.ellipsoid(metal,p+Vector3(-0.022,-0.289,0.026),size,Vector3(0.08,0,0),14)

static func _number(kit) -> void:
    # Stamped enamel street number, by the front step.
    var p := Vector3(4.536,1.729,8.407)
    kit.round_box("blue",p,Vector3(0.262,0.232,0.014),0.006)
    kit.box("enamel",p+Vector3.BACK*0.008,Vector3(0.238,0.208,0.003))
    kit.box("blue",p+Vector3.BACK*0.010,Vector3(0.226,0.196,0.003))
    var c := p+Vector3.BACK*0.012
    kit.box("porcelain",c+Vector3(0,0.062,0),Vector3(0.098,0.021,0.003))
    kit.quad("porcelain",c+Vector3(0.025,0.052,0.002),c+Vector3(0.049,0.052,0.002),
            c+Vector3(-0.012,-0.074,0.002),c+Vector3(-0.037,-0.074,0.002),Vector3.BACK)
    for hand: float in [-1.0,1.0]:
        kit.cylinder("tin",c+Vector3(hand*0.097,0,0),0.007,0.006,Vector3(PI*0.5,0,0),8)
