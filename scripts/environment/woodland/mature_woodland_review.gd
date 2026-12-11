extends Node3D
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const TRUNK = preload("res://scripts/environment/woodland/mature_tree_geometry.gd")

func _ready() -> void:
    for row in range(2):
        for variant in range(4):
            var tree := MeshInstance3D.new()
            tree.name = "Pine_%d" % variant if row==0 else "Broadleaf_%d" % variant
            tree.mesh = TREES.crown("pine" if row==0 else "broadleaf",false,true,variant)
            tree.position = Vector3(float(variant)*6.5-9.75,0.0,float(row)*8.5-4.0)
            add_child(tree)
    for variant in range(2):
        var snag := MeshInstance3D.new()
        snag.mesh = TRUNK.snag(variant,false)
        snag.position = Vector3(-5.0+float(variant)*10.0,0.0,-12.0)
        add_child(snag)
    $Camera3D.look_at(Vector3(0,3.1,-2.0),Vector3.UP)
    print("ASHFALL_WOODLAND_PREVIEW: READY")
