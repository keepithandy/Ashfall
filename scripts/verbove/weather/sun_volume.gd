extends Node
## Cache the nearest opaque surfaces as seen from the sun. This private world
## shares the village's mesh buffers, never its sky, UI, player or post effects.
# In metres. The 60 m integration path plus 9 m of movement and the
# 2.65 m filter radius fit inside either half of the light map.
const SIZE := 1280
const WIDTH := 144.
const SPAN := 256.
const FOLLOW := 9.
const LIGHT_STEP := .0015
const BLEND_MS := 360.
const DEPTH := preload("res://assets/shaders/verbove/solar_depth.gdshader")
const GAPS := preload("res://assets/shaders/verbove/solar_gaps.gdshader")
const GROVES := preload("res://assets/shaders/verbove_groves.gdshader")
const DISTRICTS := ["Terrain","Houses","FieldBuildings","VillageDestinations","EverydayWorld","LocalNature"]
var _shadow := SubViewport.new()
var _maps: Array[SubViewport]=[]
var _current := 0
var _axes := Basis.IDENTITY
var _blend_start := -1
var _camera := Camera3D.new()
var _world:Node3D
var _tracked:=AABB()
var _casters:Dictionary[int,RID]={}
var _materials: Array[ShaderMaterial]=[]
var _origin := Vector3.INF
var _sun := Vector3.ZERO
var _moving := {}
var _poses := {}

func _init(world:Node3D) -> void:
    _world=world
    name="SunVolume"
    var size:=Vector2i(SIZE,SIZE)
    _shadow.name="SunDepth"
    _shadow.world_3d=World3D.new()
    _shadow.size=size
    _shadow.gui_disable_input=true
    _shadow.render_target_update_mode=SubViewport.UPDATE_DISABLED
    _shadow.positional_shadow_atlas_size=0
    _camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    _camera.size=WIDTH
    _camera.near=.1
    _camera.far=SPAN
    _camera.environment=Environment.new()
    _camera.environment.background_mode=Environment.BG_COLOR
    _camera.environment.background_color=Color.BLACK
    _shadow.add_child(_camera)
    var gaps:=ShaderMaterial.new()
    gaps.shader=GAPS
    gaps.set_shader_parameter("shadow_map",_shadow.get_texture())
    gaps.set_shader_parameter("radius",2.65/WIDTH)
    gaps.set_shader_parameter("span",SPAN)
    # Children render first. The shadow view feeds a single active filter.
    # The other map retains its last result while the sun moves.
    var parent:Node=self
    for i in 2:
        var target:=SubViewport.new()
        target.size=size
        target.disable_3d=true
        target.gui_disable_input=true
        target.transparent_bg=true
        target.render_target_update_mode=SubViewport.UPDATE_DISABLED
        parent.add_child(target)
        parent=target
        _maps.append(target)
        var rect:=ColorRect.new()
        rect.size=Vector2(size)
        rect.material=gaps
        target.add_child(rect)
    parent.add_child(_shadow)
    for kind in 3:
        var mat:=ShaderMaterial.new()
        mat.shader=DEPTH
        mat.set_shader_parameter("inverse_span",1./SPAN)
        mat.set_shader_parameter("terrain",kind==1)
        mat.set_shader_parameter("foliage",kind==2)
        _materials.append(mat)

func _sync_casters(footprint:AABB) -> void:
    # The engine has already indexed world-space bounds, including the baked
    # shadow-only building meshes. Keep a margin so a short walk is free.
    if _tracked.encloses(footprint):return
    _tracked=footprint.grow(20.)
    var stale:=_casters.duplicate()
    var scenario:=_shadow.world_3d.scenario
    var ids:=RenderingServer.instances_cull_aabb(_tracked,_world.get_world_3d().scenario)
    for id:int in ids:
        if stale.erase(id):continue
        var source:=instance_from_id(id) as GeometryInstance3D
        # Player distance selects multiple copies of each grove. Cast only
        # its nearest LOD, independent of which way the player is looking.
        if not source or source.visibility_range_begin>0.:continue
        if source.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and source.name!=&"Soil":continue
        var group:=source.get_parent()
        while group and group.get_parent()!=_world:group=group.get_parent()
        if not group or group.name not in DISTRICTS:continue
        var mesh:RID
        if source is MeshInstance3D and source.mesh:
            mesh=source.mesh.get_rid()
        elif source is MultiMeshInstance3D and source.multimesh:
            mesh=source.multimesh.get_rid()
        else:continue
        var material:=source.material_override as ShaderMaterial
        var kind:=1 if group.name==&"Terrain" else (2 if material and material.shader==GROVES else 0)
        var item:=RenderingServer.instance_create2(mesh,scenario)
        RenderingServer.instance_geometry_set_material_override(item,_materials[kind].get_rid())
        RenderingServer.instance_set_transform(item,source.global_transform)
        _casters[id]=item
        if source.get_parent() is AnimatableBody3D or source.get_parent().has_meta("slide"):
            _moving[item]=source
            _poses[item]=source.global_transform
    for id:int in stale:
        var item:RID=stale[id]
        RenderingServer.free_rid(item)
        _moving.erase(item)
        _poses.erase(item)
        _casters.erase(id)

func _exit_tree() -> void:
    for item in _casters.values():RenderingServer.free_rid(item)
    _casters.clear()
    _moving.clear()
    _poses.clear()

func update_light(eye:Vector3, sun:Vector3, depth:ShaderMaterial) -> void:
    var delta_sun:=_sun.distance_squared_to(sun)
    var moved:=_origin.distance_squared_to(eye)>FOLLOW*FOLLOW
    var rebuild:=moved or delta_sun>LIGHT_STEP*LIGHT_STEP
    var blend:=not moved and delta_sun<.005*.005
    for item:RID in _moving:
        if not is_instance_valid(_moving[item]):
            _tracked=AABB()
            rebuild=true
            blend=false
            continue
        var source:GeometryInstance3D=_moving[item]
        if not _poses[item].is_equal_approx(source.global_transform):
            _poses[item]=source.global_transform
            RenderingServer.instance_set_transform(item,source.global_transform)
            rebuild=true
            blend=false
    var now:=Time.get_ticks_msec()
    if not rebuild:
        if _blend_start>=0:
            var weight:=clampf((now-_blend_start)/BLEND_MS,0.,1.)
            depth.set_shader_parameter("solar_blend",weight)
            if weight>=1.:_blend_start=-1
        return
    # Interpolate only small orbital steps. Teleports, door movement, and
    # large time-of-day edits must not retain the previous illumination.
    _blend_start=now if blend else -1
    depth.set_shader_parameter("solar_blend",0. if blend else 1.)
    if blend:
        depth.set_shader_parameter("prior_map",_maps[_current].get_texture())
        depth.set_shader_parameter("prior_axes",_axes)
    _current=1-_current
    _sun=sun
    var axes:=Basis.looking_at(-sun,Vector3.UP)
    if not _origin.is_finite():_origin=eye
    if moved:
        # Snap relative to the last centre. The map stays still on a head turn.
        var local:Vector3=(eye-_origin)*axes
        local.x=snappedf(local.x,WIDTH/SIZE)
        local.y=snappedf(local.y,WIDTH/SIZE)
        _origin+=axes*local
    _axes=Basis(axes.x/WIDTH,-axes.y/WIDTH,axes.z/SPAN).transposed()
    var extent:=Vector3(WIDTH,WIDTH,SPAN)
    _sync_casters(Transform3D(axes,_origin)*AABB(-extent*.5,extent))
    _camera.transform=Transform3D(axes,_origin+sun*(SPAN*.5))
    _shadow.render_target_update_mode=SubViewport.UPDATE_ONCE
    _maps[_current].render_target_update_mode=SubViewport.UPDATE_ONCE
    depth.set_shader_parameter("solar_map",_maps[_current].get_texture())
    depth.set_shader_parameter("solar_origin",_origin)
    depth.set_shader_parameter("solar_axes",_axes)
    depth.set_shader_parameter("solar_span",SPAN)
