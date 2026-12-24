extends CasinoSuite


func test_casino_vows_tmp() -> void:
	var first := await enter("VowsFoyerCart") as Node3D
	var rows: Array = []
	for prop: Node in first.get_parent().get_children():
		if not String(prop.name).begins_with("Vows"):
			continue
		var tris := 0
		var draws := 0
		for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = null
			var times := 1
			if node is MeshInstance3D:
				mesh = (node as MeshInstance3D).mesh
			elif node is MultiMeshInstance3D:
				mesh = (node as MultiMeshInstance3D).multimesh.mesh
				times = (node as MultiMeshInstance3D).multimesh.instance_count
			if mesh == null:
				draws += 1
				continue
			draws += mesh.get_surface_count()
			for i: int in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(i)
				var index: Variant = arrays[Mesh.ARRAY_INDEX]
				tris += times * (((index as PackedInt32Array).size() if index != null and (index as PackedInt32Array).size() > 0 else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3)
		rows.append([tris, draws, prop.name])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows.slice(0, 30):
		print("TMP ", row)
	for name_: String in ["VowsFoyerCart", "VowsChapelCamera"]:
		var prop := await enter(name_)
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var one := node as MeshInstance3D
			for i: int in one.mesh.get_surface_count():
				var points := one.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array
				var box_ := AABB(points[0], Vector3.ZERO)
				for point: Vector3 in points:
					box_ = box_.expand(point)
				print("TMP ", name_, " ", i, " ", points.size(), " ", box_, " ", one.visible)
	var cover := PackedVector2Array()
	for i: int in 41:
		var turn := deg_to_rad(4.0 + 172.0 * i / 40.0)
		cover.append(Vector2(cos(turn), sin(turn)) * 1.215)
	cover.append_array(PackedVector2Array([Vector2(-0.72, 0.52), Vector2(-0.42, -0.02), Vector2(0.42, -0.02), Vector2(0.72, 0.52)]))
	print("TMP cover ", Geometry2D.triangulate_polygon(cover).size())
