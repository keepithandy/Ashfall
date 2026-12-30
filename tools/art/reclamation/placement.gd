extends RefCounted
## Fit a neutral household scene to a blueprint. Consolidate the stationary
## surfaces for rendering and light baking. Moving hardware stays separate.
const Library = preload("res://tools/art/household/collection.gd")
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
const Weather = preload("res://tools/art/reclamation/weather.gd")
var k: Kit
var bank := Node3D.new()
var cache := {}
var wear: Weather
var catalog: Array[String] = []

func _init(kit: Kit) -> void:
    k = kit
    wear = Weather.new(k)
    Library.colors(k)
    k.mat("c07_welt").albedo_color = Color({"S04":"48594e","C05":"503832","N04":"554436"}.get(k.plot,"48594e"))
    bank.name = "Storage"
    k.root.add_child(bank)

func _load_piece(id: String) -> Node3D:
    if not cache.has(id):
        var path := Library.FOLDER+id+".scn"
        cache[id] = load(path) as PackedScene
    return cache[id].instantiate() as Node3D

func fit(id: String,pose: Transform3D,width: float,depth: float,height := 0.0,
        slot := "",distress := false,instance_id := "") -> float:
    var shape := _load_piece(id)
    var span: Vector3 = shape.get_meta("footprint")
    var rise := height if height>0.0 else span.y
    # A hanging piece has a wall pivot and no height collision.
    var s := Vector3(width/span.x,rise/span.y if span.y>0. else 1.,depth/span.z)
    var place := pose.scaled_local(s)
    _stamp(shape.get_node("Frame"),place,id,distress)
    # The same contacts also work when dropping the scene into a room
    # directly. Name the primary shape by schedule for the movement audit.
    var number := k.fixtures.size()+1
    var contact := shape.get_node_or_null("Contact")
    for hit: CollisionShape3D in (contact.get_children() if contact else []):
        var label := str(hit.name)+str(number)
        if hit.name=="Footprint":
            label = "Fixture%02d%s"%[number,id.to_pascal_case()]
        k.solid(label,place*hit.position,(hit.shape as BoxShape3D).size*s,pose.basis.get_euler())
    if not slot.is_empty():
        _operable(shape,pose,s,slot,instance_id)
    elif shape.has_node("Slide"):
        # A missing drawer or displaced door distinguishes damaged furniture
        # from the pieces that still have a working catch.
        if id=="wardrobe":
            var direction: Vector3 = shape.get_meta("travel")
            _stamp(shape.get_node("Slide"),place.translated_local(direction*.82),id,distress)
        elif not distress:
            _stamp(shape.get_node("Slide"),place,id,distress)
    catalog.append(id)
    shape.free()
    return rise

func detail(id: String,at: Vector3,angles := Vector3.ZERO,scale := Vector3.ONE) -> void:
    var shape := _load_piece(id)
    _stamp(shape.get_node("Frame"),Transform3D(Basis.from_euler(angles),at).scaled_local(scale),id,false)
    shape.free()

func _stamp(node: Node3D,parent: Transform3D,id: String,distress: bool) -> void:
    var tr := parent*node.transform
    if node is MeshInstance3D:
        if node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            return
        var src := node.mesh as ArrayMesh
        var normal := tr.basis.inverse().transposed()
        for i in src.get_surface_count():
            var material := src.surface_get_name(i)
            var loose := material in ["loose_seat","loose_welt"]
            if loose:
                material = "teal" if material=="loose_seat" else "c07_welt"
            if id=="divan" and k.plot!="S04" and material=="teal":
                material = "wine" if k.plot=="C05" else "leather"
            var st := k._batch(material)
            var arr := src.surface_get_arrays(i)
            var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
            var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
            var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
            var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
            for j in indices:
                var pt := pts[j]
                if loose and distress:
                    var moved := (pt-Vector3(.566,.365,7.638)).rotated(Vector3.UP,.151)
                    pt = moved.rotated(Vector3.BACK,-.082)+Vector3(.698,.361,7.604)
                var world := tr*pt
                var t := .0
                if distress:
                    var damp := clampf(.58-world.y,0.,.58)
                    t = .068+damp*.318+.042*sin(world.x*8.67+world.y*4.48+world.z*6.513)
                st.set_color(Color(1.-t,1.-t,1.-t*1.047))
                st.set_uv(uv[j])
                st.set_normal((normal*norms[j]).normalized())
                st.add_vertex(world)
    for child: Node3D in node.get_children():
        _stamp(child,tr,id,distress)

func _operable(shape: Node3D,pose: Transform3D,s: Vector3,slot: String,instance_id: String) -> void:
    var store := Store.new()
    store.name = slot if instance_id.is_empty() else slot+"_"+instance_id
    if not store.mount(shape,pose,s,k.plan.id,slot,instance_id):
        push_error("Unexpected model for "+k.plot+"/"+slot+": "+shape.scene_file_path)
        store.free()
        return
    for part: MeshInstance3D in store.get_node("Slide/Hardware").find_children("*","MeshInstance3D",true,false):
        part.visibility_range_end = 43
        part.visibility_range_end_margin = 3
        if part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
            part.mesh = part.mesh.duplicate()
            wear._weather(part.mesh)
    bank.add_child(store)
