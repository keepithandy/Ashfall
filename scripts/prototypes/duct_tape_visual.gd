@tool
extends MeshInstance3D

func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(64):
		var a := TAU * float(i) / 64.0
		var b := TAU * float(i + 1) / 64.0
		for band in [[0.045, -0.024, 0.045, 0.024, 0], [0.018, 0.024, 0.018, -0.024, 1], [0.045, 0.024, 0.018, 0.024, 2], [0.018, -0.024, 0.045, -0.024, 3]]:
			var points: Array[Vector3] = []
			for p in [[band[0], band[1], a], [band[2], band[3], a], [band[2], band[3], b], [band[0], band[1], b]]:
				points.append(Vector3(p[0] * cos(p[2]), p[1], p[0] * sin(p[2])))
			for j in [0, 1, 2, 0, 2, 3]:
				var p := points[j]
				var radial := Vector3(p.x, 0, p.z).normalized()
				var normal := radial if band[4] == 0 else (-radial if band[4] == 1 else (Vector3.UP if band[4] == 2 else Vector3.DOWN))
				st.set_normal(normal)
				st.set_color(Color(0.48, 0.35, 0.22) if band[4] == 1 or (band[4] >= 2 and p.length_squared() < 0.001) else Color(0.43, 0.45, 0.46))
				st.add_vertex(p)
	mesh = st.commit()
