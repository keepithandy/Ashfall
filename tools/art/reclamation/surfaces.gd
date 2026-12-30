extends RefCounted
## Local material instances, never alter the live C07 resources.
const PILOT = preload("res://scripts/levels/c07/palette.gd")
const BARK = preload("res://assets/materials/production/bark_brown_02/albedo.jpg")
const SHALE = preload("res://assets/materials/routes/gravel_ground_01/albedo.jpg")

static func materials(id: String) -> Dictionary:
    var all := PILOT.create()
    for name: String in all:
        var m: StandardMaterial3D = all[name]
        if m.ao_on_uv2:
            m.ao_on_uv2 = false
            m.ao_enabled = false
            m.ao_texture = null
        m.vertex_color_use_as_albedo = true
        m.vertex_color_is_srgb = false
        m.resource_name = "Weathered " + name
    var paint: String = {"S04":"40533b","C05":"526c79","N04":"70786a"}.get(id,"40533b")
    var lighter: String = {"S04":"6d7855","C05":"778b90","N04":"95947b"}.get(id,"6d7855")
    var colors := {"blue":paint,"sky":lighter,"brick":"e6c6ac","lime":"ebdfcc","plaster":"a29678",
            "ceiling":"b8ac92","tile":"aba58a","teal":"58695d","iron":"544538","sand":"9e8766",
            "plank":"8d6d4e","darkwood":"574537","pine":"ad946e","oak":"967554","walnut":"736048",
            "parquet":"ccbfab","enamel":"bab6a0","flax":"b4aa8f","cream":"c2b596","brass":"a4865c",
            "roof":"5f615b","concrete":"8a8171","stone":"a39c87","tin":"8c8476","wine":"743f37"}
    for key: String in colors:
        all[key].albedo_color = Color(colors[key])
    all.parquet.uv1_scale = Vector3.ONE * .5
    all.iron.metallic = .18
    all.roof.metallic = .03
    all.roof.roughness = .95
    var variants := {
        "frame":["blue",paint], "timber":["plank","77604a"], "ash":["stone","807767"],
        "chalk":["lime","efdfbd"], "spall":["stone","ae6c49"], "bone":["lime","c8ab82"],
        "rust":["iron","905736"], "stain":["lime","927e61"], "reed":["plaster","a29560"],
        "mortar":["stone","847762"], "mud":["stone","776348"], "paint":["blue","b7a589"],
        "attic":["blue","a85a45"], "felt":["sand","57503d"], "moss":["stone","535636"],
        "bark":["stone","c8afa2"], "birch":["lime","dedbcc"], "aspen":["lime","b4af93"],
        "soil":["stone","a69a79"], "field":["stone","aeb086"], "grass":["plaster","879159"]
    }
    for key: String in variants:
        var spec: Array = variants[key]
        var m := all[spec[0]].duplicate() as StandardMaterial3D
        m.resource_name = "Reclaimed " + key
        m.albedo_color = Color(spec[1])
        all[key] = m
    all.bark.albedo_texture = BARK
    all.bark.uv1_scale = Vector3(2.0,.65,1.0)
    all.soil.albedo_texture = SHALE
    all.soil.uv1_scale = Vector3.ONE*.7
    all.field.albedo_texture = preload("res://assets/materials/production/leafy_grass/albedo.jpg")
    all.field.normal_texture = preload("res://assets/materials/production/leafy_grass/normal.jpg")
    all.field.uv1_scale = Vector3.ONE*.36
    all.birch.uv1_scale = Vector3(.5,3.2,.5)
    all.aspen.uv1_scale = Vector3(.5,2.6,.5)
    return all
