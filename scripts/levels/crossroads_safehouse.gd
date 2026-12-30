extends Node3D
## The one physical recovery building in Crossroads. Same ledger owner,
## field board and expedition controller as before. No scene transitions.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const STATION = preload("res://scenes/buildings/crossroads_police_station.tscn")
const STATIC_BATCHES = preload("res://scripts/architecture/police_station_static_batches.gd")
const CONCRETE = preload("res://assets/materials/safehouse/worn_concrete.tres")
const BAG = preload("res://assets/models/safehouse/canvas_kit_bag.obj")
const FABRIC = preload("res://assets/materials/safehouse/field_fabric.tres")
const CENTER := PROFILE.POLICE_STATION_CENTER
const SIZE := Vector2(14.0,10.0)
# Reception approach used by the live walkthrough, facing the desk.
const ARRIVAL_LOCAL := Vector3(3.75,0.08,4.0)
var land = PROFILE.new()
var station: Node3D
var desk: StaticBody3D
var storage_desk: StaticBody3D
var archived_files: Array[Node3D] = []
var stock_label: Label3D
var harness: Node3D
var rations: Node3D

static func blocks_planting(at: Vector2,margin: float=0.0) -> bool:
    return PROFILE.police_station_excludes_planting(at,margin)

func build() -> bool:
    if station!=null:
        return false
    position = Vector3(CENTER.x,land.police_station_pad_height()+0.04,CENTER.y)
    rotation.y = PROFILE.POLICE_STATION_YAW
    set_meta("interior_size",SIZE)
    set_meta("entry_edge",5.0)
    station = STATION.instantiate() as Node3D
    station.name = "PoliceStation"
    add_child(station)
    desk = station.get_node_or_null("Interiors/PublicLobby/ReceptionCounter") as StaticBody3D
    storage_desk = station.get_node_or_null("Interiors/RecordsEvidence/EvidenceDesk") as StaticBody3D
    if desk==null or storage_desk==null:
        push_error("Police station recovery fixtures missing")
        return false
    # One recovery desk; evidence-room interaction opens the same stash
    # already owned by FieldExpedition, not a second inventory.
    METADATA.set_target(desk,"safehouse_desk")
    METADATA.set_target(storage_desk,"safehouse_storage")
    stock_label = _label("RecoveryCreditDisplay","RECOVERY / TRADE",Vector3(3.75,2.23,1.76),0.0015)
    _label("EvidenceStorageSign","RECOVERY STORAGE",Vector3(-4.6,2.18,1.52),0.0015,PI)
    harness = _upgrade_visual("UnlockedHarness",Vector3(-5.55,1.97,-1.10),Vector3(0.8,0.8,0.8))
    rations = _upgrade_visual("UnlockedRationKit",Vector3(-3.55,1.97,-1.10),Vector3(0.72,0.45,0.8))
    # The standalone review's short paving is replaced by a terrain-aware
    # approach to the existing sidewalk. Keep the actual entrance landing.
    var review_paving := station.get_node_or_null("EntranceDetails/ApproachPaving")
    if review_paving!=null:
        review_paving.get_parent().remove_child(review_paving)
        review_paving.queue_free()
    _approach()
    STATIC_BATCHES.apply(station)
    return true

func arrival_position() -> Vector3:
    return to_global(ARRIVAL_LOCAL)

func arrival_yaw() -> float:
    return global_rotation.y

func _label(node_name: String,words: String,at: Vector3,pixel: float,yaw: float=0.0) -> Label3D:
    var label := Label3D.new()
    label.name = node_name
    label.text = words
    label.position = at
    label.rotation.y = yaw
    label.font_size = 42
    label.pixel_size = pixel
    label.modulate = Color(0.83,0.82,0.73)
    label.outline_size = 2
    # Temporary asset review: suppress floating recovery labels, not the desk.
    label.hide()
    add_child(label)
    return label

func _upgrade_visual(node_name: String,at: Vector3,dimensions: Vector3) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = node_name
    visual.position = at
    visual.scale = dimensions
    visual.mesh = BAG
    visual.material_override = FABRIC
    add_child(visual)
    visual.hide()
    return visual

func _approach() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := CONCRETE.duplicate() as StandardMaterial3D
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(material)
    var start := 6.545
    # Slight overlap with the sidewalk edge, to avoid a seam caused by
    # its small perpendicular offset on the gently curving road.
    var end: float = CENTER.x-(land.main_road_x(CENTER.y)+4.65+0.40)
    var width := 2.20
    for i in range(16):
        var a := float(i)/16.0
        var b := float(i+1)/16.0
        var points: Array[Vector3] = []
        for q in [Vector2(-width*0.5,a),Vector2(width*0.5,a),Vector2(-width*0.5,b),Vector2(width*0.5,b)]:
            var local := Vector3(q.x,0,lerpf(start,end,q.y))
            var world := to_global(local)
            var ground_y: float = land.surface_height_at(world.x,world.z)
            # Join the landing at floor level and the sidewalk at its
            # actual 0.09 m lift. Never leave ground protruding through.
            var surface_y := ground_y+lerpf(0.025,0.09,q.y)
            local.y = lerpf(0.0,to_local(Vector3(world.x,surface_y,world.z)).y,smoothstep(0.0,0.35,q.y))
            points.append(local)
        for j in [0,2,1,1,2,3]:
            st.set_normal(Vector3.UP)
            st.set_uv(Vector2(points[j].x,points[j].z))
            st.add_vertex(points[j])
    var mesh := st.commit()
    var visual := MeshInstance3D.new()
    visual.name = "StationApproach"
    visual.mesh = mesh
    add_child(visual)
    var body := StaticBody3D.new()
    body.name = "RampCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    add_child(body)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape()
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)

func refresh(data: Dictionary) -> void:
    if stock_label==null:
        return
    stock_label.text = "RECOVERY / TRADE   %d CR" % int(data.get("credits",0))
    for i in range(archived_files.size()):
        archived_files[i].visible = i<int(data.get("completed",0))
    var display := station.get_node_or_null("Interiors/RecordsEvidence/RecoveryStockDisplay")
    if display!=null:
        display.call("refresh",data.get("stash",{}))
    var facility := station.get_node_or_null("FacilityServices")
    if facility!=null:
        facility.call("refresh",data)
    var infrastructure := station.get_node_or_null("Infrastructure")
    if infrastructure!=null:
        infrastructure.call("refresh",data)
    var upgrades: Dictionary = data.get("upgrades",{})
    harness.visible = bool(upgrades.get("field_harness",false))
    rations.visible = bool(upgrades.get("ration_kit",false))
