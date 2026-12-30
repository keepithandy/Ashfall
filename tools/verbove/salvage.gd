extends RefCounted
## Prepare small static props and native foliage from the CC0 source meshes.
## Preserve the original surface UVs, LOD chains and grouped lids/handles.
## docs/VERBOVE_REFERENCES.md lists the photographed sources and artists.
const Farmsteads=preload("res://scripts/terrain/verbove_farmsteads.gd")
const ROOT:="res://assets/models/verbove/"
const NAMES:={"tin":"can_rusted","clay":"planter_pot_clay","pot":"pot_enamel_01",
    "milk":"metal_jug","pail":"wooden_bucket_01","oil":"oil_tin","water":"watering_can_metal_01",
    "spade":"rusted_spade_01","twig":"dry_branches_medium_01","grass":"grass_medium_02",
    "fern":"fern_02","nettles":"nettle_plant","bloom":"periwinkle_plant","weed":"weed_plant_02",
    "thorn":"shrub_02","rock":"rock_moss_set_01","stump":"tree_stump_02",
    "log":"dead_tree_trunk","limb":"dead_tree_trunk_02","roots":"pine_roots",
    "drum":"barrel_03","seat":"painted_wooden_chair_01","broom":"wooden_broom","saw":"rusted_hacksaw",
    "stool":"wooden_stool_01","oiler":"small_oil_can_01"}
const VARIANTS:={"roots":[0,1],"twig":[0,1,2],"grass":[0,2,4],"fern":[0,2,3],"nettles":[1,4],
    "bloom":[1,2],"weed":[1,2],"thorn":[1,3],"rock":[0,2,5]}
const GREEN:=["grass","fern","nettles","bloom","weed","thorn"]
const RANGE:={"thorn":71.,"stump":49.,"rock":53.,"fern":34.,"grass":24.,"bloom":25.,
    "weed":20.,"nettles":28.,"twig":22.,"tin":19.,"clay":26.,"milk":23.,"pot":21.,"log":45.,"limb":54.,"roots":28.,"drum":64.,"seat":47.,"broom":34.,"saw":19.,"stool":37.,"oiler":23.}
const Dressing=preload("res://scripts/verbove/dressing.gd")
const SIDE:=Dressing.SIDE
var protect_field_sites:=false
var random:=RandomNumberGenerator.new()
var library:={}
var grouped:={}
var totals:={}
var count:=0
var parts:={}
var instanced:=0

func _init() -> void:
    random.seed=5342161
    for kind: String in NAMES:
        var id: String=NAMES[kind]
        var scene: Node3D=load(ROOT+id+"/"+id+".gltf").instantiate()
        var compost:=kind in GREEN
        var assets:=scene.find_children("*","MeshInstance3D",true,false)
        var list:=[]
        for i in assets.size():
            if kind in VARIANTS and not i in VARIANTS[kind]: continue
            var source:=assets[i] as MeshInstance3D
            var trans:=source.transform
            var stock:=source.mesh as ArrayMesh
            var bounds:=trans*stock.get_aabb()
            var tag:=kind+str(i)
            if kind in VARIANTS:
                # These local translations space individual samples on the
                # source contact sheet. Replant each at its own root instead.
                var center:=bounds.get_center()
                trans.origin-=Vector3(center.x,0.,center.z)
                if kind=="rock": trans.origin.y-=bounds.position.y+bounds.size.y*.39
                if kind=="twig": trans.origin.y-=bounds.position.y
                if kind=="thorn": trans.origin.y-=bounds.position.y+bounds.size.y*.135
            if kind=="spade": trans.origin.y-=bounds.position.y
            var m:=stock.surface_get_material(0).duplicate() as StandardMaterial3D
            m.resource_name="Verges / "+tag
            m.metallic_specular=.166
            m.albedo_color=Color("c4b993") if compost else Color("d4cdb7")
            if compost:
                m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
                m.alpha_scissor_threshold=.472
                m.cull_mode=BaseMaterial3D.CULL_DISABLED
                m.backlight_enabled=true
                m.backlight=Color("26271a")
                m.roughness=.958
            elif kind in ["pot","oil","oiler"]:
                m.albedo_color=Color("a19e89")
            elif kind in ["seat","drum"]:
                m.albedo_color=Color("9c8e73") if kind=="seat" else Color("b09263")
                m.roughness=.92
                m.metallic=.173
            parts[tag]={"mesh":stock,"pose":trans,"material":m,"reach":RANGE.get(kind,31.),
                "shadows":kind not in ["grass","weed","bloom","nettles","twig","rock"]}
            list.append(tag)
        library[kind]=list
        scene.free()

func place(kind: String,where: Vector3,size:=1.,yaw:=0.,roll:=0.,variant:=-1,tilt:=0.,normal:=Vector3.UP) -> void:
    var slope:=Basis(Quaternion(Vector3.UP,normal))
    var transform:=Transform3D(slope*Basis.from_euler(Vector3(tilt,yaw,roll)).scaled(Vector3.ONE*size),where)
    var cell:=Vector2i(floori(where.x/SIDE),floori(where.z/SIDE))
    if not grouped.has(cell): grouped[cell]={}
    var list: Array=library[kind]
    if kind in VARIANTS:
        var index:=posmod(variant,list.size()) if variant>=0 else random.randi_range(0,list.size()-1)
        list=[list[index]]
    if protect_field_sites:
        # Draw the same variant first. Reserving a threshold should not
        # change any of the other deterministic plant or litter variants.
        var clearance:=.37
        if kind in ["log","limb","rock","roots","stump"]:clearance=1.957
        elif kind=="thorn":clearance=1.163
        if Farmsteads.reserved(Vector2(where.x,where.z),clearance*size):return
    for tag: String in list:
        if not grouped[cell].has(tag): grouped[cell][tag]=[]
        grouped[cell][tag].append(transform*parts[tag].pose)
    totals[kind]=totals.get(kind,0)+1
    count+=1

func emit(root: Node3D) -> void:
    root.set_script(Dressing)
    var parcels: Dictionary={}
    root.set("library",parts)
    root.set_meta("assets",totals)
    root.set_meta("instances",count)
    for cell: Vector2i in grouped:
        parcels[cell]={}
        var origin:=Vector3((cell.x+.5)*SIDE,0,(cell.y+.5)*SIDE)
        for tag: String in grouped[cell]:
            var poses:Array=grouped[cell][tag]
            var piece: Dictionary=parts[tag]
            var values:=PackedFloat32Array()
            var bounds:=AABB()
            for i in poses.size():
                var p: Transform3D=poses[i]
                p.origin-=origin
                var x:=p.basis.x
                var y:=p.basis.y
                var z:=p.basis.z
                var v:=p.origin
                values.append_array(PackedFloat32Array([x.x,y.x,z.x,v.x,x.y,y.y,z.y,v.y,x.z,y.z,z.z,v.z]))
                var object: AABB=p*piece.mesh.get_aabb()
                bounds=object if i==0 else bounds.merge(object)
            parcels[cell][tag]=[values,bounds]
            instanced+=1
    root.set("parcels",parcels)
    print("RECLAIM ",totals," sectors=",grouped.size()," instances=",count," batches=",instanced)
