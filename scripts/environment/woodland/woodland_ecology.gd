extends RefCounted
## Ohio-inspired habitat selection. Artistic scale, not botanical census.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SPECIES := ["white_oak","sugar_maple","river_birch","white_pine"]
static var land = PROFILE.new()

static func species_for(kind: String,at: Vector2,identity: int) -> String:
    if kind=="pine":
        return "white_pine"
    if kind!="broadleaf":
        return ""
    var roll := posmod(floori(at.x*13.0)*31+floori(at.y*13.0)*17+identity*43,100)
    var damp := absf(at.y)<PROFILE.CREEK_REACH_END and absf(at.x-land.creek_x(at.y))<42.0
    if damp and roll<48:
        return "river_birch"
    var sheltered := sin(at.x*0.041+sin(at.y*0.027))*cos(at.y*0.035)
    return "sugar_maple" if roll<(66 if sheltered>0.0 else 34) else "white_oak"

static func reach(species: String,t: float) -> float:
    match species:
        "white_oak": return lerpf(1.20,0.95,t)
        "sugar_maple": return 0.84+0.23*sin(t*PI)
        "river_birch": return lerpf(0.74,0.93,t)
        "white_pine": return 0.91+0.15*sin(t*PI)
        _: return 1.0

static func tint(species: String) -> Color:
    match species:
        "white_oak": return Color(0.93,0.95,0.78)
        "sugar_maple": return Color(0.91,1.0,0.91)
        "river_birch": return Color(0.99,0.98,0.85)
        _: return Color.WHITE

# Actual leaf outlines used by the near crown generator; distant leaves
# retain the existing cheaper silhouette.
static func leaf_outline(species: String,base: Array[Vector2]) -> Array[Vector2]:
    match species:
        "white_oak":
            return [Vector2(0.5,0),Vector2(0.24,0.18),Vector2(0.08,0.30),Vector2(0.26,0.40),Vector2(0.0,0.54),Vector2(0.22,0.65),Vector2(0.09,0.78),Vector2(0.34,0.82),Vector2(0.5,1),Vector2(0.66,0.82),Vector2(0.91,0.78),Vector2(0.78,0.65),Vector2(1,0.54),Vector2(0.74,0.40),Vector2(0.92,0.30),Vector2(0.76,0.18)]
        "sugar_maple":
            return [Vector2(0.5,0),Vector2(0.13,0.18),Vector2(0.0,0.55),Vector2(0.30,0.48),Vector2(0.15,0.83),Vector2(0.39,0.73),Vector2(0.5,1),Vector2(0.61,0.73),Vector2(0.85,0.83),Vector2(0.70,0.48),Vector2(1,0.55),Vector2(0.87,0.18)]
        "river_birch":
            return [Vector2(0.5,0),Vector2(0.16,0.25),Vector2(0.23,0.32),Vector2(0.0,0.43),Vector2(0.16,0.52),Vector2(0.12,0.67),Vector2(0.5,1),Vector2(0.88,0.67),Vector2(0.84,0.52),Vector2(1,0.43),Vector2(0.77,0.32),Vector2(0.84,0.25)]
        _: return base
