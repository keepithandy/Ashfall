extends SceneTree
## A two-metre contour relief from the very same data as the foot collider.
## Leave roads, buildings, the wet channel and location labels to the live map.
const Land=preload("res://scripts/verbove/land.gd")
const Habitat=preload("res://scripts/verbove/habitat.gd")
const Grid=Land.Terrain
const DEST:="res://scenes/terrain/verbove_chart.res"

func _initialize() -> void:
    Grid.prepare()
    Land.Roads.initialize()
    var plant:=Habitat.new()
    var field: Image=load("res://scenes/terrain/verbove_streets.res")
    var sheet:=Image.create(1400,1500,false,Image.FORMAT_RGB8)
    var rng:=RandomNumberGenerator.new()
    rng.seed=1892
    var amber:=Color("c6b895")
    var high:=Color("ddd1ad")
    var shade:=Color("778369")
    var note:=Color("66513e")
    var bank:=Color("94a493")
    for j in 1500:
        var z:=float(j-750)+.5
        var level:=z*.0045-.65
        for i in 1400:
            var x:=float(i-700)+.5
            var p:=Vector2(x,z)
            var h:=Grid.at(x,z)
            var a:=Grid.at(x-1.,z)
            var b:=Grid.at(x,z-1.)
            var dx:=h-a
            var dz:=h-b
            var slope:=clampf(dx+dz,-.48,.36)
            var seed:=rng.randf()-.5
            var masks:=field.get_pixel(i*4096/1400,j*4096/1500)
            var clearing:=maxf(maxf(masks.r,masks.g),maxf(masks.b,masks.a))
            var trees:=smoothstep(.322,.758,plant.canopy(p)+seed*.189)*(1.-smoothstep(.1,.54,clearing))
            var paper:=amber.lerp(high,smoothstep(1.,23.,h))
            paper=paper.lerp(shade,trees*.875)
            paper=paper.lerp(bank,(1.-smoothstep(0.,1.23,h-level))*.92)
            var k:=fposmod(h+1.,2.)-1.
            var width:=clampf(Vector2(dx,dz).length()*.633,.007,.21)
            var index:=1.-smoothstep(0.,width,absf(k))
            index*=smoothstep(.004,.022,width)
            var major:=1.-smoothstep(.35,.55,absf(fposmod(h+5.,10.)-5.))
            paper=paper.lerp(note,index*(.271+.179*major))
            var grain:=.039+.109*trees
            var exposure:=.987+slope*.574+seed*grain+.013*sin(x*.28+z*.033)
            sheet.set_pixel(i,j,Color(paper.r*exposure,paper.g*exposure,paper.b*exposure))
    sheet.generate_mipmaps()
    var ok:=ResourceSaver.save(sheet,DEST,ResourceSaver.FLAG_COMPRESS)==OK
    print("VERBOVE MAP ",sheet.get_size()," contour interval 2m saved=",ok)
    quit(0 if ok else 1)
