extends SceneTree
## Offline field groups for Crossroads. Run from the project root with
## godot --headless --path . --script res://tools/art/bake_groves.gd
const Nursery = preload("res://tools/art/reclamation/nursery.gd")
const Planting = preload("res://tools/art/reclamation/planting.gd")
const Verge = preload("res://tools/art/reclamation/verge.gd")
const TREES := "res://scenes/nature/reclaimed/"
const MESHES := "res://assets/models/groves/"
const FILE := "res://scenes/levels/crossroads_groves.scn"
var stock: Array[Dictionary] = []
var material: ShaderMaterial

func _initialize() -> void:
    for folder in [TREES,MESHES]:
        if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:
            quit(1)
            return
    # Regroup an occupied map without rewriting the shared trees and
    # their close/mid geometry, already referenced by the house gardens.
    var field_only := OS.get_cmdline_user_args().has("--field-only")
    var layout := Planting.new()
    var groups := layout.layout()
    var verge := Verge.new(layout.land)
    material = Nursery.material()
    for kind in 3:
        for form in 2:
            var name := "%s_%d"%[Nursery.SPECIES[kind],form+1]
            var parts := Nursery.new(kind,form).grow(material)
            # Both standalone trees and the field groups point at these
            # exact two meshes. Keep each stand's combined far silhouette.
            for tier: String in ["close","mid"]:
                var path := MESHES+name+"_"+tier+".res"
                if field_only and not ResourceLoader.exists(path):
                    push_error("Missing shared tree mesh "+path)
                    layout.close()
                    quit(1)
                    return
                if not field_only and ResourceSaver.save(parts[tier],path,ResourceSaver.FLAG_COMPRESS)!=OK:
                    push_error("Could not save "+path)
                    layout.close()
                    quit(1)
                    return
                parts[tier] = load(path)
            stock.append(parts)
            if not field_only and not _save_tree(name,stock.size()-1):
                layout.close()
                quit(1)
                return
    var landscape := Node3D.new()
    landscape.name = "FieldGroves"
    var triangles := 0
    for item: Dictionary in groups:
        var clump := _group(item.index,item.trees)
        verge.dress(clump,item.trees)
        landscape.add_child(clump)
        triangles += clump.get_node("Outline").mesh.get_faces().size()/3
    landscape.set_meta("trees",layout.accepted.size())
    for child: Node in landscape.find_children("*","",true,false):
        child.owner = landscape
    var scene := PackedScene.new()
    var ok := scene.pack(landscape)==OK and ResourceSaver.save(scene,FILE,ResourceSaver.FLAG_COMPRESS)==OK
    print("BAKED FIELD GROUPS ",groups.size()," shared forms=",stock.size(),
        " distant triangles=",triangles," bytes=",FileAccess.get_file_as_bytes(FILE).size())
    landscape.free()
    layout.close()
    quit(0 if ok else 1)

func _group(index: int,trees: Array) -> StaticBody3D:
    var clump := StaticBody3D.new()
    clump.name = "Grove%02d"%(index+1)
    clump.collision_layer = 1
    clump.collision_mask = 0
    var center := Vector3.ZERO
    for entry: Array in trees:
        var placement: Transform3D = entry[1]
        center += placement.origin
    clump.position = center/trees.size()
    var proxy := SurfaceTool.new()
    proxy.begin(Mesh.PRIMITIVE_TRIANGLES)
    var poses := PackedVector4Array()
    # Only one distant draw for a whole stand. Nearer templates share all
    # their geometry and switch detail at the distance of each trunk.
    for j in trees.size():
        var row: Array = trees[j]
        var template: Dictionary = stock[row[0]]
        var tr: Transform3D = row[1]
        poses.append(Vector4(tr.origin.x,tr.origin.y,tr.origin.z,row[0]))
        tr.origin -= center/trees.size()
        tr.origin.y -= .029
        _collider(clump,tr,template,j)
        proxy.append_from(template.far,0,tr)
        var name_mid := "Boughs%02d"%j
        var mid := _mesh(clump,name_mid,template.mid,tr)
        mid.visibility_range_begin = 24
        mid.visibility_range_begin_margin = 2.0
        mid.visibility_parent = NodePath("../Outline")
        var detail := _mesh(clump,"Leaves%02d"%j,template.close,tr)
        detail.visibility_parent = NodePath("../"+name_mid)
    clump.set_meta("stems",poses)
    proxy.set_material(material)
    var outline := _mesh(clump,"Outline",proxy.commit(),Transform3D.IDENTITY)
    outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    outline.visibility_range_begin = 79
    outline.visibility_range_begin_margin = 4
    return clump

func _mesh(root_node: Node3D,label: String,geometry: ArrayMesh,pose: Transform3D) -> MeshInstance3D:
    var view := MeshInstance3D.new()
    view.name = label
    view.mesh = geometry
    view.transform = pose
    view.extra_cull_margin = .18
    root_node.add_child(view)
    return view

func _collider(group: StaticBody3D,tr: Transform3D,model: Dictionary,index: int) -> void:
    var rise := clampf(model.height*tr.basis.get_scale().y*.39,2.19,3.57)
    var section := clampf(14.0*rise/(model.height*tr.basis.get_scale().y),1,13.99)
    var n := floori(section)
    var knots: PackedVector3Array = model.knots
    var top := tr*knots[n].lerp(knots[n+1],section-n)
    var foot := tr.origin-Vector3.UP*.126
    var up := foot.direction_to(top)
    var side := up.cross(Vector3.BACK).normalized()
    var hit := CollisionShape3D.new()
    hit.name = "Stem%02d"%index
    var shape := CylinderShape3D.new()
    shape.radius = maxf(.071,float(model.radius)*tr.basis.get_scale().x*.982)
    shape.height = foot.distance_to(top)
    hit.shape = shape
    hit.transform = Transform3D(Basis(side,up,side.cross(up)),(foot+top)*.5)
    group.add_child(hit)

func _save_tree(id: String,index: int) -> bool:
    var tree := _group(0,[[index,Transform3D.IDENTITY]])
    tree.name = id.to_pascal_case()
    tree.remove_meta("stems")
    tree.set_meta("species",id.get_slice("_",0))
    for part in tree.get_children():
        part.owner = tree
    var scene := PackedScene.new()
    var done := scene.pack(tree)==OK and ResourceSaver.save(scene,TREES+id+".scn",ResourceSaver.FLAG_COMPRESS)==OK
    tree.free()
    return done
