@tool
extends Node3D
## Drag the parent scene onto the floor. All geometry and appearance are
## local to this instance. The objects are environmental, with no pickups.
@export_group("Finish")
@export_range(0,99,1) var wear_pattern := 0:
    set(value):
        wear_pattern = clampi(value,0,99)
        _apply()
@export_range(0.0,1.0,0.01) var weathering := 0.68:
    set(value):
        weathering = clampf(value,0.0,1.0)
        _apply()
@export_range(0.0,1.0,0.01) var dampness := 0.36:
    set(value):
        dampness = clampf(value,0.0,1.0)
        _apply()
@export_group("Dressing")
@export var ground_marks := true:
    set(value):
        ground_marks = value
        _apply()
@export var loose_litter := true:
    set(value):
        loose_litter = value
        _apply()
@export var low_growth := true:
    set(value):
        low_growth = value
        _apply()

func _ready() -> void:
    _apply()

func _apply() -> void:
    if not is_node_ready():
        return
    # Ordinary uniforms avoid the limited instance uniform pool in the
    # Compatibility renderer. Reuse one override per finish in this group.
    var materials := {}
    var finish := Vector4(float(wear_pattern),weathering,dampness,0.)
    for part in get_children():
        if not part is MeshInstance3D:
            continue
        match part.name:
            &"GroundMarks": part.visible = ground_marks
            &"Windblown": part.visible = loose_litter
            &"Regrowth": part.visible = low_growth
        if not part.mesh or part.mesh.get_surface_count()==0:
            continue
        var source := part.mesh.surface_get_material(0) as ShaderMaterial
        if not source:
            continue
        if not materials.has(source):
            var paint := source.duplicate() as ShaderMaterial
            paint.set_shader_parameter(&"finish",finish)
            materials[source] = paint
        part.material_override = materials[source]
