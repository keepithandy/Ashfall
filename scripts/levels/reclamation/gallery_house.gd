extends "res://scripts/levels/reclamation/house.gd"
## The projecting timber floor shelters the flags below. Keep the open
## gallery out of the interior bounds used by the rest of the house.
@export_storage var gallery: Rect2

func surface_at(at: Vector3) -> String:
    if at.y>2.62 and at.y<5.48 and gallery.has_point(Vector2(at.x,at.z)):
        return "wood"
    return super.surface_at(at)

func has_roof(at: Vector3) -> bool:
    if at.y>-.18 and at.y<2.62 and gallery.has_point(Vector2(at.x,at.z)):
        return true
    return super.has_roof(at)
