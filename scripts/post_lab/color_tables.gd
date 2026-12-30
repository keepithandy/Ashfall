extends RefCounted
## Red-fastest .cube data is repacked as adjacent blue slices for GL Compatibility.
## Two hardware-bilinear samples and one interpolation reconstruct a 3D color lookup.
const ROOT := "user://post_lab"
const CUSTOM := ROOT+"/custom.cube"
const LIMIT := 16*1024*1024
const SIZE := 17
var cache := {}
var message := ""

func _stock(which: int, c: Vector3) -> Vector3:
    var y := c.dot(Vector3(.2126,.7152,.0722))
    var mono := Vector3.ONE*y
    var toe := smoothstep(0.,.5,y)
    var shoulder := smoothstep(.5,1.,y)
    match which:
        1: # Cyanotype with high-density blue blacks and bone-white paper.
            var silver := Vector3(.012,.023,.045).lerp(Vector3(.31,.45,.51),toe)
            return silver.lerp(Vector3(.95,.94,.83),shoulder)*.82+c*.18
        2: # Oxidized film. Separate cool blacks and yellow-green mids from rust.
            var red := smoothstep(.02,.38,c.x-c.y)
            var tint := Vector3(.018,.043,.058).lerp(Vector3(.47,.51,.36),toe)
            tint = tint.lerp(Vector3(.96,.93,.77),shoulder)
            return tint*.53 + (mono+(c-mono)*(.93+red*.9))*.47
        3: # Low-pressure sodium lamp print.
            var gold := Vector3(.013,.024,.035).lerp(Vector3(.72,.384,.136),toe)
            return gold.lerp(Vector3(1.,.905,.63),shoulder)*.74 + c*.26
    return c

func _generate(which: int) -> Image:
    var image := Image.create(SIZE*SIZE,SIZE,false,Image.FORMAT_RGBAH)
    for b in SIZE:
        for g in SIZE:
            for r in SIZE:
                var v := _stock(which,Vector3(r,g,b)/float(SIZE-1))
                image.set_pixel(b*SIZE+r,g,Color(v.x,v.y,v.z))
    return image

func load_table(which: int) -> Texture2D:
    if not cache.has(which):
        var image := _read() if which==4 else _generate(which)
        if image==null: return null
        cache[which] = ImageTexture.create_from_image(image)
    return cache[which]

func reload_custom() -> bool:
    cache.erase(4)
    return load_table(4)!=null

func _read() -> Image:
    message = "Place custom.cube in the Post Lab folder."
    var file := FileAccess.open(CUSTOM,FileAccess.READ)
    if file==null: return null
    message = "Use a 2–65 point RGB cube, 0–1 domain, up to 16 MB."
    if file.get_length()>LIMIT: return null
    var size := 0
    var image: Image
    var count := 0
    while file.get_position()<file.get_length():
        var line := file.get_line().get_slice("#",0).strip_edges()
        if line.is_empty(): continue
        var tokens := line.replace("\t"," ").split(" ",false)
        match tokens[0]:
            "TITLE": continue
            "LUT_3D_SIZE":
                if size!=0 or tokens.size()!=2 or not tokens[1].is_valid_int(): return null
                size = tokens[1].to_int()
                if size<2 or size>65: return null
                image = Image.create(size*size,size,false,Image.FORMAT_RGBAH)
            "DOMAIN_MIN","DOMAIN_MAX":
                if tokens.size()!=4: return null
                var target := 0. if tokens[0]=="DOMAIN_MIN" else 1.
                for i in range(1,4):
                    if not tokens[i].is_valid_float() or float(tokens[i])!=target: return null
            _:
                if tokens.size()!=3 or image==null or count>=size*size*size: return null
                for token in tokens:
                    if not token.is_valid_float() or not is_finite(float(token)) or absf(float(token))>16.: return null
                var blue := count/(size*size)
                var green := (count/size)%size
                image.set_pixel(blue*size+count%size,green,Color(float(tokens[0]),float(tokens[1]),float(tokens[2])))
                count+=1
    if image==null or count!=size*size*size: return null
    message = "Loaded custom.cube   /   %d points per axis"%size
    return image

func export_stock(which: int) -> String:
    if which==4: return "Custom table already lives in the folder."
    var names := ["Identity","Cyanotype","Oxide","Sodium"]
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))!=OK:
        return "Could not create the table folder."
    var filename := "Ashfall_"+str(names[which])+".cube"
    var path := ROOT.path_join(filename)
    if FileAccess.file_exists(path): return filename+" already exists. Kept the existing file."
    var file := FileAccess.open(path,FileAccess.WRITE)
    if file==null: return "Could not save "+filename
    file.store_line("LUT_3D_SIZE %d"%SIZE)
    for b in SIZE:
        for g in SIZE:
            for r in SIZE:
                var v := _stock(which,Vector3(r,g,b)/float(SIZE-1))
                file.store_line("%.6f %.6f %.6f"%[v.x,v.y,v.z])
    file.flush()
    if file.get_error()!=OK: return "Could not save "+filename
    return "Exported "+filename+"    /    Tools  >  Folder"
