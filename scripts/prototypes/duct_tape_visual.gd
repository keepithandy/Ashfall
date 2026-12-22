@tool
extends MeshInstance3D

# Dimensions in metres; preserve the original pickup envelope.
const SEGMENTS := 96
static var shared_roll: ArrayMesh

func _ready() -> void:
	if shared_roll == null:
		shared_roll = _build_roll()
	mesh = shared_roll

func _build_roll() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cross section: outer tape, bevels, wound edges and cardboard bore.
	var profile := [
		Vector2(0.045, -0.0225), Vector2(0.045, 0.0225),
		Vector2(0.0435, 0.024), Vector2(0.021, 0.024),
		Vector2(0.018, 0.023), Vector2(0.018, -0.023),
		Vector2(0.021, -0.024), Vector2(0.0435, -0.024)
	]
	for i in range(SEGMENTS):
		var a := TAU * float(i) / SEGMENTS
		var b := TAU * float(i + 1) / SEGMENTS
		for k in range(profile.size()):
			var p: Vector2 = profile[k]
			var q: Vector2 = profile[(k + 1) % profile.size()]
			var n := Vector2(q.y - p.y, p.x - q.x).normalized()
			for j in [0, 1, 2, 0, 2, 3]:
				var t := a if j < 2 else b
				var v := p if j == 0 or j == 3 else q
				var radial := Vector3(cos(t), 0, sin(t))
				var shade := 0.97 + 0.03 * sin(t * 17.0)
				var color := Color(0.38, 0.40, 0.41)
				if k == 3 or k == 4 or k == 5:
					color = Color(0.48, 0.35, 0.23)
				elif k == 2 or k == 6:
					color = Color(0.32, 0.33, 0.34)
				st.set_color(color * Color(shade, shade, shade, 1.0))
				st.set_normal(radial * n.x + Vector3.UP * n.y)
				st.set_uv(Vector2(t / TAU, (v.y + 0.024) / 0.048))
				st.set_uv2(Vector2(float(k), v.x))
				st.add_vertex(radial * v.x + Vector3.UP * v.y)
	# A short lifted end, following the roll before curling outward.
	for i in range(12):
		for j in [0, 1, 2, 0, 2, 3]:
			var u := float(i + (1 if j >= 2 else 0)) / 12.0
			var t := 0.65 + u * 0.36
			var radial := Vector3(cos(t), 0, sin(t))
			var y := -0.022 if j == 0 or j == 3 else 0.022
			var radius := 0.04515 + 0.0025 * u * u
			st.set_normal(radial)
			st.set_color(Color(0.39, 0.41, 0.42))
			st.set_uv(Vector2(t / TAU, (y + 0.024) / 0.048))
			st.set_uv2(Vector2(0.0, radius))
			st.add_vertex(radial * radius + Vector3.UP * y)
	st.index()
	return st.commit()
