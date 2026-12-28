@tool
extends RefCounted
## The dawn kitchen. Only the texture resources are shared with other houses.
## The mesh supplies metric UVs and tangents, including on moving door leaves.

const SKIM: StandardMaterial3D = preload("res://assets/materials/architecture/skim_plaster.tres")
const GRAIN: StandardMaterial3D = preload("res://assets/materials/architecture/timber.tres")
const PAINT: StandardMaterial3D = preload("res://assets/materials/shared/wood.tres")
const MASONRY: StandardMaterial3D = preload("res://assets/materials/public/brick.tres")
const GRIT: StandardMaterial3D = preload("res://assets/materials/crossroads/grey_plaster.tres")
const CAST: StandardMaterial3D = preload("res://assets/materials/shared/concrete.tres")
const CLOTH: StandardMaterial3D = preload("res://assets/materials/safehouse/washed_linen.tres")
const GLAZE: StandardMaterial3D = preload("res://assets/materials/safehouse/worn_ceramic.tres")


static func _finish(pigment: Color, span_m: float, rough: float, specular: float) -> StandardMaterial3D:
    var surface := StandardMaterial3D.new()
    surface.albedo_color = pigment
    surface.uv1_scale = Vector3.ONE / span_m
    surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    surface.roughness = rough
    surface.metallic_specular = specular
    return surface


static func _coating(source: StandardMaterial3D, pigment: Color, span_m: float, depth: float, rough: float, specular: float = 0.16) -> StandardMaterial3D:
    var surface := _finish(pigment, span_m, rough, specular)
    # Use the scan's neutral recess pattern under pigment. This preserves small
    # chips without baking the original paint colour or double-counting AO.
    surface.albedo_texture = source.ao_texture
    surface.normal_enabled = true
    surface.normal_texture = source.normal_texture
    surface.normal_scale = depth
    return surface


static func _masonry(source: StandardMaterial3D, pigment: Color, span_m: float, depth: float) -> StandardMaterial3D:
    var surface := _coating(source, pigment, span_m, depth, 1.0, 0.12)
    surface.albedo_texture = source.albedo_texture
    surface.roughness_texture = source.roughness_texture
    surface.ao_enabled = true
    surface.ao_texture = source.ao_texture
    surface.ao_light_affect = 0.08
    return surface


static func _timber(pigment: Color, rough: float) -> StandardMaterial3D:
    # Continuous grain follows V. The floorboards and cabinet joints have
    # geometric seams. A roughness mask varies the strength of the original
    # dark varnish without obscuring the lighter grain on worn faces.
    var surface := _coating(GRAIN, pigment, 1.5, 0.58, rough, 0.22)
    surface.detail_enabled = true
    surface.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
    surface.detail_albedo = GRAIN.albedo_texture
    surface.detail_normal = GRAIN.normal_texture
    surface.detail_mask = GRAIN.roughness_texture
    return surface


static func _boards() -> StandardMaterial3D:
    var surface := _finish(Color("ecf6fb"), 2.0, 0.80, 0.18)
    surface.albedo_texture = preload("res://assets/materials/production/wood_floor_worn/albedo.jpg")
    surface.normal_enabled = true
    surface.normal_texture = preload("res://assets/materials/production/wood_floor_worn/normal.jpg")
    surface.normal_scale = 0.34
    surface.ao_enabled = true
    surface.ao_texture = preload("res://assets/materials/production/wood_floor_worn/ao.jpg")
    surface.ao_light_affect = 0.08
    return surface


static func _metal(pigment: Color, metallic: float, rough: float) -> StandardMaterial3D:
    # The roof already has corrugations down four slopes. Isotropic pitting
    # keeps a second set of photographed ribs from crossing the ridges.
    var surface := _coating(CAST, pigment, 1.48, 0.29, rough, 0.34)
    surface.metallic = metallic
    return surface


static func _pane(frosted: bool) -> StandardMaterial3D:
    var surface := _finish(Color(0.64, 0.78, 0.79, 0.155), 0.5, 0.21, 0.29)
    surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    surface.cull_mode = BaseMaterial3D.CULL_DISABLED
    if frosted:
        surface.albedo_color = Color(0.76, 0.84, 0.80, 0.64)
        surface.normal_enabled = true
        surface.normal_texture = GLAZE.normal_texture
        surface.normal_scale = 0.16
        surface.roughness = 0.69
    return surface


static func create() -> Dictionary:
    var palette := {
        "lime": _coating(SKIM, Color("fffdf3"), 2.0, 0.46, 0.98, 0.10),
        "plaster": _coating(SKIM, Color("d4c7ac"), 2.0, 0.22, 0.93, 0.11),
        "ceiling": _coating(SKIM, Color("e5dbbf"), 2.0, 0.12, 0.97, 0.09),
        "ochre": _coating(SKIM, Color("cc9d62"), 2.0, 0.24, 0.90),
        "blue": _coating(PAINT, Color("365c70"), 0.762, 0.37, 0.74, 0.22),
        "sky": _coating(PAINT, Color("78989a"), 0.762, 0.27, 0.69, 0.21),
        "pine": _timber(Color("e0bb85"), 0.74),
        "oak": _timber(Color("bd8958"), 0.66),
        "walnut": _timber(Color("916145"), 0.53),
        "darkwood": _timber(Color("553d31"), 0.70),
        "plank": _timber(Color("ad805b"), 0.79),
        "parquet": _boards(),
        "brick": _masonry(MASONRY, Color("f6c5b1"), 2.01, 0.30),
        "concrete": _coating(CAST, Color("a2a097"), 3.0, 0.58, 0.91, 0.13),
        "stone": _masonry(GRIT, Color("c1c9d7"), 1.0, 0.33),
        "roof": _metal(Color("697679"), 0.15, 0.78),
        "iron": _metal(Color("515552"), 0.52, 0.66),
        "tin": _metal(Color("b8bfbc"), 0.48, 0.46),
        "brass": _metal(Color("d7a45e"), 0.63, 0.42),
        "porcelain": _coating(GLAZE, Color("eeeade"), 0.30, 0.045, 0.28, 0.41),
        "enamel": _coating(GLAZE, Color("d6e0d5"), 0.26, 0.064, 0.34, 0.36),
        "tile": _coating(GLAZE, Color("dad2bb"), 0.38, 0.105, 0.53, 0.27),
        "glass": _pane(false),
        "frost": _pane(true),
        "shadow": _finish(Color("201f1b"), 1.0, 1.0, 0.0),
        "cream": _coating(SKIM, Color("eeddb6"), 1.0, 0.13, 0.78),
        "sand": _coating(CLOTH, Color("c2a484"), 0.26, 0.23, 0.96),
        "flax": _coating(CLOTH, Color("dfd3b6"), 0.23, 0.25, 0.96),
        "teal": _coating(CLOTH, Color("528480"), 0.24, 0.19, 0.92),
        "navy": _coating(CLOTH, Color("354d60"), 0.22, 0.22, 0.94),
        "wine": _coating(CLOTH, Color("923e3d"), 0.24, 0.24, 0.91),
        "leather": _coating(CAST, Color("724937"), 0.49, 0.36, 0.59, 0.27),
        "paper": _coating(SKIM, Color("f5edd3"), 0.43, 0.075, 0.96, 0.09),
        "black": _coating(CAST, Color("2d2d29"), 0.52, 0.12, 0.70),
    }
    # Use the measured plaster albedo in direct sunlight. Windows, plaster
    # and the floor still use their original metric UV1 and normal maps.
    palette["lime"].albedo_texture = SKIM.albedo_texture
    var contact := preload("res://assets/materials/architecture/c07_contact.png")
    for key in ["lime","plaster","ceiling","plank","oak","pine","walnut","darkwood",
            "concrete","tile","flax","sand","wine","teal","navy","tin"]:
        var receiver: StandardMaterial3D = palette[key]
        receiver.ao_enabled = true
        receiver.ao_texture = contact
        receiver.ao_on_uv2 = true
        receiver.ao_light_affect = 0.34
    for key: String in palette:
        var material: StandardMaterial3D = palette[key]
        material.resource_name = "C07 " + key
    return palette
