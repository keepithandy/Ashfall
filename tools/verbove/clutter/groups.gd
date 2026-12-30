extends "res://tools/verbove/clutter/kit.gd"
## Each entry is a standalone scene. The first two numbers on the ground
## are always local X and Z. Nothing in this file references Verbove's map.
const GROUPS := {
    "pantry_spill":["Pantry spill","yard",Vector2(.99,.71)],
    "kitchen_step":["Kitchen step","yard",Vector2(.83,.62)],
    "wash_day":["Wash day","yard",Vector2(.97,.72)],
    "fallen_chair":["Fallen chair","yard",Vector2(1.07,.86)],
    "rain_barrel":["Rain barrel","yard",Vector2(.98,.81)],
    "bin_spill":["Split refuse bin","yard",Vector2(1.05,.76)],
    "garden_pots":["Garden pots","orchard",Vector2(.96,.72)],
    "apple_crate":["Bruised windfalls","orchard",Vector2(1.09,.81)],
    "milk_round":["Last milk round","farm",Vector2(.97,.72)],
    "field_tools":["Abandoned tools","farm",Vector2(1.18,.86)],
    "broken_hurdle":["Broken hurdle","farm",Vector2(1.22,.85)],
    "roof_sheets":["Torn roofing","farm",Vector2(1.16,.94)],
    "tool_chest":["Open tool chest","workshop",Vector2(.97,.69)],
    "fuel_stain":["Fuel stain","workshop",Vector2(.99,.72)],
    "brick_fall":["Crumbled brickwork","ruin",Vector2(.99,.77)],
    "stove_ash":["Stove sweepings","ruin",Vector2(.94,.77)],
    "newspapers":["Wet newspapers","verge",Vector2(.95,.73)],
    "bottle_cache":["Roadside bottles","verge",Vector2(.96,.69)],
    "cold_fire":["Cold campfire","woods",Vector2(1.06,.86)],
    "birch_fall":["Birch windfall","woods",Vector2(1.24,.86)],
    "leaf_drift":["Leaf drift","woods",Vector2(1.13,.89)],
    "rotting_logs":["Forgotten firewood","woods",Vector2(1.07,.78)],
    "flood_line":["Flood line","river",Vector2(1.16,.81)],
    "bank_stones":["Mossy bank","river",Vector2(1.08,.83)],
    "crate_stack":["Market returns","verge",Vector2(1.14,.856)],
    "kitchen_cabinet":["Broken cupboard","yard",Vector2(1.13,.93)],
    "drum_dump":["Leaking drums","workshop",Vector2(1.227,.87)],
    "brush_heap":["Dead bracken","woods",Vector2(1.274,.994)],
    "paper_trail":["Lost notices","scatter",Vector2(1.065,.521)],
    "pottery_scatter":["Shattered clay","scatter",Vector2(.929,.587)],
    "gutter_leaves":["Gutter leaves","scatter",Vector2(1.268,.511)],
    "mossy_rubble":["Moss and rubble","scatter",Vector2(1.146,.612)]
}
const SOIL := {"yard":"674732","orchard":"74502a","farm":"7f6039","ruin":"746659","workshop":"423320",
    "scatter":"825431","verge":"745735","river":"45361e","woods":"624326"}

func compose(key: String) -> void:
    var entry: Array = GROUPS[key]
    var theme: String = entry[1]
    var span: Vector2 = entry[2]
    root.name = key.to_pascal_case()
    root.set_meta("title",entry[0])
    root.set_meta("key",key)
    mark(-.046,-.03,span.x*1.31,span.y*1.219,f(-.32,.32),SOIL[theme],.57)
    mark(.023,.014,span.x,span.y*.863,f(-.41,.38),"332719",.506)
    for j in 4:
        mark(f(-.66,.66)*span.x,f(-.63,.52)*span.y,f(.23,.49),f(.14,.32),f(-1.,1.),SOIL[theme],.53)
    call(key)
    finish_group(theme,span,key.hash())

func pantry_spill() -> void:
    crate(-.264,-.127,-.39,1)
    article("tin",-.287,.195,.64,.96,HALF)
    article("tin",.089,.07,-.12,1.16)
    article("tin",.343,.114,-.84,.79,HALF)
    article("tin",-.546,.209,.36,.78)
    glass(.48,-.12,0.,"jar",false,1.2)
    glass(.178,.34,1.18,"bottle",true,.94)
    glass(-.041,.3,-1.17,"jar")
    paper(.556,.22,-.78,.157,false)
    paper(-.686,-.024,.28,.12,false)

func kitchen_step() -> void:
    article("pot",-.113,-.105,-.21,1.28)
    article("pitcher",.252,-.186,.338,1.16)
    basin(-.417,.13,.148,.062,.3)
    basin(.116,.173,.104,.059)
    glass(.42,.088,.53,"jar",true,.973)
    for i in 10:
        shard(Vector3(f(-.197,-.111),.004,f(.074,.267)),f(.022,.067),f(-3.,3.),pick(["milk","blue"]),"shard")
    rod("zinc",Vector3(.251,.01,.26),Vector3(.395,.012,.217),.005)
    ellipsoid("tin",Vector3(.411,.014,.214),Vector3(.032,.006,.017),Vector3(0,.328,0),8)
    objects += 2

func wash_day() -> void:
    basin(-.177,-.023,.307,.198,.72,true)
    article("pail",.389,-.128,-.235,1.03)
    # Washboard resting on the two lips of the basin.
    var rot := Basis.from_euler(Vector3(-.014,-.378,0))
    var p := Vector3(-.177,.218,-.028)
    box("slat",p,Vector3(.252,.019,.687),rot.get_euler())
    for side in [-1.,1.]:
        box("rotted",p+rot.x*side*.113,Vector3(.026,.042,.743),rot.get_euler())
    for j in 24:
        var at := p+rot.z*(j-12)*.019+rot.y*.009
        rod("zinc" if j%4!=1 else "steel",at-rot.x*.106,at+rot.x*.106,.009,7)
    box("peat",p+rot.z*.307+rot.y*.014,Vector3(.122,.005,.037),rot.get_euler())
    basin(.293,.229,.099,.048)
    glass(-.591,.16,.27,"amber")
    objects += 1

func fallen_chair() -> void:
    article("seat",-.126,-.06,-.24,1.,.0,-HALF)
    article("pot",.46,.228,.49,.87)
    article("tin",-.555,.34,.63,.89,HALF)
    paper(.102,.417,.293,.198,true)
    paper(.362,.389,-.115,.166,false)
    glass(.565,-.104,-.738,"olive")
    board(Vector3(-.655,.018,-.28),Vector3(-.799,.018,.192),.076,.034,"paint")

func rain_barrel() -> void:
    article("drum",-.249,-.136,.829,.965)
    article("pail",.359,.079,-1.02,.846)
    pipe(Vector3(-.606,.054,.306),Vector3(.093,.053,.419),.052)
    pipe(Vector3(.218,.043,-.296),Vector3(.682,.043,-.233),.043)
    glass(.529,.29,.318,"jar",false)
    mark(-.184,.055,.68,.54,0.,"2b2415",.82)

func bin_spill() -> void:
    article("bin",-.173,-.145,.041,.931)
    glass(.401,-.103,.818,"bottle",false)
    glass(.549,.107,-.71,"olive")
    article("tin",.089,.231,-.345,1.11,HALF)
    article("tin",.342,.103,.8,.91)
    article("tin",-.417,.291,1.21,.887,HALF)
    paper(-.16,.24,.381,.194,false)
    paper(.328,.361,.823,.149,true)
    paper(-.681,.012,-.62,.128,false)

func garden_pots() -> void:
    article("water",-.277,-.145,1.29,1.25)
    article("clay",.236,-.179,-.067,1.165)
    article("clay",-.165,.211,-.875,.838,HALF)
    article("clay",.533,.096,.36,.712,HALF)
    cylinder("earth",Vector3(.236,.201,-.179),.127,.058,Vector3.ZERO,16)
    tuft(Vector3(.236,.228,-.179),.157,false)
    for i in 13:
        var c := Vector3(f(.068,.327),.005,f(.07,.321))
        shard(c,f(.035,.116),f(0.,TAU),pick(["tile","brick2","earth"]),"dark")
    mark(.144,.217,.375,.296,0.,"492d15",.81)
    objects += 1

func apple_crate() -> void:
    crate(-.273,-.153,-.194,1,1.14,true)
    article("basket",.389,-.142,-.793,1.18)
    var fruit := [Vector2(-.41,.118),Vector2(-.306,.136),Vector2(-.347,.231),Vector2(-.393,.305),
        Vector2(-.485,.173),Vector2(-.207,.185),Vector2(-.12,.144),Vector2(-.13,.242),Vector2(.077,.274),
        Vector2(.157,.332),Vector2(-.221,.331),Vector2(.107,.157),Vector2(.457,.357),Vector2(.719,-.002),
        Vector2(.41,-.071),Vector2(.317,-.17),Vector2(.489,-.172)]
    for i in fruit.size():
        var r := f(.032,.047)
        var c := Vector3(fruit[i].x,r+(.019 if i>=14 else -.004),fruit[i].y)
        var axis := Basis.from_euler(Vector3(f(-.94,1.12),f(-PI,PI),f(-1.237,1.19)))
        ellipsoid(pick(["bruised","apple","dry","rust","bruised"]),c,Vector3(r,.967*r,r),axis.get_euler(),10)
        var spot := c+axis*Vector3(r*.371,r*.818,.009)
        ellipsoid("peat",spot,Vector3(.015,.008,.014),axis.get_euler(),6)
        rod("bark",c+axis.y*r*.931,c+axis*Vector3(.006,r+.014,.0),.0019,4)
        if i<14:
            mark(c.x,c.z,r*2.13,r*1.87)
    objects += 17

func milk_round() -> void:
    article("stool",-.307,-.119,-.286,1.)
    article("milk",.189,-.18,.58,1.24)
    article("milk",.261,.199,1.17,1.,HALF)
    basin(-.169,.283,.115,.048)
    glass(.48,-.094,-.18,"jar",false,1.18)
    glass(-.52,.321,1.151,"bottle",true,.782)
    paper(.595,.27,-.14,.119,false)

func field_tools() -> void:
    article("spade",-.041,.296,1.38,1.06,HALF)
    article("pail",-.343,-.174,-1.21,1.015)
    article("basket",.26,-.143,.08,1.076)
    glass(.609,.066,.79,"olive")
    article("tin",-.656,.044,.316,.98,HALF)
    board(Vector3(.542,.011,-.362),Vector3(.811,.011,.082),.049,.022,"slat")

func broken_hurdle() -> void:
    board(Vector3(-.803,.028,-.297),Vector3(.751,.028,-.393),.123,.056,"rotted")
    board(Vector3(-.879,.027,.265),Vector3(.567,.027,.147),.122,.054,"oak")
    for i in 6:
        if i==2:
            continue
        var x := -.628+.22*i
        board(Vector3(x,.077,-.496),Vector3(x+.065,.077,f(.33,.474)),.155,.041,
            pick(["paint","slate","slat","rotted"]))
    board(Vector3(.494,.022,.329),Vector3(.877,.022,.18),.113,.043,"paint")
    article("saw",-.335,-.037,-.174,1.,HALF,0.,.099)
    # Short loop of galvanised fencing wire caught on a nail.
    for i in 29:
        var a := TAU*i/16.
        var b := TAU*(i+1)/16.
        var p := Vector3(.37,.122+.001*i,-.227)
        rod("wire",p+Vector3(.155*cos(a),0,.102*sin(a)),p+Vector3(.155*cos(b),.001,.102*sin(b)),.003,5)

func roof_sheets() -> void:
    sheet(-.221,-.104,.173,1.21,.693,.009,.148)
    sheet(.131,.087,-.29,.993,.457,.073,.117)
    board(Vector3(-.621,.027,.49),Vector3(.39,.156,-.334),.074,.047,"rotted")
    pipe(Vector3(.576,.041,.421),Vector3(.836,.041,-.412),.04)
    brick(-.663,.295,-.267,"dark",.675)
    article("tin",.381,.443,.936,.925,HALF)

func tool_chest() -> void:
    article("tools",-.179,-.108,-.196,1.16)
    article("hammer",-.271,.159,-1.231,1.127,HALF)
    article("saw",.187,.272,.047,1.034,HALF)
    article("oiler",.336,-.148,.872,1.03)
    article("oil",.589,.019,-1.138,.839)
    for j in 6:
        var start := Vector3(f(.144,.386),.005,f(.038,.154))
        var end := start+Vector3(f(.043,.068),0.,f(-.023,.049))
        rod("zinc",start,end,.004,6)
        rod("iron",start,start.lerp(end,.127),.009,6)
    for j in 4:
        var p := Vector3(-.574+.06*j,.003,.309+f(-.034,.034))
        lathe(p,Basis.IDENTITY,[Vector2(.007,0),Vector2(.016,0),Vector2(.016,.014),Vector2(.007,.014),
            Vector2(.007,0)],["steel","oxide","zinc","iron"],6,0.)
    objects += 10

func fuel_stain() -> void:
    mark(.129,.084,.632,.431,-.39,"170f0b",.97)
    article("fuel",-.239,-.123,-.374,1.071)
    article("oil",.13,-.095,-.546,1.287)
    article("oiler",.382,.004,-.845,1.,HALF)
    article("tin",-.599,.217,.271,.838)
    pipe(Vector3(-.385,.042,.192),Vector3(.238,.042,.312),.04)
    pipe(Vector3(-.213,.028,.335),Vector3(.136,.028,.393),.027)
    for i in 11:
        mark(f(.139,.601),f(.139,.309),f(.024,.101),f(.016,.084),f(-.7,.9),"1e130c",.86)

func brick_fall() -> void:
    var tints := ["brick","brick2","dark","tile"]
    for i in 4:
        brick(-.5+i*.277,-.215+f(-.02,.02),f(-.115,.115),pick(tints))
    for i in 3:
        brick(-.318+i*.293,-.193+f(-.026,.026),f(-.22,.22),pick(tints),1.,.065)
    brick(-.103,-.212,.12,"brick",1.,.131)
    brick(.104,-.186,-.11,"brick2",.48,.131)
    brick(-.42,.064,.472,"tile",.68)
    brick(-.126,.093,-1.498,"brick2")
    brick(.242,.083,-.254,"brick",.867)
    brick(.387,.196,.807,"dark",.668)
    article("tin",.56,-.053,-.377,.846,HALF)
    for i in 46:
        var x := f(-.682,.711)
        var z := f(.047,.436)
        if absf(x)<.415 and z<.184:
            z += .201
        chip(x,z,.002,f(.014,.075),pick(["chalk","ash","brick2","tile","flake"]))
    mark(-.031,.112,.791,.424,.37,"918678",.65)

func stove_ash() -> void:
    mark(-.103,.021,.784,.591,.08,"211b16",.92)
    for i in 48:
        chip(f(-.431,.292),f(-.231,.31),-.002,f(.023,.082),pick(["coal","char","ash","coal"]))
    brick(-.39,-.125,.162,"dark")
    brick(-.41,.083,.07,"brick2",.886)
    brick(.254,-.098,-.183,"dark")
    for i in 8:
        var a := Vector3(-.344+i*.078,.087,-.24)
        bar("iron" if i%3 else "pipe",a,a+Vector3(0,0,.415),.034,.031)
    for side in [-.196,.131]:
        bar("oxide",Vector3(-.367,.077,side),Vector3(.23,.077,side),.039,.025)
    board(Vector3(-.171,.127,-.237),Vector3(.234,.121,.11),.062,.042,"char")
    article("tin",.433,.178,-1.213,1.,HALF)
    article("pot",.549,-.196,-.247,1.)
    objects += 1

func newspapers() -> void:
    paper(-.123,.042,-.216,.309,true)
    paper(-.167,.073,-.318,.297,true,.012)
    paper(-.32,.064,.17,.228,true,.021)
    paper(.183,.17,.17,.201,true)
    paper(.409,-.167,-.28,.159,false)
    article("tin",.134,-.163,.459,1.031)
    glass(.447,.084,.219,"bottle")
    article("tin",-.523,-.126,.28,.934,HALF)
    glass(-.514,.268,1.139,"amber",true,.779)
    brick(-.143,.092,-.213,"dark",.492,.032)

func bottle_cache() -> void:
    crate(-.181,-.158,.158,0,.82,true)
    for i in 4:
        glass(-.313+i*.092,-.13-i*.014,.19,"bottle" if i%2 else "amber",false,f(.863,1.072),.025)
    glass(.243,-.117,.539,"olive",false,1.163)
    glass(.379,.118,-.74,"amber")
    glass(.099,.217,1.352,"bottle")
    glass(.513,-.127,.39,"jar",true)
    article("tin",-.197,.098,.82,.94)
    article("tin",-.456,.186,1.12,.751,HALF)
    for i in 12:
        shard(Vector3(f(-.085,.281),.004,f(.323,.389)),f(.016,.037),f(0,TAU),"olive","bottle")

# Match the original chip's random draws so the embers and dressing stay fixed.
func _fire_stone(center: Vector3, size: float, tone: String) -> void:
    var frame := Basis(Vector3.UP, f(0., PI))
    var foot := PackedVector3Array()
    var waist := PackedVector3Array()
    var crown := PackedVector3Array()
    var peak := center + frame * Vector3(.09, .87, -.06) * size
    for j in 6:
        var angle := j * PI / 3.
        var x := cos(angle) * f(.79, 1.04)
        var rise := f(.33, .55)
        var z := sin(angle) * f(.62, .91)
        var edge := frame * Vector3(x, 0, z) * size
        foot.append(center + edge * .84)
        waist.append(center + edge + Vector3.UP * size * rise)
        crown.append(center + edge * (.42 + rise * .48) + Vector3.UP * size * (.49 + rise * .59))
    for j in 6:
        var k := (j + 1) % 6
        var out := ((foot[j] + foot[k]) * .5 - center).normalized()
        var side := "coal" if out.dot(center.normalized()) < -.55 else tone
        quad(side, foot[j], waist[j], waist[k], foot[k], out - Vector3.UP * .31)
        quad(tone, waist[j], crown[j], crown[k], waist[k], out + Vector3.UP * .88)
        tri(tone, crown[j], peak, crown[k], Vector3.UP + out * .24)

# Bake wear in object space so it follows the lip and handle joints across UV seams.
func _pot_wear(mesh: Mesh, enamel: Image, arm: Image) -> void:
    var arrays := mesh.surface_get_arrays(0)
    var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var noise := FastNoiseLite.new()
    noise.frequency = 145.
    var size := enamel.get_width()
    for i in range(0, ids.size(), 3):
        var a := ids[i]
        var b := ids[i+1]
        var c := ids[i+2]
        var start := uv[a] * size
        var u := uv[b] * size - start
        var v := uv[c] * size - start
        var det := u.cross(v)
        if absf(det) < .00001:
            continue
        var lo := start.min(start + u).min(start + v).floor().max(Vector2.ZERO)
        var hi := start.max(start + u).max(start + v).ceil().min(Vector2.ONE * size)
        for y in range(int(lo.y), int(hi.y)):
            for x in range(int(lo.x), int(hi.x)):
                var d := Vector2(x + .5, y + .5) - start
                var s := d.cross(v) / det
                var t := u.cross(d) / det
                if s < 0. or t < 0. or s + t > 1.:
                    continue
                var p := points[a] * (1. - s - t) + points[b] * s + points[c] * t
                var r := Vector2(p.x, p.z).length()
                var n := noise.get_noise_3dv(p) + .38 * noise.get_noise_3dv(p * 3.8)
                var lip := 1. - smoothstep(.001, .006, absf(p.y - .131))
                var joint := 1. - smoothstep(.004, .014, absf(r - .092))
                joint *= 1. - smoothstep(.008, .019, absf(p.y - .083))
                joint *= smoothstep(.066, .084, absf(p.x))
                var edge := maxf(lip, smoothstep(.097, .126, r))
                var chip := smoothstep(.16, .48, n) * edge
                var rust := smoothstep(-.13, .32, n) * joint
                rust = maxf(rust, chip * smoothstep(.34, .58, n))
                var soot := 1. - smoothstep(.006, .055, p.y + .012 * n)
                var paint := enamel.get_pixel(x, y).lerp(Color("262322"), .63 * soot)
                paint = paint.lerp(Color("94928a"), chip)
                enamel.set_pixel(x, y, paint.lerp(Color("87472a"), rust))
                var finish := arm.get_pixel(x, y)
                finish.g += .18 * soot + .24 * rust
                arm.set_pixel(x, y, finish)

func cold_fire() -> void:
    mark(-.062,.046,.836,.791,0.,"151312",.924)
    for i in 13:
        var t := TAU*i/13.
        _fire_stone(Vector3(cos(t)*.361, -.007, sin(t)*.336), f(.082,.126), pick(["slate","stone","ash","earth"]))
    for i in 26:
        chip(f(-.167,.167),f(-.17,.17),.002,f(.023,.087),pick(["coal","char","ash","coal"]))
    # Saved Cold Fire log positions, in metres relative to the group pivot.
    var log_bases := [
        Vector3(0, .046, 0), Vector3(0, .074, 0),
        Vector3(0, .05528222, 0), Vector3(.01286404, .05398779, .01073669),
        Vector3(0, .05793293, 0),
    ]
    for j in log_bases.size():
        var t := j*.853
        var a := Vector3(cos(t),0,sin(t))*.253
        var b: Vector3 = log_bases[j]
        rod("char",a+b,-a+b+Vector3.UP*.021,f(.032,.059),7)
    article("pot",-.559,-.205,.327,.979)
    # Build plain speckled enamel independently of every decorated scan map.
    var pot := root.get_node("Pot") as MeshInstance3D
    pot.mesh = pot.mesh.duplicate()
    var coat := pot.mesh.surface_get_material(0).duplicate() as ShaderMaterial
    var enamel := Image.create(512, 512, false, Image.FORMAT_RGB8)
    var arm := Image.create(512, 512, false, Image.FORMAT_RGB8)
    var normal := Image.create(8, 8, false, Image.FORMAT_RGB8)
    normal.fill(Color(.5, .5, 1.))
    var grain := RandomNumberGenerator.new()
    grain.seed = 8716
    var mottling := FastNoiseLite.new()
    mottling.frequency = .045
    for y in 512:
        for x in 512:
            var wear := mottling.get_noise_2d(x, y)
            var fleck := grain.randf()
            var shade := .96 + .16 * wear + .11 * fleck
            if fleck > .994:
                shade *= 1.65
            elif fleck < .009:
                shade *= .55
            enamel.set_pixel(x, y, Color("354e53") * shade)
            arm.set_pixel(x, y, Color(1., .43 + .13 * wear + .08 * fleck, .18))
    _pot_wear(pot.mesh, enamel, arm)
    enamel.generate_mipmaps()
    arm.generate_mipmaps()
    coat.set_shader_parameter("base_map", ImageTexture.create_from_image(enamel))
    coat.set_shader_parameter("arm_map", ImageTexture.create_from_image(arm))
    coat.set_shader_parameter("bump_map", ImageTexture.create_from_image(normal))
    coat.set_shader_parameter("tint", Color.WHITE)
    coat.set_shader_parameter("oxide", 0.)
    pot.mesh.surface_set_material(0, coat)
    article("tin",.53,.054,.481,.852,HALF)
    glass(.53,-.236,-.362,"olive")
    article("twig",-.364,.398,-1.27,.737)
    objects += 5

func wood(a: Vector3,b: Vector3,r: float,key: String) -> void:
    var dir := (b-a).normalized()
    var side := dir.cross(Vector3.UP).normalized()
    rod(key,a,b,r,11)
    for end in [a,b]:
        var sign_dir := dir if end==a else -dir
        rod("oak",end-sign_dir*.001,end+sign_dir*.017,r*.851,11)
        rod("split",end-sign_dir*.002,end+sign_dir*.012,r*.527,9)
        rod("rotted",end-sign_dir*.003,end+sign_dir*.011,r*.35,7)
    for i in 25:
        var theta := f(-1.51,1.51)
        var n := Vector3.UP*cos(theta)+side*sin(theta)
        var p := a.lerp(b,f(.042,.915))+n*r*.979
        var across := dir.cross(n)*f(.097,.448)*r
        var k := "bark" if key=="birch" else pick(["peat","moss","rotted"])
        tri(k,p-across,p+across,p+dir*f(.01,.047)+n*.004,n)
    mark((a.x+b.x)*.5,(a.z+b.z)*.5,a.distance_to(b)*.95,r*2.23,-atan2(dir.z,dir.x))
    objects += 1

func birch_fall() -> void:
    wood(Vector3(-.805,.082,.034),Vector3(.62,.078,-.193),.085,"birch")
    wood(Vector3(-.512,.138,-.066),Vector3(-.287,.252,-.388),.033,"birch")
    wood(Vector3(.201,.083,-.111),Vector3(.599,.046,.365),.038,"birch")
    article("twig",-.213,.256,.98,1.09)
    for j in 9:
        chip(f(-.782,.803),f(.068,.309),-.007,f(.027,.119),pick(["moss","earth","bark"]))

func leaf_drift() -> void:
    article("twig",-.287,-.172,1.207,1.094)
    article("twig",.309,.026,-1.075,.84)
    mark(.015,.042,.991,.533,.113,"854923",.684)
    for j in 87:
        var t := f(0.,TAU)
        var r := sqrt(f(.001,1.))
        var p := Vector3(.012+.696*r*cos(t),.019+.049*(1.-r),.032+.46*r*sin(t))
        fallen(p,f(.055,.168),f(0.,TAU),pick(["rust","ochre","dry","leaf","moss"]))
    for j in 7:
        chip(f(-.572,.522),f(-.227,.251),-.017,f(.084,.184),pick(["moss","bark","slime","earth"]))
    objects += 7

func rotting_logs() -> void:
    wood(Vector3(-.577,.085,-.318),Vector3(.394,.091,-.142),.095,"bark")
    wood(Vector3(-.619,.079,-.076),Vector3(.303,.086,.08),.083,"rotted")
    wood(Vector3(-.421,.222,-.176),Vector3(.401,.23,-.034),.081,"bark")
    wood(Vector3(-.17,.067,.299),Vector3(.678,.064,.243),.073,"birch")
    article("twig",.512,-.061,-.393,.775)
    for j in 14:
        shard(Vector3(f(-.679,-.323),.002,f(.087,.386)),f(.025,.101),f(-1.,2.),"split","rotted")

func flood_line() -> void:
    wood(Vector3(-.763,.058,-.167),Vector3(.601,.042,.212),.06,"rotted")
    article("twig",-.245,.19,1.16,1.26)
    article("twig",.392,-.195,-1.061,.866)
    article("tin",.142,-.119,.793,.864,HALF)
    glass(.205,.345,1.334,"olive",true,1.012)
    for i in 15:
        chip(f(-.731,.692),f(-.293,.34),-.019,f(.043,.152),pick(["slime","moss","earth"]),.398)

func bank_stones() -> void:
    mark(-.023,.002,.947,.582,.146,"36341a",.85)
    for i in 21:
        var p := Vector2(f(-.697,.636),f(-.395,.337))
        var r := f(.066,.25)*(.973-p.length()*.641)
        chip(p.x,p.y,-.012,r,pick(["stone","ash","slime","moss"]),f(.43,.91))
        if i%3==0:
            tuft(Vector3(p.x+r*.521,.018,p.y),.226,true)
    article("twig",.031,.258,-1.388,1.094)
    objects += 21

func crate_stack() -> void:
    # The missing slat is exposed on the end box. Two interlocked crates
    # sit on the rails below, separated from the glass and the basket.
    crate(-.308,-.189,.071,0,1.036)
    crate(-.309,-.19,.046,0,1.053,true,.297)
    crate(-.284,-.192,-.034,0,1.037,false,.598)
    crate(.331,-.102,-.272,1,.935,true)
    article("basket",-.182,.289,-.217,1.161)
    glass(.394,.231,.189,"jar",false,1.134)
    glass(.681,.166,.637,"olive",true,.916)
    article("tin",.062,.174,-.714,.886,HALF)
    paper(-.551,.146,-.729,.164,true)
    paper(.517,.403,.741,.108,false)
    for i in 17:
        var p := Vector3(f(-.479,-.066),.632,f(-.31,-.067))
        fallen(p,f(.066,.14),f(-PI,PI),pick(["rust","dry","leaf","ochre"]))
    # Frayed binding draped over the stack.
    var cord := [Vector3(-.384,.869,-.09),Vector3(-.371,.899,.011),Vector3(-.369,.773,.034),
        Vector3(-.406,.495,.031),Vector3(-.527,.28,.032),Vector3(-.56,.135,.052)]
    for j in range(1,cord.size()):
        rod("rope",cord[j-1],cord[j],.005,5)
    for i in 4:
        rod("rope",cord[-1],cord[-1]+Vector3(f(-.02,.02),-.037,f(-.02,.026)),.0016,4)

func kitchen_cabinet() -> void:
    var c := Vector3(-.173,0.,-.214)
    for side in [-1.,1.]:
        for end in [-1.,1.]:
            box("rotted",c+Vector3(.372*side,.05,end*.161),Vector3(.047,.10,.042))
        box("paint",c+Vector3(.39*side,.435,0),Vector3(.023,.708,.399))
    # Split back boards, tarnished enamel edging and exposed drawers.
    for j in 7:
        box("pine" if j%3 else "rotted",c+Vector3((j-3)*.108,.436,-.182),Vector3(.106,.706,.019))
    for y in [.114,.382,.627,.78]:
        var line: Vector3 = c+Vector3.UP*y
        box("oak",line,Vector3(.771,.026,.39))
        box("cream",line+Vector3.BACK*.2,Vector3(.804,.029,.016))
    round_box("paint",c+Vector3.UP*.809,Vector3(.843,.043,.454),.007)
    for i in 2:
        var d := c+Vector3(.19 if i else -.185,.699,.259 if i else .173)
        box("cream",d,Vector3(.365,.115,.028))
        box("rotted",d+Vector3(0,-.041,-.163),Vector3(.357,.013,.324))
        for side in [-1.,1.]:
            box("slat",d+Vector3(.171*side,0,-.164),Vector3(.012,.093,.317))
        rod("brass",d,d+Vector3.BACK*.053,.011)
        ellipsoid("iron",d+Vector3.BACK*.055,Vector3(.022,.02,.016),Vector3.ZERO,8)
    var hinge := c+Vector3(-.382,.375,.214)
    var turn := Basis(Vector3.UP,-.734)
    var door := hinge+turn.x*.185
    box("slate",door,Vector3(.373,.464,.019),turn.get_euler())
    for x in [-.161,.161]:
        box("paint",door+turn*Vector3(x,0,.011),Vector3(.042,.457,.02),turn.get_euler())
    for h in [-.208,.208]:
        box("paint",door+turn*Vector3(0,h,.011),Vector3(.281,.042,.019),turn.get_euler())
    for h in [-.166,.166]:
        cylinder("oxide",hinge+Vector3.UP*h,.011,.074,Vector3.ZERO,7)
    ellipsoid("brass",door+turn*Vector3(.162,.162,.039),Vector3(.017,.016,.021),turn.get_euler(),8)
    mark(-.181,-.202,.777,.386,0.,"171810",.88)
    basin(-.08,-.167,.113,.055,.11,false,.397)
    glass(.101,-.238,.079,"jar",false,.928,.398)
    glass(.073,-.168,.188,"amber",false,.781,.13)
    article("pitcher",-.406,-.196,.583,.868,.0,.0,.831)
    article("pot",.446,-.227,-.213,1.17)
    basin(.476,.139,.156,.082)
    glass(.184,.293,.2,"olive",true,.934)
    paper(-.174,.323,.315,.186,false)
    for j in 16:
        shard(Vector3(f(-.582,.162),.003,f(.227,.449)),f(.024,.072),f(-PI,PI),pick(["milk","blue"]),"shard")
    objects += 1

func drum_dump() -> void:
    mark(-.184,.094,.916,.613,.367,"221512",.869)
    article("drum",-.412,-.132,.243,1.04)
    article("drum",.378,.007,.276,.893,HALF)
    article("oil",-.25,.318,-.372,1.072,HALF)
    article("tin",-.604,.342,-.261,.83)
    pipe(Vector3(.037,.049,-.391),Vector3(.103,.049,.426),.047)
    board(Vector3(.722,.026,.224),Vector3(.929,.026,-.392),.086,.052,"rotted")
    for i in 17:
        mark(f(-.578,.637),f(.149,.597),f(.037,.196),f(.015,.125),f(-1.08,1.032),"1e120d",.849)

func bracken(p: Vector3,yaw: float,length: float) -> void:
    var h := Vector3(sin(yaw),0,cos(yaw))
    var across := h.cross(Vector3.UP)
    var last := p
    var tone := pick(["faded","fern","dry","reed","rust"])
    for j in range(1,12):
        var t := j/11.
        var c := p+(h*t+Vector3.UP*(1.59*t-t*t*1.29))*length
        rod("stem",last,c,.0037*(1.19-t*.79),4)
        if j>1:
            for side in [-1.,1.]:
                var s := f(.86,1.12)*length*(1.099-t)*.231
                var end: Vector3 = c+h*s*.51+across*side*s-Vector3.UP*s*.418
                var mid := c.lerp(end,.595)+Vector3.UP*s*.266
                var w := h*.142*s
                quad(tone,c,mid-w,end,mid+w,Vector3.UP)
                for k in range(1,4):
                    var at := c.lerp(mid,k*.25)
                    tri(tone,at-w,at-w*2.286,at.lerp(end,.336),Vector3.UP)
                    tri(tone,at+w,at+w*2.285,at.lerp(end,.337),Vector3.UP)
        last = c

func brush_heap() -> void:
    wood(Vector3(-.932,.086,-.122),Vector3(.603,.082,.14),.098,"bark")
    wood(Vector3(-.73,.169,-.364),Vector3(.657,.191,.001),.106,"birch")
    wood(Vector3(-.773,.206,.189),Vector3(.348,.154,-.421),.066,"rotted")
    for j in 11:
        var a := Vector3(f(-.91,-.285),f(.046,.347),f(-.281,.257))
        var b := Vector3(f(.21,.877),f(.062,.292),f(-.327,.169))
        var c := a.lerp(b,f(.32,.736))+Vector3.UP*.081
        rod("bark",a,c,.017,6)
        rod("rotted",c,b,.011,5)
        rod("oak",c,c+Vector3(f(.068,.327),f(.057,.298),f(-.211,.216)),.008,5)
    for i in 3:
        var p := Vector3(-.531+i*.491,-.018,.143 if i!=1 else -.311)
        for j in 6:
            bracken(p,TAU*j/6.+f(-.406,.403),f(.297,.536))
    for j in 9:
        var p := Vector3(.417+.304*cos(j*2.4),.004,.343+.128*sin(j*2.4))
        var r := f(.018,.057)
        rod("shard",p,p+Vector3.UP*r*1.528,r*.24,7)
        ellipsoid("dry",p+Vector3.UP*r*1.528,Vector3(r,r*.54,r),Vector3(.073,.242,-.183),8)
    objects += 11

# Low accents for roadside ditches, fence gaps and the ends of a spill.
# They have their own floor pivots and can be used independently.
func paper_trail() -> void:
    paper(-.478,-.021,.64,.207,true)
    paper(-.328,-.044,-.169,.168,true,.014)
    paper(.267,.096,.497,.225,true)
    paper(.519,-.116,-.81,.114,false)
    paper(.718,-.039,-.339,.083,false)
    article("tin",-.092,-.064,.812,.839,HALF)
    for i in 11:
        var p := Vector3(f(-.679,.706),.007,f(-.193,.162))
        shard(p,f(.027,.071),f(-.56,.46),pick(["pulp","paper","print"]),"paper")
    for i in 6:
        var p := Vector3(f(-.121,.165),.006,f(.048,.228))
        cylinder("oxide",p,.017,.009,Vector3.ZERO,12)
        cylinder(pick(["teal","tin","oxide"]),p+Vector3.UP*.005,.015,.002,Vector3.ZERO,12)
    objects += 6

func pottery_scatter() -> void:
    mark(.029,.031,.646,.41,.31,"311c0a",.938)
    for i in 24:
        var t := f(0.,TAU)
        var r := sqrt(f(.002,1.))
        chip(cos(t)*r*.461,sin(t)*r*.251,.001,f(.015,.074),pick(["peat","earth","coal"]),.497)
    # Broken arcs preserve the thick rolled lip outside and the darker
    # raw clay on the cuts. Rest the surviving flange on the ground.
    for piece_index in 3:
        var pos: Vector3 = [Vector3(-.318,.004,-.082),Vector3(.273,.004,-.109),Vector3(.018,.003,.143)][piece_index]
        var frame := Basis(Vector3.UP,[.891,-1.22,.24][piece_index])
        var height: float = [.196,.136,.091][piece_index]
        var reach: float = [1.34,.859,.933][piece_index]
        var prev := []
        for j in 12:
            var a := (j/11.-.5)*2.*reach
            var angle := Vector3(sin(a),cos(a),0.)
            var loss := .027*absf(sin(a*11.))
            var ring := []
            for coords: Vector2 in [Vector2(.091,-height*.5+loss),Vector2(.137,height*.5-.026),
                    Vector2(.147,height*.5-.024),Vector2(.147,height*.5),
                    Vector2(.126,height*.5),Vector2(.077,-height*.5+loss)]:
                var lower := lerpf(.076,.126,clampf((coords.y+height*.5)/height,0.,1.))*cos(reach)
                ring.append(pos+frame*(angle*coords.x+Vector3(0,-lower,coords.y)))
            if j:
                for k in 6:
                    var l := (k+1)%6
                    var normal := frame*angle
                    if k==3 or k==5:
                        normal = frame.z*(1. if k==3 else -1.)
                    if k==4:
                        normal *= -1.
                    quad(["brick","tile","tile","brick2","dark","tile"][k],prev[k],ring[k],
                        ring[l],prev[l],normal)
            if j==0 or j==11:
                quad("tile",ring[0],ring[1],ring[4],ring[5],frame.x)
                quad("tile",ring[1],ring[2],ring[3],ring[4],frame.x)
            prev = ring
        mark(pos.x,pos.z,.309,.263,0.,"23190d",.826)
    for j in 21:
        var x := f(-.612,.633)
        var z := f(.051,.276)
        if absf(x)<.136:
            z = f(-.231,.012)
        shard(Vector3(x,.004,z),f(.032,.092),f(-2.78,2.66),pick(["brick","tile","brick2"]),"dark")
    objects += 24

func gutter_leaves() -> void:
    # A long asymmetric windrow. Keep enough visible ground for it to
    # feather into a dirt verge even when the extra litter is hidden.
    mark(-.164,0.,1.061,.374,-.097,"824321",.722)
    for i in 11:
        var x := f(-.869,.783)
        chip(x,.081*sin(x*8.),-.003,f(.026,.072),pick(["moss","earth","bark","coal"]),.348)
    for i in 109:
        var x := f(-1.,.856)
        var z := .098*sin(8.*x)+f(-.197,.189)*(.531+absf(sin(5.*x))*.705)
        var h := .008+f(.001,.021)*(1.-absf(z)*3.)
        fallen(Vector3(x,h,z),f(.055,.163),f(-1.93,.315),pick(["leaf","rust","ochre","dry","faded","moss"]))
    for j in 4:
        var a := Vector3(f(-.96,.339),.016,f(-.189,.181))
        var b := a+Vector3(f(.193,.514),.01,f(-.163,.116))
        rod("bark",a,b,.011,6)
        rod("rotted",a.lerp(b,.63),b+Vector3(-.031,.027,.092),.006,5)
    objects += 15

func mossy_rubble() -> void:
    mark(-.141,.023,.914,.477,.167,"665134",.818)
    for i in 24:
        var t := f(0.,TAU)
        var r := sqrt(f(.003,1.))
        var p := Vector3(-.061+cos(t)*r*.811,-.008,sin(t)*r*.316)
        var s := f(.019,.147)*(1.074-.38*r)
        chip(p.x,p.z,p.y,s,pick(["moss","stone","slime","earth","ash"]),f(.541,.86))
    brick(.259,-.031,.456,"brick",.697)
    brick(-.183,.082,-.728,"brick2",.41)
    for i in 28:
        var p := Vector3(f(-.741,.781),.003,f(-.25,.264))
        shard(p,f(.017,.073),f(-2.78,2.66),pick(["tile","brick2","chalk","flake"]),"stone")
    for j in 5:
        bracken(Vector3(-.471,-.009,-.03),TAU*j/5.+.34,f(.178,.315))
    objects += 24
