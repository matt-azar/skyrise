extends TestSuite
## The 1980s office and its archive as one floor: that its parts find each other.


func test_everything_is_connected() -> void:
	var player := (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	var plan := (load("res://floors/office80/generated.tscn") as PackedScene).instantiate() as Node3D
	add_child(plan)
	await get_tree().process_frame
	await get_tree().process_frame
	var letters: Array[String] = []
	var extensions: Array[String] = []
	var shelves: Array[String] = []
	for prop: Node in plan.get_node(^"Props").get_children():
		match prop.scene_file_path.get_file().get_basename():
			"office80_tube_station":
				check(not prop.get(&"letter") in letters, "two tube stations %s" % prop.get(&"letter"))
				letters.append(prop.get(&"letter"))
			"office80_phone":
				check(not prop.get(&"extension") in extensions, "two phones %s" % prop.get(&"extension"))
				extensions.append(prop.get(&"extension"))
			"office80_stack":
				var place := "%d %s" % [prop.get(&"aisle"), prop.get(&"bay")]
				check(not place in shelves, "two shelves " + place)
				shelves.append(place)
			"office80_slide_projector":
				var aim: Dictionary = prop.call(&"aim_report")
				check(aim.good, "the slide projector misses its screen: %s" % aim)
	equal(letters.size(), 7, "tube stations")
	# The card catalog sends people to these. The rolling shelves are aisle 8.
	for aisle: int in [1, 2, 3, 4, 5, 6, 7]:
		for bay: String in ["A", "G"]:
			check("%d %s" % [aisle, bay] in shelves, "no shelf for aisle %d, bay %s" % [aisle, bay])
	check("9 A" in shelves, "no aisle that is not on the plan")
	plan.queue_free()
	player.queue_free()
	await get_tree().process_frame
