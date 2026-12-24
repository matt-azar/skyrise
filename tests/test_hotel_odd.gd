extends TestSuite
## Rooms 2508 and 2513, used the way a guest would.

const HERE := "Generated/Props/"


func _enter(at: Vector3, room: String) -> void:
	await start_game()
	await game.floors.load_floor(25)
	Hotel.of(game.floors).unlock(room)
	game.player.place(Vector3(at.x, Building.elevation(25) + 0.03, at.z))
	await physics_frames(30)


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + path))


## The first thing in a prop whose prompt starts with some words.
func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words):
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func test_hotel_odd_motel_morning() -> void:
	await _enter(Vector3(12.3, 0, 5.6), "2508")
	var motel := _thing("OddMotel") as HotelMotel
	check(motel.awake, "the morning should be awake with someone in the room")
	var player := game.player
	player.place(Vector3(14.75, player.global_position.y, 5.2))
	await physics_frames(3)
	await use(_find(motel, "Open the blinds"), "the blinds")
	equal(motel.blinds, HotelMotel.Blinds.OPEN, "blinds")
	motel.send_truck()
	await physics_frames(5)
	check(motel._truck.visible, "no truck")
	player.place(Vector3(14.1, player.global_position.y, 7.9))
	await physics_frames(3)
	await use(_find(_thing("OddQuarters"), "Take"), "the quarters")
	check(Hands.has(player, "quarter"), "no quarter in hand")
	player.place(Vector3(11.75, player.global_position.y, 3.95))
	await physics_frames(3)
	var bed := _thing("OddBed") as HotelMotelBed
	await use(_find(bed, "Put in"), "the coin box")
	await wait_until(func() -> bool: return bed.left > 0.0, 4.0, "the bed to shake")
	var tv := _thing("OddTv") as HotelMotelTv
	_find(tv, "Turn on").use(player)
	for i: int in 5:
		_find(tv, "Change").use(player)
		await physics_frames(8)
	check(tv.on and tv.channel == 0, "five turns of the dial should come round")


func test_hotel_odd_forest_night() -> void:
	await _enter(Vector3(-13.4, 0, 10.6), "2513")
	var forest := _thing("OddForest") as HotelForest
	check(forest.awake, "the forest should be awake")
	await use(_find(forest, "Light the fire"), "the fire")
	check(forest.fire_lit, "the fire did not light")
	_find(forest, "Take the lantern").use(game.player)
	check(Hands.has(forest, "lantern"), "no lantern")
	_find(forest, "Push the branches").use(game.player)
	for i: int in 3:
		forest.whistle()
	forest._is_watched(Vector3.ZERO, 0.5)
	game.player.yaw = PI / 2.0 + PI
	await wait_until(func() -> bool: return forest.owl_here, 4.0, "the owl")
	forest.still_for = 6.0
	var before := _nearest_fly(forest)
	await physics_frames(150)
	check(_nearest_fly(forest) < maxf(before, 1.8), "fireflies should come to someone who is still")
	var saved: Variant = forest.capture()
	forest.restore({})
	check(not forest.fire_lit, "the fire should be out")
	forest.restore(saved)
	check(forest.fire_lit and forest.branches_open, "the forest forgot")


func _nearest_fly(forest: HotelForest) -> float:
	var best := INF
	for at: Vector3 in forest._fly_at:
		best = minf(best, at.distance_to(forest.eyes()))
	return best


func test_hotel_odd_lying_down() -> void:
	await _enter(Vector3(-15.6, 0, 12.6), "2513")
	var forest := _thing("OddForest") as HotelForest
	for words: String in ["Lie down", "Lie down in the tent"]:
		for node: Node in forest.find_children("*", "HotelOddLying", true, false):
			var bed := node as HotelOddLying
			if bed.prompt != words:
				continue
			bed.use(game.player)
			equal(game.player.station, bed, "lying down")
			await get_tree().create_timer(0.9).timeout
			await press(&"forward")
			await physics_frames(3)
			equal(game.player.station, null, "walking should get up from: " + words)
