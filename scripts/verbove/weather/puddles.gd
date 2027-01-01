extends RefCounted
## Physics-side sample of verbove/water_film.gdshaderinc::standing_water.
## One query at a planted boot. Use the terrain bake, never the camera's
## screen-space reflection, so a guard can follow a trail behind the player.
const Streets:Image = preload("res://scenes/terrain/verbove_streets.res")

static func _route(p:Vector2) -> Color:
    # Match the ground's linear, repeat-disabled sampling at mip zero.
    var size:=Streets.get_size()
    var uv:=(p+Vector2(700.,750.))/Vector2(1400.,1500.)
    var xy:=(uv*Vector2(size)-Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2(size-Vector2i.ONE))
    var a:=Vector2i(xy.floor())
    var b:=(a+Vector2i.ONE).min(size-Vector2i.ONE)
    var f:=xy-Vector2(a)
    var top:=Streets.get_pixel(a.x,a.y).lerp(Streets.get_pixel(b.x,a.y),f.x)
    var bottom:=Streets.get_pixel(a.x,b.y).lerp(Streets.get_pixel(b.x,b.y),f.x)
    return top.lerp(bottom,f.y)

static func _hash(p:Vector2) -> float:
    var v:=Vector3(p.x,p.y,p.x)*Vector3(.1031,.103,.0973)
    v-=v.floor()
    v+=Vector3.ONE*v.dot(Vector3(v.y,v.z,v.x)+Vector3.ONE*33.33)
    return fposmod((v.x+v.y)*v.z,1.)

static func _noise(p:Vector2) -> float:
    var i:=p.floor()
    var u:=p-i
    u=u*u*(Vector2(3.,3.)-2.*u)
    return lerpf(lerpf(_hash(i),_hash(i+Vector2.RIGHT),u.x),
        lerpf(_hash(i+Vector2.DOWN),_hash(i+Vector2.ONE),u.x),u.y)

static func standing_water(p:Vector2,film:float) -> float:
    var route:=_route(p)
    var road:=smoothstep(.38,.52,route.r)
    var coverage:=maxf(road,maxf(route.g,route.b)*.79)
    if coverage<=0.:return 0.
    var rut:=(1.-smoothstep(.018,.124,absf(maxf(route.r,route.g)-.79)))*.165
    var basin:=_noise(p*.51)*.48+_noise(p*1.42)*.26+_noise(p*4.14)*.13
    basin+=_noise(p*.135)*.13+rut
    basin+=(_noise(p*9.41)-.5)*.081+(_noise(p*19.97)-.5)*.042
    var margin:=.823-film*.266+.055*(1.-road)
    return smoothstep(margin-.047,margin+.047,basin)*coverage*film
