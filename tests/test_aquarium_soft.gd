extends TestSuite
## The jelly columns, the octopus and the animals behind the portholes.

var _made: Array[Node] = []


func test_aquarium_soft_columns_sing() -> void:
	var column := _put("aq_jelly_column", {"jelly": "sea_nettle", "note": 3}) as JellyColumn
	column.touch()
	check(column.ringing, "a touched column rings")
	_run(column, 60)
	check(column.level > 0.9, "it swells")
	var saved: Variant = JSON.parse_string(JSON.stringify(column.capture()))
	column.touch()
	_run(column, 80)
	equal(column.level, 0.0, "loudness after hushing")
	column.restore(saved)
	check(column.ringing, "it still rings after coming back")
	column.sing(1.0)
	equal(column.positions().size(), 3, "jellies in a nettle column")
	_clear()


func test_aquarium_soft_lullaby_wants_its_last_note() -> void:
	var columns: Array[JellyColumn] = []
	for i: int in 7:
		columns.append(_put("aq_jelly_column", {"note": i}) as JellyColumn)
	var console := _put("aq_jelly_console") as JellyConsole
	check(Tank.find(self, "jellies") != null, "the columns have a tank for the lighting desk")
	equal(columns[0].tank, Tank.find(self, "jellies"), "the columns' tank")
	console.turn_dial()
	equal(console.setting, 1, "dial after one turn")
	_run(console, 40)
	console.turn_dial()
	for i: int in 2400:
		console._process(0.05)
		if console.setting == 0:
			break
	equal(console.setting, 0, "the dial goes back by itself")
	check(console.owed, "the last note is still owed")
	var last: Array = JellyConsole.LULLABY.back()
	check(last[0] != JellyConsole.MISSING, "the written tune does not end at home")
	var saved: Variant = JSON.parse_string(JSON.stringify(console.capture()))
	console.owed = false
	console.restore(saved)
	check(console.owed, "owed after coming back")
	console._choose(JellyConsole.MISSING)
	console._play_by_hand()
	check(not console.owed, "the player can finish it")
	_clear()


func test_aquarium_soft_octopus_opens_the_jar() -> void:
	var tank := _put("aq_tank", {"tank_id": "den"}) as Tank
	var her := Prospera.find(self)
	check(her != null and her.tank == tank, "she lives in the den")
	her.take_jar()
	for i: int in 2400:
		her._process(0.05)
		tank._process(0.05)
		if her.jar == "open":
			break
	equal(her.jar, "open", "the jar")
	check(tank.water.has_point(her.positions()[0]), "she stays in the water")
	for i: int in ArmShapes.JOINTS * Prospera.ARMS:
		check(tank.water.grow(0.02).has_point(her._joints[i]), "joint %d is out of the water" % i)
	var saved: Variant = JSON.parse_string(JSON.stringify(her.capture()))
	her.restore(saved)
	equal(her.jar, "shelf", "the jar on the next visit")
	her.jar = "tank"
	her.restore(JSON.parse_string(JSON.stringify(her.capture())))
	equal(her.jar, "open", "a jar left with her")
	check(her.lid_out, "its lid is outside")
	_clear()


func test_aquarium_soft_jar_goes_by_hand() -> void:
	await start_game()
	var root := game.floors.floor_root
	var tank := _put("aq_tank", {"tank_id": "den"}, root) as Tank
	var shelf := _put("aq_puzzle_jar", {}, root) as Prop
	var slot := _put("aq_den_slot", {}, root) as Prop
	shelf.global_position = game.player.global_position + Vector3(0, 0, -0.95)
	slot.global_position = shelf.global_position + Vector3(0.6, 0, 0)
	await physics_frames(20)
	await use(shelf.get_node(^"Shelf") as Interactable, "the jar")
	check(Hands.has(self, "puzzle_jar"), "the player holds the jar")
	await use(slot.get_node(^"Slot") as Interactable, "the slot")
	check(not Hands.has(self, "puzzle_jar"), "the jar has left the player's hands")
	var her := Prospera.find(self)
	equal(her.jar, "tank", "where the jar is")
	her.jar = "open"
	her._leave_lid()
	await physics_frames(3)
	var lid := tank.find_children("*", "RigidBody3D", false, false)
	equal(lid.size(), 1, "lids on the floor")
	Hands.of(game.player).take(PuzzleJar.held_lid())
	await physics_frames(2)
	await use(shelf.get_node(^"Shelf") as Interactable, "the shelf")
	check(not Hands.has(self, "jar_lid"), "the lid is back on the shelf")
	_clear()
	await clean_up()


func test_aquarium_soft_octopus_goes_out_and_comes_back() -> void:
	_put("aq_tank", {"tank_id": "den"})
	var her := Prospera.find(self)
	var spot := _put("aq_prospera_out", {"place": "sink", "height": 0.9, "trail": [[8.5, -2.7], [10.0, -3.0]]}) as ProsperaOut
	check(not spot.is_out, "nothing shows at first")
	her.go_out(0)
	check(spot.is_out, "an arm shows while she is out")
	equal(her.positions().size(), 0, "octopuses to see in the tank")
	var saved: Variant = JSON.parse_string(JSON.stringify(her.capture()))
	her.go_out(-1)
	check(not spot.is_out, "she can come back")
	for i: int in 12: # Never twice running.
		her.restore(saved)
		await get_tree().process_frame
		equal(her.away, -1, "where she is on the visit after")
	_clear()


func test_aquarium_soft_porthole_animals() -> void:
	for id: String in ["anglerfish", "gulper_eel", "vampire_squid"]:
		var tank := _put("aq_tank", {"tank_id": id}) as Tank
		var animal := tank.find_children("*", "DeepAnimal", false, false)[0] as DeepAnimal
		equal(animal.species, id, "the animal in " + id)
		var diet: Array = SeaLife.species()[id].diet
		tank.feed(StringName(String(diet[0])), animal.at + Vector3(0.1, 0.35, -0.1))
		for i: int in 900:
			tank._process(0.05)
			animal._live(0.05)
			if tank.morsels.is_empty():
				break
			check(tank.water.has_point(animal.at), id + " stays in its tank")
		check(tank.morsels.is_empty(), id + " eats")
		tank.startle(animal.at)
		animal._live(0.05)
		check(animal.fright > 0.0, id + " can be startled")
	_clear()


func _put(kind: String, values := {}, parent: Node = self) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	for key: String in values:
		made.set(key, values[key])
	parent.add_child(made)
	_made.append(made)
	return made


func _run(node: Node, frames: int) -> void:
	for i: int in frames:
		node._process(0.05)


func _clear() -> void:
	for node: Node in _made:
		node.free()
	_made.clear()
