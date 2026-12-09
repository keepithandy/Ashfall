extends "res://scripts/architecture/rural_cottage_v2.gd"
## Family and farmhouse variants. Standalone until site and ledger integration
## is validated. All positions use house-local metres and a floor at y=0.
@export_enum("Family residence","Farmhouse") var layout: int = 0
var span_width: float = 12.0
var span_depth: float = 12.0
var bays: int = 3

func _ready() -> void:
    if layout==1:
        span_width = 14.0
        span_depth = 16.0
        bays = 4
    super._ready()
    set_meta("room_count",bays*2+1)
    set_meta("bedrooms",3 if layout==1 else 2)
    set_meta("footprint",Vector2(span_width,span_depth))
    set_meta("layout_id","farmhouse_v2" if layout==1 else "family_v2")

func _shell(root: Node3D) -> void:
    var w := span_width
    var dep := span_depth
    _solid(root,"Foundation",Vector3(0,-0.16,0),Vector3(w,0.30,dep),CONCRETE)
    _solid(root,"Floor",Vector3(0,-0.02,0),Vector3(w-0.12,0.04,dep-0.12),FLOOR)
    for z in [-dep*0.5,dep*0.5]:
        # Preserve the original cottage's facade openings; extend both ends.
        _facade(root,float(z))
        var extra := (w-9.0)*0.5
        for side in [-1.0,1.0]:
            _solid(root,"FacadeExtension",Vector3(float(side)*(4.5+extra*0.5),HEIGHT*0.5,z),Vector3(extra,HEIGHT,0.26),PLASTER)
    for side in [-1.0,1.0]:
        var s := float(side)
        # Side-wall bays: a real opening in each room, with sill and lintel.
        var step := dep/float(bays)
        for j in range(bays):
            var center := -dep*0.5+(float(j)+0.5)*step
            var pier := (step-1.30)*0.5
            for end in [-1.0,1.0]:
                _solid(root,"SidePier",Vector3(s*w*0.5,HEIGHT*0.5,center+float(end)*(0.65+pier*0.5)),Vector3(0.26,HEIGHT,pier),PLASTER)
            _solid(root,"SideSill",Vector3(s*w*0.5,0.55,center),Vector3(0.26,1.10,1.30),PLASTER)
            _solid(root,"SideLintel",Vector3(s*w*0.5,2.49,center),Vector3(0.26,0.52,1.30),PLASTER)
            _solid(root,"SideGlazing",Vector3(s*w*0.5,1.665,center),Vector3(0.018,1.13,1.30),glazing)
            for dz in [-0.65,0.0,0.65]:
                _mesh(root,"WindowStile",Vector3(s*w*0.5,1.665,center+dz),Vector3(0.12,1.16,0.046),WOOD)
            for h in [1.10,2.23]:
                _mesh(root,"WindowRail",Vector3(s*w*0.5,h,center),Vector3(0.12,0.05,1.34),WOOD)
        var rise := 1.55 if layout==1 else 1.35
        var run := w*0.5+0.25
        var roof := _mesh(root,"PitchedRoof",Vector3(s*run*0.5,HEIGHT+rise*0.5,0),Vector3(sqrt(run*run+rise*rise),0.13,dep+0.64),ROOF)
        roof.rotation.z = -s*atan2(rise,run)
    var roof_rise := 1.55 if layout==1 else 1.35
    _solid(root,"Ceiling",Vector3(0,HEIGHT+0.04,0),Vector3(w,0.08,dep),PLASTER)
    for z in [-dep*0.5,dep*0.5]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var a := Vector3(-w*0.5,HEIGHT,z)
        var b := Vector3(0,HEIGHT+roof_rise,z)
        var c := Vector3(w*0.5,HEIGHT,z)
        for point in [a,b,c,c,b,a]:
            st.set_normal(Vector3(0,0,signf(z)))
            st.set_uv(Vector2(point.x,point.y))
            st.add_vertex(point)
        var gable := MeshInstance3D.new()
        gable.name = "ClosedGable"
        gable.mesh = st.commit()
        gable.material_override = PLASTER
        root.add_child(gable)
    _mesh(root,"RidgeCap",Vector3(0,HEIGHT+roof_rise+0.07,0),Vector3(0.26,0.10,dep+0.64),ROOF)

func _bay_partition(hall: Node3D,side: float,z: float,step: float,label: String) -> void:
    var x := side*1.05
    for section in [Vector2(z-step*0.5,z-0.55),Vector2(z+0.55,z+step*0.5)]:
        _solid(hall,"HallPartition",Vector3(x,HEIGHT*0.5,(section.x+section.y)*0.5),Vector3(0.13,HEIGHT,section.y-section.x),PLASTER)
    _solid(hall,"RoomLintel",Vector3(x,2.455,z),Vector3(0.13,0.59,1.10),PLASTER)
    _door(hall,label,Vector3(x,0,z-0.53),Vector3(0,1.05,0.51),Vector3(0.045,2.08,1.02),side*PI*0.5)

func _rooms(root: Node3D) -> void:
    var hall := _space(root,"Hall")
    var step := span_depth/float(bays)
    var left: Array[String] = ["Bedroom1","Bedroom2","KitchenDining"]
    var right: Array[String] = ["Bathroom","Utility","LivingRoom"]
    if layout==1:
        left = ["Bedroom1","Bedroom2","Pantry","KitchenDining"]
        right = ["Bedroom3","Bathroom","Utility","LivingRoom"]
    for s in [-1.0,1.0]:
        var side := float(s)
        var labels := left if side<0 else right
        for j in range(bays):
            var z := -span_depth*0.5+(float(j)+0.5)*step
            var label: String = labels[j]
            var room := _space(root,label)
            _bay_partition(hall,side,z,step,label)
            if j<bays-1:
                var room_width := span_width*0.5-1.05
                _solid(root,"CrossPartition",Vector3(side*(1.05+room_width*0.5),HEIGHT*0.5,z+step*0.5),Vector3(room_width,HEIGHT,0.13),PLASTER)
            _furnish_room(room,label,side,z,step)

func _furnish_room(room: Node3D,label: String,side: float,z: float,step: float) -> void:
    var wall := side*(span_width*0.5-0.65)
    var center := side*(span_width*0.5+1.05)*0.5
    if label.begins_with("Bedroom"):
        _solid(room,"BedFrame",Vector3(wall-side*0.14,0.25,z+0.58),Vector3(1.05,0.50,2.00),WOOD)
        _mesh(room,"Mattress",Vector3(wall-side*0.14,0.57,z+0.58),Vector3(0.98,0.17,1.88),fabric,0.045)
        _mesh(room,"Pillow",Vector3(wall-side*0.14,0.69,z+1.23),Vector3(0.68,0.11,0.37),ceramic,0.035)
        furniture.build_village_piece(room,"wardrobe",Vector3(center,0,z-step*0.5+0.42),0.0,label+str(layout),null)
    elif label=="Bathroom":
        _mesh(room,"TileFloor",Vector3(center,0.007,z),Vector3(span_width*0.5-1.43,0.014,step-0.28),ceramic)
        var tub := _space(room,"Bathtub")
        tub.position = Vector3(wall-side*0.06,0,z+0.60)
        _solid(tub,"BathBase",Vector3(0,0.11,0),Vector3(0.72,0.22,1.65),ceramic)
        for x in [-0.325,0.325]:
            _solid(tub,"BathSide",Vector3(x,0.37,0),Vector3(0.07,0.40,1.65),ceramic)
        for end in [-0.79,0.79]:
            _solid(tub,"BathEnd",Vector3(0,0.37,end),Vector3(0.65,0.40,0.07),ceramic)
        _mesh(tub,"Drain",Vector3(0,0.223,0.56),Vector3(0.055,0.005,0.055),IRON)
        _mesh(tub,"TapBlock",Vector3(0,0.59,0.76),Vector3(0.18,0.10,0.07),IRON,0.009)
        var wc := _space(room,"Toilet")
        wc.position = Vector3(center,0,z-step*0.5+0.47)
        fixtures.toilet(wc)
        _solid(wc,"PanCollision",Vector3(0,0.22,0.04),Vector3(0.37,0.44,0.50),ceramic).get_node("Surface").hide()
        _solid(wc,"CisternCollision",Vector3(0,0.64,-0.145),Vector3(0.36,0.40,0.18),ceramic).get_node("Surface").hide()
        var basin := _space(room,"Basin")
        basin.position = Vector3(wall,0,z-step*0.5+0.65)
        fixtures.basin(basin)
        _solid(basin,"BasinCollision",Vector3(0,0.80,0),Vector3(0.36,0.15,0.46),ceramic).get_node("Surface").hide()
    elif label=="KitchenDining":
        var stove_at := Vector3(center,0,z+step*0.5-0.82)
        var stove := _solid(room,"RangeBase",stove_at,Vector3(0.74,0.91,0.61),IRON)
        stove.get_node("Surface").hide()
        (stove.get_child(0) as CollisionShape3D).position.y = 0.455
        fixtures.cook_range(stove,"white")
        fixtures.kitchen_sink(room,stove_at,z+step*0.5,"white")
        _solid(room,"DiningTable",Vector3(center,0.76,z-0.70),Vector3(1.16,0.08,0.69),WOOD)
        for dx in [-0.45,0.45]:
            for dz in [-0.25,0.25]:
                _solid(room,"TableLeg",Vector3(center+dx,0.36,z-0.70+dz),Vector3(0.07,0.72,0.07),WOOD)
        fixtures.bowl(room,Vector3(center,0.80,z-0.70),0.13,0.07)
    elif label=="LivingRoom":
        furniture.build_village_piece(room,"sofa",Vector3(wall,0,z+0.60),-side*PI*0.5,label+str(layout),null)
        furniture.build_village_piece(room,"television",Vector3(center-side*0.55,0,z+step*0.5-0.45),PI,label+str(layout),null)
    else:
        # The utility and pantry stay usable and visually distinct.
        furniture.build_village_piece(room,"work_chest",Vector3(wall,0,z+0.68),-side*PI*0.5,label+str(layout),null)
        _solid(room,"StorageShelf",Vector3(center,0.99,z-step*0.5+0.31),Vector3(1.10,1.98,0.42),WOOD).get_node("Surface").hide()
        for h in [0.18,0.75,1.32,1.89]:
            _mesh(room,"ShelfBoard",Vector3(center,h,z-step*0.5+0.31),Vector3(1.10,0.04,0.42),WOOD)
        for dx in [-0.53,0.53]:
            _mesh(room,"ShelfEnd",Vector3(center+dx,0.99,z-step*0.5+0.31),Vector3(0.04,1.98,0.42),WOOD)
        _mesh(room,"StoredCarton",Vector3(center,0.91,z-step*0.5+0.31),Vector3(0.25,0.27,0.24),fabric)
