extends RefCounted
## AF05.1 survey adjustments in metres at the existing two-metre knots.
## Unless a slab or approach intersects the soil, preserve the field grade.
## Fit a least-squares cut under the surveyed landings, ramps and footings.
## The C01, E02 and E03 cuts also preserve the 12% approach limit.
const CUTS := {
    # N01
    Vector2i(62,-152):0.0099, Vector2i(62,-150):0.0269, Vector2i(64,-152):0.0276,
    Vector2i(64,-150):0.0398, Vector2i(66,-152):0.0006, Vector2i(78,-152):0.0030,
    Vector2i(78,-150):0.0048, Vector2i(80,-152):0.0158, Vector2i(80,-150):0.0019,
    # N02
    Vector2i(62,-174):0.0026, Vector2i(64,-174):0.0284, Vector2i(64,-172):0.0294,
    Vector2i(66,-174):0.0549, Vector2i(66,-172):0.0177, Vector2i(78,-172):0.0010,
    Vector2i(80,-174):0.0072, Vector2i(80,-172):0.0161, Vector2i(82,-174):0.0118,
    # N03
    Vector2i(32,-176):0.0009, Vector2i(34,-176):0.0125, Vector2i(34,-174):0.0081,
    Vector2i(36,-176):0.0253, Vector2i(36,-174):0.0151, Vector2i(38,-176):0.0050,
    Vector2i(48,-184):0.0015, Vector2i(48,-182):0.0274, Vector2i(48,-180):0.0317,
    Vector2i(50,-182):0.0159,
    # N05
    Vector2i(-48,-176):0.0092, Vector2i(-48,-174):0.0259, Vector2i(-46,-176):0.0149,
    Vector2i(-42,-162):0.0090, Vector2i(-42,-160):0.0173, Vector2i(-40,-162):0.0049,
    # N06
    Vector2i(20,-106):0.0033, Vector2i(20,-104):0.0236, Vector2i(22,-106):0.0303,
    Vector2i(22,-104):0.0363, Vector2i(34,-106):0.0177, Vector2i(36,-108):0.0157,
    Vector2i(36,-106):0.0282, Vector2i(36,-104):0.0105, Vector2i(38,-106):0.0078,
    # N07
    Vector2i(-40,-130):0.0101, Vector2i(-40,-128):0.0047, Vector2i(-38,-130):0.0224,
    Vector2i(-38,-128):0.0426, Vector2i(-36,-130):0.0313, Vector2i(-36,-128):0.0232,
    Vector2i(-26,-130):0.0309, Vector2i(-24,-132):0.0598, Vector2i(-24,-130):0.0389,
    Vector2i(-22,-132):0.0210, Vector2i(-22,-130):0.0021,
    # N08
    Vector2i(30,-164):0.0160, Vector2i(30,-150):0.0184, Vector2i(32,-166):0.0337,
    Vector2i(32,-164):0.0424, Vector2i(32,-152):0.0265, Vector2i(32,-150):0.0062,
    Vector2i(34,-166):0.0038, Vector2i(34,-164):0.0159,
    # C01
    Vector2i(-68,-44):0.2389, Vector2i(-68,-42):0.1731, Vector2i(-68,-40):0.1661,
    Vector2i(-68,-38):0.3669, Vector2i(-68,-36):0.2747, Vector2i(-66,-44):0.9831,
    Vector2i(-66,-42):0.9267, Vector2i(-66,-40):0.9400, Vector2i(-66,-38):1.1666,
    Vector2i(-66,-36):1.1022, Vector2i(-66,-34):0.3219, Vector2i(-66,-32):0.0200,
    Vector2i(-64,-46):0.4251, Vector2i(-64,-44):1.5795, Vector2i(-64,-42):1.5332,
    Vector2i(-64,-40):1.3935, Vector2i(-64,-38):1.0042, Vector2i(-64,-36):0.7591,
    Vector2i(-64,-34):0.3541, Vector2i(-64,-32):0.1332, Vector2i(-62,-48):0.1436,
    Vector2i(-62,-46):0.5954, Vector2i(-62,-44):0.6137, Vector2i(-62,-42):0.5494,
    Vector2i(-62,-40):0.4815, Vector2i(-62,-38):0.3469, Vector2i(-62,-36):0.1963,
    Vector2i(-62,-34):0.0038, Vector2i(-60,-48):0.4345, Vector2i(-60,-46):0.4901,
    Vector2i(-60,-44):0.3371, Vector2i(-60,-42):0.0072, Vector2i(-60,-40):0.0107,
    # C02
    Vector2i(-40,92):0.0074, Vector2i(-40,94):0.0336, Vector2i(-38,92):0.0331,
    Vector2i(-38,94):0.0557, Vector2i(-36,90):0.0018, Vector2i(-36,92):0.0569,
    Vector2i(-36,94):0.0359, Vector2i(-24,92):0.0207, Vector2i(-24,94):0.0181,
    Vector2i(-22,90):0.0072, Vector2i(-22,92):0.0188, Vector2i(-22,94):0.0040,
    # C03
    Vector2i(24,66):0.0203, Vector2i(24,68):0.0131, Vector2i(26,66):0.0134,
    Vector2i(34,66):0.0143, Vector2i(34,68):0.0047, Vector2i(36,66):0.0335,
    Vector2i(36,68):0.0065, Vector2i(38,66):0.0181,
    # C04
    Vector2i(-36,42):0.0305, Vector2i(-34,40):0.0335, Vector2i(-34,42):0.0596,
    Vector2i(-32,40):0.0118, Vector2i(-22,40):0.0167, Vector2i(-22,42):0.0031,
    Vector2i(-20,38):0.0202, Vector2i(-20,40):0.0228, Vector2i(-20,42):0.0071,
    # C06
    Vector2i(-34,-18):0.0025, Vector2i(-34,-16):0.0218, Vector2i(-34,-14):0.0099,
    Vector2i(-32,-16):0.0419, Vector2i(-32,-14):0.0016, Vector2i(-30,-16):0.0022,
    Vector2i(-22,-14):0.0045, Vector2i(-20,-16):0.0325, Vector2i(-20,-14):0.0140,
    # C08
    Vector2i(-40,-70):0.0017, Vector2i(-38,-72):0.0274, Vector2i(-38,-70):0.0175,
    Vector2i(-36,-74):0.0009, Vector2i(-36,-72):0.0044, Vector2i(-24,-74):0.0271,
    Vector2i(-24,-72):0.0353, Vector2i(-22,-76):0.0035, Vector2i(-22,-74):0.0274,
    Vector2i(-22,-72):0.0196,
    # S01
    Vector2i(-50,166):0.0089, Vector2i(-50,168):0.0046, Vector2i(-48,164):0.0053,
    Vector2i(-48,166):0.0472, Vector2i(-48,168):0.0543, Vector2i(-48,182):0.0393,
    Vector2i(-48,184):0.0137, Vector2i(-46,182):0.0328,
    # S02
    Vector2i(-66,172):0.0135, Vector2i(-66,174):0.0354, Vector2i(-66,186):0.0451,
    Vector2i(-66,188):0.0314, Vector2i(-64,170):0.0071, Vector2i(-64,172):0.0374,
    Vector2i(-64,174):0.0424, Vector2i(-64,186):0.0145,
    # S03
    Vector2i(54,190):0.0121, Vector2i(56,188):0.0071, Vector2i(56,190):0.0267,
    Vector2i(58,188):0.0206, Vector2i(58,190):0.0287,
    # S05
    Vector2i(22,124):0.1848, Vector2i(24,122):0.2884, Vector2i(24,124):0.7288,
    Vector2i(24,126):0.0519, Vector2i(26,122):0.0848, Vector2i(26,124):0.0368,
    Vector2i(34,128):0.0076, Vector2i(36,126):0.0747, Vector2i(36,128):0.0278,
    Vector2i(38,124):0.0034, Vector2i(40,122):0.0061, Vector2i(40,124):0.0618,
    Vector2i(40,126):0.0091, Vector2i(42,124):0.0226,
    # W01
    Vector2i(-86,-106):0.0034, Vector2i(-84,-108):0.0084, Vector2i(-84,-106):0.0367,
    Vector2i(-84,-104):0.0017, Vector2i(-82,-108):0.0065, Vector2i(-82,-106):0.0203,
    Vector2i(-70,-104):0.0469, Vector2i(-70,-102):0.0713, Vector2i(-68,-104):0.0569,
    Vector2i(-68,-102):0.0330, Vector2i(-66,-104):0.0114, Vector2i(-66,-102):0.0006,
    # W02
    Vector2i(-86,16):0.0051, Vector2i(-84,14):0.0222, Vector2i(-84,16):0.0283,
    Vector2i(-84,18):0.0119, Vector2i(-82,14):0.0044, Vector2i(-82,16):0.0136,
    Vector2i(-70,12):0.0007, Vector2i(-70,14):0.0176, Vector2i(-68,12):0.0103,
    Vector2i(-68,14):0.0305, Vector2i(-66,12):0.0272, Vector2i(-66,14):0.0089,
    # W03
    Vector2i(-86,-16):0.0288, Vector2i(-84,-18):0.0175, Vector2i(-84,-16):0.0455,
    Vector2i(-84,-14):0.0179, Vector2i(-82,-18):0.0032, Vector2i(-82,-16):0.0050,
    Vector2i(-72,-16):0.0087, Vector2i(-70,-18):0.0041, Vector2i(-70,-16):0.0215,
    Vector2i(-70,-14):0.0024, Vector2i(-68,-18):0.0039, Vector2i(-68,-16):0.0183,
    Vector2i(-68,-14):0.0128, Vector2i(-66,-16):0.0040,
    # W04
    Vector2i(-86,-80):0.0254, Vector2i(-86,-78):0.0332, Vector2i(-84,-80):0.0155,
    Vector2i(-84,-78):0.0381, Vector2i(-82,-80):0.0270, Vector2i(-82,-78):0.0255,
    Vector2i(-70,-78):0.0017, Vector2i(-70,-76):0.0713, Vector2i(-70,-74):0.0431,
    Vector2i(-68,-78):0.0026, Vector2i(-68,-76):0.0535, Vector2i(-68,-74):0.0174,
    Vector2i(-66,-76):0.0081,
    # E01
    Vector2i(116,30):0.0006, Vector2i(118,26):0.0111, Vector2i(118,28):0.0194,
    Vector2i(120,12):0.0706, Vector2i(120,14):0.0454, Vector2i(120,26):0.0025,
    Vector2i(122,10):0.0132, Vector2i(122,12):0.0371,
    # E02
    Vector2i(134,56):0.0448, Vector2i(136,52):0.1482, Vector2i(136,54):0.6210,
    Vector2i(136,56):0.6334, Vector2i(136,58):0.0795, Vector2i(136,60):0.1714,
    Vector2i(136,62):0.1997, Vector2i(136,64):0.1824, Vector2i(136,66):0.1168,
    Vector2i(136,68):0.0759, Vector2i(138,50):0.1058, Vector2i(138,52):0.5732,
    Vector2i(138,54):0.5327, Vector2i(138,56):0.4935, Vector2i(138,58):0.5415,
    Vector2i(138,60):0.6837, Vector2i(138,62):0.7129, Vector2i(138,64):0.6938,
    Vector2i(138,66):0.7458, Vector2i(138,68):0.2929, Vector2i(140,54):0.0300,
    Vector2i(140,56):0.7943, Vector2i(140,58):0.9853, Vector2i(140,60):1.1351,
    Vector2i(140,62):1.1688, Vector2i(140,64):1.1354, Vector2i(140,66):0.9861,
    Vector2i(142,54):0.0006, Vector2i(142,56):0.1685, Vector2i(142,58):0.3166,
    Vector2i(142,60):0.4106, Vector2i(142,62):0.4426, Vector2i(142,64):0.4054,
    Vector2i(142,66):0.2504,
    # E03
    Vector2i(106,126):0.0035, Vector2i(106,128):0.0648, Vector2i(108,124):0.0008,
    Vector2i(108,126):0.1170, Vector2i(108,128):0.1046, Vector2i(108,130):0.0607,
    Vector2i(108,132):0.0060, Vector2i(108,134):0.0134, Vector2i(110,124):0.0435,
    Vector2i(110,126):0.0602, Vector2i(110,128):0.1227, Vector2i(110,130):0.1040,
    Vector2i(110,132):0.0419, Vector2i(110,134):0.0121, Vector2i(112,128):0.0117,
    Vector2i(112,130):0.0662, Vector2i(112,132):0.0190, Vector2i(116,122):0.4524,
    Vector2i(116,124):0.3443, Vector2i(118,120):0.5015, Vector2i(118,122):0.3933,
    Vector2i(118,124):0.1175, Vector2i(120,120):0.0986, Vector2i(120,122):0.1419,
    # E04
    Vector2i(130,140):0.5257, Vector2i(130,142):0.3508, Vector2i(130,144):0.0568,
    Vector2i(130,150):0.1721, Vector2i(130,152):0.0622, Vector2i(130,154):0.0030,
    Vector2i(132,138):0.1585, Vector2i(132,140):1.0923, Vector2i(132,142):0.9328,
    Vector2i(132,144):0.6572, Vector2i(132,146):0.3320, Vector2i(132,148):0.1431,
    Vector2i(132,150):0.8459, Vector2i(132,152):0.4786, Vector2i(132,154):0.0123,
    Vector2i(134,138):0.0326, Vector2i(134,140):0.7194, Vector2i(134,142):0.4171,
    Vector2i(134,144):0.1602, Vector2i(134,150):0.3825, Vector2i(134,152):0.0788,
    Vector2i(136,136):0.2130, Vector2i(136,138):0.1643, Vector2i(136,140):0.0912,
    # E05
    Vector2i(104,72):0.0015, Vector2i(106,70):0.0026, Vector2i(106,72):0.0018,
    Vector2i(120,74):0.0563, Vector2i(120,76):0.1164, Vector2i(122,74):0.0624
}

static func cut(x: float, z: float) -> float:
    var a := Vector2i(floori(x*.5)*2, floori(z*.5)*2)
    var dx := (x-a.x)*.5
    var dz := (z-a.y)*.5
    if dx==0.0 and dz==0.0:
        return CUTS.get(a,0.0)
    var b: float = CUTS.get(a+Vector2i(2,0),0.0)
    var c: float = CUTS.get(a+Vector2i(0,2),0.0)
    if dx+dz<=1.0:
        return float(CUTS.get(a,0.0))*(1.0-dx-dz)+b*dx+c*dz
    return float(CUTS.get(a+Vector2i(2,2),0.0))*(dx+dz-1.0)+b*(1.0-dz)+c*(1.0-dx)

# W04B. The four cut lines run through the middle of the cellar walls.
# Split only the triangles that may touch those walls. Keep both sides of
# every original shared edge coincident, including UVs and soil tint.
const WELL := [Vector2(-69.879407,-80.598896),Vector2(-71.216017,-73.381620),
    Vector2(-76.161916,-74.297581),Vector2(-74.825306,-81.514857)]

static func excavate(arrays: Array, stride: int) -> void:
    var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var cuts := PackedInt32Array()
    var cache := {}
    var col := floori((-78.0-v[0].x)*.5)
    var row := floori((-84.0-v[0].z)*.5)
    for y in range(row,row+7):
        for x in range(col,col+6):
            for half in 2:
                var index := (y*(stride-1)+x)*6+half*3
                var piece := indices.slice(index,index+3)
                for side in 4:
                    if piece.size()<3:
                        break
                    var a: Vector2 = WELL[side]
                    var edge: Vector2 = WELL[(side+1)%4]-a
                    var kept := PackedInt32Array()
                    var inner := PackedInt32Array()
                    var last := piece[-1]
                    var before := edge.cross(Vector2(v[last].x,v[last].z)-a)
                    for point in piece:
                        var d := edge.cross(Vector2(v[point].x,v[point].z)-a)
                        if (before<0)!=(d<0):
                            var key := Vector3i(mini(last,point),maxi(last,point),side)
                            if not cache.has(key):
                                var t := before/(before-d)
                                cache[key] = v.size()
                                v.append(v[last].lerp(v[point],t))
                                ns.append(ns[last].lerp(ns[point],t).normalized())
                                uv.append(uv[last].lerp(uv[point],t))
                                colors.append(colors[last].lerp(colors[point],t))
                            kept.append(cache[key])
                            inner.append(cache[key])
                        if d<0:
                            kept.append(point)
                        else:
                            inner.append(point)
                        last = point
                        before = d
                    for n in range(2,kept.size()):
                        cuts.append_array(PackedInt32Array([kept[0],kept[n-1],kept[n]]))
                    piece = inner
    # Replace the affected strip in one pass and leave every distant
    # triangle in its original order.
    var result := PackedInt32Array()
    var cursor := 0
    for y in range(row,row+7):
        var start := (y*(stride-1)+col)*6
        result.append_array(indices.slice(cursor,start))
        cursor = start+6*6
    result.append_array(indices.slice(cursor))
    result.append_array(cuts)
    arrays[Mesh.ARRAY_INDEX] = result
