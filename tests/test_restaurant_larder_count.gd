extends RestaurantSuite


func test_restaurant_larder_count() -> void:
	await enter("LarderOysters")
	await get_tree().create_timer(1.0).timeout
	var all := 0
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not String(prop.name).begins_with("Larder"):
			continue
		var sum := 0
		var still := 0
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh == null:
				continue
			var here := 0
			for i: int in mesh.get_surface_count():
				var s := mesh.surface_get_arrays(i)
				here += ((s[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if s[Mesh.ARRAY_INDEX] != null else (s[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			sum += here
			if node.owner != null:
				still += here
		all += sum
		print("COUNT %7d %7d %s" % [sum, still, prop.name])
	print("COUNT %d all" % all)
