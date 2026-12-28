extends RefCounted
## Distant silhouette of the same house. Each opening comes from the actual
## schedule. Only the close shell carries collision, doors and search targets.
const ROOF = preload("res://scripts/levels/c07/roof.gd")
const BASE = preload("res://scripts/levels/c07/foundation.gd")
const DISTANCE := 96.0

static func build(house: Node3D, kit) -> void:
    var shell := house.get_node("Joinery") as MeshInstance3D
    var bounds := shell.get_aabb()
    kit.box("lime",Vector3(3.50,1.35,4.075),Vector3(7.50,2.74,8.65))
    kit.box("stone",Vector3(3.50,-0.21,4.075),Vector3(7.50,0.38,8.65))
    for corner: Vector3 in [Vector3(ROOF.LEFT,ROOF.EAVE,ROOF.REAR),Vector3(ROOF.RIGHT,ROOF.EAVE,ROOF.FRONT)]:
        var hand := 1.0 if corner.x < 0 else -1.0
        var offset := Vector3.RIGHT*hand*(ROOF.RIGHT-ROOF.LEFT)
        var other := corner + Vector3.BACK*hand*(ROOF.FRONT-ROOF.REAR)
        var near_end := Vector3(ROOF.RIDGE_L if hand>0 else ROOF.RIDGE_R,ROOF.PEAK,ROOF.RIDGE_Z)
        var far_end := Vector3(ROOF.RIDGE_R if hand>0 else ROOF.RIDGE_L,ROOF.PEAK,ROOF.RIDGE_Z)
        var slope := offset.cross(near_end-corner).normalized()
        kit.quad("roof",corner,corner+offset,far_end,near_end,-slope)
        kit.tri("roof",corner,other,near_end,(other-corner).cross(near_end-corner))
    kit.box("roof",Vector3(3.50,2.689,4.075),Vector3(8.0,0.090,9.15))
    kit.box("brick",Vector3(6.14,3.89,3.07),Vector3(0.38,2.34,0.51))
    kit.box("brick",Vector3(6.14,5.126,3.07),Vector3(0.47,0.132,0.59))
    kit.box("concrete",Vector3(6.14,5.226,3.07),Vector3(0.52,0.068,0.65))
    kit.box("iron",Vector3(6.14,5.407,3.07),Vector3(0.60,0.136,0.72))
    kit.box("roof",Vector3(5.91,2.46,8.95),Vector3(2.10,0.090,1.12),Vector3(0.162,0,0))
    for x: float in [4.925,6.895]:
        kit.box("blue",Vector3(x,1.16,ROOF.POST_Z),Vector3(0.10,2.32,0.10))
    var heights := [0.0, BASE.STREET, BASE.STREET, 0.0, 0.0, BASE.STREET*0.5,
        0.0, 0.0, BASE.YARD*0.5, BASE.YARD, BASE.YARD]
    for i in BASE.PAVING.size():
        var rect: Rect2 = BASE.PAVING[i]
        var y: float = heights[i]
        kit.box("concrete",Vector3(rect.get_center().x,(y-0.4)*0.5,rect.get_center().y),
                Vector3(rect.size.x,y+0.4,rect.size.y))
    for window: Dictionary in kit.windows:
        var along := float(window.centre)*0.01
        var y := float(window.sill)*0.01 + float(window.height)*0.005
        var w := float(window.width)*0.01
        var h := float(window.height)*0.01
        var north: bool = window.side == "N"
        var side: bool = window.side == "E"
        var point := Vector3(7.25,y,along) if side else Vector3(along,y,-0.25 if north else 8.40)
        var normal := Vector3.RIGHT if side else Vector3.FORWARD if north else Vector3.BACK
        var turn := Vector3(0,PI*0.5 if side else 0.0,0)
        kit.box("blue",point+normal*0.016,Vector3(w+0.12,h+0.12,0.032),turn)
        kit.box("roof",point+normal*0.043,Vector3(w-0.09,h-0.09,0.022),turn)
        kit.box("blue",point+normal*0.068,Vector3(0.055,h,0.028),turn)
        kit.box("blue",point+normal*0.078+Vector3.UP*(h*0.16),Vector3(w,0.052,0.022),turn)
    for point in [Vector3(5.91,1.06,8.415),Vector3(5.16,1.06,-0.265)]:
        kit.box("blue",point,Vector3(1.86,2.12,0.03))
        var out := Vector3.BACK if point.z > 0 else Vector3.FORWARD
        for dx: float in [-0.44,0.44]:
            kit.box("sky",point+out*0.032+Vector3(dx,0.43,0),Vector3(0.64,0.82,0.032))
            kit.box("sky",point+out*0.032+Vector3(dx,-0.48,0),Vector3(0.64,0.77,0.032))
    kit.finish("Distant")
    # All instances use the same centre. With zero hysteresis there is one
    # distance decision even if the viewer is behind the garden gate.
    for key in ["Joinery","JoineryShadow","Glazing","Distant","DistantShadow"]:
        var part := house.get_node(key) as MeshInstance3D
        part.custom_aabb = bounds
        if key.begins_with("Distant"):
            part.visibility_range_begin = DISTANCE
        else:
            part.visibility_range_end = DISTANCE
