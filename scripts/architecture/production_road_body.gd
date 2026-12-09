@tool
extends RefCounted
## Body panels fitted to the existing road-vehicle wheel centres and envelopes.
## Stations give normalized length, body half-width, shoulder height and crown.
const STATIONS := {
	"saloon": [
		Vector4(-1.0,0.83,0.86,0.036),Vector4(-0.96,0.94,0.924,0.045),
		Vector4(-0.80,1.012,0.985,0.047),Vector4(-0.48,1.006,1.014,0.048),
		Vector4(-0.12,0.996,1.017,0.043),Vector4(0.31,0.993,1.007,0.036),
		Vector4(0.53,1.012,0.976,0.039),Vector4(0.81,0.974,0.914,0.043),
		Vector4(0.96,0.906,0.851,0.037),Vector4(1.0,0.803,0.808,0.025),
	],
	"hatch": [
		Vector4(-1.0,0.83,0.928,0.025),Vector4(-0.94,0.95,0.989,0.037),
		Vector4(-0.73,1.015,1.018,0.036),Vector4(-0.44,1.015,1.036,0.029),
		Vector4(-0.04,0.991,1.037,0.031),Vector4(0.37,0.998,1.005,0.032),
		Vector4(0.66,0.993,0.946,0.037),Vector4(0.90,0.935,0.884,0.036),
		Vector4(0.98,0.866,0.833,0.023),Vector4(1.0,0.775,0.806,0.017),
	],
	"van": [
		Vector4(-1.0,0.878,1.016,0.025),Vector4(-0.96,0.963,1.077,0.030),
		Vector4(-0.76,1.012,1.118,0.034),Vector4(-0.41,1.010,1.124,0.032),
		Vector4(0.11,1.002,1.127,0.039),Vector4(0.38,0.998,1.109,0.044),
		Vector4(0.59,0.988,1.043,0.055),Vector4(0.88,0.946,0.953,0.041),
		Vector4(0.98,0.856,0.875,0.035),Vector4(1.0,0.775,0.844,0.023),
	],
}
const SILL := 0.258
const OPENING := 0.418
const WHEEL_CENTER_Y := 0.35
const TREAD_OUTSIDE := 0.10
const ROWS: Array[float] = [0.0,0.14,0.29,0.47,0.62,0.75,0.88,1.0]
static var mesh_cache: Dictionary = {}

var kind: String
var half: float
var width: float
var roof: float
var axle: float
var front_base: float
var rear_base: float
var front_roof: float
var rear_roof: float
var roof_half_width: float
var stations: Array

func _init(body_kind: String,half_length: float,half_width: float,top: float,wheelbase_half: float) -> void:
	kind = body_kind
	half = half_length
	width = half_width
	roof = top
	axle = wheelbase_half
	stations = STATIONS[kind]
	match kind:
		"saloon":
			front_base = 0.95
			rear_base = -1.20
			front_roof = 0.43
			rear_roof = -0.70
			roof_half_width = 0.628
		"hatch":
			front_base = 0.83
			rear_base = -1.71
			front_roof = 0.38
			rear_roof = -1.43
			roof_half_width = 0.662
		"van":
			front_base = 1.00
			rear_base = -0.61
			front_roof = 0.492
			rear_roof = -0.61
			roof_half_width = 0.798

func _section(z: float) -> Vector4:
	var t := clampf(z/half,-1.0,1.0)
	for i in range(1,stations.size()):
		var next: Vector4 = stations[i]
		if t<=next.x:
			var previous: Vector4 = stations[i-1]
			var u := inverse_lerp(previous.x,next.x,t)
			var left: Vector4 = stations[maxi(0,i-2)]
			var right: Vector4 = stations[mini(stations.size()-1,i+1)]
			# Interpolate in metres so close nose stations do not flatten
			# adjacent long panels into a row of short, square sections.
			var m0 := (next-previous) if i==1 else (next-left)*((next.x-previous.x)/(next.x-left.x))
			var m1 := (next-previous) if i==stations.size()-1 else (right-previous)*((next.x-previous.x)/(right.x-previous.x))
			var uu := u*u
			var value := previous*(2.0*uu*u-3.0*uu+1.0)+m0*(uu*u-2.0*uu+u)+next*(-2.0*uu*u+3.0*uu)+m1*(uu*u-uu)
			return value
	return stations[-1]

func shoulder(z: float) -> float:
	return _section(z).z

func arch_height(z: float) -> float:
	var radial := minf(absf(z-axle),absf(z+axle))
	if radial>OPENING+0.00002:
		return SILL
	return WHEEL_CENTER_Y+sqrt(maxf(0.0,OPENING*OPENING-radial*radial))

func skin(z: float,y: float,side: float) -> Vector3:
	var profile := _section(z)
	var rocker_roll := 0.100*(1.0-smoothstep(SILL,0.59,y))
	var shoulder_roll := 0.064*smoothstep(profile.z-0.142,profile.z,y)
	var near_axle := minf(absf(z-axle),absf(z+axle))
	var flare := 0.042*(1.0-smoothstep(0.36,0.65,near_axle))*(1.0-smoothstep(0.075,0.265,absf(y-0.675)))
	return Vector3(side*(width*profile.y-rocker_roll-shoulder_roll+flare),y,z)

func _deck(z: float,u: float) -> Vector3:
	var profile := _section(z)
	var x := skin(z,profile.z,1.0).x*u
	return Vector3(x,profile.z+profile.w*pow(maxf(0.0,1.0-u*u),0.76),z)

func roof_point(t: float,u: float) -> Vector3:
	var center_y := roof-0.064+0.013*sin(t*PI)
	var roof_crown := 0.049 if kind!="van" else 0.042
	var width_at := roof_half_width*(0.955+0.045*sin(t*PI))
	var z := lerpf(rear_roof,front_roof,t)+(u*u)*lerpf(0.024,-0.047,t)
	return Vector3(u*width_at,center_y+roof_crown*(1.0-u*u),z)

func windscreen(u: float,v: float) -> Vector3:
	var base := _deck(front_base,u)
	base.x *= 0.963
	base.y += 0.005
	var upper := roof_point(1.0,u)
	var p := base.lerp(upper,v)
	p.z += 0.035*sin(v*PI)*(1.0-u*u)
	return p

func _backlight(u: float,v: float) -> Vector3:
	var base := _deck(rear_base,u)
	base.x *= 0.963
	base.y += 0.005
	var p := base.lerp(roof_point(0.0,u),v)
	p.z -= 0.027*sin(v*PI)*(1.0-u*u)
	return p

func side_window(t: float,v: float,side: float) -> Vector3:
	if t==0.0 and kind!="van":
		return _backlight(side,v)
	if t==1.0:
		return windscreen(side,v)
	var z := lerpf(rear_base,front_base,t)
	var base := _deck(z,side)
	base.x *= 0.963
	base.y += 0.005
	var p := base.lerp(roof_point(t,side),v)
	p.x += side*0.016*sin(v*PI)*sin(t*PI)
	return p

func cargo_side(z: float,v: float,side: float) -> Vector3:
	var shoulder_edge := skin(z,shoulder(z),side)
	var back_round := 1.0-smoothstep(-half,-half+0.28,z)
	var join := smoothstep(-half+0.23,rear_base,z)
	var top_x := lerpf(width-0.131,roof_half_width*0.955,join)-0.079*back_round
	var top_y := roof-0.064-0.077*back_round
	var x := lerpf(absf(shoulder_edge.x),top_x,v)+0.044*sin(v*PI)*(1.0-0.68*back_round)
	return Vector3(side*x,lerpf(shoulder_edge.y,top_y,v),z+0.024*join*v)

func _cargo_top(z: float,u: float) -> Vector3:
	var p := cargo_side(z,1.0,1.0)
	p.x *= u
	p.y += 0.042*(1.0-u*u)
	p.z -= 0.024*smoothstep(-half+0.23,rear_base,z)*(1.0-u*u)
	return p

func _cargo_body() -> ArrayMesh:
	var st := _begin()
	var cuts := _length_stations(-half,rear_base)
	var top_rows: Array[PackedVector3Array] = []
	for z in cuts:
		var row := PackedVector3Array()
		for i in range(13):
			row.append(_cargo_top(z,float(i)/6.0-1.0))
		top_rows.append(row)
	_grid(st,top_rows,Vector3.UP)
	for side in [-1.0,1.0]:
		var s := float(side)
		var rows: Array[PackedVector3Array] = []
		for z in cuts:
			var row := PackedVector3Array()
			for v in ROWS:
				row.append(cargo_side(z,v,s))
			rows.append(row)
		_grid(st,rows,Vector3.RIGHT*s)
	for z in [-half,rear_base]:
		var rows: Array[PackedVector3Array] = []
		for v in ROWS:
			var row := PackedVector3Array()
			for i in range(13):
				var u := float(i)/6.0-1.0
				var point := cargo_side(z,v,1.0)
				point.x *= u
				point.y += 0.042*(1.0-u*u)*v
				point.z -= 0.024*smoothstep(-half+0.23,rear_base,z)*(1.0-u*u)*v
				row.append(point)
			rows.append(row)
		_grid(st,rows,Vector3.FORWARD if z==-half else Vector3.BACK)
	return _finish(st)

func _length_stations(start: float,finish: float,arches: bool=false) -> Array[float]:
	var cuts: Array[float] = [start,finish]
	var intervals := maxi(1,ceili((finish-start)/0.105))
	for i in range(1,intervals):
		cuts.append(lerpf(start,finish,float(i)/intervals))
	for profile in stations:
		var z: float = profile.x*half
		if z>start and z<finish:
			cuts.append(z)
	if arches:
		for center in [-axle,axle]:
			var z: float = center
			cuts.append(z-OPENING-0.020)
			cuts.append(z+OPENING+0.020)
			for step in range(25):
				cuts.append(z-cos(PI*float(step)/24.0)*OPENING)
	cuts.sort()
	var distinct: Array[float] = [cuts[0]]
	for i in range(1,cuts.size()):
		if cuts[i]-distinct[-1]>0.000025:
			distinct.append(cuts[i])
	return distinct

func _triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal: Vector3) -> void:
	var cross := (b-a).cross(c-a)
	if cross.length_squared()<0.000000000001:
		return
	var points := PackedVector3Array([a,b,c]) if cross.dot(normal)<0.0 else PackedVector3Array([a,c,b])
	var guide := normal.abs()
	for p in points:
		if guide.x>maxf(guide.y,guide.z):
			st.set_uv(Vector2(p.z,p.y))
		elif guide.y>guide.z:
			st.set_uv(Vector2(p.x,p.z))
		else:
			st.set_uv(Vector2(p.x,p.y))
		st.add_vertex(p)

func _grid(st: SurfaceTool,rows: Array[PackedVector3Array],normal: Vector3) -> void:
	for i in range(rows.size()-1):
		var a := rows[i]
		var b := rows[i+1]
		for j in range(a.size()-1):
			_triangle(st,a[j],b[j],a[j+1],normal)
			_triangle(st,a[j+1],b[j],b[j+1],normal)

func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _finish(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _sides() -> ArrayMesh:
	var st := _begin()
	var cuts := _length_stations(-half,half,true)
	for side in [-1.0,1.0]:
		var value := float(side)
		var rows: Array[PackedVector3Array] = []
		for z in cuts:
			var ring := PackedVector3Array()
			var top := shoulder(z)
			var bottom := arch_height(z)
			# Clip the rows at the opening while keeping the horizontal
			# panel sections aligned across the abrupt change in height.
			for v in ROWS:
				ring.append(skin(z,maxf(bottom,lerpf(SILL,top,v)),value))
			rows.append(ring)
		_grid(st,rows,Vector3.RIGHT*value)
	return _finish(st)

func _arch_lips() -> ArrayMesh:
	var st := _begin()
	var cuts := _length_stations(-half,half,true)
	for side in [-1.0,1.0]:
		var s := float(side)
		for center in [-axle,axle]:
			var c := float(center)
			var arc: Array[float] = cuts.filter(func(z: float) -> bool:
				return absf(z-c)<=OPENING+0.00002)
			for i in range(arc.size()-1):
				var p := skin(arc[i],arch_height(arc[i]),s)
				var q := skin(arc[i+1],arch_height(arc[i+1]),s)
				var lip := Vector3(-s*(TREAD_OUTSIDE+0.043),-0.012,0)
				var h := (p+q)*0.5-Vector3(0,WHEEL_CENTER_Y,c)
				var inward := Vector3(0,-h.y,-h.z).normalized()
				_triangle(st,p,q,p+lip,inward)
				_triangle(st,p+lip,q,q+lip,inward)
	return _finish(st)

func _decks() -> ArrayMesh:
	var st := _begin()
	var ranges := [Vector2(front_base,half)]
	if kind!="van":
		ranges.append(Vector2(-half,rear_base))
	for span in ranges:
		var rows: Array[PackedVector3Array] = []
		for z in _length_stations(span.x,span.y):
			var ring := PackedVector3Array()
			for i in range(13):
				ring.append(_deck(z,float(i)/6.0-1.0))
			rows.append(ring)
		_grid(st,rows,Vector3.UP)
	for side in [-1.0,1.0]:
		var s := float(side)
		var rows: Array[PackedVector3Array] = []
		for z in _length_stations(rear_base,front_base):
			var glass_edge := side_window(inverse_lerp(rear_base,front_base,z),0.0,s)
			rows.append(PackedVector3Array([glass_edge,skin(z,shoulder(z),s)]))
		_grid(st,rows,Vector3.UP)
	return _finish(st)

func _ends() -> ArrayMesh:
	var st := _begin()
	for end in [-1.0,1.0]:
		var z := float(end)*half
		var rows: Array[PackedVector3Array] = []
		for v in ROWS:
			var ring := PackedVector3Array()
			for i in range(13):
				var u := float(i)/6.0-1.0
				var top := _deck(z,u)
				var y := lerpf(SILL,top.y,v)
				var x := lerpf(skin(z,SILL,u).x,top.x,v)
				ring.append(Vector3(x,y,z))
			rows.append(ring)
		_grid(st,rows,Vector3.BACK*float(end))
	return _finish(st)

func _roof_skin(depth: float,normal: Vector3) -> ArrayMesh:
	var st := _begin()
	var rows: Array[PackedVector3Array] = []
	for j in range(17):
		var row := PackedVector3Array()
		for i in range(13):
			row.append(roof_point(float(j)/16.0,float(i)/6.0-1.0)+Vector3.DOWN*depth)
		rows.append(row)
	_grid(st,rows,normal)
	return _finish(st)

func _glass_strip(st: SurfaceTool,mapper: Callable,region: Rect2,guide: Vector3) -> void:
	var rows: Array[PackedVector3Array] = []
	var steps := maxi(2,ceili(region.size.x*12))
	for row in range(5):
		var strip := PackedVector3Array()
		for col in range(steps+1):
			var u := lerpf(region.position.x,region.end.x,float(col)/steps)
			var v := lerpf(region.position.y,region.end.y,float(row)/4.0)
			strip.append(mapper.call(u,v))
		rows.append(strip)
	_grid(st,rows,guide)

func _front_and_rear_glass(glass: SurfaceTool,frames: SurfaceTool,plane: Callable,guide: Vector3) -> void:
	_glass_strip(glass,plane,Rect2(-0.937,0.040,1.874,0.912),guide)
	for strip in [Rect2(-1,0,2,0.040),Rect2(-1,0.952,2,0.048),
			Rect2(-1,0.040,0.063,0.912),Rect2(0.937,0.040,0.063,0.912)]:
		_glass_strip(frames,plane,strip,guide)

func _glazing_and_frames() -> Dictionary:
	var glass := _begin()
	var frame := _begin()
	_front_and_rear_glass(glass,frame,windscreen,Vector3.BACK)
	if kind!="van":
		_front_and_rear_glass(glass,frame,_backlight,Vector3.FORWARD)
	var columns := [Vector2(0.0,0.102),Vector2(0.442,0.496),Vector2(0.948,1.0)]
	if kind=="hatch":
		columns[1] = Vector2(0.398,0.457)
	if kind=="van":
		columns = [Vector2(0.0,0.116),Vector2(0.929,1.0)]
	for side in [-1.0,1.0]:
		var s := float(side)
		var guide := Vector3.RIGHT*s
		var map := side_window.bind(s)
		_glass_strip(frame,map,Rect2(0,0,1,0.053),guide)
		_glass_strip(frame,map,Rect2(0,0.933,1,0.067),guide)
		for j in range(columns.size()):
			var column: Vector2 = columns[j]
			_glass_strip(frame,map,Rect2(column.x,0.053,column.y-column.x,0.88),guide)
			if j+1<columns.size():
				var after: Vector2 = columns[j+1]
				_glass_strip(glass,map,Rect2(column.y,0.053,after.x-column.y,0.88),guide)
	return {"ClearGlazing":_finish(glass),"ShapedWindowFrames":_finish(frame)}

func meshes() -> Dictionary:
	var key := str([kind,half,width,roof,axle])
	if mesh_cache.has(key):
		return mesh_cache[key]
	var built := {
		"CutWheelArchPanels":_sides(),
		"WheelHousingReturns":_arch_lips(),
		"CrownedDecks":_decks(),
		"FrontAndRearValances":_ends(),
		"CrownedRoof":_roof_skin(0.0,Vector3.UP),
		"Headliner":_roof_skin(0.028,Vector3.DOWN),
	}
	if kind=="van":
		built["CargoBody"] = _cargo_body()
	built.merge(_glazing_and_frames())
	mesh_cache[key] = built
	return built
