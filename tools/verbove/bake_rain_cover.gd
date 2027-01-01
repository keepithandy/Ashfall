extends SceneTree
## --headless --script res://tools/verbove/bake_rain_cover.gd -- --verbove
## Rasterize the topmost sheets, porches, upper storeys and bridge decks at
## 12.5 cm spacing. The first tile is a page table, empty lots take no page.
## Rebuild after editing the buildings. No overhead physics queries in play.
const TILE := 128
const SIDE := 16
const DEST := "res://scenes/terrain/verbove_rain_cover.res"
var pages := {}
var hits := 0

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    run.call_deferred()

func run() -> void:
    var world = load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene = world
    while not world.has_meta("play_ready"):
        if world.get_node("FieldExpedition").installation_failed:
            quit(1)
            return
        await process_frame
    for house in world.get_node("Houses").get_children():
        for key in ["Roof","RoofGlass","Floorboards","Shell"]:
            add_mesh(house.get_node_or_null(key),house.global_position.y+1.85)
    for farm in world.get_node("FieldBuildings").get_children():
        add_mesh(farm.get_node_or_null("StructureMesh"),farm.global_position.y+1.65)
    for site in world.get_node("VillageDestinations").get_children():
        for part in site.get_children():
            if part is MeshInstance3D and not str(part.name).ends_with("Shadow"):
                add_mesh(part,site.global_position.y+1.92)
    for key in ["LastBus","Well","FruitStand","CabbageStand","MillStand"]:
        var item = world.get_node("EverydayWorld/"+key)
        for part in item.get_children():
            if part is MeshInstance3D and not str(part.name).ends_with("Shadow"):
                add_mesh(part,item.global_position.y+1.75)
    for bridge in world.get_node("River").get_children():
        add_mesh(bridge.get_node_or_null("Causeway"),bridge.global_position.y-.12)
    var station = world.get_node("FieldExpedition/ExpeditionProps/SouthRoadSafehouse/PoliceStation")
    for mesh in station.find_children("*","MeshInstance3D",true,false):
        if mesh.visible and mesh.mesh and mesh.get_aabb().size.length()>.75:
            add_mesh(mesh,station.global_position.y+1.85)
    var rows := ceili((pages.size()+1.)/SIDE)
    var atlas := Image.create(SIDE*TILE,rows*TILE,false,Image.FORMAT_RH)
    var id := 1
    for cell:Vector2i in pages:
        var at := cell+Vector2i(64,64)
        assert(at.x>=0 and at.y>=0 and at.x<TILE and at.y<TILE and id<2048)
        atlas.set_pixelv(at,Color(id,0,0))
        atlas.blit_rect(pages[cell],Rect2i(0,0,TILE,TILE),Vector2i(id%SIDE,id/SIDE)*TILE)
        id+=1
    var ok := ResourceSaver.save(atlas,DEST,ResourceSaver.FLAG_COMPRESS)==OK
    print("RAIN COVER: ",pages.size()," occupied pages, ",hits," samples written, saved=",ok)
    world.queue_free()
    for i in 5:await process_frame
    quit(0 if ok else 1)

func add_mesh(part: MeshInstance3D, minimum: float) -> void:
    if not part or not part.mesh: return
    var xf := part.global_transform
    if (xf*part.get_aabb()).end.y<minimum: return
    var tris := part.mesh.get_faces()
    for i in range(0,tris.size(),3):
        var a := xf*tris[i]
        var b := xf*tris[i+1]
        var c := xf*tris[i+2]
        if maxf(a.y,maxf(b.y,c.y))<minimum:continue
        var p := Vector2(a.x,a.z)*8.
        var q := Vector2(b.x,b.z)*8.
        var r := Vector2(c.x,c.z)*8.
        var u := q-p
        var v := r-p
        var det := u.cross(v)
        if absf(det)<.012: continue
        var low := Vector2i(p.min(q).min(r).floor())
        var high := Vector2i(p.max(q).max(r).ceil())
        for z in range(low.y,high.y):
            for x in range(low.x,high.x):
                var d := Vector2(x+.5,z+.5)-p
                var s := d.cross(v)/det
                var t := u.cross(d)/det
                if s<-.00001 or t<-.00001 or s+t>1.00001:continue
                var y := a.y+s*(b.y-a.y)+t*(c.y-a.y)
                if y<minimum: continue
                var cell := Vector2i(x>>7,z>>7)
                if not pages.has(cell):
                    pages[cell]=Image.create(TILE,TILE,false,Image.FORMAT_RH)
                var page:Image=pages[cell]
                var row := z&127
                var col := x&127
                if y+16.>page.get_pixel(col,row).r:
                    page.set_pixel(col,row,Color(y+16.,0,0))
                    hits+=1
