extends SceneTree
## Extract inert furniture from the authored police station. Shared mesh
## resources keep pointing at the original OBJ and RES files. Neither a
## service ID nor a provisioned pickup belongs on a borrowed counter.
const STATION = preload("res://scenes/buildings/crossroads_police_station.tscn")
const DIR := "res://scenes/props/civic/"
# Room, reference node for the floor pivot, facing, pieces to include.
const CUTS := {
    "reception_counter":["PublicLobby","ReceptionCounter",0.,[
        "ReceptionCounter","ReceptionCounterTop","CounterFront","CounterJoinery",
        "ReceptionEndPanel0","ReceptionEndPanel2","ReceptionModestyPanel","ReceptionClerkDrawer","ClerkDrawerHandle"]],
    "records_desk":["RecordsEvidence","EvidenceDesk",PI,["EvidenceDesk","EvidenceDeskTop","EvidenceDeskFrame"]],
    "office_desk":["DispatchOffice","DispatchDesk",0.,["DispatchDesk","DispatchDeskTop","DispatchDeskFrame"]],
    "office_chair":["DispatchOffice","DispatchChair/Seat",PI,["DispatchChair"]],
    "archive_rack":["RecordsEvidence","RecordsShelfA/Rack",0.,["RecordsShelfA"]],
    "staff_counter":["StaffBreakRoom","BreakCounter",0.,["BreakCounter","BreakCounterTop"]],
    "cistern_toilet":["WashroomUtility","ToiletBase",PI,[
        "ToiletBase","ToiletCistern","PS2Furnishings/SeatRing","PS2Furnishings/CisternLid","PS2Furnishings/FlushLever"]]
}

func _initialize() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))!=OK:
        quit(1)
        return
    var station := STATION.instantiate()
    var total := 0
    for key: String in CUTS:
        var spec: Array = CUTS[key]
        var room := station.get_node("Interiors/"+str(spec[0])) as Node3D
        var pivot := _relative(room,room.get_node(spec[1])).origin
        pivot.y = 0.
        var mount := Transform3D(Basis(Vector3.UP,spec[2]),pivot).affine_inverse()
        var item := Node3D.new()
        item.name = key.to_pascal_case()
        for path: String in spec[3]:
            var part := room.get_node(path) as Node3D
            var copy := part.duplicate(0) as Node3D
            item.add_child(copy)
            copy.transform = mount*_relative(room,part)
            if key=="office_chair":
                # Extend the existing rear legs to support the backrest.
                for post: String in ["Leg0_0","Leg2_0"]:
                    var leg := copy.get_node(post) as Node3D
                    leg.scale.y *= 1.5
                    leg.position.y *= 1.5
                    leg.position.z += .023
        var bounds := AABB()
        var hits := 0
        for child in item.find_children("*","",true,false):
            child.owner = item
            for tag in child.get_meta_list():
                child.remove_meta(tag)
            if child is CollisionShape3D:
                hits += 1
            if child is MeshInstance3D:
                var box: AABB = _relative(item,child)*child.get_aabb()
                bounds = box if bounds.size.is_zero_approx() else bounds.merge(box)
        item.set_meta("footprint",bounds.size)
        item.set_meta("station_source",spec[0]+"/"+spec[1])
        var packed := PackedScene.new()
        var ok := hits>0 and bounds.size.length()<5.5 and packed.pack(item)==OK
        if ok and ResourceSaver.save(packed,DIR+key+".scn",ResourceSaver.FLAG_COMPRESS)==OK:
            total += 1
            print("CIVIC ",key," contacts=",hits," bounds=",bounds)
        else:
            push_error("Could not extract "+key)
        item.free()
    station.free()
    quit(0 if total==CUTS.size() else 1)

static func _relative(room: Node,child: Node3D) -> Transform3D:
    var pose := child.transform
    while child.get_parent()!=room:
        child = child.get_parent() as Node3D
        pose = child.transform*pose
    return pose
