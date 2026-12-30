extends RefCounted
## AF05.1 openings and site survey, paired by level with the reusable
## household schedules. Only the finished scenes ship in the playtest.
const Survey = preload("res://scripts/terrain/verbove_plan.gd")
const SITES := "res://tools/art/reclamation/village/sites.json"
const LAYOUTS := "res://tools/art/household/blueprints.json"
const TRIM := {"Slate blue":"526c79","Blue timber":"476477","Green timber":"52654a",
    "Deep green":"344e45","Bottle green":"375a49","Grey green":"607466"}
const WALL := {"Whitewash":"fff6e4","Limewash":"eee6cf","Cream render":"ebd6ad",
    "Buff brick":"f8db9e","Two-tone brick":"ecbaa4","Red brick":"e1a189"}
const PAINT := [["ede3c5","9aa293"],["eee6cc","b4b193"],["f0e4d4","a5b8b1"],
    ["e5e9de","9da6aa"],["ffe9d3","bdaa91"],["f1e3ce","aab59a"]]

static func _point(p: Array) -> Vector2:
    return Vector2(p[0],p[1])

static func _points(list: Array) -> PackedVector2Array:
    var result := PackedVector2Array()
    for pt in list:
        result.append(_point(pt))
    return result

static func _vec(p: Array) -> Vector3:
    return Vector3(p[0],p[1],p[2])

static func load_sites(verbove:=false) -> Dictionary:
    var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITES))
    var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUTS))
    # Reuse measured floor plans, with independent finishes, garden layouts,
    # damage and per-drawer identities. Never rebadge a player's existing door.
    var variants := {}
    for id: String in (Survey.PARCELS if verbove else {}):
        var row: Dictionary = Survey.PARCELS[id]
        var variant: Dictionary = plans[row.source].duplicate(true)
        variant.blueprint = row.source
        variant.id = id
        variant.title = row.title
        variant.origin = [row.origin.x,row.origin.y,row.origin.z]
        variant.yaw = row.yaw
        var colors := WALL.keys()
        var trims := TRIM.keys()
        var serial := absi(id.hash())
        variant.material[0] = colors[(serial+3)%colors.size()]
        variant.material[1] = trims[(serial/3+2)%trims.size()]
        variants[id] = variant
        layouts[id] = layouts[row.source].duplicate(true)
    if verbove:
        plans = variants
    for id: String in plans:
        var p: Dictionary = plans[id]
        var schedule: Dictionary = layouts[id]
        p.rank = int(p.rank)
        p.yard = schedule.yard
        p.origin = _vec(p.origin)
        p.size = _point(schedule.floors[0].size_cm)*.01
        p.damage_y = 2.8 if p.layers.size()>1 else 0.
        p.rendered = not p.material[0].ends_with("brick")
        p.window = _point(p.window)
        p.story = _point(p.story)
        p.root = _point(p.root)
        p.path = Array(_points(p.path))
        p.drain = _points(p.drain)
        p.exposure = _points(p.exposure) if p.rank>1 else PackedVector2Array()
        for key in ["growth","rubble","room_trees"]:
            for i in p[key].size():
                p[key][i] = _vec(p[key][i])
        for i in p.fence.size():
            p.fence[i] = _points(p.fence[i])
        for a: Array in p.paving:
            var r: Array = a[1]
            a[1] = Rect2(r[0],r[1],r[2],r[3])
            if a.size()>3:
                a[3] = int(a[3])
                a[4] = _point(a[4])
                a[5] = _point(a[5])
        for i in p.layers.size():
            var floor_plan: Dictionary = p.layers[i]
            var furniture: Dictionary = schedule.floors[i]
            assert(furniture.id==floor_plan.id)
            floor_plan.merge(furniture)
            floor_plan.y = furniture.floor_cm*.01
            floor_plan.windows_all = floor_plan.windows.duplicate()
            floor_plan.outer = Rect2(Vector2.ZERO,p.size)
            if floor_plan.id=="W04B":
                floor_plan.outer = Rect2(.84,0,6.96,4.65)
        p.merge(p.layers[0])
        var paint: Array = PAINT[absi(id.hash())%PAINT.size()]
        p.grade = [paint[0],paint[1],.18+.105*p.rank,1.04+(id.hash()%7-3)*.046]
        p.wear = .48+.15*p.rank
        var x: float = p.window.x
        var w: float = p.size.x
        var z: float = p.size.y
        var side := 0.0 if x<w*.5 else w
        var rain: Vector2 = p.window if p.exposure.is_empty() else p.exposure[1]
        p.failures = [Vector4(x,1.48,z,.91),Vector4(side,.23,z-.73,1.12),
            Vector4(rain.x,2.61+p.damage_y,rain.y,1.24),Vector4(w-side,.19,z*.43,1.14),
            Vector4(x,2.49+p.damage_y,z,.97)]
    return plans

static func finish_palette(k) -> void:
    var scheme: Array = k.plan.material
    var trim := Color(TRIM[scheme[1]])
    for key in ["blue","frame"]:
        k.mat(key).albedo_color = trim
    k.mat("sky").albedo_color = trim.lightened(.22)
    k.mat("lime" if k.plan.rendered else "brick").albedo_color = Color(WALL[scheme[0]])
    k.mat("roof").albedo_color = Color(["62645a","60594f","616967","64584e"][k.plot.hash()%4])
    if k.plan.has("blueprint"):
        var serial := absi(str(k.plan.id).hash())
        k.mat("roof").albedo_color = Color(["60514b","78594b","655f55","68695f","566063","735448","676257"][serial%7])
    k.mat("attic").albedo_color = Color("994f38") if k.plot=="E02" else trim
    k.mat("teal").albedo_color = Color(k.plan.grade[1]).darkened(.41)
