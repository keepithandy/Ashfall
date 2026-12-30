extends Node3D
## Session gear is separate from the expedition ledger. The counter, notes and
## service targets stay intact. Only the interaction ray sees these shapes.
const Specs = preload("res://scripts/firearms/specs.gd")
const Model = preload("res://scripts/firearms/viewmodel.gd")
const Meta = preload("res://scripts/levels/crossroads_metadata.gd")
const MASK := 1 << 17
const IDS := ["loan_1911", "loan_double", "loan_rifle"]
const BATTERY_ID := "reception_batteries"
const BATTERY_MODEL = preload("res://scenes/items/batteries.tscn")
const BATTERY_COUNT = preload("res://scripts/levels/crossroads_progress.gd").RECEPTION_PACKS
const ACTIONS := ["sidearm", "shotgun", "rifle"]
# Coordinates in the police station. Both worktops are 0.9625 m above the floor.
# Roll the rifle onto its flat side so the bolt handle is clear of the desktop.
const APPROACH := Vector3(2.56, 0.065, 4.09)
const PLACES := [
    Vector3(2.628, 0.9784, 3.032),
    Vector3(4.239, 0.9910, -1.201),
    Vector3(5.374, 0.9910, -1.115),
]
const TURN := [-0.27, -0.023, -0.015]
var batteries := StaticBody3D.new()
var packs: Array[Node3D] = []
var stands: Array[StaticBody3D] = []
var owned := [false, false, false]

func setup(view: Model) -> void:
    _place_batteries()
    for i in IDS.size():
        var target := StaticBody3D.new()
        target.name = IDS[i]
        target.collision_layer = MASK
        target.collision_mask = 0
        target.position = PLACES[i]
        target.rotation.y = TURN[i]
        Meta.set_target(target, IDS[i])
        add_child(target)
        stands.append(target)
        var gun := view.make_model(i, false)
        gun.basis = Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0 if i == Specs.RIFLE else -PI / 2.0)
        target.add_child(gun)
        var bounds := AABB()
        for mesh: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
            bounds = bounds.merge((target.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb())
        var area := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = bounds.size + (Vector3(0.123, 0.075, 0.078) if i == Specs.PISTOL else Vector3(0.05, 0.045, 0.012))
        area.name = "PickupArea"
        area.position = bounds.get_center()
        area.shape = box
        target.add_child(area)

# One small interaction target sits between the pistol and the forms.
# The packs share a target so the player can take another without re-aiming.
func _place_batteries() -> void:
    batteries.name = "ReceptionBatteries"
    batteries.collision_layer = MASK
    batteries.collision_mask = 0
    batteries.position = Vector3(3.035,0.971,3.159)
    Meta.set_target(batteries,BATTERY_ID)
    add_child(batteries)
    for i in BATTERY_COUNT:
        var pack := BATTERY_MODEL.instantiate() as Node3D
        pack.name = "BatteryPack%d" % (i+1)
        # Use the same flat four-pack as the field cases. Place the last
        # remaining pack at the target center, just above the actual surface.
        pack.position = Vector3.ZERO if i==0 else Vector3(-0.104,0,-0.026) if i==1 else Vector3(0.109,0,-0.008)
        pack.basis = Basis(Vector3.UP,[0.06,0.20,-0.16][i])*Basis(Vector3.RIGHT,-PI*0.5)
        batteries.add_child(pack)
        packs.append(pack)
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.34,0.076,0.18)
    hit.shape = box
    hit.name = "PickupArea"
    batteries.add_child(hit)

func show_batteries(count: int) -> void:
    for i in packs.size():
        packs[i].visible = i<count
    batteries.visible = count>0
    batteries.collision_layer = MASK if count>0 else 0

func matches_batteries(body: Node3D) -> bool:
    return body==batteries and batteries.collision_layer==MASK and batteries.is_visible_in_tree()

func focus_point(slot: int) -> Vector3:
    return (stands[slot].get_node("PickupArea") as CollisionShape3D).global_position

func prompt(slot: int) -> String:
    var verb := "Put back " if owned[slot] else "Pick up "
    var item: String = Specs.NAMES[slot]
    return "[E]  " + verb + (item if slot==Specs.PISTOL else item.to_lower())

func select(active: int) -> void:
    # Let the player put the drawn weapon down where it was picked up.
    # Holstered weapons leave no invisible targets behind.
    for i in stands.size():
        stands[i].visible = not owned[i]
        stands[i].collision_layer = MASK if not owned[i] or active == i else 0

func matches(slot: int, body: Node3D) -> bool:
    return slot >= 0 and slot < stands.size() and body == stands[slot] and stands[slot].collision_layer == MASK
