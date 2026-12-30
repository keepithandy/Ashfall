extends SceneTree
## Metric distance fields. The material runs directly on the triangles that
## the controller hits. There are no overlapping transparent road ribbons.
const Roads = preload("res://scripts/terrain/verbove_streets.gd")
const Farmsteads = preload("res://scripts/terrain/verbove_farmsteads.gd")
const Plan = Roads.Plan
const N = 4096
const RECT := Rect2(-700,-750,1400,1500)
const S := Vector2(1400.0/N,1500.0/N)
const OUTPUT := "res://scenes/terrain/verbove_streets.res"
var bytes := PackedByteArray()

func _initialize() -> void:
    bytes.resize(N*N*4)
    for name: String in Plan.STREETS:
        var spec: Dictionary = Plan.STREETS[name]
        var path := Roads.path(name)
        for i in range(1,path.size()):
            var mid := (path[i-1]+path[i])*.5
            var b := Roads.bridge(mid)
            if b.is_empty() or absf(mid.x-b.at.x)>b.span*.5-1.0:
                _line(path[i-1],path[i],spec.kind,spec.width*.5)
    for plot: Dictionary in Plan.BUILD_PLOTS:
        _line(plot.road,plot.at,2,1.06)
    for line: Array in Roads.ACCESS:
        _line(Vector2(line[0],line[1]),Vector2(line[2],line[3]),2,line[4])
    for field: Dictionary in Roads.Fields.farms:
        _parcel(field)
    # Keep the crop ID beneath each rut. This allows a gradual return to
    # worked soil or lodged grain, including where the two tracks taper off.
    for field: Dictionary in Roads.Fields.farms:
        _cart_tracks(field)
    for site:Dictionary in Farmsteads.SITES:
        var door:=Farmsteads.threshold(site)
        var inward:=Vector2(0,-1).rotated(-deg_to_rad(site.angle))
        if Farmsteads.barn(site):
            _cart_tracks({"approach":site.lane,"entry_end":door+inward*3.49,"number":site.field+40})
        else:
            # The short, broken paths to the smaller sheds are walked single file.
            var prev:Vector2=site.lane
            var to_door:Vector2=door-site.lane
            for i in range(1,9):
                var t:=i*.125
                var next:Vector2=site.lane+to_door*t+to_door.orthogonal()*.042*sin(PI*t)
                _line(prev,next,2,.438+.059*sin(site.field+i*1.365))
                prev=next
    var im := Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,bytes)
    im.generate_mipmaps()
    if ResourceSaver.save(im,OUTPUT,ResourceSaver.FLAG_COMPRESS)!=OK:
        quit(1)
        return
    print("STREET FIELD ",N," x ",N," shared triangles. ",Plan.STREETS.size()," routes.")
    quit()

func _line(a: Vector2,b: Vector2,channel: int,radius: float) -> void:
    var length := a.distance_to(b)
    var dir := (b-a)/length
    var lo := Vector2i(((a.min(b)-RECT.position-Vector2.ONE*(radius*2+.75))/S).floor()).max(Vector2i.ZERO)
    var hi := Vector2i(((a.max(b)-RECT.position+Vector2.ONE*(radius*2+.75))/S).ceil()).min(Vector2i(N,N))
    for j in range(lo.y,hi.y):
        var p := Vector2(0,(j+.5)*S.y+RECT.position.y-a.y)
        for i in range(lo.x,hi.x):
            p.x=(i+.5)*S.x+RECT.position.x-a.x
            var d := (p-dir*clampf(p.dot(dir),0,length)).length()
            var index := 4*(j*N+i)+channel
            var value := roundi(255.0*(1.0-.5*d/radius))
            if bytes[index]<value:
                bytes[index] = value

func _cart_tracks(field: Dictionary) -> void:
    var start:Vector2=field.approach
    var end:Vector2=field.entry_end
    var forward:=start.direction_to(end)
    var length:=start.distance_to(end)
    var phase:=float(field.number)*2.39996
    var lo:=Vector2i(((start.min(end)-RECT.position-Vector2.ONE*2.39)/S).floor()).max(Vector2i.ZERO)
    var hi:=Vector2i(((start.max(end)-RECT.position+Vector2.ONE*2.39)/S).ceil()).min(Vector2i(N,N))
    for j in range(lo.y,hi.y):
        for i in range(lo.x,hi.x):
            var d:Vector2=RECT.position+(Vector2(i,j)+Vector2(.5,.5))*S-start
            var along:=d.dot(forward)
            if along<=-.49 or along>length:continue
            var side:=d.cross(forward)
            var bend:=.157*sin(along*.427+phase)+.043*cos(along*1.03+phase)
            var spacing:=.768+.042*sin(.417*along+.5*phase)
            var offset:=absf(absf(side-bend)-spacing)
            var wear:=.838+.124*cos(phase+along*.74+side*1.041)
            var rim:=1.-smoothstep(.084,.587+.061*sin(phase+along*1.08+side*3.59),offset)
            var fade:=smoothstep(-.494,1.18,along)*smoothstep(0.,4.617,length-along)
            var rut:=rim*wear+(1.-rim)*.176*(1.-smoothstep(1.,1.914,absf(side-bend)))
            var index:=4*(j*N+i)+1
            bytes[index]=maxi(bytes[index],roundi(255.*rut*fade))

func _parcel(field: Dictionary) -> void:
    # Fill a general polygon a scanline at a time. The adjacent terrain mesh
    # holds the signed distance to the hedge and the curved row coordinate.
    var edge: PackedVector2Array=field.boundary
    var rect: Rect2=field.bounds
    var j0:=maxi(0,floori((rect.position.y-RECT.position.y)/S.y))
    var j1:=mini(N,ceili((rect.end.y-RECT.position.y)/S.y))
    var crop:=roundi((float(field.crop)+1.)*63.75)
    for j in range(j0,j1):
        var z:float=RECT.position.y+(j+.5)*S.y
        var hits:=PackedFloat32Array()
        for k in range(1,edge.size()):
            var a:=edge[k-1]
            var b:=edge[k]
            if (a.y>z)==(b.y>z):continue
            hits.append(lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
        hits.sort()
        assert(hits.size()%2==0)
        for k in range(0,hits.size(),2):
            var x0:=maxi(0,ceili((hits[k]-RECT.position.x)/S.x-.5))
            var x1:=mini(N,ceili((hits[k+1]-RECT.position.x)/S.x-.5))
            for i in range(x0,x1):
                var index:=4*(j*N+i)
                if bytes[index]<35 and bytes[index+1]<38 and bytes[index+2]<38:
                    bytes[index+3]=crop
