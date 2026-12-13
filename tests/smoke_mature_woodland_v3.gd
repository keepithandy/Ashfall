extends SceneTree
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const TRUNK = preload("res://scripts/environment/woodland/mature_tree_geometry.gd")
const PINE = preload("res://scenes/nature/forest_pine.tscn")
const BARE = preload("res://scenes/nature/bare_tree.tscn")

func _initialize() -> void:
    call_deferred("_check")

func _triangles(mesh: ArrayMesh) -> int:
    var total := 0
    for i in range(mesh.get_surface_count()):
        var arrays := mesh.surface_get_arrays(i)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        total += int((indices.size() if not indices.is_empty() else vertices.size())/3)
    return total

func _valid(mesh: ArrayMesh) -> bool:
    if mesh==null or not mesh.get_aabb().has_volume():
        return false
    for i in range(mesh.get_surface_count()):
        var arrays := mesh.surface_get_arrays(i)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        if vertices.size()!=normals.size():
            return false
        for j in range(vertices.size()):
            if not vertices[j].is_finite() or not normals[j].is_finite() or normals[j].length_squared()<0.90:
                return false
    return true

func _check() -> void:
    var ok := true
    var counts: Dictionary = {}
    for kind in ["pine","broadleaf"]:
        for variant in range(4):
            var near := TREES.crown(kind,false,true,variant)
            var middle := TREES.crown(kind,true,true,variant)
            var far := TREES.woodland_crown(kind,variant)
            var n := _triangles(near)
            var m := _triangles(middle)
            var d := _triangles(far)
            counts["%s_%d" % [kind,variant]] = [n,m,d]
            ok = _expect(_valid(near) and _valid(middle) and _valid(far),"finite tree vertices/normals") and ok
            ok = _expect(near.get_surface_count()==2 and middle.get_surface_count()==2 and far.get_surface_count()==2,"wood and foliage surfaces") and ok
            ok = _expect(n>m and m>d and n<=100000 and d<=4000,"descending LOD triangle budgets") and ok
            ok = _expect(near==TREES.crown(kind,false,true,variant),"near cache reuse") and ok
            ok = _expect(absf(near.get_aabb().position.y+0.035)<0.001 and absf(middle.get_aabb().position.y+0.035)<0.001,"shared grounded trunk origin") and ok
            ok = _expect(near.get_aabb().end.y>=TRUNK.height_for(kind)-0.04 and middle.get_aabb().end.y>=TRUNK.height_for(kind)-0.04,"persistent trunk height") and ok
            ok = _expect(near.surface_get_material(1)==TRUNK.BARK,"textured weathered bark material") and ok
    for variant in range(4):
        var near := TRUNK.snag(variant,false)
        var far := TRUNK.snag(variant,true)
        ok = _expect(_valid(near) and _valid(far) and near.get_surface_count()==1 and far.get_surface_count()==1,"standing deadwood geometry") and ok
        ok = _expect(_triangles(near)>_triangles(far) and near.get_aabb().end.y>6.0,"deadwood LOD and height") and ok
    ok = _expect(TRUNK.radius_at("pine",2,0.0)<TRUNK.radius_at("pine",0,0.0) and TRUNK.radius_at("pine",3,0.0)>TRUNK.radius_at("pine",0,0.0),"age-dependent trunk radii") and ok
    ok = _expect(TRUNK.radius_at("broadleaf",0,0.0)>TRUNK.radius_at("broadleaf",0,0.9),"taper") and ok
    var variants: Dictionary = {}
    for i in range(256):
        var at := Vector2(float(i*7%147)-73.0,float(i*13%203)-101.0)
        var variant := TREES.stand_variant(at,i)
        variants[variant] = true
        ok = _expect(variant==TREES.stand_variant(at,i),"deterministic stand age") and ok
    ok = _expect(variants.size()==4,"mixed age stand") and ok
    for species in ["pine","broadleaf","dead"]:
        var prefab: PackedScene = PINE if species=="pine" else BARE
        var tree := prefab.instantiate() as Node3D
        var shape := tree.find_children("*","CollisionShape3D",true,false)[0] as CollisionShape3D
        var before := shape.shape
        var pose := shape.transform
        TREES.dress_mature_tree(tree,species,3)
        var name := "StandingDeadwood" if species=="dead" else "LivingCrown"
        var near := tree.get_node_or_null(name) as MeshInstance3D
        var far := tree.get_node_or_null(name+"Distance") as MeshInstance3D
        ok = _expect(near!=null and far!=null and near.visibility_range_end==68.0 and far.visibility_range_begin==68.0,"local LOD handoff") and ok
        ok = _expect(shape.shape==before and shape.transform==pose and not shape.disabled,"existing collision unchanged") and ok
        ok = _expect(not (tree.get_node("NaturalSurface") as MeshInstance3D).visible,"old visual retired") and ok
        ok = _expect(species!="dead" or not tree.has_node("LivingCrown"),"dead snag excluded from live canopy") and ok
        tree.free()
    print("ASHFALL_MATURE_WOODLAND_TRIANGLES: ",JSON.stringify(counts))
    print("ASHFALL_MATURE_WOODLAND_V3: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
