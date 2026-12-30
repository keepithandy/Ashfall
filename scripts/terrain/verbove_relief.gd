@tool
extends Resource
## Physical height of the 2 m terrain lattice below all of Verbove.
@export_storage var eastings: PackedFloat32Array
@export_storage var southings: PackedFloat32Array
@export_storage var heights: PackedFloat32Array
var _x: Dictionary = {}
var _z: Dictionary = {}

func prepare() -> void:
    if _x.is_empty():
        for i in eastings.size():
            _x[eastings[i]]=i
        for i in southings.size():
            _z[southings[i]]=i*eastings.size()

func at(x: float,z: float) -> float:
    var col: int = _x.get(x,-1)
    var row: int = _z.get(z,-1)
    if col>=0 and row>=0:
        return heights[col+row]
    # Same diagonal as the rendered triangles and static concave collider.
    var i := clampi(eastings.bsearch(x)-1,0,eastings.size()-2)
    var j := clampi(southings.bsearch(z)-1,0,southings.size()-2)
    var u := clampf(inverse_lerp(eastings[i],eastings[i+1],x),0.0,1.0)
    var v := clampf(inverse_lerp(southings[j],southings[j+1],z),0.0,1.0)
    var stride := eastings.size()
    var id := j*stride+i
    if u+v<=1.0:
        return heights[id]*(1.0-u-v)+heights[id+1]*u+heights[id+stride]*v
    return heights[id+stride+1]*(u+v-1.0)+heights[id+1]*(1.0-v)+heights[id+stride]*(1.0-u)
