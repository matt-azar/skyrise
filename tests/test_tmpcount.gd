extends TestSuite
func test_tmpcount() -> void:
	await start_game()
	await game.floors.load_floor(44)
	await physics_frames(5)
	var total := 0
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(node.name).begins_with("Kitchen"): continue
		var here := 0
		var big := ""
		for one: Node in node.find_children("*", "MeshInstance3D", true, false):
			var mesh := (one as MeshInstance3D).mesh
			if mesh != null and (one as MeshInstance3D).is_visible_in_tree():
				var n := mesh.get_faces().size() / 3
				here += n
				if n > 1400: big += " %d" % n
		total += here
		if here > 1500: printerr("TRI ", node.name, " ", here, " |", big)
	printerr("TRI total ", total)
	check(false, "x")
