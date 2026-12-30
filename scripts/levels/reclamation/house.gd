extends Node3D
## AF06. Surfaces, planted ground, the shell and static contacts are baked.
## Only the operable leaves and their shared motor need live nodes.
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Windows = preload("res://scripts/levels/c07/windows.gd")
const Metadata = preload("res://scripts/levels/crossroads_metadata.gd")
@export_storage var plot: String
@export_storage var upper := false
@export_storage var cellar: Rect2
@export_storage var upper_tiled: Array[Rect2] = []
@export_storage var lowest_step := -.85
@export_storage var guidance: Dictionary
@export_storage var bounds: Rect2
@export_storage var tiled: Array[Rect2] = []
@export_storage var exterior: Array[Rect2] = []
@export_storage var exposed: PackedVector2Array
@export_storage var openings: Array[Dictionary] = []
@export_storage var windows: Array[Dictionary] = []

func _ready() -> void:
    Windows.register_glass($Structure,windows)
    var bank := Node3D.new()
    bank.name = "Doors"
    add_child(bank)
    for spec: Dictionary in openings:
        var door := Doors.DoorController.new()
        door.name = spec.code
        door.transform = spec.pose
        door.initial_open = not (plot=="N04" and spec.code=="D04")
        bank.add_child(door)
        for i in spec.models.size():
            _attach(door,spec,i)
        door._settle(door.initial_open)

func _attach(door: Doors.DoorController, spec: Dictionary, i: int) -> void:
    var leaf := Doors.Leaf.new()
    leaf.name = "LeafA" if i==0 else "LeafB"
    leaf.sync_to_physics = false
    leaf.collision_layer = 1
    leaf.collision_mask = 0
    var along := 1.0 if i==0 else -1.0
    var back: float = spec.back
    var span: float = spec.span
    leaf.pivot = Vector3.LEFT * along * span * (.5 if spec.models.size()==1 else 1.0)
    leaf.offset = Vector3(along*span*.5,Doors.MID_Y,back*Doors.DEPTH*.5)
    leaf.swing = along*back*PI*.5
    Metadata.set_target(leaf,("door_ruin_"+plot+"_"+spec.code).to_lower())
    var slab := BoxShape3D.new()
    slab.size = Vector3(span-.008,Doors.HEIGHT,Doors.DEPTH)
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    hit.shape = slab
    leaf.add_child(hit)
    leaf.guard = BoxShape3D.new()
    leaf.guard.size = slab.size+Vector3(.056,0,.064)
    leaf.handle_guard = BoxShape3D.new()
    leaf.handle_guard.size = Vector3(.198,.18,.216)
    leaf.handle_offset = Vector3(along*(span*.5-.13),Doors.PULL_Y-.033,0)
    for saved: Array in spec.models[i]:
        var part := MeshInstance3D.new()
        part.name = saved[0]
        part.mesh = saved[1]
        part.cast_shadow = saved[2]
        part.visibility_range_end = 82
        leaf.add_child(part)
    leaf.transform = leaf.pose(1.0 if door.initial_open else 0.0)
    door.leaves.append(leaf)
    door.add_child(leaf)

func restore_doors() -> void:
    for door: Doors.DoorController in $Doors.get_children():
        door.restore()

func surface_at(at: Vector3) -> String:
    var p := Vector2(at.x,at.z)
    if upper and bounds.has_point(p) and at.y>2.62 and at.y<5.48:
        for tile in upper_tiled:
            if tile.has_point(p):
                return "concrete"
        return "wood"
    if cellar.has_point(p) and at.y<-.18 and at.y>-3.02:
        return "concrete"
    if at.y<lowest_step or at.y>2.65:
        return ""
    if bounds.has_point(p) and at.y>-.18:
        for tile in tiled:
            if tile.has_point(p):
                return "concrete"
        return "wood"
    for pad in exterior:
        if pad.has_point(p):
            return "concrete"
    return ""

func has_roof(at: Vector3) -> bool:
    var p := Vector2(at.x,at.z)
    if cellar.has_point(p) and at.y<-.18 and at.y>-3.02:
        return true
    if upper and at.y>-.18 and at.y<2.62:
        return bounds.has_point(p)
    return at.y>-.18 and at.y<(5.45 if upper else 2.62) and bounds.has_point(p) and not Geometry2D.is_point_in_polygon(p,exposed)
