extends RefCounted
## Visual finish for public buildings. Wall surfaces use the original box
## dimensions. Roofs, frames and gutters are attached to the building origin.

const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const BRICK = preload("res://assets/materials/public/brick.tres")
const STONE = preload("res://assets/materials/public/block.tres")
const BLOCK = preload("res://assets/materials/public/concrete_brick.tres")
const CLAPBOARD = preload("res://assets/materials/public/clapboard.tres")
const STEEL_SIDING = preload("res://assets/materials/public/profiled_steel.tres")
const PLASTER = preload("res://assets/materials/architecture/skim_plaster.tres")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const ROOF = preload("res://assets/materials/public/roof_sheet.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const WALL_PARTS := [
    "SideWall", "RearWall", "FrontWall", "FrontPier", "WindowSillWall",
    "WindowHeadWall", "WindowHeader", "MasonryJamb", "WindowJamb",
    "EntryLintel", "EntranceLintel", "FrontLintel",
]

var shell: Node3D
var fittings: Node3D
var building: Node3D
var half: Vector2
var wall_height: float
var roof_rise: float
var purpose: String
var outside: StandardMaterial3D
var base: StandardMaterial3D
var inside: StandardMaterial3D
var lining: StandardMaterial3D
var eave: StandardMaterial3D
var joinery: StandardMaterial3D
var sheet: ShaderMaterial
var flashing: StandardMaterial3D
var concrete: StandardMaterial3D
var cladding_top := 0.0
var lining_top := 0.0
var land = PROFILE.new()
var wall_faces: Dictionary = {}

func install(root: Node3D, size: Vector2, height: float, rise: float, opening: float, door_height: float) -> void:
    building = root
    purpose = str(root.name)
    half = size*0.5
    wall_height = height
    roof_rise = rise
    _select_finishes()
    shell = Node3D.new()
    shell.name = "ProductionPublicArchitecture"
    root.add_child(shell)
    fittings = Node3D.new()
    fittings.name = "Fittings"
    shell.add_child(fittings)
    for group in root.get_children():
        if group is StaticBody3D and group.has_meta("public_wall"):
            for child in group.get_children():
                if child is MeshInstance3D and child.mesh is BoxMesh:
                    _wall_box(child.mesh.size, group.position, str(group.get_meta("public_wall")))
                    child.hide()
    if purpose == "SouthRoadSafehouse":
        _shelter_roof()
    else:
        _gable_roof(rise, 3.0 if purpose == "VillageCommunityHall" else height)
    var wall_mesh := ArrayMesh.new()
    for material in wall_faces:
        var surface: SurfaceTool = wall_faces[material]
        surface.generate_tangents()
        surface.commit(wall_mesh)
    _mesh(shell, "FinishedWallFaces", wall_mesh, Vector3.ZERO)
    _entrance(opening, door_height)
    _details()
    GEOMETRY.merge_direct(fittings, "JoinedFittings")

func _tint(source: StandardMaterial3D, color: Color) -> StandardMaterial3D:
    var material := source.duplicate() as StandardMaterial3D
    material.albedo_color = color
    return material

func _metal(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.74
    material.metallic = 0.23
    material.metallic_specular = 0.23
    return material

func _select_finishes() -> void:
    inside = _tint(PLASTER, Color(0.87, 0.85, 0.79))
    outside = _tint(PLASTER, Color(0.88, 0.83, 0.69))
    eave = _tint(TIMBER, Color(0.59, 0.52, 0.42))
    joinery = _tint(TIMBER, Color(0.42, 0.48, 0.39))
    sheet = ROOF.duplicate() as ShaderMaterial
    var roof_color := Color(0.43, 0.49, 0.49)
    flashing = _metal(Color(0.28, 0.33, 0.31))
    concrete = _tint(CONCRETE, Color(0.71, 0.69, 0.64))
    concrete.normal_scale = 0.22
    concrete.ao_light_affect = 0.10
    match purpose:
        "VillageGeneralStore":
            base = _tint(BRICK, Color(0.81, 0.74, 0.66))
            cladding_top = 0.83
            lining = _tint(CLAPBOARD, Color(0.66, 0.72, 0.63))
            lining_top = 0.93
        "VillageCommunityHall":
            outside = _tint(PLASTER, Color(0.84, 0.87, 0.82))
            base = _tint(BRICK, Color(0.75, 0.69, 0.63))
            cladding_top = 0.56
            lining = _tint(CLAPBOARD, Color(0.72, 0.74, 0.67))
            lining_top = 1.02
            joinery = _tint(TIMBER, Color(0.54, 0.62, 0.57))
            roof_color = Color(0.46, 0.37, 0.35)
        "MotorRepairWorkshop":
            outside = _tint(PLASTER, Color(0.74, 0.79, 0.78))
            base = _tint(BLOCK, Color(0.79, 0.82, 0.83))
            cladding_top = 0.87
            lining = _tint(BLOCK, Color(0.86, 0.89, 0.87))
            lining_top = 1.21
            joinery = _metal(Color(0.35, 0.41, 0.42))
            roof_color = Color(0.64, 0.65, 0.64)
        "VillageUtilityStation":
            outside = _tint(BLOCK, Color(0.85, 0.86, 0.83))
            base = _tint(CONCRETE, Color(0.56, 0.58, 0.57))
            cladding_top = 0.23
            lining = _tint(PLASTER, Color(0.64, 0.73, 0.65))
            lining_top = 1.09
            joinery = _metal(Color(0.33, 0.39, 0.35))
            roof_color = Color(0.54, 0.57, 0.56)
        "AgriculturalDepot":
            outside = _tint(CLAPBOARD, Color(0.77, 0.68, 0.55))
            inside = _tint(CLAPBOARD, Color(0.82, 0.78, 0.67))
            base = concrete
            cladding_top = 0.31
            joinery = _tint(TIMBER, Color(0.71, 0.61, 0.47))
            roof_color = Color(0.46, 0.42, 0.36)
        "FarmEquipmentShed":
            outside = _tint(STEEL_SIDING, Color(0.73, 0.69, 0.63))
            inside = _tint(PLASTER, Color(0.71, 0.70, 0.63))
            base = concrete
            cladding_top = 0.25
            joinery = _tint(TIMBER, Color(0.63, 0.54, 0.42))
            roof_color = Color(0.38, 0.46, 0.43)
        "SouthRoadSafehouse":
            outside = _tint(PLASTER, Color(0.82, 0.78, 0.67))
            base = _tint(STONE, Color(0.82, 0.83, 0.78))
            cladding_top = 0.36
            lining = _tint(CLAPBOARD, Color(0.72, 0.72, 0.60))
            lining_top = 0.91
            joinery = _tint(TIMBER, Color(0.51, 0.55, 0.43))
            roof_color = Color(0.41, 0.47, 0.43)
    sheet.set_shader_parameter("paint", roof_color)

func _wall_box(size: Vector3, at: Vector3, label: String) -> void:
    var low := at-size*0.5
    var high := at+size*0.5
    # The end boxes on these two buildings run through the corner boxes.
    # Share the side-wall edge in the render mesh to avoid coplanar faces.
    if label != "SideWall":
        var thickness := 0.16 if purpose == "SouthRoadSafehouse" else 0.24
        low.x = maxf(low.x, -half.x+thickness)
        high.x = minf(high.x, half.x-thickness)
    for sign_value in [-1.0, 1.0]:
        var side := float(sign_value)
        var z := low.z if side < 0.0 else high.z
        var x := low.x if side < 0.0 else high.x
        var face_x := Vector3.RIGHT*side
        var face_z := Vector3.BACK*side
        _wall_strip(Vector3(low.x, low.y, z), Vector3(high.x, high.y, z), face_z, absf(z-side*half.y) < 0.002)
        _wall_strip(Vector3(x, low.y, low.z), Vector3(x, high.y, high.z), face_x, absf(x-side*half.x) < 0.002)
    for sign_value in [-1.0, 1.0]:
        var side := float(sign_value)
        var y := low.y if side < 0.0 else high.y
        _quad(_wall_surface(inside), Vector3(low.x, y, low.z), Vector3(high.x, y, low.z),
            Vector3(high.x, y, high.z), Vector3(low.x, y, high.z), Vector3.UP*side, Vector3.RIGHT, Vector3.BACK)

func _wall_strip(a: Vector3, b: Vector3, normal: Vector3, exterior: bool) -> void:
    var lower := base if exterior else lining
    var upper := outside if exterior else inside
    var joint := clampf(cladding_top if exterior else lining_top, a.y, b.y) if lower != null else a.y
    var split := Vector3(a.x, joint, a.z)
    var end := Vector3(b.x, joint, b.z)
    if joint > a.y+0.001:
        _vertical(_wall_surface(lower), a, end, normal)
    if b.y > joint+0.001:
        _vertical(_wall_surface(upper), split, b, normal)

func _wall_surface(material: StandardMaterial3D) -> SurfaceTool:
    if not wall_faces.has(material):
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        surface.set_material(material)
        wall_faces[material] = surface
    return wall_faces[material] as SurfaceTool

func _vertical(surface: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3) -> void:
    var u_axis := Vector3.RIGHT if absf(normal.z) > 0.5 else Vector3.BACK
    _quad(surface, a, Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, a.z), normal, u_axis, Vector3.DOWN)

func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, u_axis: Vector3, v_axis: Vector3) -> void:
    _triangle(surface, a, b, c, normal, u_axis, v_axis)
    _triangle(surface, a, c, d, normal, u_axis, v_axis)

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, u_axis: Vector3, v_axis: Vector3) -> void:
    var clockwise := (b-a).cross(c-a).dot(normal) < 0.0
    for point in ([a, b, c] if clockwise else [a, c, b]):
        var p: Vector3 = point
        surface.set_normal(normal)
        surface.set_uv(Vector2(p.dot(u_axis), p.dot(v_axis)))
        surface.add_vertex(p)

func _gable_roof(rise: float, eave_y: float) -> void:
    var run := half.x+0.30
    var edge := half.y+0.325
    var roof_top := eave_y+rise+0.027
    var wall_top := roof_top-rise*half.x/run
    var closure_top := wall_top-0.032
    for sign_value in [-1.0, 1.0]:
        var side := float(sign_value)
        var ridge := Vector3(0, roof_top, 0)
        var drip := Vector3(side*run, eave_y+0.027, 0)
        _panels(shell, "RoofPanels", ridge, drip, edge, 0.31 if purpose == "FarmEquipmentShed" else 0.46, sheet)
        _box("EaveFascia", drip+Vector3.DOWN*0.061, Vector3(0.09, 0.15, edge*2.0), flashing)
        _box("EaveSoffit", drip-Vector3(side*0.145, 0.071, 0), Vector3(0.30, 0.028, edge*2.0), eave)
        if closure_top > wall_height+0.001:
            for normal in [Vector3.RIGHT*side, Vector3.LEFT*side]:
                var x := side*half.x if normal == Vector3.RIGHT*side else side*(half.x-0.24)
                _vertical(_wall_surface(outside if normal == Vector3.RIGHT*side else inside),
                    Vector3(x, wall_height, -half.y), Vector3(x, closure_top, half.y), normal)
        for end in [-edge, edge]:
            var z := float(end)
            _beam("BargeBoard", ridge+Vector3(0, -0.036, z), drip+Vector3(0, -0.036, z), 0.11, 0.071, flashing)
        _drain_eave(drip, edge, side)
        _ridge_fold(roof_top, rise/run, edge, side)
    for end in [-1.0, 1.0]:
        var side := float(end)
        for exterior in [true, false]:
            var width := half.x if exterior else half.x-0.24
            var z := side*(half.y if exterior else half.y-0.24)
            var normal := Vector3.BACK*side*(1.0 if exterior else -1.0)
            var surface := _wall_surface(outside if exterior else inside)
            var top := roof_top-0.032
            var shoulder := maxf(wall_height, top-rise*width/run)
            var a := Vector3(-width, shoulder, z)
            var b := Vector3(width, shoulder, z)
            _triangle(surface, a, Vector3(0, top, z), b, normal, Vector3.RIGHT, Vector3.DOWN)
            if shoulder > wall_height+0.001:
                _vertical(surface, Vector3(-width, wall_height, z), b, normal)
    if purpose != "VillageCommunityHall":
        _trusses(run, rise, roof_top)

func _panels(parent: Node3D, label: String, high: Vector3, low: Vector3, span: float, spacing: float, material: Material) -> void:
    var cross := Vector3.BACK if absf(high.x-low.x) > 0.001 else Vector3.RIGHT
    var along := (low-high).normalized()
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(material)
    var panels := ceili(2.0*span/spacing)
    var width := 2.0*span/float(panels)
    var profile := [Vector2(0, 0.028), Vector2(0.013, 0.028), Vector2(0.029, 0.0),
        Vector2(width-0.029, 0.0), Vector2(width-0.013, 0.028), Vector2(width, 0.028)]
    for i in range(panels):
        var start := -span+width*float(i)
        for j in range(profile.size()-1):
            var left: Vector2 = profile[j]
            var right: Vector2 = profile[j+1]
            var a := cross*(start+left.x)+Vector3.UP*left.y
            var b := cross*(start+right.x)+Vector3.UP*right.y
            var normal := along.cross(b-a).normalized()
            if normal.y < 0.0:
                normal = -normal
            _quad(surface, high+a, high+b, low+b, low+a, normal, along/3.0, cross/3.0)
    surface.generate_tangents()
    _mesh(parent, label, surface.commit(), Vector3.ZERO)

func _ridge_fold(y: float, slope: float, edge: float, side: float) -> void:
    var start := Vector3(0, y+0.043, 0)
    var shoulder := Vector3(side*0.18, y+0.037-slope*0.18, 0)
    var end := Vector3(side*0.18, shoulder.y-0.033, 0)
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(flashing)
    var span := Vector3.BACK*(edge+0.018)
    _quad(surface, start-span, shoulder-span, shoulder+span, start+span,
        Vector3(side*slope, 1, 0).normalized(), Vector3.RIGHT, Vector3.BACK)
    _quad(surface, shoulder-span, end-span, end+span, shoulder+span,
        Vector3.RIGHT*side, Vector3.DOWN, Vector3.BACK)
    _mesh(fittings, "FoldedRidge", surface.commit(), Vector3.ZERO)

func _shelter_roof() -> void:
    var high := Vector3(0, 2.94, 2.66)
    var low := Vector3(0, 2.67, -2.65)
    var width := 3.23
    _panels(shell, "ShelterRoof", high, low, width, 0.38, sheet)
    _box("ShelterHeadFlashing", high+Vector3.DOWN*0.140, Vector3(width*2.0, 0.30, 0.074), flashing)
    _box("ShelterRearDrip", low+Vector3.DOWN*0.046, Vector3(width*2.0, 0.13, 0.082), flashing)
    _box("PaintedCeiling", Vector3(0, 2.491, 0), Vector3(6.36, 0.028, 5.17), inside)
    for x in [-width, width]:
        var side := signf(x)
        var a := high+Vector3(float(x), 0, 0)
        var b := low+Vector3(float(x), 0, 0)
        var normal := Vector3.RIGHT*side
        var surface := _wall_surface(flashing)
        _quad(surface, Vector3(a.x, 2.53, a.z), Vector3(b.x, 2.53, b.z), b, a, normal, Vector3.BACK, Vector3.DOWN)
        _beam("ShelterBarge", a, b, 0.055, 0.051, flashing)
    var gutter := _mesh(fittings, "RearRainwaterChannel", GEOMETRY.rainwater_channel(width*2.0, 0.073),
        Vector3(0, low.y-0.014, low.z-0.079), flashing)
    gutter.rotation.y = PI*0.5
    _downpipe(Vector3(2.78, low.y-0.078, low.z-0.079), Vector3(2.78, 0, -half.y-0.065), Vector3.FORWARD)

func _drain_eave(drip: Vector3, span: float, side: float) -> void:
    var channel := drip+Vector3(side*0.089, -0.023, 0)
    _mesh(fittings, "EaveRainwaterChannel", GEOMETRY.rainwater_channel(2.0*span, 0.077), channel, flashing)
    var start := channel+Vector3(0, -0.072, -half.y+0.24)
    _downpipe(start, Vector3(side*(half.x+0.068), 0, start.z), Vector3.RIGHT*side)
    for i in range(4):
        var z := lerpf(-span+0.28, span-0.28, float(i)/3.0)
        _box("GutterHanger", Vector3(drip.x+side*0.061, channel.y+0.001, z), Vector3(0.18, 0.022, 0.031), flashing)

func _downpipe(start: Vector3, wall: Vector3, outward: Vector3) -> void:
    var world := building.to_global(wall)
    var grade := land.surface_height_at(world.x, world.z)-world.y
    var heel := Vector3(wall.x, minf(grade+0.10, 0.18), wall.z)
    var points: Array[Vector3] = [start, start+Vector3.DOWN*0.12, Vector3(wall.x, start.y-0.37, wall.z),
        heel+Vector3.UP*0.15, heel+outward*0.14]
    _mesh(fittings, "Downpipe", GEOMETRY.tube(points, 0.044, 12), Vector3.ZERO, flashing)
    for portion in [0.28, 0.74]:
        var y := lerpf(heel.y, start.y-0.43, float(portion))
        var size := Vector3(0.15, 0.033, 0.10) if absf(outward.x) > 0.5 else Vector3(0.10, 0.033, 0.15)
        _box("PipeStrap", Vector3(wall.x, y, wall.z)-outward*0.031, size, flashing)

func _trusses(run: float, rise: float, ridge: float) -> void:
    var wood_frame := purpose in ["AgriculturalDepot", "FarmEquipmentShed"]
    var beam_material := eave if wood_frame else joinery
    var tie_y := wall_height-0.12
    for i in range(3):
        var z := lerpf(-half.y+0.72, half.y-0.72, float(i)/2.0)
        _box("RoofTie", Vector3(0, tie_y, z), Vector3(half.x*2.0-0.34, 0.145, 0.11), beam_material)
        var king := Vector3(0, ridge-0.117, z)
        var foot_x := half.x-0.16
        for sign_value in [-1.0, 1.0]:
            var x := float(sign_value)*foot_x
            var foot := Vector3(x, ridge-0.117-rise*foot_x/run, z)
            _beam("Rafter", king, foot, 0.13, 0.10, beam_material)
            if wood_frame:
                _beam("TrussBrace", Vector3(x*0.49, tie_y+0.047, z), king+Vector3.DOWN*0.19, 0.09, 0.078, beam_material)
        _beam("KingPost", Vector3(0, tie_y, z), king, 0.095, 0.094, beam_material)

func _entrance(opening: float, y: float) -> void:
    # Casings rest on the two piers, with the bottom of the header above
    # the original door envelope. Shop and hall windows keep their glazing.
    if purpose == "MotorRepairWorkshop":
        return
    var is_bay := y > 2.9
    var jamb := 0.14 if is_bay else 0.095
    for sign_value in [-1.0, 1.0]:
        var x := float(sign_value)*(opening*0.5+jamb*0.5)
        _box("EntranceCasing", Vector3(x, y*0.5, half.y+0.036), Vector3(jamb, y, 0.087), joinery)
        _box("JambShoe", Vector3(x, 0.10, half.y+0.041), Vector3(jamb+0.016, 0.20, 0.099), flashing)
    if purpose != "FarmEquipmentShed":
        _box("EntranceHeadFlashing", Vector3(0, y+0.050, half.y+0.039), Vector3(opening+jamb*2.3, 0.075, 0.14), flashing)

func _details() -> void:
    match purpose:
        "VillageGeneralStore":
            for sign_value in [-1.0, 1.0]:
                var span := half.x-0.9-0.24
                _window(float(sign_value)*(0.9+span*0.5), span-0.76, 0.94, 2.31)
            _shop_canopy()
            _lining_cap()
            _strip_luminaire(Vector3(0, 2.98, -0.78), 1.15)
        "VillageCommunityHall":
            for x in [-2.55, 2.55]:
                _window(float(x), 1.34, 0.96, 2.24)
            _lining_cap()
            _strip_luminaire(Vector3(0, 2.774, -0.88), 1.30)
            _strip_luminaire(Vector3(0, 2.774, 1.24), 1.30)
        "MotorRepairWorkshop":
            for x in [-4.07, 4.07]:
                _vent(float(x), 2.91, half.y, 1.05, 0.45, 1.0)
            _vent(3.83, 2.53, -half.y, 1.25, 0.56, -1.0)
            for x in [-2.61, 2.61]:
                _strip_luminaire(Vector3(float(x), 3.55, -1.50), 1.43)
        "VillageUtilityStation":
            _vent(1.79, 1.84, half.y, 0.96, 0.62, 1.0)
            _vent(-1.32, 1.91, -half.y, 1.18, 0.65, -1.0)
            _strip_luminaire(Vector3(0, 2.674, -0.63), 1.01)
        "AgriculturalDepot", "FarmEquipmentShed":
            _barn_framing()
        "SouthRoadSafehouse":
            _lining_cap(0.16)

func _lining_cap(thickness: float=0.24) -> void:
    var y := lining_top+0.023
    var width := half.x-thickness
    var length := half.y-thickness
    _box("DadoRail", Vector3(0, y, -length+0.011), Vector3(2.0*width, 0.046, 0.034), joinery)
    for side in [-1.0, 1.0]:
        _box("DadoRail", Vector3(float(side)*(width-0.011), y, 0), Vector3(0.034, 0.046, 2.0*length), joinery)

func _window(x: float, width: float, bottom: float, top: float) -> void:
    var y := (bottom+top)*0.5
    for z in [half.y+0.023, half.y-0.247]:
        for edge in [-1.0, 1.0]:
            _box("WindowStile", Vector3(x+float(edge)*width*0.5, y, float(z)), Vector3(0.074, top-bottom+0.08, 0.073), joinery)
        for rail_y in [bottom+0.023, y, top-0.022]:
            _box("SashRail", Vector3(x, rail_y, float(z)), Vector3(width, 0.056, 0.069), joinery)
        _box("SashMullion", Vector3(x, y, float(z)), Vector3(0.050, top-bottom, 0.066), joinery)
    var sill := _box("StoneDripSill", Vector3(x, bottom-0.032, half.y+0.039), Vector3(width+0.24, 0.070, 0.30), concrete)
    sill.rotation.x = 0.09
    _box("DripEdge", Vector3(x, top+0.075, half.y+0.049), Vector3(width+0.22, 0.036, 0.142), flashing)

func _shop_canopy() -> void:
    var high := Vector3(0, 2.695, half.y+0.024)
    var low := Vector3(0, 2.549, half.y+0.91)
    var width := half.x-0.25
    _panels(shell, "StoreCanopy", high, low, width, 0.34, sheet)
    _box("CanopyApron", low+Vector3.DOWN*0.025, Vector3(width*2.0, 0.088, 0.070), flashing)
    for x in [-width+0.24, -1.03, 1.03, width-0.24]:
        var at := Vector3(float(x), 0, 0)
        var foot := Vector3(float(x), 2.365, half.y+0.043)
        _beam("CanopyEdgeRafter", high+at+Vector3.DOWN*0.035, low+at+Vector3.DOWN*0.035, 0.067, 0.055, joinery)
        _beam("CanopyKneeBrace", foot, low+at+Vector3(0, -0.054, -0.15), 0.045, 0.052, flashing)
        _box("CanopyBracketPlate", foot, Vector3(0.098, 0.20, 0.046), flashing)

func _vent(x: float, y: float, z: float, width: float, height: float, face: float) -> void:
    var at := Vector3(x, y, z)
    var dark := _metal(Color(0.12, 0.15, 0.14))
    _box("VentBacking", at+Vector3.BACK*face*0.021, Vector3(width, height, 0.041), dark)
    for sign_value in [-1.0, 1.0]:
        var side := float(sign_value)
        _box("VentJamb", at+Vector3(side*width*0.5, 0, face*0.062), Vector3(0.052, height, 0.12), flashing)
        _box("VentHood", at+Vector3(0, side*height*0.5, face*0.087), Vector3(width+0.11, 0.050, 0.17), flashing)
    var rows := roundi(height/0.08)
    for i in range(rows):
        var offset := height*(float(i+1)/float(rows+1)-0.5)
        var louvre := _box("RainLouvre", at+Vector3(0, offset, face*0.048), Vector3(width-0.05, 0.026, 0.092), flashing)
        louvre.rotation.x = face*0.49

func _barn_framing() -> void:
    var is_shed := purpose == "FarmEquipmentShed"
    for sign_value in [-1.0, 1.0]:
        var side := float(sign_value)
        var corner_x := side*(half.x-0.044)
        for end in [-1.0, 1.0]:
            var z := float(end)*half.y
            _box("CornerStop", Vector3(corner_x, wall_height*0.5, z), Vector3(0.14, wall_height, 0.10), joinery)
        for i in range(3):
            var z := lerpf(-half.y+0.52, half.y-0.52, float(i)/2.0)
            var inside_x := side*(half.x-0.26)
            _box("InteriorPost", Vector3(inside_x, wall_height*0.5, z), Vector3(0.12, wall_height, 0.135), joinery)
        for y in [0.54, 2.49]:
            _box("InteriorGirt", Vector3(side*(half.x-0.237), float(y), 0), Vector3(0.088, 0.15, half.y*2.0-0.48), eave)
        if is_shed:
            _vent(side*2.78, wall_height-0.48, -half.y, 0.63, 0.32, -1.0)
    var door_sign_y := wall_height-0.19
    _box("RearGirt", Vector3(0, door_sign_y, -half.y+0.261), Vector3(half.x*2.0-0.44, 0.135, 0.11), eave)

func _strip_luminaire(at: Vector3, length: float) -> void:
    var lens := StandardMaterial3D.new()
    lens.albedo_color = Color(0.74, 0.74, 0.67)
    lens.roughness = 0.65
    _box("CeilingFixtureBody", at, Vector3(length+0.09, 0.055, 0.14), flashing)
    _box("FrostedDiffuser", at+Vector3.DOWN*0.039, Vector3(length, 0.046, 0.109), lens)
    for x in [-length*0.5, length*0.5]:
        _box("FixtureEndCap", at+Vector3(float(x), -0.029, 0), Vector3(0.042, 0.055, 0.126), flashing)
    if purpose != "VillageCommunityHall":
        for x in [at.x-length*0.35, at.x+length*0.35]:
            var bottom := at.y+0.027
            var top := wall_height+roof_rise*(1.0-absf(x)/(half.x+0.30))-0.071
            _box("PendantStem", Vector3(x, (top+bottom)*0.5, at.z), Vector3(0.023, top-bottom, 0.023), flashing)
            _box("PendantFoot", Vector3(x, bottom+0.017, at.z), Vector3(0.060, 0.032, 0.050), flashing)

func _beam(label: String, a: Vector3, b: Vector3, height: float, depth: float, material: Material) -> void:
    var direction := b-a
    var beam := _box(label, (a+b)*0.5, Vector3(direction.length(), height, depth), material)
    var axis := direction.normalized()
    var normal := Vector3.BACK if absf(axis.y) > 0.999 else axis.cross(Vector3.UP).normalized()
    beam.basis = Basis(axis, normal.cross(axis).normalized(), normal)

func _box(label: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    return _mesh(fittings, label, GEOMETRY.bevelled_box(size, 0.006), at, material)

func _mesh(parent: Node3D, label: String, shape: Mesh, at: Vector3, material: Material=null) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = shape
    visual.material_override = material
    visual.position = at
    parent.add_child(visual)
    return visual
