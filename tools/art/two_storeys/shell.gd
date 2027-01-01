extends "res://tools/art/reclamation/village/shell.gd"
## The two houses have different stair positions. Slab, flights and the
## upstairs guard share the one opening, including the less visible LOD.
func _slab(view: Dictionary) -> void:
    if view.y==0.:
        super._slab(view)
        return
    var pad: Rect2 = view.outer.grow(k.wall)
    var x: float = view.stair
    _segment(pad.position.x,pad.position.y,x,pad.end.y,view.y)
    _segment(x+2.12,pad.position.y,pad.end.x,pad.end.y,view.y)
    _segment(x,pad.position.y,x+2.12,0.,view.y)
    _segment(x,3.09,x+2.12,pad.end.y,view.y)

func _outside(view: Dictionary) -> void:
    if view.y==0.:
        super._outside(view)
        return
    var l := -k.wall
    var r := k.width+k.wall
    if k.plot=="T02":
        # The edge of the hip and the broken masonry share the front corner.
        # UD07 is the upstairs balcony door. Cut its entire opening.
        mason._run("S",k.depth,l,r,["UD07"],[[.21,1.48],[.46,1.72],[.75,1.91],
            [.98,1.99],[1.52,2.24],[2.51,2.37],[2.78,2.48],[3.04,2.68]])
        mason._run("N",0,l,r,[])
        mason._run("W",0,0,k.depth,[],[[7.66,2.73],[8.32,2.5],[8.55,2.42],
            [8.86,2.21],[9.07,1.86],[9.32,1.56],[9.54,1.48]])
        mason._run("E",k.width,0,k.depth,[])
    else:
        super._outside(view)
    # A narrow projecting string course covers the cut ends of the floor.
    for z: float in [l-.022,k.depth+k.wall+.022]:
        var edge := Vector3(k.width*.5,2.705,z)
        if k.plot=="T02" and z>0.:
            edge.x = (l+3.48)*.5
        var span := 3.48-l if k.plot=="T02" and z>0. else r-l+.11
        k.box("bone" if k.plot=="T02" else "frame",edge,Vector3(span,.122,.073))
        if not k.far:
            k.box("stone",edge+Vector3.UP*.073,Vector3(span+.021,.034,.102))
    for x: float in [l-.023,r+.023]:
        k.box("bone" if k.plot=="T02" else "frame",Vector3(x,2.705,k.depth*.5),
            Vector3(.074,.122,k.depth+.51))

func _finish_damage() -> void:
    var x: float = original.stair
    Stairs.new(k).build(x,0)
    # Newel at the open side of the stair and a continuous wall rail.
    k.box("oak",Vector3(x+1.06,3.23,3.045),Vector3(.109,1.037,.11))
    k.round_box("walnut",Vector3(x+1.06,3.76,3.045),Vector3(.151,.08,.151),.018)
    for s in [0,1]:
        var u := x+.074 if s==0 else x+2.046
        var a := Vector3(u,2.313,1.20)
        var b := Vector3(u,.918 if s==0 else 3.718,3.09)
        k.span("oak",a,b,.061,.069)
        for t: float in [.1,.5,.9]:
            var p := a.lerp(b,t)-Vector3.UP*.02
            k.span("iron",p,p+Vector3(-.074 if s==0 else .074,-.091,0),.026,.033)
