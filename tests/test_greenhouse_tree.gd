extends TestSuite
## The great tree, the ivy and the other big growth of the greenhouse.

const FOLDER := "res://game/props/generated/greenhouse_"


func test_greenhouse_tree_leaves_the_walkways_free() -> void:
	var shape := GreatTreeShape.grown()
	for bough: Array in shape.leaves:
		check(not bough.is_empty(), "a bough has no leaves")
		for place: Transform3D in bough:
			check(not GreatTreeShape.blocked(place.origin, 0.2), "leaves over a walkway at %s" % place.origin)
	for point: Vector3 in shape.wood.get_faces():
		if point.y > 0.6 and Vector2(point.x, point.z).length() > 1.4:
			check(not GreatTreeShape.blocked(point) or point.y < 2.2, "wood over a walkway at %s" % point)
	check(shape.wood_triangles < 24000, "the wood has %d triangles" % shape.wood_triangles)


func test_greenhouse_tree_can_be_heard_and_searched() -> void:
	await start_game()
	var player := game.player
	var tree := await _add("great_tree")
	var ear := tree.get_node(^"Listen0") as PropStation
	player.place(tree.global_position + Vector3(0, 0, 2.0), 0.0, 0.0)
	ear.use(player)
	equal(player.station, ear, "station in use")
	equal(tree.get(&"listened"), 1, "times listened")
	var eye := tree.to_local(ear.view.global_position)
	check(eye.z > 0.7 and eye.z < 1.4, "the ear is at %s" % eye)
	ear.leave()
	var hollow := _handle(tree, "Reach in")
	hollow.use(player)
	check(Hands.has(tree, "greenhouse_keepsake"), "nothing came out")
	equal(tree.get(&"taken"), 1, "things taken")
	(Hands.of(player).item.on_use as Callable).call(player)
	Hands.of(player).discard()
	hollow.use(player)
	equal(Hands.of(player).item, null, "in hand after a second try")
	var state: Dictionary = JSON.parse_string(JSON.stringify(tree.call(&"capture")))
	tree.call(&"restore", state)
	hollow.use(player)
	equal(Hands.of(player).item, null, "in hand after a restore")
	for number: int in 8: # Each is a new visit.
		Garden.of(tree).visits += 1
		hollow.use(player)
		if number < 7:
			(Hands.of(player).item.on_use as Callable).call(player)
			Hands.of(player).discard()
	equal(Hands.of(player).item, null, "in hand once the hollow is empty")
	_handle(tree, "Trace the letters").use(player)
	check(Captions.showing(tree).begins_with("I.V.Y."), "the carving says nothing")


func test_greenhouse_tree_things_can_be_pointed_at() -> void:
	await start_game()
	var player := game.player
	var tree := await _add("great_tree")
	tree.global_position = Vector3(0, 60, 0)
	var stage := StaticBody3D.new()
	game.floors.floor_root.add_child(stage)
	stage.global_position = tree.global_position
	Blocks.add_shape(stage, "Ground", Vector3(8, 0.2, 8), Vector3.DOWN * 0.1)
	for spot: Array in [[0.0, "Reach in", GreatTreeShape.HOLLOW.x, GreatTreeShape.HOLLOW.y, 1.75], [4.0, "Trace the letters", 0.0, GreatTreeShape.HEART.y + 0.17, 1.85],
			[0.0, "Listen", 1.4, 1.7, 2.4], [4.0, "Listen", 2.0, 5.6, 1.85], [8.0, "Listen", 3.0, 9.6, 1.85]]:
		stage.position.y = tree.position.y + float(spot[0])
		var way := Vector3(sin(spot[2]), 0, cos(spot[2]))
		player.place(tree.global_position + way * float(spot[4]) + Vector3.UP * (float(spot[0]) + 0.02), 0.0, 0.0)
		await physics_frames(3)
		await look_at_point(tree.global_position + GreatTreeShape.skin(spot[2], spot[3]))
		await get_tree().process_frame
		await physics_frames(3)
		equal(player.target.prompt if player.target != null else "nothing", spot[1], "looking at the tree from floor %d" % int(spot[0]))


func test_greenhouse_ivy_grows_between_visits() -> void:
	await start_game()
	var ivy := await _add("ivy")
	Garden.of(ivy).visits = 3
	ivy.call(&"regrow")
	equal(ivy.call(&"stage"), 3, "stage on the third visit")
	var before: float = ivy.call(&"reach")
	var can := Held.new(&"greenhouse_can", "Watering can")
	can.data["water"] = 1.0
	Hands.of(game.player).take(can)
	var leaf := ivy.find_children("*", "Interactable", true, false)[0] as Interactable
	leaf.use(game.player)
	leaf.use(game.player)
	equal(can.data["water"], 0.5, "water left")
	equal(ivy.get(&"waterings"), 1, "waterings that count")
	equal(ivy.call(&"reach"), before, "length while watched")
	var state: Dictionary = JSON.parse_string(JSON.stringify(ivy.call(&"capture")))
	Garden.of(ivy).visits = 4
	ivy.call(&"restore", state)
	equal(ivy.call(&"stage"), 5, "stage on the visit after watering")
	check(ivy.call(&"reach") > before, "the ivy did not grow")
	Garden.of(ivy).visits = 40
	ivy.call(&"regrow")
	equal(ivy.call(&"stage"), 12, "last stage")


func test_greenhouse_palms_and_vines_grow() -> void:
	for kind: String in ["palm", "palm_tub", "vines", "rail_vine"]:
		var prop := (load(FOLDER + kind + ".tscn") as PackedScene).instantiate() as Prop
		if "blooms" in prop:
			prop.set(&"blooms", true)
		add_child(prop)
		var triangles := 0
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			if node.name != "Model" and not node.name.begins_with("Box"):
				triangles += floori((node as MeshInstance3D).mesh.get_faces().size() / 3.0)
		check(triangles > 500 and triangles < 4500, "%s has %d triangles" % [kind, triangles])
		prop.queue_free()


func _add(kind: String) -> Prop:
	var prop := (load(FOLDER + kind + ".tscn") as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	await physics_frames(2)
	return prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	return null
