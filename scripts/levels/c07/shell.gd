@tool
extends RefCounted
## C07, The dawn kitchen. Origin is the rear left corner of the finished floor.
## +X runs right, +Z towards the street. Wall faces and all cuts are finished sizes.

const UNDERLAY: float = -0.012
const SLAB_BOTTOM: float = -0.12
const WALL_HEIGHT: float = 2.60
const CEILING_TOP: float = 2.72

# Along-wall start, end, sill and head, in centimetres. The clear aperture is
# measured between the wood linings. Door leaves take up their own thickness.
const DOOR_CUTS_CM: Dictionary = {
    "D01": Vector4(503, 679, 0, 210),
    "D02": Vector4(428, 604, 0, 210),
    "D03": Vector4(414, 535, 0, 210),
    "D04": Vector4(579, 669, 0, 210),
    "D05": Vector4(287, 383, 0, 210),
    "D06": Vector4(343, 465, 0, 210),
}


static func build(kit) -> void:
    var cuts: Dictionary = DOOR_CUTS_CM.duplicate()
    for spec: Dictionary in kit.windows:
        var mid: float = float(spec["centre"])
        var radius: float = float(spec["width"]) * 0.5
        var sill: float = float(spec["sill"])
        cuts[spec["id"]] = Vector4(mid - radius, mid + radius, sill, sill + float(spec["height"]))
    assert(cuts.size() == 12)
    _decks(kit)

    # Each span is (start, end, near face, far face) in centimetres.
    # Street and yard walls own the corners. Side walls butt into them.
    _wall(kit, cuts, "Yard", Vector3.RIGHT, Vector4(-25, 725, -25, 0), ["W01", "D02"], -1)
    _wall(kit, cuts, "Street", Vector3.RIGHT, Vector4(-25, 725, 815, 840), ["W02", "W03", "D01"], 1)
    _wall(kit, cuts, "West", Vector3.BACK, Vector4(0, 815, -25, 0), [], -1)
    _wall(kit, cuts, "East", Vector3.BACK, Vector4(0, 815, 700, 725), ["W05", "W04", "W06"], 1)

    _wall(kit, cuts, "Spine", Vector3.BACK, Vector4(0, 815, 400, 412), ["D06"])
    _wall(kit, cuts, "TwinRoom", Vector3.RIGHT, Vector4(0, 400, 320, 332), ["D05"])
    _wall(kit, cuts, "Kitchen", Vector3.RIGHT, Vector4(412, 700, 301, 313), ["D03"])
    _wall(kit, cuts, "WashSide", Vector3.BACK, Vector4(313, 578, 537, 549), [])
    _wall(kit, cuts, "WashEntry", Vector3.RIGHT, Vector4(537, 700, 578, 590), ["D04"])
    # The passage is open to the entry. Only this 12 cm end face is exposed.
    _face(kit, "plaster", Vector3(5.37, UNDERLAY, 5.78), Vector3.BACK * 0.12,
            Vector3.UP * (WALL_HEIGHT - UNDERLAY), Vector3.LEFT)


static func _face(kit, material: String, start: Vector3, u: Vector3, v: Vector3, normal: Vector3) -> void:
    kit.quad(material, start, start + u, start + u + v, start + v, normal)


static func _decks(kit) -> void:
    # Flooring and the two thresholds finish the upper 12 mm. One flush
    # collision surface extends through every doorway to the two landings.
    var centre: Vector3 = Vector3(3.50, 0.0, 4.075)
    kit.box("concrete", centre + Vector3.UP * ((SLAB_BOTTOM + UNDERLAY) * 0.5),
            Vector3(7.50, UNDERLAY - SLAB_BOTTOM, 8.65))
    kit.solid("C07Floor", centre + Vector3.UP * (SLAB_BOTTOM * 0.5),
            Vector3(7.50, -SLAB_BOTTOM, 8.65))
    kit.solid("C07Ceiling", centre + Vector3.UP * ((WALL_HEIGHT + CEILING_TOP) * 0.5),
            Vector3(7.50, CEILING_TOP - WALL_HEIGHT, 8.65))

    var origin: Vector3 = Vector3(-0.25, WALL_HEIGHT, -0.25)
    var width: Vector3 = Vector3.RIGHT * 7.50
    var depth: Vector3 = Vector3.BACK * 8.65
    var rise: Vector3 = Vector3.UP * (CEILING_TOP - WALL_HEIGHT)
    _face(kit, "ceiling", origin, width, depth, Vector3.DOWN)
    _face(kit, "concrete", origin + rise, width, depth, Vector3.UP)
    _face(kit, "lime", origin, width, rise, Vector3.FORWARD)
    _face(kit, "lime", origin + depth, width, rise, Vector3.BACK)
    _face(kit, "lime", origin, depth, rise, Vector3.LEFT)
    _face(kit, "lime", origin + width, depth, rise, Vector3.RIGHT)


static func _wall(kit, cuts: Dictionary, wall_id: String, axis: Vector3, span_cm: Vector4,
        openings: Array, outside: int = 0) -> void:
    var span: Vector4 = span_cm * 0.01
    var depth: Vector3 = Vector3.BACK if axis == Vector3.RIGHT else Vector3.RIGHT
    var faces: Vector2 = Vector2(span.z, span.w)
    var cursor: float = span.x
    var pier: int = 1
    for code: String in openings:
        var cut_cm: Vector4 = cuts[code]
        var cut: Vector4 = cut_cm * 0.01
        assert(cursor < cut.x and cut.x < cut.y and cut.y < span.y)
        _piece(kit, wall_id + "Pier" + str(pier), axis, depth, faces, outside,
                Vector4(cursor, cut.x, 0, WALL_HEIGHT))
        if cut.z > 0.0:
            _piece(kit, code + "Sill", axis, depth, faces, outside, Vector4(cut.x, cut.y, 0, cut.z))
        _piece(kit, code + "Head", axis, depth, faces, outside, Vector4(cut.x, cut.y, cut.w, WALL_HEIGHT))
        _reveal(kit, code, axis, depth, faces, cut, outside)
        cursor = cut.y
        pier += 1
    _piece(kit, wall_id + "Pier" + str(pier), axis, depth, faces, outside,
            Vector4(cursor, span.y, 0, WALL_HEIGHT))

    if outside != 0 and axis == Vector3.RIGHT:
        var across: Vector3 = depth * (span.w - span.z)
        var up: Vector3 = Vector3.UP * (WALL_HEIGHT - UNDERLAY)
        var base: Vector3 = depth * span.z + Vector3.UP * UNDERLAY
        _face(kit, "lime", base + axis * span.x, across, up, -axis)
        _face(kit, "lime", base + axis * span.y, across, up, axis)


static func _piece(kit, piece_id: String, axis: Vector3, depth: Vector3, faces: Vector2,
        outside: int, bounds: Vector4) -> void:
    var width: Vector3 = axis * (bounds.y - bounds.x)
    var thickness: Vector3 = depth * (faces.y - faces.x)
    var height: Vector3 = Vector3.UP * (bounds.w - bounds.z)
    var size: Vector3 = width + thickness + height
    var start: Vector3 = axis * bounds.x + depth * faces.x + Vector3.UP * bounds.z
    kit.solid("C07" + piece_id, start + size * 0.5, size)

    # Separate inside/outside planes share the actual collision boundary.
    # No coplanar plaster skin over the limewash, even at narrow jambs.
    if bounds.z == 0.0:
        start += Vector3.UP * UNDERLAY
        height -= Vector3.UP * UNDERLAY
    _face(kit, "lime" if outside < 0 else "plaster", start, width, height, -depth)
    _face(kit, "lime" if outside > 0 else "plaster", start + thickness, width, height, depth)


static func _reveal(kit, code: String, axis: Vector3, depth: Vector3, faces: Vector2,
        cut: Vector4, outside: int) -> void:
    var finish: String = "plaster"
    if cut.z == 0.0:
        finish = "blue" if outside != 0 else ("cream" if code == "D04" else "oak")
    var start: Vector3 = axis * cut.x + depth * faces.x + Vector3.UP * cut.z
    var across: Vector3 = depth * (faces.y - faces.x)
    var width: Vector3 = axis * (cut.y - cut.x)
    var rise: Vector3 = Vector3.UP * (cut.w - cut.z)
    _face(kit, finish, start, across, rise, axis)
    _face(kit, finish, start + width, across, rise, -axis)
    _face(kit, finish, start + rise, across, width, Vector3.DOWN)
    if cut.z > 0.0:
        _face(kit, finish, start, across, width, Vector3.UP)
        return
    # The linings are cut flush at both pivots. No additional collision or
    # stop strip intrudes on either leaf, including the outward yard pair.
    _casing(kit, code, axis, -depth, depth * faces.x, cut, outside < 0)
    _casing(kit, code, axis, depth, depth * faces.y, cut, outside > 0)


# Place a moulding in the plane of the wall. Projection is always away from
# that plane, so the two facings share one profile on either side of a door.
static func _trim(kit, finish: String, axis: Vector3, out: Vector3, base: Vector3,
        mid: float, bottom: float, width: float, height: float, projection: float,
        offset: float = 0.0) -> void:
    var centre: Vector3 = base + axis * mid + Vector3.UP * (bottom + height * 0.5)
    centre += out * (offset + projection * 0.5)
    var size: Vector3 = axis * width + Vector3.UP * height + out.abs() * projection
    kit.box(finish, centre, size)


static func _casing(kit, code: String, axis: Vector3, out: Vector3, base: Vector3,
        cut: Vector4, exterior: bool) -> void:
    # The kitchen opening has just 20 mm of wall at each end. Use the
    # slimmer planted strips there, instead of clipping either partition.
    var slim: bool = code == "D03"
    var board: float = 0.017 if slim else 0.068
    var head: float = 0.042 if slim else 0.068
    var projection: float = 0.012 if slim else 0.016
    var centre: float = (cut.x + cut.y) * 0.5
    var length: float = cut.y - cut.x + 2.0 * board
    var frame: String = "oak"
    var bead: String = "pine"
    if code == "D01" or code == "D02":
        frame = "blue"
        bead = "sky"
    elif code == "D04":
        frame = "cream"
        bead = "porcelain"
    elif code == "D06":
        frame = "pine"
        bead = "oak"

    for direction: float in [-1.0, 1.0]:
        var edge: float = cut.x if direction < 0.0 else cut.y
        _trim(kit, frame, axis, out, base, edge + direction * board * 0.5, 0.0,
                board, cut.w, projection)
        if not slim:
            # A stepped bead follows the inner edge. Leave a flat margin
            # for the timber joint and the hinge knuckle at the reveal.
            _trim(kit, bead, axis, out, base, edge + direction * 0.017, 0.0,
                    0.011, cut.w, 0.004, projection)
            _trim(kit, frame, axis, out, base, edge + direction * 0.057, 0.0,
                    0.015, cut.w, 0.006, projection)
    _trim(kit, frame, axis, out, base, centre, cut.w, length, head, projection)
    var line_width: float = cut.y - cut.x + (0.022 if slim else 0.045)
    _trim(kit, bead, axis, out, base, centre, cut.w + 0.012,
            line_width, 0.011, 0.004, projection)

    if exterior:
        # A stepped drip cap sheds water past the blue casing. The street
        # pair has a wider crown than the plain service door under the eave.
        var street: bool = code == "D01"
        var extra: float = 0.060 if street else 0.036
        _trim(kit, "blue", axis, out, base, centre, cut.w + head,
                length + 0.012, 0.018, 0.028)
        _trim(kit, "sky" if street else "blue", axis, out, base, centre, cut.w + head + 0.018,
                length + extra, 0.016, 0.043)
        if street:
            # Match the two small lozenges on the front casement heads.
            for hand: float in [-1.0, 1.0]:
                var position: Vector3 = base + axis * (centre + hand * (length - board) * 0.5)
                position += Vector3.UP * (cut.w + 0.044) + out * (projection + 0.004)
                kit.box("sky", position, Vector3(0.026, 0.026, 0.008), Vector3(0.0, 0.0, PI * 0.25))
