extends RefCounted
## Live station render-only optimization. Authored scenes remain editable.
## Only explicitly static decoration is eligible; no gameplay nodes are removed.
const GROUPS := [
    "Interiors/PS2Finishes",
    "Interiors/PublicLobby/PS2Furnishings",
    "Interiors/RecordsEvidence/PS2Furnishings",
    "Interiors/DispatchOffice/PS2Furnishings",
    "Interiors/StaffBreakRoom/PS2Furnishings",
    "Interiors/WashroomUtility/PS2Furnishings",
    "PS7Abandonment", "PS8EnvironmentalRealism", "PS9QuietHorror", "PS10Architecture"
]
const CELL := 5.0
const MIN_BATCH := 3

static func apply(station: Node3D) -> Dictionary:
    if station.has_meta("static_detail_batch_stats"):
        return station.get_meta("static_detail_batch_stats")
    var stats := {"source_meshes":0,"batches":0,"estimated_draws_saved":0}
    for path in GROUPS:
        var group := station.get_node_or_null(path) as Node3D
        if group!=null:
            _visit(group,stats)
    station.set_meta("static_detail_batch_stats",stats)
    print("ASHFALL_STATION_STATIC_BATCHES: ",JSON.stringify(stats))
    return stats

static func _eligible(visual: MeshInstance3D) -> bool:
    if visual.get_script()!=null or visual.get_child_count()!=0 or not visual.visible:
        return false
    if visual.mesh==null or visual.mesh.get_surface_count()!=1 or visual.material_override!=null or visual.material_overlay!=null:
        return false
    if visual.get_surface_override_material(0)!=null or visual.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
        return false
    if visual.layers!=1 or visual.visibility_range_begin!=0.0 or visual.visibility_range_end!=0.0 or visual.transparency!=0.0:
        return false
    if visual.gi_mode!=GeometryInstance3D.GI_MODE_STATIC or visual.extra_cull_margin!=0.0:
        return false
    # Do not batch glass, decals, shader-driven weathering, or dynamic lenses.
    var mat := visual.mesh.surface_get_material(0) as StandardMaterial3D
    return mat!=null and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED

static func _visit(group: Node3D,stats: Dictionary) -> void:
    # Skip scripts, physics bodies, hidden branches and animated fixtures.
    if group.get_script()!=null or group is CollisionObject3D or not group.visible:
        return
    var buckets: Dictionary = {}
    for child in group.get_children():
        if child is MeshInstance3D:
            var visual := child as MeshInstance3D
            if not _eligible(visual):
                continue
            var cell := Vector2i(floori(visual.position.x/CELL),floori(visual.position.z/CELL))
            var key := "%d|%d|%d" % [visual.mesh.get_instance_id(),cell.x,cell.y]
            if not buckets.has(key):
                buckets[key] = []
            buckets[key].append(visual)
        elif child is Node3D:
            _visit(child as Node3D,stats)
    for key in buckets:
        var sources: Array = buckets[key]
        if sources.size()<MIN_BATCH:
            continue
        var first := sources[0] as MeshInstance3D
        var origin := first.position
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = first.mesh
        multi.instance_count = sources.size()
        for i in range(sources.size()):
            var source := sources[i] as MeshInstance3D
            var pose := source.transform
            pose.origin -= origin
            multi.set_instance_transform(i,pose)
        var batch := MultiMeshInstance3D.new()
        batch.name = "StaticDetailBatch_%d" % int(stats["batches"])
        batch.position = origin
        batch.multimesh = multi
        batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        group.add_child(batch)
        # Keep source paths and resources for diagnostics; only hide rendering.
        for source in sources:
            (source as MeshInstance3D).hide()
        stats["source_meshes"] += sources.size()
        stats["batches"] += 1
        stats["estimated_draws_saved"] += sources.size()-1
