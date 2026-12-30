extends RefCounted
## One authored model per piece. Extract the local meshes from Ashfall's existing
## builders without constructing a house, registering interactions or using its
## room-specific UV2 light map. Local front +Z, Y=0 on the supporting surface.
const Damage = preload("res://tools/art/household/damage.gd")
const Kit = preload("res://scripts/levels/c07/kit.gd")
const Bath = preload("res://scripts/levels/c07/wash.gd")
const Kitchen = preload("res://scripts/levels/c07/kitchen.gd")
const Lounge = preload("res://scripts/levels/c07/living.gd")
const Bedroom = preload("res://scripts/levels/c07/bedroom.gd")
const Life = preload("res://scripts/levels/c07/still_life.gd")
const Keepsakes = preload("res://scripts/levels/c07/keepsakes.gd")
const Destinations = preload("res://scripts/levels/crossroads_destinations.gd")
const Interiors = preload("res://scripts/levels/crossroads_interiors.gd")
const FOLDER := "res://scenes/props/household/"
const WEST := -PI*.5
const EAST := PI*.5
# Mount (X, Y, Z, facing), footprint width, collision height, depth.
# Wall-hung pieces use their hanging point and have no floor collision.
const CUTS := {
    "toilet":[Vector4(6.655,0,4.37,WEST),.4,.515,.67],
    "washbasin":[Vector4(6.775,0,5.095,WEST),.55,.91,.43],
    "corner_shower":[Vector4(6.60,0,3.53,0),.80,.183,.80],
    "hall_bench":[Vector4(4.53,0,7.97,PI),.80,.422,.34],
    "hall_drawer":[Vector4(4.53,0,7.97,PI),.80,.422,.34],
    "boot_bench":[Vector4(4.53,0,7.97,PI),.80,.422,.34],
    "fridge":[Vector4(6.68,0,.43,WEST),.60,1.46,.62],
    "stove":[Vector4(6.68,0,2.58,WEST),.60,.90,.62],
    "kitchen_sink":[Vector4(6.68,0,1.03,WEST),.60,.86,.62],
    "counter":[Vector4(6.68,0,1.805,WEST),.95,.86,.62],
    "dresser":[Vector4(4.325,0,1.38,EAST),.78,1.86,.39],
    "dining_table":[Vector4(1.30,0,4.82,0),1.12,.76,.76],
    "dining_chair":[Vector4(1.3,0,4.16,0),.44,.46,.44],
    "split_chair":[Vector4.ZERO,.62,.65,.62],
    "divan":[Vector4(.47,0,7.05,EAST),2.,.741,.84],
    "writing_desk":[Vector4(3.22,0,7.83,PI),1.18,.73,.58],
    "coffee_table":[Vector4(1.84,0,7.095,WEST),.77,.46,.52],
    "wardrobe":[Vector4(3.68,0,.77,WEST),1.40,1.98,.62],
    "timber_bed":[Vector4(1.03,0,2.68,EAST),.96,.59,2.],
    "double_bed":[Vector4(1.03,0,2.68,EAST),1.5,.59,2.],
    "rail_bed":[Vector4(1.03,0,.52,EAST),.96,.59,2.],
    "iron_frame":[Vector4(1.03,0,.52,EAST),.96,.355,2.],
    "chest":[Vector4.ZERO,1.05,1.52,.55],
    "bookshelf":[Vector4.ZERO,1.05,1.52,.55],
    "shelf_drawer":[Vector4.ZERO,1.05,1.52,.55],
    "wall_hanging":[Vector4(0,1.527,6.965,EAST),2.208,0,.05],
    "wall_clock":[Vector4(0,1.76,4.77,EAST),.384,0,.116],
    "valley_print":[Vector4(0,1.59,1.607,EAST),.782,0,.057],
    "kitchen_tiles":[Vector4(7,.86,2.451,WEST),.968,0,.159],
    "rag_runner":[Vector4(1.131,0,1.594,0),1.898,0,.78],
    "coat_rail":[Vector4(4.53,1.684,8.132,PI),.80,0,.34],
    "cot":[Vector4(1.03,0,.52,EAST),.78,.87,1.37],
    "highchair":[Vector4(1.30,0,4.16,0),.44,.765,.44],
    "produce_bin":[Vector4.ZERO,1.0,.58,.62],
    "book":[Vector4(1.798,.46,7.068,0),.213,0,.28],
    "plates":[Vector4.ZERO,.22,0,.22],
    "sliding_case":[Vector4.ZERO,.31,0,.074],
    "folded_towel":[Vector4.ZERO,.32,0,.25]
}

# Preserve the existing mirror and its clips as a single movable front.
# The shelf contents and soap tray remain stationary. Clear the one pantry
# canister that occupies the place where the actual rolled item will go.
class Cut extends "res://scripts/levels/c07/kit.gd":
    var part: String
    var mirror: Kit
    var bare := false
    var used := {}
    func _face(batch: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3,frame: Basis) -> void:
        if bare:
            return
        if part=="coat_rail" and (a.y+b.y+c.y)/3.<.445:
            return
        if part=="double_bed" and minf(a.y,minf(b.y,c.y))>.505 and maxf(a.y,maxf(b.y,c.y))<.69 and maxf(a.x,maxf(b.x,c.x))<.578 and minf(a.x,minf(b.x,c.x))>.126:
            used[batch] = true
            for offset in [-.228,.228]:
                var z: float = 2.68*.42+offset
                super._face(batch,_case_width(a,z),_case_width(b,z),_case_width(c,z),n,frame)
            return
        if part=="boot_bench" or part=="hall_drawer":
            var p := (a+b+c)/3.
            if part=="boot_bench" and p.y>.445:
                return
            if p.y<.38 and absf(p.x-4.53)<.344:
                return
        used[batch] = true
        super._face(batch,a,b,c,n,frame)
    func _case_width(p: Vector3,z: float) -> Vector3:
        return Vector3(p.x,p.y,p.z*.58+z)
    func round_box(key: String,center: Vector3,size: Vector3,radius: float,rotation := Vector3.ZERO) -> void:
        if part=="divan" and key=="teal" and center.z>7.35 and center.y<.44:
            key = "loose_seat"
        if part=="iron_frame" and key=="sand" and size.x>1.80:
            bare = true
        if part=="washbasin" and center.y>1.48 and center.x>6.93:
            mirror.round_box("silvering" if key=="tin" else key,center,size,radius,rotation)
        else:
            super.round_box(key,center,size,radius,rotation)
    func box(key: String,center: Vector3,size: Vector3,rotation := Vector3.ZERO) -> void:
        if part=="iron_frame" and key=="pine" and size.z>.76:
            return
        if part=="washbasin" and key=="brass" and center.x>6.93 and center.y>1.2:
            mirror.box(key,center,size,rotation)
        elif part=="boot_bench" and center.y>.48:
            return
        else:
            super.box(key,center,size,rotation)
    func cylinder(key: String,center: Vector3,radius: float,height: float,rotation := Vector3.ZERO,sides := 12) -> void:
        if part=="dresser" and absf(center.z-1.188)<.002 and center.y>=1.422:
            return
        super.cylinder(key,center,radius,height,rotation,sides)
    func rod(key: String,a: Vector3,b: Vector3,radius: float,sides := 8) -> void:
        if part=="iron_frame" and key=="flax":
            return
        if part in ["boot_bench","hall_drawer","coat_rail"] and a.y<.38:
            return
        if part=="boot_bench" and a.y>.48:
            return
        if part=="divan" and key=="c07_welt" and a.z>7.35 and a.y<.44:
            key = "loose_welt"
        super.rod(key,a,b,radius,sides)
    func ellipsoid(key: String,center: Vector3,radii: Vector3,rotation := Vector3.ZERO,sides := 12) -> void:
        # Shoe tips share the bag's leather batch and bypass _face.
        if part in ["boot_bench","hall_drawer","coat_rail"] and center.y<.38:
            return
        if part!="boot_bench" or center.y<.48:
            super.ellipsoid(key,center,radii,rotation,sides)
    func moving(parent: Node3D):
        return Kit.new(parent,windows,_materials)

static func palette() -> Dictionary:
    var mats := Kit.PALETTE.create()
    for key: String in mats:
        var mat: StandardMaterial3D = mats[key]
        if mat.ao_on_uv2:
            mat.ao_enabled = false
            mat.ao_on_uv2 = false
            mat.ao_texture = null
        mat.resource_name = "Household / "+key
    return mats

static func colors(k: Kit) -> void:
    k.tint("silvering","tin",Color("a9bcba"))
    k.tint("c07_wash_glaze","tile",Color("82a6a1"))
    k.tint("c07_welt","teal",Color(.66,.72,.71))
    k.tint("loose_seat","teal",k.mat("teal").albedo_color)
    k.tint("loose_welt","c07_welt",k.mat("c07_welt").albedo_color)
    k.tint("c07_beech","pine",Color(.88,.74,.56))
    k.tint("c07_sage","tile",Color("86a18c"))
    k.tint("c07_mist","tile",Color("a8b8b0"))

static func _make_slider(asset: Node3D,travel: Vector3,seat: Vector3,clearance: Vector3,follows := false) -> Node3D:
    var slide := Node3D.new()
    slide.name = "Slide"
    asset.add_child(slide)
    asset.set_meta("travel",travel)
    asset.set_meta("seat",seat)
    asset.set_meta("clearance",clearance)
    asset.set_meta("drawer",follows)
    return slide

static func _front(asset: Node3D,body: Node3D,component: String,seat: Vector3,clearance: Vector3) -> void:
    var front := body.get_node(component) as Node3D
    var shift: Vector3 = body.basis*front.get_meta("slide")
    var rig := _make_slider(asset,shift,body.transform*seat,clearance)
    var local := body.transform*front.transform
    body.remove_child(front)
    rig.add_child(front)
    front.transform = local
    asset.set_meta("pull",local.origin)

static func build(id: String) -> Node3D:
    var cut: Array = CUTS[id]
    var p: Vector4 = cut[0]
    var asset := Node3D.new()
    asset.name = id.to_pascal_case()
    asset.set_meta("footprint",Vector3(cut[1],cut[2],cut[3]))
    var frame := Node3D.new()
    frame.name = "Frame"
    asset.add_child(frame)
    frame.transform = Transform3D(Basis(Vector3.UP,p.w),Vector3(p.x,p.y,p.z)).affine_inverse()
    if id=="double_bed":
        frame.transform = frame.transform.scaled(Vector3(1.5/.96,1,1))
    if id=="cot":
        frame.transform = frame.transform.scaled(Vector3(.78/.96,1,1.37/2.))
    if id=="highchair":
        frame.transform = frame.transform.scaled(Vector3(.85,1.24,.848))
    var k := Cut.new(frame,[],palette())
    k.part = id
    colors(k)
    match id:
        "toilet": Bath._closet(k)
        "washbasin": _wash(k,asset)
        "corner_shower": Bath._shower(k)
        "hall_bench","hall_drawer","boot_bench","coat_rail":
            Bath._boot_bench(k)
            if id in ["hall_drawer","boot_bench"]:
                k.part = ""
                _drawers(asset,k,"bench")
        "fridge": Kitchen._fridge(k)
        "stove": Kitchen._range(k)
        "kitchen_sink": Kitchen._sink(k)
        "counter": Kitchen._worktop(k)
        "dresser":
            Kitchen._pantry(k)
            _front(asset,frame,"PantryFront",Vector3(4.292,1.423,1.192),Vector3(.236,.318,.207))
        "dining_table": Lounge._breakfast_table(k)
        "dining_chair": Lounge._meal_chair(k,4.16,1.0)
        "highchair":
            Lounge._meal_chair(k,4.16,1.0)
            for x: float in [1.118,1.482]:
                k.box("oak",Vector3(x,.536,4.263),Vector3(.026,.177,.028))
                k.round_box("c07_beech",Vector3(x,.61,4.15),Vector3(.04,.031,.326),.005)
            k.round_box("c07_beech",Vector3(1.3,.636,4.307),Vector3(.487,.024,.185),.011)
            k.box("oak",Vector3(1.3,.219,4.37),Vector3(.397,.027,.083))
        "cot":
            Bedroom._bed(k,.52,true)
            for z: float in [.076,.964]:
                k.round_box("oak",Vector3(1.03,.839,z),Vector3(1.96,.044,.042),.006)
                for i in 19:
                    k.rod("oak",Vector3(.121+i*.101,.319,z),Vector3(.121+i*.101,.83,z),.012)
            # Bring the shorter footboard up to the guard rails.
            k.rod("iron",Vector3(1.995,.837,.076),Vector3(1.995,.837,.964),.014)
            for z: float in [.076,.964]:
                k.rod("iron",Vector3(1.995,.609,z),Vector3(1.995,.848,z),.014)
        "produce_bin": _produce(k)
        "split_chair": Damage.new(k).split_seat()
        "divan": Lounge._divan(k)
        "writing_desk": Lounge._writing_desk(k)
        "coffee_table": Lounge._magazine_table(k)
        "wardrobe":
            Bedroom._wardrobe(k)
            _front(asset,frame,"WardrobeFront",Vector3(3.57,.672,.421),Vector3(.31,.134,.146))
        "timber_bed","rail_bed","double_bed","iron_frame":
            Bedroom._bed(k,.52 if id in ["rail_bed","iron_frame"] else 2.68,id in ["rail_bed","iron_frame"])
            if id=="iron_frame":
                k.bare = false
                var wire := Node3D.new()
                wire.name = "BrokenSprings"
                frame.add_child(wire)
                wire.transform = frame.transform.affine_inverse()
                var links := Kit.new(wire,[],k._materials)
                Damage.new(links).wire_bed()
                links.finish("Links")
        "chest","bookshelf","shelf_drawer":
            _drawers(asset,k,id)
        "wall_hanging": Keepsakes._weaving(k)
        "wall_clock": Keepsakes._clock(k)
        "valley_print": Keepsakes._picture(k)
        "kitchen_tiles": Keepsakes._splashback(k)
        "rag_runner": Keepsakes._runner(k)
        "book": Life._reader(k)
        "plates": Kitchen._plates(k,Vector3.ZERO)
        "sliding_case": Life._pencil_case(k,Vector3.ZERO)
        "folded_towel": Life._folded_towel(k,Vector3.ZERO)
        _: push_error("Unregistered household part "+id)
    for key: String in k._batches.keys():
        if not k.used.has(k._batches[key]):
            k._batches.erase(key)
    if not k._batches.is_empty():
        k.finish("Finish")
    if cut[2]>0:
        var body := StaticBody3D.new()
        body.name = "Contact"
        body.collision_mask = 0
        asset.add_child(body)
        _contact(body,"Footprint",Vector3(0,cut[2]*.5,0),Vector3(cut[1]-.008,cut[2],cut[3]-.008))
        match id:
            "highchair":
                _contact(body,"ChairBack",Vector3(0,.9,-.143),Vector3(.323,.323,.04))
            "dining_chair":
                _contact(body,"ChairBack",Vector3(0,.65,-.188),Vector3(.39,.477,.046))
            "corner_shower":
                _contact(body,"ShowerScreen",Vector3(.22,1.14,.342),Vector3(.326,1.981,.047))
            "hall_bench","hall_drawer":
                _contact(body,"CoatHooks",Vector3(0,1.15,-.096),Vector3(.785,1.46,.134))
            "timber_bed","rail_bed","iron_frame","double_bed":
                _contact(body,"Headboard",Vector3(0,.46,-.965),Vector3(cut[1]-.036,.92,.048))
                _contact(body,"HeadboardFoot",Vector3(0,.34,.965),Vector3(cut[1]-.036,.68,.048))
    return asset

static func _contact(body: StaticBody3D,id: String,at: Vector3,span: Vector3) -> void:
    var hit := CollisionShape3D.new()
    hit.name = id
    var shape := BoxShape3D.new()
    shape.size = span
    hit.position = at
    hit.shape = shape
    body.add_child(hit)

static func _wash(k: Cut,asset: Node3D) -> void:
    var seat := Vector3(6.922,1.449,5.045)
    var slide := _make_slider(asset,Vector3.UP*.324,k.root.transform*seat,Vector3(.233,.243,.092))
    var door := Node3D.new()
    door.name = "Mirror"
    door.transform = k.root.transform.translated_local(Vector3(-.103,0,0))
    slide.add_child(door)
    k.mirror = Kit.new(door,[],k._materials)
    Bath._basin(k)
    k.mirror.finish("GlassFront")
    asset.set_meta("pull",door.transform*Vector3(6.944,1.578,5.044))
    # Recess the original mirror on two worn channels above the existing ledge.
    k.box("darkwood",Vector3(6.981,1.587,5.044),Vector3(.014,.689,.302))
    for side in [-1,1]:
        k.box("sky",Vector3(6.923,1.588,5.044+side*.151),Vector3(.108,.688,.012))
        k.box("tin",Vector3(6.923,1.584+side*.337,5.044),Vector3(.108,.014,.296))
    k.box("enamel",Vector3(6.923,1.442,5.044),Vector3(.108,.012,.296))

# Reuse Crossroads' storage cabinet and sliding tray, without the retired
# level's IDs, scripts or world coordinates. The shelving variant removes
# two fronts, leaving room for tools, books or the AF06 cup marks.
static func _drawers(asset: Node3D,k: Kit,kind: String) -> void:
    var src := Interiors.new()
    var holder := Node3D.new()
    src.furniture_materials = {"timber":k.mat("walnut"),"dark":k.mat("darkwood")}
    src._cabinet(holder,Vector2.ZERO,0.0,"portable")
    var unit := holder.get_node("StorageCabinet")
    var bench := kind=="bench"
    var open_back := kind in ["bookshelf","shelf_drawer"]
    var select := 2 if kind=="chest" else 0
    var scale := Vector3(.651,.618,.576) if bench else Vector3.ONE
    var center := Vector3(0,.19,.002) if bench else Vector3(0,.32+select*.42,0)
    if not bench:
        for n in unit.get_children():
            if n is MeshInstance3D:
                _part(k,n,n.position,Vector3.ONE)
        if open_back:
            for y: float in [.5125,.795,1.149]:
                k.box("oak",Vector3(0,y,0),Vector3(.914,.036,.494))
            if kind=="bookshelf":
                holder.free()
                src.free()
                return
        else:
            for i in 2:
                var fixed := unit.get_node("Drawer%d"%i) as Node3D
                for n: MeshInstance3D in fixed.get_children():
                    _part(k,n,fixed.position+n.position,Vector3.ONE)
    else:
        for side in [-1,1]:
            k.box("darkwood",Vector3(4.53+.318*side,.179,7.97),Vector3(.024,.295,.276))
        k.box("oak",Vector3(4.53,.055,7.97),Vector3(.65,.026,.276))
    var slide := _make_slider(asset,Vector3.BACK*(.161 if bench else .295),
        center+Vector3(0,-.131,.046)*scale,Vector3(.46,.205,.198)*scale,true)
    var leaf := Kit.new(slide,[],k._materials)
    var tray := unit.get_node("Drawer%d"%select)
    for n: MeshInstance3D in tray.get_children():
        _part(leaf,n,center+n.position*scale,scale)
    leaf.finish("Drawer")
    asset.set_meta("pull",center+Vector3(0,0,.262)*scale)
    holder.free()
    src.free()

static func _part(k: Kit,node: MeshInstance3D,at: Vector3,s: Vector3) -> void:
    var mat := "iron" if node.mesh.material==Interiors.IRON else ("darkwood" if node.mesh.material==k.mat("darkwood") else "walnut")
    k.round_box(mat,at,(node.mesh as BoxMesh).size*s,.004)

# Use the depot's actual ventilated produce crate. Drop any destination
# metadata and apply the same household timber palette as the furniture.
static func _produce(k: Kit) -> void:
    var source := Destinations.new()
    source.timber = k.mat("oak")
    source.dark = k.mat("darkwood")
    var holder := Node3D.new()
    source._crate(holder,Vector3.ZERO,Vector3(1,.58,.62))
    for slat: Node3D in holder.get_child(0).get_children():
        var mesh := slat.get_child(0) as MeshInstance3D
        k.round_box("oak" if mesh.material_override==source.timber else "darkwood",
            slat.position,(mesh.mesh as BoxMesh).size,.003)
    holder.free()
    source.free()
