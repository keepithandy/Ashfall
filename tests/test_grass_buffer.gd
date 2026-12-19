extends SceneTree
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")
func _initialize() -> void:
    var data := PackedFloat32Array()
    data.resize(32)
    var transform := Transform3D(Basis(Vector3(1,2,3),Vector3(4,5,6),Vector3(7,8,9)),Vector3(10,11,12))
    GRASS._write_grass_instance(data,1,transform,Color(0.25,0.5,0.75,1.0))
    var expected := PackedFloat32Array([1,4,7,10,2,5,8,11,3,6,9,12,0.25,0.5,0.75,1])
    for i in range(16):
        if data[i]!=0.0 or data[16+i]!=expected[i]:
            push_error("Incorrect packed transform or custom data")
            quit(1)
            return
    print("GRASS_BUFFER_LAYOUT: PASS")
    quit(0)
