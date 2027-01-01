extends RefCounted
## Unassigned houses. The origin is the rear left inside corner of the
## ground floor. +Z faces the street. Only the floor schedules use cm.
const Palette = preload("res://tools/art/reclamation/village/plans.gd")
const GRADE := -.32
const RISE := 2.8

static func homes() -> Array[Dictionary]:
    return [_watchmaker(), _orchard()]

static func _watchmaker() -> Dictionary:
    var main := {
        "rooms":[
            ["stair",0,0,212,309], ["kitchen",224,0,532,309],
            ["hall",0,321,504,166], ["wash",516,321,240,166],
            ["entry",0,499,260,349], ["work",272,499,484,349]],
        "doors":[
            ["D01","pair","N",48,848,176,25,"a"], ["D02","pair","S",248,-25,176,25,"a"],
            ["D03","open","N",0,309,100,12], ["D04","open","N",259,309,154,12],
            ["D05","leaf","E",504,350,12,98,"a"], ["D06","open","N",61,487,150,12],
            ["D07","open","E",260,552,12,142], ["D08","open","N",324,487,126,12]],
        "windows":[
            ["W01","N",558,135,92,122,"kitchen"], ["W02","E",165,103,103,111,"kitchen"],
            ["W03","E",404,66,157,62,"wash"], ["W04","S",602,144,89,133,"work"],
            ["W05","S",390,126,89,133,"work"], ["W06","W",411,98,107,113,"hall"],
            ["W07","E",689,115,99,123,"work"]],
        "fixtures":[
            ["coat","entry","E",2,542,44,94,""], ["boots","entry","E",3,653,34,90,""],
            ["cold","kitchen","W",693,3,61,60,""], ["sink","kitchen","W",693,64,61,60,""],
            ["worktop","kitchen","W",693,125,61,120,""], ["cooker","kitchen","W",693,246,61,60,""],
            ["pantry","kitchen","N",465,252,134,55,""],
            ["dining","kitchen","S",469,86,122,76,""], ["chair","kitchen","S",493,37,44,44,""],
            ["chair","kitchen","N",475,169,44,44,""], ["chair","kitchen","N",542,169,44,44,""],
            ["basin","wash","W",708,332,46,56,""], ["wc","wash","W",682,424,72,41,""],
            ["desk","work","N",499,781,175,65,""], ["chair","work","S",544,715,44,44,""],
            ["cupboard","work","S",507,501,122,54,""],
            ["sofa","work","W",670,538,84,199,""], ["low","work","W",558,593,49,94,""],
            ["bookcase","work","E",274,706,33,127,""]]}
    var upper := {
        "rooms":[
            ["stair",0,0,212,309], ["bed1",224,0,532,309],
            ["landing",0,321,504,166], ["wash",516,321,240,166],
            ["bed2",0,499,330,349], ["den",342,499,414,349]],
        "doors":[
            ["UD01","open","N",112,309,100,12], ["UD02","leaf","N",258,309,101,12,"a"],
            ["UD03","leaf","E",504,350,12,98,"b"], ["UD04","leaf","S",197,487,100,12,"b"],
            ["UD05","leaf","S",374,487,103,12,"a"]],
        "windows":[
            ["UW01","N",106,101,82,124,"stair"], ["UW02","N",443,134,91,129,"bed1"],
            ["UW03","S",602,140,91,129,"den"], ["UW04","S",136,132,91,129,"bed2"],
            ["UW05","E",404,66,157,62,"wash"], ["UW06","W",671,109,98,119,"bed2"],
            ["UW07","W",411,98,107,113,"landing"], ["UW08","E",649,108,92,127,"den"],
            ["UW09","S",413,104,91,129,"den"]],
        "fixtures":[
            ["double","bed1","W",550,81,201,147,""], ["night","bed1","W",712,33,40,39,""],
            ["night","bed1","W",712,240,40,39,""], ["wardrobe","bed1","E",226,14,62,146,""],
            ["desk","bed1","S",331,3,134,58,""], ["chair","bed1","N",367,68,44,44,""],
            ["chest","bed1","N",379,255,97,52,""],
            ["shower","wash","W",669,400,85,85,""], ["wc","wash","W",682,332,72,41,""],
            ["single","bed2","S",8,503,97,200,"mother"], ["wardrobe","bed2","W",265,657,62,134,""],
            ["desk","bed2","N",61,785,135,60,""], ["chair","bed2","S",112,730,44,44,""],
            ["bookcase","den","S",501,501,189,33,""], ["seat","den","E",351,698,81,78,""],
            ["low","den","E",476,682,49,99,""], ["sofa","den","N",535,758,192,85,""]]}
    var p := _house("T01","The Watchmaker",Vector2(7.56,8.48),0.,main,upper)
    p.material = ["Cream render","Blue timber","Street gable"]
    p.yard = ["hop","fireweed","birch_2"]
    p.item = "desk"
    p.story = Vector2(5.865,8.135)
    p.root = Vector2(6.88,9.26)
    p.growth = [Vector3(6.88,9.26,.236),Vector3(5.88,9.04,.165),Vector3(5.32,9.42,.18),
        Vector3(3.53,9.35,.153),Vector3(4.01,9.12,.18),Vector3(3.7,11.87,.27),
        Vector3(-.88,10.55,.19),Vector3(-.92,6.91,.23),Vector3(-1.08,3.8,.14),
        Vector3(8.34,6.32,.18),Vector3(8.46,5.38,.22),Vector3(8.4,1.93,.23),
        Vector3(6.51,-1.23,.19),Vector3(5.32,-1.42,.31),Vector3(1.2,-.78,.26)]
    p.rubble = [Vector3(6.82,8.91,.16),Vector3(7.24,9.01,.19),Vector3(7.61,8.86,.09)]
    p.path = [Vector2(1.36,6.12),Vector2(1.36,4.04),Vector2(3.36,4.04),Vector2(3.36,1.65)]
    p.exposure = PackedVector2Array([Vector2(6.23,8.73),Vector2(6.48,7.35),
        Vector2(7.12,6.87),Vector2(7.81,7.13),Vector2(7.81,8.73)])
    _finish(p,2,5,1.04)
    return p

static func _orchard() -> Dictionary:
    var main := {
        "rooms":[
            ["wash",0,0,306,309], ["stair",318,0,212,309], ["kitchen",542,0,346,309],
            ["hall",0,321,888,164], ["day",0,497,368,457],
            ["entry",380,497,233,457], ["meals",613,497,275,457]],
        "doors":[
            ["D01","pair","N",406,954,176,25,"a"], ["D02","pair","S",577,-25,176,25,"a"],
            ["D03","leaf","N",176,309,100,12,"b"], ["D04","open","N",318,309,100,12],
            ["D05","open","N",576,309,172,12], ["D06","open","S",181,485,143,12],
            ["D07","open","S",411,485,156,12], ["D08","open","E",368,605,12,163]],
        "windows":[
            ["W01","W",124,78,140,74,"wash"], ["W02","E",156,113,96,120,"kitchen"],
            ["W03","W",412,98,100,116,"hall"], ["W04","S",176,142,90,126,"day"],
            ["W05","W",713,134,91,125,"day"], ["W06","S",734,138,94,122,"meals"],
            ["W07","E",729,138,94,122,"meals"]],
        "fixtures":[
            ["shower","wash","S",5,5,87,87,""], ["wc","wash","S",136,2,42,74,""],
            ["basin","wash","S",228,2,59,45,""], ["cupboard","wash","E",2,176,54,117,"towels"],
            ["cold","kitchen","W",824,3,62,60,""], ["sink","kitchen","W",824,64,62,60,""],
            ["worktop","kitchen","W",824,125,62,120,""], ["cooker","kitchen","W",824,246,62,60,""],
            ["pantry","hall","W",831,337,55,123,""], ["bin","hall","E",3,331,45,82,""],
            ["boots","entry","E",382,773,35,81,""], ["coat","entry","E",382,505,44,91,""],
            ["sofa","day","E",3,589,86,209,""], ["low","day","E",155,644,56,108,""],
            ["seat","day","S",93,505,82,77,""], ["bookcase","day","W",333,785,32,153,""],
            ["desk","day","N",111,890,132,60,""], ["chair","day","S",145,835,44,44,""],
            ["sideboard","meals","S",653,500,165,55,""],
            ["dining","meals","E",698,680,82,152,""], ["chair","meals","E",646,695,44,44,""],
            ["chair","meals","E",646,763,44,44,""], ["chair","meals","W",786,695,44,44,""],
            ["highchair","meals","W",790,764,50,54,""]]}
    var upper := {
        "rooms":[
            ["wash",0,0,306,309], ["stair",318,0,212,309], ["bed3",542,0,346,309],
            ["landing",0,321,888,164], ["bed1",0,497,368,457],
            ["den",380,497,228,457], ["bed2",620,497,268,457]],
        "doors":[
            ["UD01","leaf","N",174,309,100,12,"b"], ["UD02","open","N",430,309,100,12],
            ["UD03","leaf","N",572,309,100,12,"a"], ["UD04","leaf","S",225,485,102,12,"b"],
            ["UD05","open","S",405,485,174,12], ["UD06","leaf","S",653,485,103,12,"a"],
            ["UD07","pair","N",406,954,176,25,"a"]],
        "windows":[
            ["UW01","W",123,72,145,72,"wash"], ["UW02","N",424,100,86,121,"stair"],
            ["UW03","S",176,142,90,126,"bed1"], ["UW04","S",752,126,91,125,"bed2"],
            ["UW05","W",719,114,90,126,"bed1"], ["UW06","E",755,110,94,122,"bed2"],
            ["UW07","N",650,108,94,122,"bed3"], ["UW08","E",403,95,102,114,"landing"],
            ["UW09","W",403,95,102,114,"landing"]],
        "fixtures":[
            ["basin","wash","S",224,3,64,46,""], ["wc","wash","S",142,3,42,74,""],
            ["shower","wash","S",5,5,87,87,""], ["chest","wash","E",4,178,51,116,""],
            ["single","bed3","S",783,5,97,200,""], ["desk","bed3","S",566,4,140,58,""],
            ["chair","bed3","N",603,68,44,44,""], ["night","bed3","W",839,239,41,46,""],
            ["cupboard","landing","S",35,325,107,41,"linen"], ["bookcase","landing","N",778,449,102,33,""],
            ["double","bed1","S",20,503,146,204,""], ["night","bed1","S",174,504,38,42,""],
            ["wardrobe","bed1","W",304,654,62,150,""], ["seat","bed1","N",258,857,82,80,""],
            ["bookcase","den","E",382,505,34,123,""], ["seat","den","W",523,648,80,81,""],
            ["single","bed2","S",785,503,96,201,""], ["cot","bed2","E",624,636,74,127,""],
            ["change","bed2","E",624,789,56,103,""], ["shelf","bed2","N",720,920,133,31,"86 cm"]]}
    var p := _house("T02","Orchard House",Vector2(8.88,9.54),3.18,main,upper)
    p.material = ["Buff brick","Deep green","Hip roof"]
    p.yard = ["ivy","wild_carrot","pear_1"]
    p.item = "desk"
    p.story = Vector2(1.77,9.2)
    p.root = Vector2(.97,10.52)
    p.growth = [Vector3(.97,10.52,.26),Vector3(1.54,10.18,.145),Vector3(1.97,10.51,.173),
        Vector3(2.47,10.64,.218),Vector3(1.38,11.19,.27),Vector3(8.85,11.84,.12),
        Vector3(9.75,4.05,.175),Vector3(9.71,5.78,.277),Vector3(9.52,1.88,.225),
        Vector3(9.43,-.46,.19),Vector3(.14,-1.06,.23),Vector3(1.72,-1.03,.18),
        Vector3(2.22,-1.54,.285),Vector3(-.86,8.1,.23),Vector3(-.75,7.43,.285)]
    p.rubble = [Vector3(1.24,10.24,.15),Vector3(.19,10.12,.217),Vector3(-.26,10.44,.103)]
    p.path = [Vector2(4.94,6.47),Vector2(4.94,4.04),Vector2(6.65,4.04),Vector2(6.65,1.46)]
    p.exposure = PackedVector2Array([Vector2(-.25,9.79),Vector2(-.25,7.8),Vector2(.78,7.99),
        Vector2(1.47,7.56),Vector2(1.82,8.23),Vector2(2.36,8.61),Vector2(2.48,9.79)])
    _finish(p,3,0,.994)
    return p

static func _house(id: String,title: String,size: Vector2,stair: float,main: Dictionary,upper: Dictionary) -> Dictionary:
    var p := {"id":id,"title":title,"origin":Vector3.ZERO,"yaw":0.,"wall":.25,
        "stair":stair,"size":size,"damage_y":RISE,"layers":[main,upper],"opening":"W04",
        "exposure_level":id+"U","room_trees":[]}
    for floor_plan: Dictionary in p.layers:
        var up := is_same(floor_plan,upper)
        floor_plan.id = id+("U" if up else "M")
        floor_plan.y = RISE if up else 0.
        floor_plan.floor_cm = roundi(floor_plan.y*100.)
        floor_plan.outer = Rect2(Vector2.ZERO,size)
        floor_plan.poses = []
        floor_plan.windows_all = floor_plan.windows
    p.merge(main)
    p.window = Vector2(main.windows[3][2]*.01,size.y)
    return p

static func _finish(p: Dictionary,rank: int,paint_index: int,rail: float) -> void:
    p.rank = rank
    p.rendered = not p.material[0].ends_with("brick")
    var paint: Array = Palette.PAINT[paint_index]
    p.grade = [paint[0],paint[1],.18+.105*rank,rail]
    p.wear = .48+.15*rank
    var x: float = p.window.x
    var w: float = p.size.x
    var d: float = p.size.y
    var edge := 0. if x<w*.5 else w
    var rain: Vector2 = p.exposure[1]
    p.failures = [Vector4(x,1.48,d,.91),Vector4(edge,.23,d-.73,1.12),
        Vector4(rain.x,RISE+2.61,rain.y,1.24),Vector4(w-edge,.19,d*.43,1.14),
        Vector4(x,RISE+2.49,d,.97)]
    var drain_x := w+1.15 if edge==0. else -1.15
    p.drain = PackedVector2Array([Vector2(drain_x,d*.7),Vector2(drain_x,-2.1)])
    # Each fence gap, sloped collision and walk line follows its own threshold.
    var f: float = (p.doors[0][3]+88)*.01
    var b: float = (p.doors[1][3]+88)*.01
    var gate := d+4.1
    p.fence = [[Vector2(f-1.5,gate),Vector2(-2.4,gate)],
        [Vector2(-2.4,gate),Vector2(-2.4,-3.7)],[Vector2(-2.4,-3.7),Vector2(b-1.52,-3.7)],
        [Vector2(f+1.5,gate),Vector2(w+2.4,gate)],
        [Vector2(w+2.4,gate),Vector2(w+2.4,-3.7)],[Vector2(w+2.4,-3.7),Vector2(b+1.52,-3.7)]]
    for i in p.fence.size():
        p.fence[i] = PackedVector2Array(p.fence[i])
    var porch := Rect2(f-1.41,d+.25,2.82,1.93) if p.id=="T01" else Rect2(3.48,d+.25,5.32,1.93)
    p.paving = [["front landing",porch,0.],["gate pad",Rect2(f-.66,d+2.5,1.32,1.6),GRADE],
        ["front steps",Rect2(f-.66,d+2.18,1.32,.32),GRADE,2,Vector2(f,d+2.5),Vector2(f,d+2.18),0.],
        ["rear landing",Rect2(b-1.12,-1.86,2.24,1.61),0.],
        ["rear steps",Rect2(b-.66,-2.18,1.32,.32),0.,2,Vector2(b,-1.86),Vector2(b,-2.18),GRADE],
        ["rear link",Rect2(b-.66,-3.70,1.32,1.52),GRADE]]
    p.path = [Vector2(f,gate),Vector2(f,d+2.5),Vector2(f,d+2.18),Vector2(f,d+.25),Vector2(f,d)] + p.path + [
        Vector2(b,0),Vector2(b,-.25),Vector2(b,-1.86),Vector2(b,-2.18),Vector2(b,-3.70),Vector2(b,-4.42)]
