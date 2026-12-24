extends TestSuite
## The white room's bathroom and wardrobe, used the way a guest would.

const HERE := "Generated/Props/"


func _enter(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(21)
	_stand(at)
	await physics_frames(20)


func _stand(at: Vector3) -> void:
	game.player.place(Vector3(at.x, Building.elevation(21) + 0.03, at.z), 0.0, 0.0)


func _thing(id: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + id))


## The first thing in a prop whose prompt starts with some words.
func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words):
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func test_white_room_bath_mirror_is_one_age_ahead() -> void:
	await _enter(Vector3(12.6, 0, -3.5))
	var glass := _thing("BathMirror") as WhiteRoomBathMirror
	var room := WhiteRoom.of(glass)
	equal(room.age, WhiteRoom.ARRIVED, "age on arrival")
	equal(glass.ahead, WhiteRoom.DINNER, "age in the glass")
	var robe := glass._things[0]
	check(robe.node.visible or not glass.drawing(), "the glass does not show the robe")
	equal(robe.places[0].collision_layer, 0, "the robe can be touched before it is here")
	await use(_find(glass, "Look in the mirror"), "the mirror")
	equal(game.player.station, _find(glass, "Look"), "station in use")
	await wait_until(func() -> bool: return room.age == WhiteRoom.DINNER, 12.0, "the table to be laid")
	await press(&"leave")
	_stand(Vector3(9.0, 0, 2.2)) # Away from the glass, with the robe out of view.
	game.player.yaw = PI / 2.0
	await wait_until(func() -> bool: return glass.shown == WhiteRoom.DINNER and glass.ahead == WhiteRoom.ABED, 6.0, "the room to catch up")
	check(robe.node.visible and robe.places[0].enabled, "the robe is not on its hook")
	var chair := glass._things[3]
	check(not chair.places[0].enabled and chair.solid.collision_layer == 0, "the chair is here too early")
	room.set_age(WhiteRoom.SLAB)
	await wait_until(func() -> bool: return glass.shown == WhiteRoom.SLAB, 6.0, "the last age")
	check(chair.places[0].enabled, "no chair by the bath")
	await wait_until(func() -> bool: return glass.ahead == WhiteRoomBathMirror.NEW, 6.0, "the glass to be new again")


func test_white_room_bath_shave_and_wash() -> void:
	await _enter(Vector3(12.85, 0, -3.9))
	var vanity := _thing("BathVanity")
	var glass := _thing("BathMirror") as WhiteRoomBathMirror
	await use(_find(vanity, "Shave"), "the razor")
	check(glass.shaving and game.player.station != null, "not shaving")
	await get_tree().create_timer(0.3).timeout
	for i: int in WhiteRoomBathMirror.STROKES:
		await press(&"fire")
		await physics_frames(3)
	equal(glass.strokes, WhiteRoomBathMirror.STROKES, "strokes")
	await press(&"leave")
	await physics_frames(3)
	await get_tree().create_timer(0.6).timeout
	check(not glass.shaving and game.player.station == null, "still shaving")
	_stand(Vector3(12.0, 0, -3.9))
	var told: Array[StringName] = []
	WhiteRoom.of(glass).news.connect(func(what: StringName, _about: Dictionary) -> void: told.append(what))
	await use(_find(vanity, "Wash your face"), "the basin")
	await wait_until(func() -> bool: return &"washed" in told, 5.0, "the wash")
	_stand(Vector3(12.6, 0, -3.9))
	await use(_find(vanity, "Use the soap"), "the soap")
	equal(vanity.call(&"more"), 1, "washes")


func test_white_room_bath_fills_and_drains() -> void:
	await _enter(Vector3(11.4, 0, -0.6))
	var tub := _thing("BathTub")
	await use(_find(tub, "Run a bath"), "the lever")
	check(tub.get(&"running"), "no water")
	tub._process(60.0)
	check(not tub.get(&"running") and float(tub.get(&"level")) == 1.0, "the bath should stop at the line")
	var seat := tub.get_node(^"Seat1") as Seat
	_stand(Vector3(13.6, 0, -1.3))
	await look_at_point(Vector3(13.2, Building.elevation(21) + 0.5, -1.0))
	equal(game.player.target, seat, "looking at the bath")
	seat.use(game.player)
	equal(game.player.seat, seat, "in the bath")
	game.player.stand()
	var saved: Variant = tub.call(&"capture")
	_find(tub, "Open the drain").use(game.player)
	tub._process(60.0)
	equal(float(tub.get(&"level")), 0.0, "level after draining")
	tub.call(&"restore", saved)
	equal(float(tub.get(&"level")), 1.0, "level after restoring")


func test_white_room_bath_wardrobe() -> void:
	await _enter(Vector3(3.3, 0, 2.4))
	var gowns := _thing("BathGowns")
	await use(_find(gowns, "Put on"), "the gowns")
	equal(WhiteRoomBathRobe.worn(gowns), "gown_1", "worn")
	_stand(Vector3(9.0, 0, 0.4))
	await use(_find(_thing("BathRobes"), "Put on"), "the bath robe")
	check(WhiteRoomBathRobe.worn(gowns).begins_with("bath_"), "one robe should replace the other")
	_find(_thing("BathRobes"), "Hang up").use(game.player)
	equal(WhiteRoomBathRobe.worn(gowns), "", "worn after hanging it up")
	_stand(Vector3(2.95, 0, 1.95))
	var chest := _thing("BathChest")
	await use(_find(chest, "Open the top drawer"), "the drawer")
	await get_tree().create_timer(0.7).timeout
	await use(_find(chest, "Try on a pair"), "the spectacles")
	equal(chest.get(&"wearing"), 0, "spectacles worn")
	_find(chest, "Take the shoe horn").use(game.player)
	check(Hands.has(chest, "white_room_shoe_horn"), "no shoe horn in hand")


func test_white_room_bath_everything_answers() -> void:
	await _enter(Vector3(11.0, 0, 1.8))
	for age: int in 4:
		WhiteRoom.of(game.floors).set_age(age)
		await physics_frames(4)
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			if not String(prop.name).begins_with("Bath"):
				continue
			for node: Node in prop.find_children("*", "Interactable", true, false):
				var thing := node as Interactable
				if not thing.enabled or thing.collision_layer == 0:
					continue
				check(not thing.prompt.is_empty(), "%s: something has no words" % prop.name)
				thing.use(game.player)
				if thing is ActivityStation:
					(thing as ActivityStation).leave()
				game.player.stand()
				if game.player.station != null:
					game.player.station.leave()
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(4.0).timeout
	await game.floors.load_floor(1)
	equal(game.player.get_node_or_null(WhiteRoomBathRobe.WORN), null, "the robe stays on the floor it belongs to")
