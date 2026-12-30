extends RefCounted
## Two 1 m flights, 175 mm risers and a return landing. Sloped contact
## planes let the normal walk, crouch and patrol controllers use the same rise.
const Kit = preload("res://tools/art/reclamation/kit.gd")
var k: Kit

func _init(kit: Kit) -> void:
    k = kit

func build(x: float, base: float) -> void:
    var sy := base+1.4
    k.solid_box("Landing","oak",Vector3(x+1.06,sy-.076,.60),Vector3(2.12,.152,1.20))
    for i in 8:
        k.box("plank",Vector3(x+1.06,sy+.005,.075+i*.15),Vector3(2.12,.009,.148))
    _flight(Vector3(x+.5,base,3.09),-1.)
    _flight(Vector3(x+1.62,sy,1.2),1.)
    var center := x+1.06
    k.solid("RailDivider",Vector3(center,base+1.4,2.145),Vector3(.119,2.8,1.89))
    for i in 8:
        var z := 1.21+i*.261
        var low := sy-(z-1.2)*1.4/1.89
        var high := sy+(z-1.2)*1.4/1.89+.915
        k.box("walnut",Vector3(center,(high+low)*.5,z),Vector3(.071,high-low,.073))
    k.solid("RailWell",Vector3(center,base+3.25,2.635),Vector3(.119,.90,.91))
    k.span("oak",Vector3(center,sy+.947,1.196),Vector3(center,sy+2.34,3.09),.092,.069)
    k.span("oak",Vector3(center,sy+.947,1.196),Vector3(center,base+.95,3.09),.091,.065)

func _flight(start: Vector3, sign_z: float) -> void:
    var axis := Vector3.BACK*sign_z
    var finish := start+axis*1.89+Vector3.UP*1.4
    # Extend the foot of the slope just into the landing. The upper tread
    # always meets its floor flush with the threshold.
    var foot := start-axis*.10
    var delta := finish-foot
    var rot := Vector3(-atan(delta.y/delta.z),0,0)
    var center := (foot+finish)*.5-Basis.from_euler(rot).y*.056
    k.solid("StairFlight",center,Vector3(1,.112,delta.length()),rot)
    for i in 8:
        var p := start+axis*(i*(1.89/7.0))+Vector3.UP*(.175*(i+1))
        if i<7:
            k.wash(k.pick(.79,1.0))
            k.box("oak",p+axis*.126-Vector3.UP*.023,Vector3(.998,.046,.29))
            k.box("pine",p-axis*.016-Vector3.UP*.016,Vector3(.993,.03,.027))
        k.box("plank",p-Vector3.UP*.093,Vector3(.975,.186,.036))
    k.wash()
    for s: float in [-1,1]:
        var off := Vector3(s*.454,-.119,0)
        k.span("darkwood",start+off,finish+off,.083,.193)
