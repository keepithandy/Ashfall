extends RefCounted
## Blueprint rows are [kind, room, facing, x, z, width, depth, annotation]
## in cm. Fit a shared scene, with the original forward axis pointing +Z.
const Catalog = preload("res://scripts/levels/reclamation/storage_catalog.gd")
const YAW := {"N":PI,"S":0.0,"E":PI*.5,"W":-PI*.5}
const PLAIN := {
    "wc":"toilet","shower":"corner_shower","sink":"kitchen_sink","worktop":"counter",
    "cooker":"stove","cold":"fridge","dining":"dining_table","low":"coffee_table",
    "chair":"dining_chair","desk":"writing_desk","bench":"writing_desk",
    "seat":"split_chair","sofa":"divan","coat":"hall_bench","double":"double_bed",
    "cot":"cot","highchair":"highchair","bookcase":"bookshelf","shelf":"bookshelf",
    "hooks":"coat_rail","bin":"produce_bin"
}
const HEIGHT := {
    "pantry":1.86,"wardrobe":1.98,"night":.62,"chest":.786,"change":.88,
    "dining":.764,"desk":.824,"bench":.86,"sideboard":.83,"boots":.422
}

# Long shelf runs and the two-module W04 pantry use repeated furniture
# instead of a stretched double-width drawer. Preserve the measured ends.
static func modules(row: Array) -> Array:
    var turned: bool = row[2] in ["E","W"]
    var width := 6 if turned else 5
    var origin := 4 if turned else 3
    if row[0] not in ["shelf","bookcase","bin","pantry"] or row[width]<155:
        return [row]
    var first := row.duplicate()
    var second := row.duplicate()
    first[width] = floori(row[width]*.5)
    second[width] -= first[width]
    second[origin] += first[width]
    return [first,second]

static func choose(plot: String,row: Array) -> Dictionary:
    var kind: String = row[0]
    var room: String = row[1]
    var note: String = row[7]
    var role := ""
    var model: String = PLAIN.get(kind,"")
    var h: float = HEIGHT.get(kind,0.)
    var turned: bool = row[2] in ["E","W"]
    var w: float = row[6 if turned else 5]*.01
    var d: float = row[5 if turned else 6]*.01
    var center := Vector3((row[3]+row[5]*.5)*.01,0,(row[4]+row[6]*.5)*.01)
    match kind:
        "single":
            model = "timber_bed" if note=="mother" else "rail_bed"
            if plot=="C05":
                model = "iron_frame"
        "pantry": role = "pantry"
        "wardrobe":
            # These two wrecked panels are hung off their runners.
            if plot=="C05" or (plot=="S04" and room=="bed2"):
                model = "wardrobe"
                h = 1.837
            else:
                role = "wardrobe"
        "night":
            if plot in ["S04","C05","N04"] and room!="bed2":
                model = "chest"
            else:
                role = "bedside"
        "chest","change": role = "linen"
        "basin":
            if room=="wash" and plot!="C07":
                role = "wash"
            else:
                model = "washbasin"
        "boots": role = "bench"
        "coat":
            if plot=="N04":
                role = "bench"
        "sideboard": role = "sideboard"
        "cupboard":
            if room=="entry":
                role = "entry"
                h = .593
            elif room=="work" or "parts" in note:
                role = "work"
                h = 1.29
            elif "shel" in note:
                model = "bookshelf"
                h = .78 if "low" in note else 1.52
            elif room in ["wash","landing"] or "low" in note or "75 cm" in note or "chest" in note:
                role = "linen"
                h = .75 if "75 cm" in note else .786
            else:
                role = "sideboard"
                h = 1.49
        "hooks": center.y = 1.684
        "shelf":
            if "86 cm" in note:
                h = .86
        "seat":
            if w>1.04:
                model = "divan"
    if role!="":
        model = Catalog.ROLES[role].asset
    return {"model":model,"role":role,"width":w,"depth":d,"height":h,
        "pose":Transform3D(Basis(Vector3.UP,YAW[row[2]]),center),
        "coat_rail":kind=="coat" and role=="bench"}

# Use the same module boundaries, identity and floor offset when stamping
# geometry into a house as when making an editable furniture set.
static func sequence(plot: String,layers: Array) -> Array[Dictionary]:
    var uses: Array[Dictionary] = []
    var seen := {}
    for layer: Dictionary in layers:
        for run: Array in layer.fixtures:
            for row: Array in modules(run):
                var entry := choose(plot,row)
                entry.tag = "%s_%s_%d_%d"%[layer.id,row[1],row[3],row[4]]
                entry.kind = row[0]
                entry.room = row[1]
                entry.instance_id = str(entry.tag).to_snake_case() if seen.has(entry.role) else ""
                if not entry.role.is_empty():
                    seen[entry.role] = true
                var pose: Transform3D = entry.pose
                pose.origin.y += layer.floor_cm*.01
                entry.pose = pose
                uses.append(entry)
    return uses
