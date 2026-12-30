extends RefCounted
## Keep the public buildings and the domestic ruins in the same material family.
## Share the AF06 shaders, surface scans and wear modes with the two-storey homes.
const Surface=preload("res://scripts/levels/c07/palette.gd")
const Wall=preload("res://assets/shaders/reclaimed_plaster.gdshader")
const Finish=preload("res://assets/shaders/reclaimed_surface.gdshader")
const Timber=preload("res://assets/materials/production/wood_floor_worn/albedo.jpg")
const MODES={
    "roof":3,"zinc":3,"washed":4,"teal":4,"board":4,"weather":4,"blue":4,"trim":4,"crimson":4,
    "walnut":6,"oak":6,"wood":6,"grit":5,"ash":5,"facing":5,"block":5,"tar":5,
    "copper":11,"oil":11,"steel":11,"rust":8,"brass":11,"enamel":10,
    "tile":10,"jade":10,"ochre":10,"red":10,"ink":10,"lime":1,"brick":0,"coat":2,"ceiling":9}
var cache:={}

func apply(mesh: ArrayMesh,building: Node3D) -> void:
    for i in mesh.get_surface_count():
        var key:=mesh.surface_get_name(i)
        if not MODES.has(key): continue
        var old:=mesh.surface_get_material(i) as StandardMaterial3D
        if not old: continue
        var cache_id:=str(building.name)+key if MODES[key]<3 or key=="ceiling" else key
        if not cache.has(cache_id): cache[cache_id]=_age(old,key,building)
        mesh.surface_set_material(i,cache[cache_id])

func _age(old: StandardMaterial3D,key: String,building: Node3D) -> ShaderMaterial:
    var m:=ShaderMaterial.new()
    var mode: int=MODES[key]
    var source:=old.albedo_color
    # Carbonate bloom on painted boards, cold salt stains on concrete.
    var tint:=source.lerp(Color("8b8974"),.112 if key!="oil" else .048)
    if key in ["enamel","lime","tile","jade","washed","ochre","trim"]: tint=tint.darkened(.073)
    m.resource_name=str(building.name)+" / "+key
    if mode>=3 and key!="ceiling":
        m.shader=Finish
        m.set_shader_parameter("finish",mode)
        m.set_shader_parameter("tint",tint)
        m.set_shader_parameter("rough",maxf(.725,old.roughness))
        m.set_shader_parameter("metal",minf(.29,old.metallic))
        if old.albedo_texture: m.set_shader_parameter("paint",old.albedo_texture)
        if old.normal_texture: m.set_shader_parameter("bump",old.normal_texture)
        m.set_shader_parameter("grit",Surface.GRIT.albedo_texture)
        m.set_shader_parameter("backing",Timber if mode==4 else Surface.MASONRY.albedo_texture)
        m.set_shader_parameter("relief",minf(.698,old.normal_scale) if old.normal_texture else 0.)
        m.set_shader_parameter("repeat",Vector2(old.uv1_scale.x,old.uv1_scale.y))
        m.set_shader_parameter("exposure",1.06 if key!="ink" else .761)
        return m
    m.shader=Wall
    m.set_shader_parameter("finish",mode)
    m.set_shader_parameter("colour",Vector3(tint.r,tint.g,tint.b))
    m.set_shader_parameter("lower_paint",Vector3(.237,.337,.322) if key=="coat" else Vector3(.449,.485,.395))
    m.set_shader_parameter("rail_height",1.357 if key=="coat" else .847)
    m.set_shader_parameter("tide",.741 if key=="coat" else .541)
    for binding in [["limewash",Surface.SKIM.albedo_texture],["coat_normal",Surface.SKIM.normal_texture],
            ["recess",Surface.SKIM.ao_texture],["roughness_map",Surface.GRIT.roughness_texture],
            ["plaster",Surface.GRIT.albedo_texture],["base_normal",Surface.GRIT.normal_texture],
            ["masonry",Surface.MASONRY.albedo_texture],["brick_normal",Surface.MASONRY.normal_texture]]:
        m.set_shader_parameter(binding[0],binding[1])
    var e: Vector2=building.get_meta("interior_size",Vector2(6.5,2.71))*.5
    m.set_shader_parameter("failures",PackedVector4Array([Vector4(-e.x,.291,e.y,1.623),
        Vector4(e.x*.68,2.791,e.y,1.678),Vector4(e.x*.55,.213,-e.y,1.304),
        Vector4(e.x,2.641,-e.y*.58,1.68),Vector4(-e.x,1.873,-e.y*.148,1.137)]))
    if key in ["coat","ceiling"]:
        m.set_shader_parameter("failures",PackedVector4Array([
            Vector4(-e.x*.29,2.71,-e.y+.141,2.34),Vector4(e.x*.37,.121,-e.y+.191,1.817),
            Vector4(e.x*.783,2.28,-e.y,1.129),Vector4(-e.x*.48,2.71,-1.928,2.183),
            Vector4(-e.x*.93,.31,-e.y,1.413)]))
    var sills:=PackedVector4Array()
    for f: float in [-.78,-.42,.461,.81]:
        sills.append(Vector4(e.x*f,.964,e.y,1.164))
    for f: float in [-.72,.55,.73]:
        sills.append(Vector4(e.x*f,1.08,-e.y,1.13))
    m.set_shader_parameter("sills",sills)
    return m
