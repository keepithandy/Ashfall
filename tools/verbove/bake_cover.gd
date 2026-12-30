extends SceneTree
## The grass shader samples this exact terrain lattice, including its walking
## diagonal. Additional channels carry reserved clearances and habitat.
const Land=preload("res://scripts/verbove/land.gd")
const Roads=Land.Roads
const Farmsteads=preload("res://scripts/terrain/verbove_farmsteads.gd")
const Habitat=preload("res://scripts/verbove/habitat.gd")
const FILE:="res://scenes/terrain/verbove_roots.res"

func _initialize() -> void:
    var land:=Land.new()
    var grid:=Land.Terrain
    var habitat:=Habitat.new()
    var roots:=Image.create(701,751,false,Image.FORMAT_RGBAH)
    var noise:=FastNoiseLite.new()
    noise.frequency=.17
    noise.seed=48161
    for j in 751:
        var z:=grid.southings[j]
        for i in 701:
            var p:=Vector2(grid.eastings[i],z)
            var v:=grid.heights[j*701+i]
            var cover:=.81+noise.get_noise_2dv(p)*.437
            var trees:=habitat.canopy(p)
            var usage:=Roads.lot_at(p)
            var field:=0.
            if usage==3:
                var plot:=Roads.Fields.owner_at(p)
                var crop:int=plot.crop
                var fade:=smoothstep(.19,3.6,Roads.Fields.distance_to_edge(plot,p,4.)+noise.get_noise_2dv(p))
                field=[.941,.517,-.665,-.207][crop]*fade
                trees*=.29 if crop==3 else .098
                if crop==0 or crop==1:
                    cover+=fade*.117
            # The market green, churchyard and quarry are open plots too.
            # Only footprints, hardstandings and actual paths exclude grass.
            if usage==1:
                cover*=.68
                for key: String in Land.Plan.PLACES:
                    var lot: Vector3=Land.Plan.CIVIC[key]
                    var offset: Vector2=(p-Land.Plan.PLACES[key]).rotated(lot.z)
                    if absf(offset.x)<lot.x+.45 and absf(offset.y)<lot.y+.45:
                        cover=-.72
                        break
                if Rect2(0,152,23,41).has_point(p) or Rect2(389,-302,39,28).has_point(p):
                    cover=-.4
            var access:=Roads.Fields.entrance_cover(p).y
            if access>0.:
                cover=lerpf(cover,.469,access)
                field*=1.-.918*access
            if usage==0 or (usage==2 and access<=.04) or v<land.creek_water_y(z)+.02:
                cover=-.51
            cover=minf(cover,Farmsteads.grass_limit(p))
            roots.set_pixel(i,j,Color(v,cover,field,trees))
    var err:=ResourceSaver.save(roots,FILE,ResourceSaver.FLAG_COMPRESS)
    print("HERBAGE ",roots.get_size()," ",err)
    quit(err)
