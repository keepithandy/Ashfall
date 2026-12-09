@tool
extends RefCounted
## Visual-only fitted commercial interiors. No changes to existing furniture
## collision, source identifiers, building footprints or entry approaches.
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
var wood: StandardMaterial3D
var steel: StandardMaterial3D
var painted: StandardMaterial3D
var paper: StandardMaterial3D
var dark: StandardMaterial3D
var floor_mark: StandardMaterial3D
var parts := 0

func _mat(tint: Color,roughness: float=0.93) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.roughness = roughness
    m.metallic_specular = 0.12
    return m

func _group(parent: Node3D,label: String,at: Vector3=Vector3.ZERO,yaw: float=0.0) -> Node3D:
    var group := Node3D.new()
    group.name = label
    group.position = at
    group.rotation.y = yaw
    parent.add_child(group)
    return group

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,bevel: float=0.003) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.position = at
    visual.mesh = GEOMETRY.bevelled_box(size,bevel)
    visual.material_override = mat
    root.add_child(visual)
    parts += 1
    return visual

func _tube(root: Node3D,label: String,points: Array[Vector3],radius: float,mat: Material) -> void:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = GEOMETRY.tube(points,radius,8)
    visual.material_override = mat
    root.add_child(visual)
    parts += 1

func _label(root: Node3D,value: String,at: Vector3,pixel: float,tint: Color) -> void:
    var label := Label3D.new()
    label.name = "PrintedLabel"
    label.text = value
    label.position = at
    label.font_size = 48
    label.pixel_size = pixel
    label.modulate = tint
    label.outline_size = 0
    label.shaded = true
    root.add_child(label)

func finish(building: Node3D,half: Vector2,purpose: String) -> void:
    if building.has_node("CommercialInteriorFinish"):
        return
    parts = 0
    wood = TIMBER.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.58,0.50,0.39)
    steel = IRON.duplicate() as StandardMaterial3D
    steel.albedo_color = Color(0.48,0.47,0.42)
    painted = _mat(Color(0.35,0.39,0.32),0.82)
    paper = _mat(Color(0.67,0.63,0.52))
    dark = _mat(Color(0.18,0.18,0.16))
    floor_mark = _mat(Color(0.42,0.37,0.23),0.98)
    var root := _group(building,"CommercialInteriorFinish")
    # Preserve the original floor and walls; small fitted trims make their
    # junction read correctly. No geometry spans the doorway.
    for side in [-1.0,1.0]:
        _box(root,"WallBaseTrim",Vector3(float(side)*(half.x-0.255),0.075,0),Vector3(0.028,0.15,half.y*2.0-0.52),wood)
    _box(root,"RearBaseTrim",Vector3(0,0.075,-half.y+0.255),Vector3(half.x*2.0-0.52,0.15,0.028),wood)
    _shelves(building,root)
    _crates(building,root)
    match purpose:
        "VillageGeneralStore": _store(root,half)
        "AgriculturalDepot": _depot(root,half)
        "MotorRepairWorkshop": _workshop(root,half)
        "VillageUtilityStation": _utility(root,half)
        "FarmEquipmentShed": _equipment(root,half)
    GEOMETRY.merge_direct(root,"ArchitecturalTrim")
    root.set_meta("finish_revision","commercial_fitout_v1")
    root.set_meta("detail_parts",parts)
    root.set_meta("purpose",purpose)

func _shelves(building: Node3D,root: Node3D) -> void:
    var index := 0
    for item in building.get_children():
        var rack := item as Node3D
        if rack==null or not str(rack.name).begins_with("StockShelf"):
            continue
        var shelf: Node3D = null
        for child in rack.get_children():
            if str(child.name).begins_with("TimberShelf"):
                shelf = child as Node3D
                break
        if shelf==null:
            continue
        var visual := shelf.get_child(shelf.get_child_count()-1) as MeshInstance3D
        if visual==null or not visual.mesh is BoxMesh:
            continue
        var width := (visual.mesh as BoxMesh).size.x
        var group := _group(root,"ShelfFitting%02d"%index,rack.position)
        index += 1
        # Rear diagonal bracing and footplates stay within the rack volume.
        for side in [-1.0,1.0]:
            var x := float(side)*(width*0.5-0.035)
            for z in [-0.22,0.22]:
                _box(group,"Footplate",Vector3(x,0.018,z),Vector3(0.09,0.025,0.09),steel)
            _tube(group,"RearBrace",[Vector3(x,0.22,-0.245),Vector3(-x,1.89,-0.245)],0.012,steel)
        for y in [0.69,1.21,1.73]:
            _box(group,"ShelfTagRail",Vector3(0,float(y),0.273),Vector3(width-0.07,0.035,0.008),painted)
            for slot in range(4):
                var x := -width*0.38+float(slot)*width*0.25
                _box(group,"StockTag",Vector3(x,float(y),0.280),Vector3(0.105,0.025,0.004),paper,0.001)
        GEOMETRY.merge_direct(group,"ShelfDetailSurfaces")

func _crates(building: Node3D,root: Node3D) -> void:
    var index := 0
    for item in building.get_children():
        var crate := item as Node3D
        if crate==null or not str(crate.name).begins_with("SlattedProduceCrate"):
            continue
        var base := crate.get_node_or_null("CrateBase")
        if base==null:
            continue
        var mesh := base.get_child(base.get_child_count()-1) as MeshInstance3D
        if mesh==null or not mesh.mesh is BoxMesh:
            continue
        var dims := (mesh.mesh as BoxMesh).size
        var group := _group(root,"CrateFitting%02d"%index,crate.position)
        index += 1
        # Fastener heads and maker's plate on the existing front slat.
        for x in [-dims.x*0.5+0.05,dims.x*0.5-0.05]:
            _box(group,"Fastener",Vector3(x,0.043,dims.z*0.5-0.001),Vector3(0.009,0.009,0.004),steel,0.001)
        _box(group,"InventoryPlate",Vector3(0,0.043,dims.z*0.5+0.001),Vector3(minf(0.13,dims.x*0.35),0.038,0.004),paper,0.001)
        GEOMETRY.merge_direct(group,"CrateDetailSurfaces")

func _store(root: Node3D,half: Vector2) -> void:
    var counter := _group(root,"ShopCounterFinish",Vector3(-3.58,0,0.52))
    # Customer-facing side of the existing counter; all work is surface
    # mounted, never additional collision or a new cash-register interaction.
    for z in [-0.80,0.0,0.80]:
        _box(counter,"PanelInset",Vector3(0.566,0.50,z-0.02),Vector3(0.010,0.55,0.55),wood)
        for y in [0.22,0.78]:
            _box(counter,"PanelFrame",Vector3(0.574,float(y),z-0.02),Vector3(0.015,0.041,0.62),wood)
    _box(counter,"CounterWearEdge",Vector3(0.578,1.032,0),Vector3(0.018,0.05,2.56),wood)
    GEOMETRY.merge_direct(counter,"CounterSurfaces")
    # Ledger and pencil at the unused end of the existing countertop.
    var ledger := _group(root,"OpenSalesLedger",Vector3(-3.58,1.064,-0.31),PI*0.5)
    _box(ledger,"LedgerCover",Vector3(0,0.007,0),Vector3(0.33,0.014,0.23),dark)
    for side in [-1.0,1.0]:
        _box(ledger,"PageBlock",Vector3(float(side)*0.08,0.018,0),Vector3(0.15,0.012,0.215),paper)
        for j in range(7):
            _box(ledger,"LedgerRule",Vector3(float(side)*0.08,0.025,-0.075+float(j)*0.025),Vector3(0.13,0.001,0.002),dark,0.0004)
    _tube(ledger,"Pencil",[Vector3(-0.12,0.035,0.08),Vector3(0.11,0.035,0.10)],0.004,wood)
    GEOMETRY.merge_direct(ledger,"LedgerSurfaces")

func _depot(root: Node3D,half: Vector2) -> void:
    # Mounted behind the existing repair bench, flush to the inner wall.
    var group := _group(root,"DepotDispatchBoard",Vector3(-half.x+0.27,1.62,2.15),PI*0.5)
    _box(group,"TimberBacking",Vector3.ZERO,Vector3(0.82,0.57,0.035),wood)
    for i in range(3):
        var x := -0.25+float(i)*0.25
        _box(group,"DispatchSlip",Vector3(x,0,0.024),Vector3(0.18,0.37,0.004),paper,0.001)
        _box(group,"ClipboardClip",Vector3(x,0.169,0.031),Vector3(0.065,0.025,0.012),steel)
    _label(group,"INCOMING / OUTGOING",Vector3(0,0.235,0.023),0.00055,dark.albedo_color)
    GEOMETRY.merge_direct(group,"DispatchSurfaces")

func _workshop(root: Node3D,half: Vector2) -> void:
    var group := _group(root,"MechanicToolWall",Vector3(-half.x+0.28,1.65,-1.88),PI*0.5)
    _box(group,"Pegboard",Vector3.ZERO,Vector3(1.65,0.82,0.045),wood)
    # Small shadowed perforations and shaped hand tools. The board remains
    # above the established bench footprint; nothing enters the vehicle aisle.
    for row in range(5):
        for col in range(13):
            _box(group,"PegHole",Vector3(-0.72+float(col)*0.12,-0.32+float(row)*0.15,0.024),Vector3(0.012,0.012,0.003),dark,0.001)
    for j in range(3):
        var x := -0.52+float(j)*0.26
        _tube(group,"HangingSpanner",[Vector3(x,-0.20,0.052),Vector3(x,0.15,0.052)],0.012,steel)
        var ring: Array[Vector3] = []
        for k in range(13):
            var a := float(k)*TAU/12.0
            ring.append(Vector3(x+cos(a)*0.035,0.18+sin(a)*0.035,0.052))
        _tube(group,"SpannerEye",ring,0.008,steel)
    for x in [0.36,0.58]:
        _tube(group,"ScrewdriverShaft",[Vector3(x,-0.22,0.052),Vector3(x,0.02,0.052)],0.007,steel)
        _box(group,"ScrewdriverGrip",Vector3(x,0.105,0.052),Vector3(0.037,0.17,0.036),painted,0.009)
    GEOMETRY.merge_direct(group,"ToolWallSurfaces")
    # Faded alignment markings beside the bay, not a new floor slab.
    for x in [-1.54,1.54]:
        _box(root,"BayGuide",Vector3(x,0.005,2.0),Vector3(0.055,0.004,3.0),floor_mark,0.001)

func _utility(root: Node3D,half: Vector2) -> void:
    for i in range(3):
        var group := _group(root,"PanelFitting%02d"%i,Vector3(-1.88+float(i)*1.88,0.98,-half.y+0.54))
        _box(group,"InstrumentBezel",Vector3(0,0.30,0.454),Vector3(0.32,0.21,0.025),dark,0.006)
        _box(group,"MeterFace",Vector3(0,0.30,0.470),Vector3(0.28,0.17,0.005),paper)
        for j in range(7):
            var angle := lerpf(-1.0,1.0,float(j)/6.0)
            var a := Vector3(sin(angle)*0.083,0.28+cos(angle)*0.065,0.474)
            var b := Vector3(sin(angle)*0.100,0.28+cos(angle)*0.078,0.474)
            _tube(group,"MeterTick",[a,b],0.002,dark)
        _tube(group,"MeterNeedle",[Vector3(0,0.28,0.476),Vector3(-0.059,0.33,0.476)],0.0025,dark)
        _label(group,"ISOLATED",Vector3(0,0.08,0.449),0.0005,paper.albedo_color)
        GEOMETRY.merge_direct(group,"PanelSurfaces")
    # Unpowered equipment only; no emissive indicators or simulated electricity.

func _equipment(root: Node3D,half: Vector2) -> void:
    for side in [-1.0,1.0]:
        var x := float(side)*2.75
        var group := _group(root,"RackFitting",Vector3(x,0,-2.50))
        _box(group,"RackUpperRail",Vector3(0,1.72,0.08),Vector3(1.57,0.09,0.11),wood)
        for j in range(3):
            var tx := -0.52+float(j)*0.52
            _tube(group,"ToolHook",[Vector3(tx,1.68,0.14),Vector3(tx,1.68,0.22),Vector3(tx,1.72,0.24)],0.009,steel)
            _box(group,"RackTag",Vector3(tx,1.78,0.142),Vector3(0.16,0.036,0.005),paper)
        GEOMETRY.merge_direct(group,"RackSurfaces")
