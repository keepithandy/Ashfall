extends Node3D
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const TRUNK = preload("res://scripts/environment/woodland/mature_tree_geometry.gd")
const LEAF_FALL = preload("res://scripts/environment/woodland/falling_leaves.gd")
const FLOOR = preload("res://scripts/environment/woodland/forest_floor_geometry.gd")
var leaf_fall: LEAF_FALL

func _ready() -> void:
    for row in range(2):
        for variant in range(4):
            var tree := MeshInstance3D.new()
            tree.name = "Pine_%d" % variant if row==0 else "Broadleaf_%d" % variant
            var taxon := "white_pine" if row==0 else str(["white_oak","sugar_maple","river_birch","white_oak"][variant])
            tree.mesh = TREES.crown("pine" if row==0 else "broadleaf",false,true,variant,taxon)
            tree.position = Vector3(float(variant)*6.5-9.75,0.0,float(row)*8.5-4.0)
            add_child(tree)
    for variant in range(2):
        var snag := MeshInstance3D.new()
        snag.mesh = TRUNK.snag(variant,false)
        snag.position = Vector3(-5.0+float(variant)*10.0,0.0,-12.0)
        add_child(snag)
    for kind in range(5,9):
        for variant in range(2):
            var plant := MeshInstance3D.new()
            plant.mesh = FLOOR.build(kind,variant)
            plant.position = Vector3(float(kind-5)*2.0-3.0,0.0,10.0+float(variant)*1.6)
            add_child(plant)
    leaf_fall = LEAF_FALL.new()
    leaf_fall.terrain_check = false
    add_child(leaf_fall)
    var sources: Array[Vector3] = [Vector3(-3.25,0,4.5),Vector3(3.25,0,4.5),Vector3(9.75,0,4.5)]
    leaf_fall.install(sources)
    $Camera3D.look_at(Vector3(0,3.1,-2.0),Vector3.UP)
    print("ASHFALL_WOODLAND_PREVIEW: READY")

func _process(delta: float) -> void:
    if is_instance_valid(leaf_fall):
        leaf_fall.advance(delta,$Camera3D.global_position,false)
