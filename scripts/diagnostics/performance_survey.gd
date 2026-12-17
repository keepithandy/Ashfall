extends RefCounted
## One-shot live node/resource census. Do not call inside a timed segment.
## Triangle estimates use triangle surfaces and instance counts, not visibility.
static func memory_snapshot() -> Dictionary:
    return {
        "static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),
        "static_peak_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)),
        "video_bytes":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
        "texture_bytes":int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
        "buffer_bytes":int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)),
        "objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
        "resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
        "nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
        "orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
        "physics_active":int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
        "physics_pairs":int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)),
    }

static func _mesh_triangles(mesh: Mesh, cache: Dictionary) -> int:
    if mesh==null:
        return 0
    var id := mesh.get_instance_id()
    if not cache.has(id):
        var count := 0
        for i in range(mesh.get_surface_count()):
            var arrays := mesh.surface_get_arrays(i)
            if arrays.size()!=Mesh.ARRAY_MAX:
                continue
            if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
                continue
            if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty():
                count += int(arrays[Mesh.ARRAY_INDEX].size()/3.0)
            elif arrays[Mesh.ARRAY_VERTEX]!=null:
                count += int(arrays[Mesh.ARRAY_VERTEX].size()/3.0)
        cache[id] = count
    return int(cache[id])

static func capture(level: Node) -> Dictionary:
    var result := {}
    var mesh_cache := {}
    for group in level.get_children():
        var counts := {"nodes":0,"visible_mesh_nodes":0,"multimesh_nodes":0,"multimesh_instances":0,
            "triangle_estimate":0,"collision_objects":0,"collision_shapes":0,"enabled_shapes":0,
            "lights":0,"shadow_lights":0,"process_nodes":0,"physics_process_nodes":0,"scripts":0}
        var stack: Array[Node] = [group]
        while not stack.is_empty():
            var node: Node = stack.pop_back()
            counts["nodes"] += 1
            if node.get_script()!=null:
                counts["scripts"] += 1
            if node.is_processing():
                counts["process_nodes"] += 1
            if node.is_physics_processing():
                counts["physics_process_nodes"] += 1
            if node is MeshInstance3D and node.is_visible_in_tree():
                counts["visible_mesh_nodes"] += 1
                counts["triangle_estimate"] += _mesh_triangles(node.mesh,mesh_cache)
            elif node is MultiMeshInstance3D and node.is_visible_in_tree() and node.multimesh!=null:
                var multi: MultiMesh = node.multimesh
                var count := multi.instance_count if multi.visible_instance_count<0 else multi.visible_instance_count
                counts["multimesh_nodes"] += 1
                counts["multimesh_instances"] += count
                counts["triangle_estimate"] += count*_mesh_triangles(multi.mesh,mesh_cache)
            if node is CollisionObject3D:
                counts["collision_objects"] += 1
            if node is CollisionShape3D:
                counts["collision_shapes"] += 1
                if not node.disabled:
                    counts["enabled_shapes"] += 1
            if node is Light3D and node.is_visible_in_tree():
                counts["lights"] += 1
                if node.shadow_enabled:
                    counts["shadow_lights"] += 1
            for child in node.get_children():
                stack.append(child)
        result[str(group.name)] = counts
    return {"groups":result,"unique_meshes_sampled":mesh_cache.size(),"memory":memory_snapshot(),
        "note":"Live tree census outside timing. Triangle estimate ignores frustum, distance culling and render passes. Renderer memory monitors may be unavailable."}
