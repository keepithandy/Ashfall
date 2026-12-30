extends RefCounted
## Every floor piece comes from the neutral household collection.
## This file decides placement, local wear, and working compartments.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Schedule = preload("res://tools/art/household/schedule.gd")
const Placement = preload("res://tools/art/reclamation/placement.gd")
const Life = preload("res://scripts/levels/c07/still_life.gd")
const Details = preload("res://tools/art/reclamation/traces.gd")
var k: Kit
var stock: Placement
func _init(kit: Kit) -> void:
    k = kit
    stock = Placement.new(k)

func build() -> void:
    arrange([{"id":k.plot,"floor_cm":0,"fixtures":k.plan.fixtures}])
    Details.new(k).build()
    _lived_in()
    k.hand_off("HouseholdDetails",38)

# A future shell can supply all of its measured floors in one call.
# Damage and story details remain with the building.
func arrange(layers: Array) -> void:
    k.rng.seed = hash("fixtures-"+k.plot)
    for use: Dictionary in Schedule.sequence(k.plot,layers):
        var pose: Transform3D = use.pose
        var center := pose.origin
        var damaged := Geometry2D.is_point_in_polygon(Vector2(center.x,center.z),k.plan.exposure)
        if k.plan.has("damage_y"):
            damaged = damaged and is_equal_approx(center.y,k.plan.damage_y)
        var height := stock.fit(use.model,pose,use.width,use.depth,use.height,use.role,damaged,use.instance_id)
        if use.coat_rail:
            # Same bench and drawer in both homes, with the original wall rail above N04.
            stock.detail("coat_rail",pose*Vector3(0,1.684,-.162),pose.basis.get_euler())
            k.solid("CoatHooks"+str(k.fixtures.size()+1),pose*Vector3(0,1.15,-.096),
                Vector3(.785,1.46,.134),pose.basis.get_euler())
        k.wash()
        k.fixtures.append({"kind":use.kind,"room":use.room,"pose":pose,"height":height,
            "width":use.width,"depth":use.depth,"model":use.model,"role":use.role})
    k.hand_off("Household",60)
    k.root.set_meta("household_assets",PackedStringArray(stock.catalog))

func _lived_in() -> void:
    # Local silhouettes and small clusters of belongings. Surfaces with a
    # moving tray or an inspectable clue have their own clear space.
    var east := Vector3(0,PI*.5,0)
    var west := Vector3(0,-PI*.5,0)
    match k.plot:
        "S04":
            stock.detail("kitchen_tiles",Vector3(4.197,.86,1.81),west,Vector3(.945,1,1))
            stock.detail("folded_towel",Vector3(3.826,.861,.337),Vector3(0,.18,0))
            stock.detail("plates",Vector3(3.015,.86,.302))
            stock.detail("wall_clock",Vector3(.004,1.762,4.786),east)
            stock.detail("valley_print",Vector3(.697,1.597,2.523),Vector3(0,0,-.043))
            stock.detail("rag_runner",Vector3(1.426,.001,3.751),Vector3(0,1.54,0),Vector3(.924,1,1))
            stock.detail("book",Vector3(5.531,.622,.241),Vector3(0,.367,0))
            stock.detail("folded_towel",Vector3(6.588,.622,.229))
            stock.detail("wall_hanging",Vector3(7.815,1.557,1.484),west,Vector3(.832,.772,1))
            stock.detail("rag_runner",Vector3(6.052,.001,1.666),Vector3(0,1.64,0),Vector3(.924,1,.933))
        "C05":
            stock.detail("kitchen_tiles",Vector3(.004,.86,2.379),east,Vector3(.809,1,1))
            stock.detail("plates",Vector3(.378,.861,1.885))
            Life._mug(k,Vector3(.242,.862,1.467),Vector3.BACK,"enamel",.94)
            stock.detail("wall_clock",Vector3(4.642,1.631,1.991),Vector3(0,PI*.5,-.178))
            stock.detail("plates",Vector3(6.389,.765,1.347))
            Life._mug(k,Vector3(5.902,.764,1.234),Vector3.RIGHT,"cream",.937)
            Life._spoon(k,Vector3(5.988,.765,1.531),Vector3(-.92,0,.391))
            stock.detail("book",Vector3(5.175,.461,4.227))
            Life._mug(k,Vector3(5.055,.461,3.965),Vector3.LEFT,"teal",.924)
            stock.detail("folded_towel",Vector3(4.156,.787,7.323),Vector3(0,-1.26,0))
            stock.detail("valley_print",Vector3(3.912,1.427,7.116),Vector3(0,PI*.5,.207))
            _books(Vector3(4.322,.452,1.605))
            stock.detail("sliding_case",Vector3(4.345,.452,2.20),east)
        "N04":
            stock.detail("kitchen_tiles",Vector3(.004,.86,2.752),east)
            stock.detail("folded_towel",Vector3(.348,.86,2.225),Vector3(0,-1.283,0))
            Life._milk_can(k,Vector3(.335,.86,1.657))
            stock.detail("book",Vector3(5.446,.461,7.099),Vector3(0,.71,0))
            stock.detail("valley_print",Vector3(1.934,1.469,4.309),Vector3(0,PI*.5,-.122))
            stock.detail("rag_runner",Vector3(2.604,.001,4.862),Vector3(0,1.519,0),Vector3(1.19,1,.909))
            stock.detail("book",Vector3(7.157,.621,.224),Vector3(0,1.611,0))
            stock.detail("folded_towel",Vector3(3.716,1.145,7.88),Vector3(0,PI*.5,0))
            stock.detail("plates",Vector3(3.739,1.144,7.168))
            # The same decorated tiles as the splashback, taken down for repair.
            for i in 3:
                var p := Vector3(5.83+.021*i,.774+.017*i,4.753-.023*i)
                var angle := Vector3(0,-.27+.166*i,0)
                k.box("spall",p,Vector3(.198,.015,.20),angle)
                k.box("c07_sage",p+Vector3.UP*.008,Vector3(.197,.002,.198),angle)
            k.box("cream",Vector3(5.872,.818,4.707),Vector3(.121,.002,.121),Vector3(0,.85,0))

func _books(start: Vector3) -> void:
    for j in 5:
        var factor := .776+.039*(j%3)
        var tilt := Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,.224)
        var p := start+Vector3(.014*sin(j*2),.114*factor,j*.044)
        stock.detail("book",p,tilt.get_euler(),Vector3(factor,1+.163*(j%3),factor))
