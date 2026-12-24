extends CasinoSuite


func test_zz_back_count() -> void:
	await enter("BackCage")
	var rows: Array[Array] = []
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not prop.name.begins_with("Back"):
			continue
		var count := 0
		var draws := 0
		for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh if node is MeshInstance3D else (node as MultiMeshInstance3D).multimesh.mesh if node is MultiMeshInstance3D else null
			if mesh == null:
				draws += 1
				continue
			var many := (node as MultiMeshInstance3D).multimesh.instance_count if node is MultiMeshInstance3D else 1
			draws += mesh.get_surface_count()
			count += mesh.get_faces().size() / 3 * many
		rows.append([count, draws, prop.name])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows:
		print("COUNT ", row)
	for c: Node in game.floors.floor_root.get_node(^"Generated/Props/BackLamp").get_children():
		print("COUNT ", c, c.get(&"mesh"), c.get(&"position"), c.get(&"visible"))
	check(false, "see above")
