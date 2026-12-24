extends CasinoSuite


func test_zz_count() -> void:
	await enter("PoolBasin")
	var sums := {}
	for prop: Node in game.floors.floor_root.get_node("Generated/Props").get_children():
		if not String(prop.name).begins_with("Pool"):
			continue
		var n := 0
		for v: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			if (v as Node3D).is_visible_in_tree():
				var m := v as MeshInstance3D
				n += m.mesh.get_surface_count() if m != null and m.mesh != null else 1
		sums[String(prop.name)] = n
	FileAccess.open("/tmp/count.json", FileAccess.WRITE).store_string(JSON.stringify(sums))
