@tool
extends RefCounted

## C07 · Four-light timber casements. All six apertures come from the same
## survey as the wall cutouts. The plaster returns are part of the shell.
static func build(kit) -> void:
    for opening: Dictionary in kit.windows:
        Casement.new(kit, opening).fit()


# Only visibility can pass these panes. Movement, attack, sound and focus
# rays still meet the same solid box as any other part of the house.
const FRAME_SET := &"c07_casements"
const CLEAR := &"c07_clear_glass"

static func register_glass(structure: StaticBody3D, openings: Array) -> void:
    structure.add_to_group(FRAME_SET)
    for spec: Dictionary in openings:
        if spec.zone != "wash":
            structure.get_node("Window"+spec.id).set_meta(CLEAR, spec.zone)

# Advance through a single light and cast again. Do not exclude the body RID,
# since the rest of the walls and every other window share that body.
static func sight_exit(hit: Dictionary, target: Vector3) -> Vector3:
    var body := hit.collider as StaticBody3D
    if not body or not body.is_in_group(FRAME_SET):
        return Vector3.INF
    var part := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as CollisionShape3D
    if not part or not part.has_meta(CLEAR):
        return Vector3.INF
    var size := (part.shape as BoxShape3D).size
    var start := part.to_local(hit.position)
    var ray := part.to_local(target) - start
    if absf(ray.z) < 0.001:
        return Vector3.INF
    var t := (signf(ray.z) * size.z * 0.5 - start.z) / ray.z
    if t <= 0.0 or t >= 1.0:
        return Vector3.INF
    var end := start + ray * t
    var rim := Casement.rim_width(size.x)
    var rail := size.y * (Casement.CROSSBAR - 0.5)
    if start.x * end.x <= 0.0 or (start.y - rail) * (end.y - rail) <= 0.0:
        return Vector3.INF
    for p: Vector3 in [start,end]:
        if absf(p.x) >= size.x * 0.5 - rim - Casement.BEAD or absf(p.y) >= size.y * 0.5 - rim - Casement.BEAD:
            return Vector3.INF
        if absf(p.x) <= rim * Casement.POST + Casement.BEAD or absf(p.y - rail) <= rim * Casement.RAIL + Casement.BEAD:
            return Vector3.INF
    var cloth := start + ray * ((Casement.LINEN - Casement.FRAME_CENTRE - start.z) / ray.z)
    if Casement.curtain_covers(part.get_meta(CLEAR), size, cloth):
        return Vector3.INF
    return part.to_global(end + ray.normalized() * 0.002)


class Casement:
    # Origin at the centre of the rough sill on the inner wall. Positive
    # depth goes outdoors, to the face of the limewash at 250 mm.
    const FRAME_DEPTH := 0.096
    const FRAME_CENTRE := 0.150
    const BEAD := 0.010
    const CROSSBAR := 0.63
    const POST := 0.58
    const RAIL := 0.45
    const LINEN := 0.044

    static func rim_width(width: float) -> float:
        return 0.050 if width >= 0.9 else 0.038

    static func drape_width(width: float) -> float:
        return minf(width * 0.175, 0.194)

    # Approximate the silhouette at the fabric's centre plane. Folds and
    # stripes are visual detail. The entry has a bare casement.
    static func curtain_covers(zone: String, size: Vector3, at: Vector3) -> bool:
        var y := at.y + size.y * 0.5
        if zone == "kitchen":
            return y > size.y - 0.184
        if zone != "day" and zone != "bed1":
            return false
        var gather := size.y * (0.38 + 0.025 * signf(at.x))
        var width := drape_width(size.x)
        var drop := inverse_lerp(gather, size.y - 0.037, y) if y > gather else inverse_lerp(gather, 0.09, y)
        var covered := lerpf(0.064, width if y > gather else width * 0.81, clampf(drop,0,1))
        return absf(at.x) >= size.x * 0.5 - 0.01 - covered

    var kit: Variant
    var frame: Transform3D
    var turn: Vector3
    var mark: String
    var room: String
    var span: float
    var top: float

    func _init(target, opening: Dictionary) -> void:
        kit = target
        mark = str(opening["id"])
        room = str(opening["zone"])
        span = float(opening["width"]) * 0.01
        top = float(opening["height"]) * 0.01
        var along: float = float(opening["centre"]) * 0.01
        var sill: float = float(opening["sill"]) * 0.01
        var outward := Vector3.ZERO
        var centre := Vector3.ZERO
        match str(opening["side"]):
            "N":
                outward = Vector3.FORWARD
                centre = Vector3(along, sill, 0.0)
            "S":
                outward = Vector3.BACK
                centre = Vector3(along, sill, 8.15)
            "E":
                outward = Vector3.RIGHT
                centre = Vector3(7.0, sill, along)
            "W":
                outward = Vector3.LEFT
                centre = Vector3(0.0, sill, along)
        assert(outward != Vector3.ZERO, "Unknown C07 window side")
        frame = Transform3D(Basis(Vector3.UP.cross(outward), Vector3.UP, outward), centre)
        turn = frame.basis.get_euler()

    func point(u: float, v: float, depth: float) -> Vector3:
        return frame * Vector3(u, v, depth)

    func board(finish: String, u: float, v: float, depth: float, width: float, height: float, thick: float) -> void:
        kit.box(finish, point(u, v, depth), Vector3(width, height, thick), turn)

    func fit() -> void:
        var rim: float = rim_width(span)
        var half_post: float = rim * POST
        var half_rail: float = rim * RAIL
        var half: float = span * 0.5
        var edge: float = half - rim
        # Keep the main crossbar above the standing sightline.
        var transom: float = top * (0.55 if room == "wash" else CROSSBAR)
        var pane_width: float = edge - half_post
        kit.solid("Window" + mark, point(0, top * 0.5, FRAME_CENTRE), Vector3(span, top, FRAME_DEPTH), turn)
        for hand: float in [-1.0, 1.0]:
            var jamb: float = hand * (half - rim * 0.5)
            var light: float = hand * (edge + half_post) * 0.5
            board("blue", jamb, top * 0.5, FRAME_CENTRE, rim, top, FRAME_DEPTH)
            board("blue", light, transom, FRAME_CENTRE, pane_width, half_rail * 2.0, FRAME_DEPTH)
            _pane(light, pane_width, rim, transom - half_rail)
            _pane(light, pane_width, transom + half_rail, top - rim)
            for hinge_y: float in [top * 0.16, transom - top * 0.14]:
                var pin: float = hand * edge
                board("iron", jamb, hinge_y, 0.099, rim * 0.8, 0.04, 0.006)
                kit.rod("iron", point(pin, hinge_y - 0.031, 0.095), point(pin, hinge_y + 0.031, 0.095), 0.008)
        for rail_y: float in [rim * 0.5, top - rim * 0.5]:
            board("blue", 0, rail_y, FRAME_CENTRE, edge * 2.0, rim, FRAME_DEPTH)
        board("blue", 0, top * 0.5, FRAME_CENTRE, half_post * 2.0, top - rim * 2.0, FRAME_DEPTH)
        board("sky", 0, top * 0.5, 0.204, half_post, top - rim * 2.0, 0.012)
        board("blue", 0, transom - 0.006, 0.212, edge * 2.0, 0.015, 0.028)
        _facing()
        _catch(transom * 0.66)
        if room in ["bed1", "day", "kitchen"]:
            _linen()

    func _pane(u: float, width: float, low: float, high: float) -> void:
        # One double-sided glass surface per light. A box would stack alpha.
        var left: float = u - width * 0.5
        var right: float = u + width * 0.5
        var glass: String = "frost" if room == "wash" else "glass"
        kit.quad(glass, point(left, low, 0.154), point(right, low, 0.154),
                point(right, high, 0.154), point(left, high, 0.154), frame.basis.z)
        for side: float in [left + BEAD * 0.5, right - BEAD * 0.5]:
            board("sky", side, (low + high) * 0.5, 0.165, BEAD, high - low, 0.024)
        for level: float in [low + BEAD * 0.5, high - BEAD * 0.5]:
            board("sky", u, level, 0.165, width - BEAD * 2.0, BEAD, 0.024)

    func _facing() -> void:
        # Painted architrave and a stepped rain cap over the vertical boards.
        for hand: float in [-1.0, 1.0]:
            var outer: float = hand * (span * 0.5 + 0.032)
            board("blue", outer, top * 0.5, 0.263, 0.064, top, 0.026)
            board("sky", outer + hand * 0.019, top * 0.5, 0.279, 0.009, top, 0.006)
            if room == "day":
                # Matching lozenges cut from thin painted stock on the street pair.
                var lozenge: Basis = frame.basis * Basis(Vector3.BACK, PI * 0.25)
                kit.box("sky", point(outer, top + 0.030, 0.288), Vector3(0.038, 0.038, 0.008), lozenge.get_euler())
        board("blue", 0, top + 0.030, 0.267, span + 0.156, 0.060, 0.034)
        board("sky", 0, top + 0.069, 0.280, span + 0.184, 0.018, 0.060)
        board("blue", 0, -0.026, 0.280, span + 0.158, 0.052, 0.060)
        board("tin", 0, -0.008, 0.318, span + 0.162, 0.016, 0.016)
        # A sloping metal sill outside, a painted board inside the recess.
        board("blue", 0, 0.004, 0.238, span - 0.004, 0.008, 0.080)
        var slope: Basis = frame.basis * Basis(Vector3.RIGHT, 0.105)
        kit.box("tin", point(0, 0.011, 0.262), Vector3(span - 0.004, 0.009, 0.129), slope.get_euler())
        board("cream", 0, 0.014, 0.052, span - 0.002, 0.028, 0.100)

    func _catch(y: float) -> void:
        # Small bent brass turn handle and keeper on the inside meeting rail.
        board("iron", 0, y, 0.097, 0.029, 0.100, 0.010)
        kit.rod("brass", point(0, y, 0.093), point(0, y, 0.064), 0.009)
        kit.rod("brass", point(0, y, 0.064), point(0.074, y + 0.009, 0.064), 0.009)
        kit.ellipsoid("darkwood", point(0.076, y + 0.009, 0.064), Vector3(0.026, 0.014, 0.014), turn, 8)

    func _linen() -> void:
        var rail: float = top - 0.037
        kit.rod("oak", point(-span * 0.5, rail, 0.044), point(span * 0.5, rail, 0.044), 0.011)
        if room == "kitchen":
            # A short, gathered valance leaves the sink and tap uncovered.
            _curtain(0.0, rail, 24, "wine")
        else:
            var stripe: String = "teal" if room == "day" else "navy"
            for hand: float in [-1.0, 1.0]:
                _curtain(hand, rail, 8, stripe)

    func _curtain(hand: float, rail: float, folds: int, stripe: String) -> void:
        var previous := PackedVector3Array()
        for i in range(folds + 1):
            var t: float = float(i) / float(folds)
            var depth: float = LINEN + (0.016 if i % 2 == 0 else -0.016)
            var panel: PackedVector3Array
            var tuck: float = lerpf(LINEN, depth, 0.42)
            if hand == 0.0:
                var u: float = (span - 0.044) * (t - 0.5)
                var hem: float = rail - 0.147 + 0.009 * cos(t * TAU * 6.0)
                panel = PackedVector3Array([point(u, rail, tuck), point(u, hem + 0.032, depth),
                        point(u, hem + 0.020, depth), point(u, hem, depth)])
            else:
                var edge: float = hand * (span * 0.5 - 0.010)
                var width: float = drape_width(span)
                var gather: float = top * (0.38 + 0.025 * hand)
                var bottom: float = 0.080 + 0.018 * t
                panel = PackedVector3Array([point(edge - hand * width * t, rail, tuck),
                        point(edge - hand * 0.064 * t, gather + 0.029, depth),
                        point(edge - hand * 0.064 * t, gather, depth),
                        point(edge - hand * width * 0.81 * t, bottom, depth)])
            if i > 0:
                for row in range(3):
                    var a: Vector3 = previous[row]
                    var b: Vector3 = panel[row]
                    var c: Vector3 = panel[row + 1]
                    var d: Vector3 = previous[row + 1]
                    var normal: Vector3 = (b - a + c - d).cross(d - a + c - b).normalized()
                    var thread: String = stripe if row == 1 else "flax"
                    kit.quad(thread, a, b, c, d, normal)
                    kit.quad(thread, a, d, c, b, -normal)
            previous = panel
