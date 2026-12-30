extends Node3D
## Layouts are authored at blueprint scale. At runtime bake that scale
## into local transforms and box dimensions, keeping physics bodies rigid.
static func fit(piece: Node3D,factor: Vector3) -> void:
    piece.scale = Vector3.ONE
    for branch in ["Frame","Slide"]:
        var part := piece.get_node_or_null(branch) as Node3D
        if part!=null:
            part.transform = part.transform.scaled(factor)
    if not piece.has_node("Contact"):
        return
    for hit: CollisionShape3D in piece.get_node("Contact").get_children():
        var box := BoxShape3D.new()
        box.size = (hit.shape as BoxShape3D).size*factor
        hit.position *= factor
        hit.shape = box

func _ready() -> void:
    fit(self,scale)
