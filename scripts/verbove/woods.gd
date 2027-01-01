@tool
extends Node3D
## A serverless Godot bake has no GPU buffer to serialize. Keep the instance
## matrices explicitly and submit them once per sector on the target machine.
var skyline: Array[MultiMeshInstance3D]=[]
var _normal_distance:=491.

func _ready() -> void:
    for stand in get_children():
        for item in stand.get_children():
            if item is MultiMeshInstance3D:
                var mm:=item.multimesh as MultiMesh
                var data:PackedFloat32Array=item.get_meta("poses")
                if data.size()!=mm.instance_count*12:
                    push_error("Incomplete grove in "+str(stand.name))
                    continue
                mm.buffer=data
                if String(item.name).begins_with("Far"):
                    _normal_distance=item.visibility_range_end
                    skyline.append(item)

func survey(enabled:bool, full_map := false) -> void:
    # Do not pay the cost for trees across the valley at player height.
    for stand in skyline:
        stand.visibility_range_end=0. if full_map else (1280. if enabled else _normal_distance)
