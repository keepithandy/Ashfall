@tool
extends Node3D
## Crossroads outer farm belt, not a new level or new art kit.
## Four touching coarse collision-matched fields extend the authored 2m
## settlement: no distant see-through cliffs and no fake road-end void.
const LIVING_TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const VEGETATION_STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const EARTH_SURFACE = preload("res://assets/materials/crossroads_living_earth.tres")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const PINE = preload("res://scenes/nature/forest_pine.tscn")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
@export var trees_enabled := true
var land = PROFILE.new()
var fields: int = 0
var terrain_vertices := 0
var terrain_triangles := 0
var distant_trees: int = 0
var mountain_woodland_trees := 0
var mountain_scrub := 0
var woodland_infill_trees := 0
var woodland_infill_batches := 0
var woodland_coverage_cells := 0
var grass_woodland_mask: Image
var _floor_anchors: Array[Vector2] = []
var _dead_tree_anchors: Array[Vector2] = []
var _scrub_anchors: Array[Vector3] = []

func woodland_obstacles() -> Array[Vector3]:
    var result: Array[Vector3] = _scrub_anchors.duplicate()
    for at in _dead_tree_anchors:
        result.append(Vector3(at.x,at.y,0.95))
    return result
var _pine_audio_anchors: Array[Vector3] = []
var _broadleaf_audio_anchors: Array[Vector3] = []

func woodland_species_anchors(kind: String) -> Array[Vector3]:
    return _pine_audio_anchors.duplicate() if kind=="Pine" else _broadleaf_audio_anchors.duplicate()

func forest_floor_anchors() -> Array[Vector2]:
    return _floor_anchors.duplicate()


func _ready() -> void:
    rebuild()


func rebuild() -> void:
    if has_node("Farmland"):
        return
    var root := Node3D.new()
    root.name = "Farmland"
    add_child(root)
    _pine_audio_anchors.clear()
    _broadleaf_audio_anchors.clear()
    _dead_tree_anchors.clear()
    _scrub_anchors.clear()
    fields = 0
    terrain_vertices = 0
    terrain_triangles = 0
    # Every inner border shares the exact height function with the original
    # settlement; strips don't overlap its collision or each other.
    _field(root, "NorthernFields")
    _field(root, "SouthernFields")
    _field(root, "WesternFields")
    _field(root, "EasternFields")
    print("CROSSROADS_MP01_TERRAIN: vertices=",terrain_vertices," triangles=",terrain_triangles)
    _tree_belt(root)
    _woodland_patches(root)
    _woodland_infill(root)


func _field(parent: Node3D, label: String) -> void:
    var axes: Array = land.field_axes(label)
    var xs: PackedFloat32Array = axes[0]
    var zs: PackedFloat32Array = axes[1]
    var cols := xs.size()-1
    var rows := zs.size()-1
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    var colors := PackedColorArray()
    var stride := cols + 1
    # Cache physical vertex heights; use finite differences inside a field
    # and analytic border normals to keep adjacent grids independent.
    var heights := PackedFloat64Array()
    heights.resize(stride*(rows+1))
    for row in range(rows+1):
        for col in range(cols+1):
            heights[row*stride+col] = land.outer_height_at(xs[col],zs[row])
    for row in range(rows + 1):
        var z := zs[row]
        for col in range(cols + 1):
            var x := xs[col]
            var index := row*stride+col
            var y := heights[index]
            vertices.append(Vector3(x, y, z))
            var slope_x: float
            var slope_z: float
            if row==0 or row==rows or col==0 or col==cols:
                slope_x = (land.outer_height_at(x+3.0,z)-land.outer_height_at(x-3.0,z))/6.0
                slope_z = (land.outer_height_at(x,z+3.0)-land.outer_height_at(x,z-3.0))/6.0
            else:
                slope_x = (heights[index+1]-heights[index-1])/(xs[col+1]-xs[col-1])
                slope_z = (heights[index+stride]-heights[index-stride])/(zs[row+1]-zs[row-1])
            normals.append(Vector3(-slope_x, 1.0, -slope_z).normalized())
            uv.append(Vector2(x / 8.0, z / 8.0))
            var tint := clampf(0.91 + land.noise.get_noise_2d(x * 2.0, z * 2.0) * 0.12, 0.78, 1.0)
            colors.append(Color(tint,tint*0.96,tint*0.89,1.0))
    var triangles := PackedInt32Array()
    triangles.resize(cols*rows*6)
    var cursor := 0
    for row in range(rows):
        for col in range(cols):
            var a := row * stride + col
            var b := a + 1
            var c := a + stride
            var d := c + 1
            # Match the central terrain's front-facing clockwise winding.
            # The old reversed order made all four outer fields invisible.
            triangles[cursor] = a
            triangles[cursor+1] = b
            triangles[cursor+2] = c
            triangles[cursor+3] = b
            triangles[cursor+4] = d
            triangles[cursor+5] = c
            cursor += 6
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = triangles
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    # Identical world-space material eliminates the grey/white outer-field seam.
    mesh.surface_set_material(0, EARTH_SURFACE)
    var ground := StaticBody3D.new()
    ground.name = label
    ground.collision_layer = 1
    ground.collision_mask = 0
    parent.add_child(ground)
    var visual := MeshInstance3D.new()
    visual.name = "FieldGround"
    visual.mesh = mesh
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ground.add_child(visual)
    var shape := CollisionShape3D.new()
    shape.name = "CountryGroundCollision"
    var hit_shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    hit_shape.backface_collision = true
    shape.shape = hit_shape
    ground.add_child(shape)
    terrain_vertices += vertices.size()
    terrain_triangles += cols*rows*2
    fields += 1


func _tree_belt(parent: Node3D) -> void:
    var forest := Node3D.new()
    forest.name = "FarTreeLine"
    parent.add_child(forest)
    if not trees_enabled:
        forest.set_meta("ridge_trees",0)
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 23877
    distant_trees = 0
    var ridge_trees := 0
    var ridge_positions: Array[Vector2] = []
    for i in range(185):
        # Long staggered belts outside individual village fences. Avoid
        # blocking the main-road vanishing point to the north and south.
        var at_x := 0.0
        var at_z := 0.0
        if i < 80:
            var side := -1.0 if i % 2 == 0 else 1.0
            at_x = side * rng.randf_range(205.0, 490.0)
            at_z = rng.randf_range(-600.0, 600.0)
        elif i<125:
            at_x = rng.randf_range(-590.0, 590.0)
            at_z = (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(252.0, 590.0)
        else:
            # Natural groups on the lower and middle ridges, not uniform
            # trees on every summit. Keep the original far tree belt too.
            var hill: Array = PROFILE.BACKGROUND_HILLS[(i-125)%PROFILE.BACKGROUND_HILLS.size()]
            var shape: Vector4 = hill[0]
            var angle := rng.randf_range(0.0,TAU)
            var radial := rng.randf_range(0.28,0.78)
            var offset := Vector2(cos(angle)*shape.z,sin(angle)*shape.w)*radial
            var at := Vector2(shape.x,shape.y)+offset.rotated(float(hill[2]))
            at_x = at.x
            at_z = at.y
            if absf(at_x)>670.0 or absf(at_z)>710.0 or (absf(at_x)<180.0 and absf(at_z)<210.0):
                continue
            if absf(at_x-land.main_road_x(at_z))<35.0 or land.background_relief(at_x,at_z)<12.0:
                continue
            var slope_x := (land.surface_height_at(at_x+3.0,at_z)-land.surface_height_at(at_x-3.0,at_z))/6.0
            var slope_z := (land.surface_height_at(at_x,at_z+3.0)-land.surface_height_at(at_x,at_z-3.0))/6.0
            if Vector2(slope_x,slope_z).length()>0.65:
                continue
            var separated := true
            for other in ridge_positions:
                if at.distance_squared_to(other)<144.0:
                    separated = false
                    break
            if not separated:
                continue
            ridge_positions.append(at)
            ridge_trees += 1
        if absf(at_x) < 24.0 or land.creek_excludes_planting(Vector2(at_x,at_z),2.0) or land.creek_walk(Vector2(at_x,at_z),2.0) or land.creek_clearing_weight(Vector2(at_x,at_z),2.0)>0.0 or land.district_lane_reserved(Vector2(at_x,at_z),2.0) or land.district_walk_reserved(Vector2(at_x,at_z),2.0):
            continue
        var dead := i%37==0
        var deciduous := not dead and i%3!=0
        var packed: PackedScene = BARE if dead or deciduous else PINE
        var tree := packed.instantiate() as Node3D
        tree.name = "FarTree%03d" % i
        tree.position = Vector3(at_x, land.surface_height_at(at_x, at_z), at_z)
        tree.rotation.y = rng.randf_range(-PI, PI)
        var s := rng.randf_range(0.85, 1.42)
        tree.scale = Vector3.ONE * s
        if not dead:
            if deciduous:
                _broadleaf_audio_anchors.append(tree.position)
            else:
                _pine_audio_anchors.append(tree.position)
        if dead:
            _dead_tree_anchors.append(Vector2(at_x,at_z))
        LIVING_TREES.dress_mature_tree(tree,"dead" if dead else ("broadleaf" if deciduous else "pine"),LIVING_TREES.stand_variant(Vector2(at_x,at_z),i),true)
        VEGETATION_STYLE.apply(tree)
        forest.add_child(tree)
        if tree is CollisionObject3D:
            tree.collision_layer = 0
            tree.collision_mask = 0
        for body in tree.find_children("*", "CollisionObject3D", true, false):
            var hit := body as CollisionObject3D
            hit.collision_layer = 0
            hit.collision_mask = 0
        for visual in tree.find_children("*", "GeometryInstance3D", true, false):
            var mesh_item := visual as GeometryInstance3D
            mesh_item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            mesh_item.visibility_range_end = 740.0
        distant_trees += 1
    forest.set_meta("ridge_trees",ridge_trees)
    print("CROSSROADS_MOUNTAIN_WOODLAND: ridge_trees=",ridge_trees," total=",distant_trees)


# Existing trees remain in place. Add connected groups along sheltered
# shoulders, with open pasture between groups and no new collision objects.
func _mountain_plant_clear(at: Vector2,margin: float) -> bool:
    if land.plot_reserved(at,margin):
        return false
    if land.creek_excludes_planting(at,margin) or land.creek_walk(at,margin) or land.creek_clearing_weight(at,margin)>0.0 or land.district_lane_reserved(at,margin) or land.district_walk_reserved(at,margin):
        return false
    if absf(at.x)>675.0 or absf(at.y)>720.0:
        return false
    if absf(at.x)<180.0+margin and absf(at.y)<210.0+margin:
        return false
    if absf(at.x-land.main_road_x(at.y))<35.0+margin:
        return false
    var relief := land.background_relief(at.x,at.y)
    if relief<5.0:
        return false
    var dx := (land.surface_height_at(at.x+3.0,at.y)-land.surface_height_at(at.x-3.0,at.y))/6.0
    var dz := (land.surface_height_at(at.x,at.y+3.0)-land.surface_height_at(at.x,at.y-3.0))/6.0
    return Vector2(dx,dz).length()<0.58

func _mountain_plant_pose(at: Vector2,rng: RandomNumberGenerator,width: float,height: float) -> Transform3D:
    return Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3(width,height,width)),Vector3(at.x,land.surface_height_at(at.x,at.y)-0.035,at.y))

func _mountain_batch(parent: Node3D,label: String,mesh: Mesh,poses: Array[Transform3D],distance: float) -> void:
    if poses.is_empty():
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = poses.size()
    for i in range(poses.size()):
        multi.set_instance_transform(i,poses[i])
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = multi
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.visibility_range_end = distance
    parent.add_child(node)

func _woodland_patches(parent: Node3D) -> void:
    var woodland := Node3D.new()
    woodland.name = "MountainWoodland"
    parent.add_child(woodland)
    var rng := RandomNumberGenerator.new()
    rng.seed = 721948
    var occupied: Array[Vector2] = []
    for child in parent.get_node("FarTreeLine").get_children():
        var tree := child as Node3D
        if tree!=null:
            occupied.append(Vector2(tree.position.x,tree.position.z))
    mountain_woodland_trees = 0
    mountain_scrub = 0
    for i in range(PROFILE.BACKGROUND_HILLS.size()):
        var hill: Array = PROFILE.BACKGROUND_HILLS[i]
        var shape: Vector4 = hill[0]
        var yaw := float(hill[2])
        var origin := Vector2(shape.x,shape.y)
        var group := Node3D.new()
        group.name = "Woodland_%02d" % i
        woodland.add_child(group)
        var pines: Array[Transform3D] = []
        var deciduous: Array[Transform3D] = []
        var scrub: Array[Transform3D] = []
        var ferns: Array[Transform3D] = []
        var scrub_positions: Array[Vector2] = []
        # Three irregular habitat pockets per landform. The last is low on
        # the slope; upper stands are predominantly conifers.
        for patch in range(3):
            var angle := rng.randf_range(0.0,TAU)
            var radial := rng.randf_range(0.36,0.69) if patch<2 else rng.randf_range(0.73,0.88)
            var center := origin+(Vector2(cos(angle)*shape.z,sin(angle)*shape.w)*radial).rotated(yaw)
            if not _mountain_plant_clear(center,3.0):
                continue
            for j in range(8):
                var turn := rng.randf_range(0.0,TAU)
                var at := center+Vector2(cos(turn),sin(turn))*sqrt(rng.randf())*24.0
                if not _mountain_plant_clear(at,4.0):
                    continue
                var separated := true
                for other in occupied:
                    if at.distance_squared_to(other)<42.25:
                        separated = false
                        break
                if not separated:
                    continue
                occupied.append(at)
                var width := rng.randf_range(0.74,1.18)
                var height := rng.randf_range(0.83,1.38)
                # Preserve the random sequence used by the understory when
                # tree rendering is disabled, without sampling unused heights.
                var tree_yaw := rng.randf_range(0.0,TAU)
                var is_pine := patch<2 and rng.randf()<0.72
                if trees_enabled:
                    var pose := Transform3D(Basis(Vector3.UP,tree_yaw).scaled(Vector3(width,height,width)),Vector3(at.x,land.surface_height_at(at.x,at.y)-0.035,at.y))
                    if is_pine:
                        pines.append(pose)
                        _pine_audio_anchors.append(pose.origin)
                    else:
                        deciduous.append(pose)
                        _broadleaf_audio_anchors.append(pose.origin)
            # Understory groups stay at the lower forest margins, with
            # ferns and young shrubs at irregular spacing.
            if not PROFILE.LOW_VEGETATION:
                continue
            for j in range(15):
                var turn := rng.randf_range(0.0,TAU)
                var at := center+Vector2(cos(turn),sin(turn))*rng.randf_range(8.0,30.0)
                if not _mountain_plant_clear(at,1.2):
                    continue
                var separated := true
                for other in scrub_positions:
                    if at.distance_squared_to(other)<4.0:
                        separated = false
                        break
                if not separated:
                    continue
                scrub_positions.append(at)
                var size := rng.randf_range(0.65,1.35)
                _scrub_anchors.append(Vector3(at.x,at.y,0.85*size))
                if j%3==0:
                    ferns.append(_mountain_plant_pose(at,rng,size,size))
                else:
                    scrub.append(_mountain_plant_pose(at,rng,size,rng.randf_range(0.7,1.25)))
        # Shared lower-detail articulated meshes retain trunks and natural
        # silhouettes. Batches are bounded to each landform for culling.
        if trees_enabled:
            _mountain_batch(group,"Pines",LIVING_TREES.crown("pine",true,true,i%2,"white_pine"),pines,690.0)
            var taxon := LIVING_TREES.ECO.species_for("broadleaf",origin,i)
            _mountain_batch(group,"Broadleaf",LIVING_TREES.crown("broadleaf",true,true,(i+1)%2,taxon),deciduous,690.0)
        _mountain_batch(group,"Scrub",LIVING_TREES.crown("shrub",true,false,i%2),scrub,160.0)
        _mountain_batch(group,"Ferns",UNDERSTORY.fern(i%2),ferns,90.0)
        if trees_enabled:
            mountain_woodland_trees += pines.size()+deciduous.size()
        mountain_scrub += scrub.size()+ferns.size()
    woodland.set_meta("trees",mountain_woodland_trees)
    woodland.set_meta("understory",mountain_scrub)
    print("CROSSROADS_MOUNTAIN_REALISM: additional_trees=",mountain_woodland_trees," understory=",mountain_scrub)


# Spatial buckets avoid quadratic placement checks across the whole country.
func _forest_reserve(buckets: Dictionary,at: Vector2,spacing: float=7.0) -> bool:
    var cell := Vector2i(floori(at.x/10.0),floori(at.y/10.0))
    if spacing>0.0:
        for dz in range(-1,2):
            for dx in range(-1,2):
                for other in buckets.get(cell+Vector2i(dx,dz),[]):
                    if at.distance_squared_to(other)<spacing*spacing:
                        return false
    if not buckets.has(cell):
        buckets[cell] = []
    buckets[cell].append(at)
    return true

func _forest_stamp(mask: Image,at: Vector2,radius: float) -> void:
    var center := (at+Vector2(700,750))*0.25
    var extent := radius*0.25
    for row in range(maxi(0,floori(center.y-extent)),mini(mask.get_height(),ceili(center.y+extent))):
        for col in range(maxi(0,floori(center.x-extent)),mini(mask.get_width(),ceili(center.x+extent))):
            var offset := (Vector2(col+0.5,row+0.5)-center)/extent
            var amount := 1.0-smoothstep(0.30,1.0,offset.length())
            if amount>mask.get_pixel(col,row).r:
                mask.set_pixel(col,row,Color(amount,0,0))

func _woodland_infill(parent: Node3D) -> void:
    var root := Node3D.new()
    root.name = "WoodlandInfill"
    parent.add_child(root)
    var mask := Image.create_empty(350,375,false,Image.FORMAT_R8)
    var occupied: Dictionary = {}
    _floor_anchors.clear()
    if not trees_enabled:
        root.set_meta("trees",0)
        root.set_meta("batches",0)
        root.set_meta("occupied_cells",0)
        grass_woodland_mask = mask
        EARTH_SURFACE.set_shader_parameter("country_woodland_mask",ImageTexture.create_from_image(mask))
        return
    # Use original accepted CPU placement data, not renderer readback.
    # Dead trunks reserve spacing but do not cast a living canopy mask.
    for at in _dead_tree_anchors:
        _forest_reserve(occupied,at,0.0)
    for sources in [_pine_audio_anchors,_broadleaf_audio_anchors]:
        for at3 in sources:
            var at := Vector2(at3.x,at3.z)
            _forest_reserve(occupied,at,0.0)
            _forest_stamp(mask,at,6.0)
            _floor_anchors.append(at)
    var rng := RandomNumberGenerator.new()
    rng.seed = 561093
    var habitat := FastNoiseLite.new()
    habitat.seed = 91271
    habitat.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    habitat.frequency = 0.012
    habitat.fractal_octaves = 3
    var cells: Dictionary = {}
    woodland_infill_trees = 0
    woodland_infill_batches = 0
    # Jittered samples form continuous stands with broad, noisy clearings.
    # Cap each quadrant independently to preserve coverage around the valley.
    for quadrant in range(4):
        var count := 0
        var sx := -1.0 if quadrant%2==0 else 1.0
        var sz := -1.0 if quadrant<2 else 1.0
        var candidates: Array[Vector2] = []
        for row in range(1,62):
            for col in range(1,57):
                var at := Vector2(sx*(float(col)*12.0+rng.randf_range(-4.5,4.5)),sz*(float(row)*12.0+rng.randf_range(-4.5,4.5)))
                if absf(at.x)<184.0 and absf(at.y)<214.0:
                    continue
                if absf(at.x)>675.0 or absf(at.y)>720.0 or absf(at.x-land.main_road_x(at.y))<40.0:
                    continue
                var relief := land.background_relief(at.x,at.y)
                if relief<8.0:
                    continue
                var density := habitat.get_noise_2d(at.x,at.y)+clampf(relief/74.0,0.0,1.0)*0.22
                if density<0.035:
                    continue
                candidates.append(at)
        # Shuffle using the local RNG, not global random state.
        for i in range(candidates.size()-1,0,-1):
            var j := rng.randi_range(0,i)
            var temp := candidates[i]
            candidates[i] = candidates[j]
            candidates[j] = temp
        for at in candidates:
            if count>=480:
                break
            if not _mountain_plant_clear(at,4.0) or not _forest_reserve(occupied,at):
                continue
            var height := rng.randf_range(0.85,1.55)
            var width := rng.randf_range(0.74,1.38)
            var kind := "pine" if habitat.get_noise_2d(at.x+211.0,at.y-102.0)>-0.18 else "broadleaf"
            # Consume the old RNG draw to keep all accepted root poses.
            var legacy_variant := rng.randi_range(0,1)
            var variant := LIVING_TREES.stand_variant(at,legacy_variant+floori(at.x+at.y))
            var key := "%s|%d|%d|%d" % [kind,variant,floori(at.x/64.0),floori(at.y/64.0)]
            if not cells.has(key):
                var new_poses: Array[Transform3D] = []
                cells[key] = new_poses
            var cell_poses: Array[Transform3D] = cells[key]
            var pose := _mountain_plant_pose(at,rng,width,height)
            cell_poses.append(pose)
            if kind=="pine":
                _pine_audio_anchors.append(pose.origin)
            else:
                _broadleaf_audio_anchors.append(pose.origin)
            _forest_stamp(mask,at,6.5*width)
            _floor_anchors.append(at)
            count += 1
            woodland_infill_trees += 1
    for key in cells:
        var parts := str(key).split("|")
        var kind := parts[0]
        var variant := int(parts[1])
        var poses: Array[Transform3D] = cells[key]
        var label := str(key).replace("|","_")
        var at := Vector2(poses[0].origin.x,poses[0].origin.z)
        var taxon := LIVING_TREES.ECO.species_for(kind,at,variant)
        _mountain_batch(root,label+"_Near",LIVING_TREES.crown(kind,true,true,variant,taxon),poses,115.0)
        _mountain_batch(root,label+"_Distance",LIVING_TREES.woodland_crown(kind,variant,taxon),poses,690.0)
        var far := root.get_node(label+"_Distance") as MultiMeshInstance3D
        far.visibility_range_begin = 115.0
        woodland_infill_batches += 2
    woodland_coverage_cells = occupied.size()
    root.set_meta("trees",woodland_infill_trees)
    root.set_meta("batches",woodland_infill_batches)
    root.set_meta("occupied_cells",woodland_coverage_cells)
    grass_woodland_mask = mask
    EARTH_SURFACE.set_shader_parameter("country_woodland_mask",ImageTexture.create_from_image(mask))
    print("CROSSROADS_WOODLAND_UPDATE: infill=",woodland_infill_trees," batches=",woodland_infill_batches," occupied_cells=",woodland_coverage_cells)
