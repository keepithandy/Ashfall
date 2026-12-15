@tool
extends RefCounted
## Common dry route material, sampled in metres across all generated strips.
enum Surface { FARM_TRACK = 1, YARD_WALK, SHOULDER, SERVICE_APRON }
const GRAVEL_SHADER = preload("res://assets/shaders/crossroads_gravel.gdshader")
const PACKED = {
    "gravel_albedo": preload("res://assets/materials/routes/gravel_ground_01/albedo.jpg"),
    "gravel_normal": preload("res://assets/materials/routes/gravel_ground_01/normal.jpg"),
    "gravel_roughness": preload("res://assets/materials/routes/gravel_ground_01/roughness.jpg"),
    "gravel_ao": preload("res://assets/materials/routes/gravel_ground_01/ao.jpg"),
}
const COARSE = {
    "gravel_albedo": preload("res://assets/materials/routes/gravel_floor_02/albedo.jpg"),
    "gravel_normal": preload("res://assets/materials/routes/gravel_floor_02/normal.jpg"),
    "gravel_roughness": preload("res://assets/materials/routes/gravel_floor_02/roughness.jpg"),
    "gravel_ao": preload("res://assets/materials/routes/gravel_floor_02/ao.jpg"),
}

static func material_for(kind: Surface,inward: float=0.0) -> ShaderMaterial:
    var finish := ShaderMaterial.new()
    finish.shader = GRAVEL_SHADER
    var coarse := kind==Surface.SERVICE_APRON
    var maps: Dictionary = COARSE if coarse else PACKED
    for name in maps:
        finish.set_shader_parameter(name,maps[name])
    finish.set_shader_parameter("route_mode",kind)
    finish.set_shader_parameter("tile_metres",2.0 if coarse else 3.0)
    finish.set_shader_parameter("inward",inward)
    return finish
