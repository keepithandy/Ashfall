extends "res://tools/verbove/traffic_mesh.gd"
## Studio props in small outdoor groups. Poses are relative to the site,
## local +Z towards the yard. The source scenes and their materials stay intact.
const CONCRETE:=Color("9c9988")
const GREEN:=Color("47625a")
const BLUE_GREY:=Color("54686b")
const PINE:=Color("a68b65")
const WALNUT:=Color("6c513a")
const COATS={
    "bicycle_rack":{"Trim":DARK,"Porcelain":ZINC},
    "abandoned_bicycle":{"Trim":INK,"Inset":ZINC,"Porcelain":Color("79503a")},
    "concrete_bollard":{"*":CONCRETE},
    "cable_spool":{"Trim":RUBBER,"Porcelain":TIMBER},
    "chain_link_fence_section":{"*":BACK,"Box0":DARK,"Box1":DARK,"Box2":DARK,"Box3":DARK},
    "construction_sawhorse":{"Trim":WALNUT,"Porcelain":TIMBER},
    "folding_stepladder":{"Porcelain":WALNUT,"Trim":PINE},
    "electrical_transformer_box":{"Trim":BACK,"Porcelain":GREEN},
    "industrial_water_tank":{"Trim":BACK,"Porcelain":BLUE_GREY},
    "jerry_can":{"*":Color("626148"),"Cylinder4":DARK},
    "loose_vehicle_tire":{"*":RUBBER},
    "park_bench":{"*":DARK,"Box4":TIMBER,"Box7":GREEN,"Box8":GREEN},
    "portable_generator":{"*":DARK,"Box4":ZINC,"Box5":OXIDE,"Box6":GREEN,"Cylinder7":ZINC},
    "public_payphone":{"Trim":DARK,"Porcelain":BLUE_GREY},
    "sandbag":{"*":Color("ac9877")},
    "stacked_concrete_pipes":{"*":CONCRETE},
    "steel_oil_drum":{"*":BACK,"Cylinder0":OXIDE},
    "traffic_cone":{"Box0":DARK,"Cylinder1":RED},
    "trash_bin":{"Cylinder0":GREEN,"Cylinder1":INK,"Torus2":BACK},
    "utility_pole":{"*":WHITE,"Cylinder0":WALNUT,"Box1":DARK,"Box6":DARK},
    "wheelbarrow":{"Trim":DARK,"Inset":ZINC,"Porcelain":BLUE_GREY},
    "wooden_barricade":{"*":TIMBER,"Box4":WHITE},
    "wooden_fence_section":{"*":TIMBER,"Box0":WALNUT,"Box1":WALNUT},
    "wooden_pallet":{"*":PINE,"Box7":WALNUT,"Box8":WALNUT,"Box9":WALNUT},
    "wooden_shipping_crate":{"*":PINE,"Box0":TIMBER},
    "workbench":{"*":GREEN,"Box4":PINE,"Box5":TIMBER},
}
var base:Transform3D
var grade:Callable

func _piece(id:String,x:=0.,z:=0.,yaw:=0.,lift:=0.) -> void:
    var at:=Vector3(x,0,z)
    var p:=base*at
    at.y=float(grade.call(p.x,p.z))-base.origin.y+lift
    frame=Transform3D(Basis(Vector3.UP,yaw),at)
    # Fit the footprint to the apron. Concrete and the telephone stay plumb.
    if id not in ["concrete_bollard","public_payphone","industrial_water_tank","electrical_transformer_box",
            "utility_pole","chain_link_fence_section"]:
        var dx:float=grade.call(p.x-.45,p.z)-grade.call(p.x+.45,p.z)
        var dz:float=grade.call(p.x,p.z-.45)-grade.call(p.x,p.z+.45)
        var normal:=Vector3(dx,.9,dz).normalized()
        var local:=base.basis.inverse()*normal
        frame.basis=Basis(Quaternion(Vector3.UP,local))*frame.basis
    prop(id,COATS[id])
    match id:
        "wooden_barricade":
            for i in 6:
                var stripe:float=(i-2.5)*.296
                polygon(PackedVector2Array([Vector2(stripe-.134,.638),Vector2(stripe+.008,.638),
                    Vector2(stripe+.134,.862),Vector2(stripe-.008,.862)]),.146,RED)
        "traffic_cone":
            for y in [.12,.42]:
                var band:=CylinderMesh.new()
                band.bottom_radius=.1725-(y-.054)*.138/.64
                band.top_radius=band.bottom_radius-.15*.138/.64
                band.radial_segments=16
                band.rings=1
                band.height=.15
                _mesh(band,Transform3D(Basis.IDENTITY,Vector3(0,y+.075,0)),WHITE)
        "public_payphone":
            rect(0,1.524,.514,.096,.306,ENAMEL,.029,0.,.013)
            text("ТЕЛЕФОН",0,1.524,.312,.458,.056,WHITE)
        "electrical_transformer_box":
            box(Vector3(0,-.085,0),Vector3(1.66,.231,1.06),CONCRETE)
        "industrial_water_tank":
            sleeve(0,-.31,.046,1.214,CONCRETE)
        "concrete_bollard":
            sleeve(0,-.17,.097,.169,BACK)
            sleeve(0,.57,.67,.175,WHITE)

func _feeder() -> void:
    # Four short, slack leads end at the ceramic caps on the west rack.
    # Keep the anchors in step with works.gd::_switchgear and bake_public.gd.
    const Plan=preload("res://scripts/verbove/land.gd").Plan
    var hut:Vector2=Plan.PLACES["Substation"]
    var origin:=Vector3(hut.x,float(grade.call(hut.x,hut.y))+.094,hut.y)
    var wire:=CylinderMesh.new()
    wire.top_radius=.014
    wire.bottom_radius=.014
    wire.rings=0
    wire.radial_segments=5
    for i in 4:
        var a:=Vector3([-.96,-.56,.56,.96][i],7.14,0.)
        var b:=base.affine_inverse()*(origin+Vector3(-2.54,6.108,-1.427+.946*i))
        var prev:=a
        for j in range(1,9):
            var t:=float(j)/8.
            var p:=a.lerp(b,t)-Vector3.UP*(1.98*t*(1.-t))
            wire.height=p.distance_to(prev)+.003
            var axis:=Basis(Quaternion(Vector3.UP,prev.direction_to(p)))
            _mesh(wire,Transform3D(axis,(prev+p)*.5),INK)
            prev=p

func _collection() -> void:
    # Reuse just the steel body and lids of the large wheeled bin. The
    # village has squat, lift-off containers on a single concrete pad.
    var id:="metal_dumpster"
    var source:Node=load("res://scenes/props/metal_dumpster.tscn").instantiate()
    box(Vector3(0,-.085,0),Vector3(2.31,.226,1.18),CONCRETE)
    for x in [-.521,.521]:
        sources.append(id)
        frame=Transform3D(Basis.from_scale(Vector3(.492,.807,.877)),Vector3(x,-.031,0))
        for part in ["Box0","Box1","Box6"]:
            var piece:MeshInstance3D=source.get_node(part)
            _mesh(piece.mesh,piece.transform,GREEN if part=="Box0" else DARK)
        frame=Transform3D.IDENTITY
        solid(Vector3(x,.499,0),Vector3(.915,.97,.957))
        for sign_side in [-1.,1.]:
            box(Vector3(x+sign_side*.47,.74,0),Vector3(.063,.082,.381),BACK)
    source.free()

func furnish(site:Node3D,height_at:Callable,group:String) -> void:
    base=site.transform
    grade=height_at
    match group:
        "utility_pole":
            _piece("utility_pole")
            sleeve(0,-.23,.22,.167,BACK)
            _feeder()
        "screen":
            # Access is from the hut, around the open front.
            surface=height_at
            footing=base
            _piece("chain_link_fence_section")
            frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(1.20,0,1.29))
            prop("chain_link_fence_section",COATS.chain_link_fence_section)
            frame.origin.z=3.78
            prop("chain_link_fence_section",COATS.chain_link_fence_section)
        "collection":
            _collection()
        "sacks":
            _piece("wooden_pallet")
            var deck:=frame
            # The same burlap shapes serve as grain sacks on the loading side.
            for at in [Vector3(-.28,.148,-.191),Vector3(.28,.148,-.176),
                    Vector3(-.29,.148,.202),Vector3(.268,.148,.198),Vector3(.04,.303,.044)]:
                frame=deck*Transform3D(Basis(Vector3.UP,at.x*.14),at)
                prop("sandbag",COATS.sandbag)
        "cycles":
            _piece("bicycle_rack")
            # Front wheel in the gap next to the second hoop.
            _piece("abandoned_bicycle",-.31,.774,1.488)
        "seat":
            _piece("park_bench")
            _piece("trash_bin",1.356,.124,-.12)
        "delivery":
            _piece("wooden_pallet")
            _piece("wooden_shipping_crate",0.,0.,.025,.148)
        "oil":
            _piece("steel_oil_drum")
            _piece("steel_oil_drum",.744,.134,.34)
            _piece("jerry_can",-.14,.546,.25)
        "shop":
            _piece("workbench")
            _piece("jerry_can",.53,.05,.18,.922)
            _piece("loose_vehicle_tire",-1.34,.37,-.18)
            _piece("loose_vehicle_tire",-1.32,.411,-.14,.218)
        "warning":
            _piece("wooden_barricade")
            _piece("traffic_cone",-1.29,.214,.22)
            _piece("traffic_cone",1.49,-.43,-.1)
        "cables":
            _piece("cable_spool")
            _piece("portable_generator",-1.16,.336,.1)
        "carpentry":
            _piece("construction_sawhorse")
            _piece("construction_sawhorse",.091,1.274,-.104)
        _:
            assert(COATS.has(group),"No local finish for "+group)
            _piece(group)
    finish(site,180. if group=="utility_pole" else (105. if group=="industrial_water_tank" else 74.))
