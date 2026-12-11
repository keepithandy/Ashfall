extends SceneTree
const GEOMETRY = preload("res://scripts/environment/grass/grass_geometry.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var material := ShaderMaterial.new()
    material.shader = GEOMETRY.SHADER
    var ok := true
    var checked := 0
    for style in range(4):
        for tier in range(3):
            for morph in range(GEOMETRY.MORPH_COUNT):
                var mesh := GEOMETRY.build(tier,style,material,morph)
                var budget: int = [25,10,2][tier]
                var passed := _mesh_ok(mesh,budget,float(morph)/3.0)
                if not passed:
                    push_error("Grass mesh failure style=%d tier=%d morph=%d" % [style,tier,morph])
                ok = ok and passed
                checked += 1
    ok = ok and _mesh_ok(GEOMETRY.build_litter(material),4,0.0)
    print("ASHFALL_GRASS_GEOMETRY: ", "PASS" if ok else "FAIL"," meshes=",checked+1)
    quit(0 if ok else 1)

func _mesh_ok(mesh: ArrayMesh,budget: int,code: float) -> bool:
    if mesh==null or mesh.get_surface_count()!=1:
        return false
    var arrays := mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    if vertices.is_empty() or normals.size()!=vertices.size() or uv.size()!=vertices.size() or uv2.size()!=vertices.size():
        return false
    if indices.is_empty() or indices.size()%3!=0 or indices.size()>budget*3:
        return false
    for i in range(vertices.size()):
        if not vertices[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length()-1.0)>0.015:
            return false
        if uv[i].y<0.0 or uv[i].y>1.0 or absf(uv2[i].x-code)>0.01:
            return false
    for i in range(0,indices.size(),3):
        var a := indices[i]
        var b := indices[i+1]
        var c := indices[i+2]
        if mini(a,mini(b,c))<0 or maxi(a,maxi(b,c))>=vertices.size():
            return false
        if (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).length_squared()<0.000000000001:
            return false
    return true
