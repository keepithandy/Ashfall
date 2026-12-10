@tool
extends Node3D
## Original unpowered early electronic till. +Z faces the cashier.
## Reference: Sharp XE-A201 (2001-era), not a branded reproduction.
const GEO = preload("res://scripts/architecture/production_geometry.gd")
const PLASTIC = preload("res://assets/shaders/aged_register_plastic.gdshader")
const WIDTH := 0.35
const DEPTH := 0.42
var shell: ShaderMaterial
var dark: StandardMaterial3D
var metal: StandardMaterial3D
var glass: StandardMaterial3D
var ivory: StandardMaterial3D
var grey: StandardMaterial3D
var green: StandardMaterial3D
var red: StandardMaterial3D
var paper: StandardMaterial3D
var ink: StandardMaterial3D

func _ready() -> void:
    if has_node("DrawerChassis"):
        return
    shell = ShaderMaterial.new()
    shell.shader = PLASTIC
    dark = _mat(Color(0.085,0.080,0.067),0.85)
    metal = _mat(Color(0.26,0.27,0.25),0.49,0.75)
    glass = _mat(Color(0.035,0.058,0.053),0.27)
    ivory = _mat(Color(0.66,0.63,0.53),0.61)
    grey = _mat(Color(0.38,0.39,0.35),0.66)
    green = _mat(Color(0.27,0.39,0.31),0.58)
    red = _mat(Color(0.45,0.25,0.20),0.62)
    paper = _mat(Color(0.72,0.69,0.59),0.96)
    ink = _mat(Color(0.24,0.23,0.20),0.92)
    _box(self,"DrawerChassis",Vector3(0,0.041,0),Vector3(WIDTH,0.078,DEPTH),metal,0.006)
    _box(self,"DrawerRecess",Vector3(0,0.042,0.210),Vector3(0.334,0.064,0.004),dark,0.002)
    _box(self,"DrawerFace",Vector3(0,0.042,0.214),Vector3(0.324,0.054,0.009),shell,0.003)
    _cylinder(self,"DrawerLock",Vector3(0.0,0.042,0.221),0.008,0.004,metal,Vector3(PI*0.5,0,0))
    _box(self,"LockSlot",Vector3(0,0.042,0.224),Vector3(0.002,0.008,0.001),dark,0.0002)
    for x in [-0.135,0.135]:
        for z in [-0.165,0.165]:
            _box(self,"RubberFoot",Vector3(x,0.002,z),Vector3(0.029,0.004,0.027),dark,0.001)
    _box(self,"CabinetGasket",Vector3(0,0.083,0),Vector3(0.335,0.010,0.394),dark,0.004)
    _housing()
    _keyboard()
    _printer_and_displays()
    _rear_details()
    set_meta("register_key_count",28)

func _mat(color: Color,roughness: float,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,material: Material,bevel: float=0.002,turn: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = GEO.bevelled_box(size,bevel)
    v.material_override = material
    v.position = at
    v.rotation = turn
    parent.add_child(v)
    return v

func _cylinder(parent: Node3D,label: String,at: Vector3,radius: float,height: float,material: Material,turn: Vector3=Vector3.ZERO) -> void:
    var m := CylinderMesh.new()
    m.top_radius = radius
    m.bottom_radius = radius
    m.height = height
    m.radial_segments = 20
    m.rings = 1
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = m
    v.material_override = material
    v.position = at
    v.rotation = turn
    parent.add_child(v)

func _text(parent: Node3D,words: String,at: Vector3,pixel: float,color: Color,turn: Vector3=Vector3.ZERO) -> void:
    var label := Label3D.new()
    label.text = words
    label.font_size = 32
    label.pixel_size = pixel
    label.outline_size = 0
    label.modulate = color
    label.no_depth_test = false
    label.position = at
    label.rotation = turn
    parent.add_child(label)

func _housing() -> void:
    # Continuous tapered molded shell; top rises toward the rear.
    var points: Array[Vector3] = [
        Vector3(-0.166,0.088,0.196),Vector3(0.166,0.088,0.196),
        Vector3(0.166,0.088,-0.196),Vector3(-0.166,0.088,-0.196),
        Vector3(-0.157,0.128,0.187),Vector3(0.157,0.128,0.187),
        Vector3(0.157,0.223,-0.187),Vector3(-0.157,0.223,-0.187)]
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for face in [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,6,7],[3,2,1,0]]:
        var a: Vector3 = points[face[0]]
        var b: Vector3 = points[face[1]]
        var c: Vector3 = points[face[2]]
        var normal := (b-a).cross(c-a).normalized()
        var center := (a+b+c+points[face[3]])*0.25
        var reverse := normal.dot(center-Vector3(0,0.139,0))<0.0
        if reverse:
            normal = -normal
        var triangles := [0,1,2,0,2,3] if reverse else [0,2,1,0,3,2]
        for i in triangles:
            st.set_normal(normal)
            st.add_vertex(points[face[i]])
    var body := MeshInstance3D.new()
    body.name = "MoldedUpperHousing"
    body.mesh = st.commit()
    body.material_override = shell
    add_child(body)

func _keyboard() -> void:
    var deck := Node3D.new()
    deck.name = "Keyboard"
    deck.position = Vector3(0,0.165,0.050)
    deck.rotation.x = 0.249
    add_child(deck)
    _box(deck,"KeyboardBezel",Vector3(0,0.003,0),Vector3(0.305,0.011,0.222),shell,0.006)
    _box(deck,"RecessedKeybed",Vector3(0,0.009,0),Vector3(0.288,0.006,0.205),dark,0.003)
    # Seven columns, four rows: departments, numeric pad and transaction keys.
    var layout := [
        ["VOID","FEED","7","8","9","D1","D2"],
        ["RFND","PLU","4","5","6","D3","D4"],
        ["%","CL","1","2","3","CHQ","CARD"],
        ["TAX","X","0","00",".","SUB","CASH"]]
    for row in range(layout.size()):
        for col in range(layout[row].size()):
            var x := -0.123+float(col)*0.041
            var z := -0.070+float(row)*0.046
            var at := Vector3(x,0.019,z)
            var words: String = layout[row][col]
            var color := ivory if col>=2 and col<=4 else grey
            if words in ["CASH","SUB","CARD","CHQ"]:
                color = green
            elif words in ["VOID","CL","RFND"]:
                color = red
            _box(deck,"Key_%d_%d" % [row,col],at,Vector3(0.034,0.013,0.034),color,0.003)
            var text_color := Color(0.11,0.11,0.09) if color==ivory else Color(0.78,0.76,0.68)
            _text(deck,words,at+Vector3(0,0.0068,0),0.00028 if words.length()>2 else 0.00040,text_color,Vector3(-PI*0.5,0,0))
    GEO.merge_direct(deck,"KeyboardSurface")

func _printer_and_displays() -> void:
    var angle := Vector3(0.249,0,0)
    _box(self,"PrinterCover",Vector3(-0.079,0.212,-0.122),Vector3(0.142,0.025,0.115),shell,0.009,angle)
    _box(self,"ReceiptSlot",Vector3(-0.079,0.227,-0.104),Vector3(0.070,0.006,0.014),dark,0.001,angle)
    _box(self,"PaperCutter",Vector3(-0.079,0.228,-0.095),Vector3(0.070,0.003,0.003),metal,0.0004,angle)
    var receipt := Node3D.new()
    receipt.name = "AbandonedReceipt"
    receipt.position = Vector3(-0.079,0.245,-0.107)
    receipt.rotation.x = -0.20
    add_child(receipt)
    _box(receipt,"ReceiptPaper",Vector3.ZERO,Vector3(0.0575,0.034,0.0008),paper,0.0001)
    for i in range(4):
        _box(receipt,"FadedPrint",Vector3(-0.004,0.010-float(i)*0.005,0.0005),Vector3(0.038-float(i%2)*0.010,0.0012,0.0002),ink,0.00005)
    _box(self,"OperatorDisplayBezel",Vector3(0.081,0.222,-0.121),Vector3(0.148,0.036,0.102),dark,0.006,angle)
    _box(self,"OperatorDisplayGlass",Vector3(0.081,0.241,-0.121),Vector3(0.132,0.005,0.075),glass,0.003,angle)
    _text(self,"TOTAL   /   CHANGE",Vector3(0.081,0.245,-0.096),0.00023,Color(0.43,0.44,0.37),Vector3(-PI*0.5+0.249,0,0))
    _cylinder(self,"ModeSwitch",Vector3(0.132,0.205,-0.051),0.010,0.006,metal,angle)
    _box(self,"ModeKeySlot",Vector3(0.132,0.209,-0.051),Vector3(0.002,0.001,0.011),dark,0.0002,angle)
    _text(self,"OFF",Vector3(0.109,0.206,-0.051),0.00022,Color(0.18,0.17,0.13),Vector3(-PI*0.5+0.249,0,0))
    _box(self,"CustomerDisplayStem",Vector3(0.076,0.246,-0.182),Vector3(0.030,0.055,0.024),shell,0.004)
    _box(self,"CustomerDisplay",Vector3(0.076,0.288,-0.182),Vector3(0.143,0.046,0.031),shell,0.005)
    _box(self,"CustomerDisplayGlass",Vector3(0.076,0.288,-0.199),Vector3(0.124,0.032,0.004),glass,0.002)
    # Unpowered displays remain dark; no impossible glowing readout.

func _rear_details() -> void:
    for side in [-1.0,1.0]:
        for i in range(7):
            _box(self,"VentSlot",Vector3(float(side)*0.165,0.120,-0.157+float(i)*0.012),Vector3(0.002,0.016,0.006),dark,0.0003)
    _box(self,"RearServicePanel",Vector3(0,0.143,-0.197),Vector3(0.126,0.057,0.004),dark,0.002)
    _box(self,"SerialSocket",Vector3(-0.034,0.143,-0.200),Vector3(0.033,0.013,0.004),metal,0.001)
    _box(self,"SerialSocketRecess",Vector3(-0.034,0.143,-0.203),Vector3(0.025,0.008,0.002),dark,0.0005)
    _box(self,"RatingPlate",Vector3(0.079,0.146,-0.199),Vector3(0.047,0.027,0.003),paper,0.001)
    _text(self,"ECR-210\n120V AC",Vector3(0.079,0.146,-0.201),0.00019,Color(0.18,0.17,0.13),Vector3(0,PI,0))
