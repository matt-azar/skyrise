extends TestSuite
## Pip's rooms in the Merrow House, used the way a player would.

const LEVEL := 67


func test_haunted_nursery_hide_and_seek() -> void:
	var post := await _go_to("NurseryPost", Vector3(0, 0, 1.2)) as HauntedHideSeek
	if post == null:
		return
	var there := HauntedHouse.of(post)
	var news: Array[StringName] = []
	there.news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	(post.find_children("*", "PropStation", true, false)[0] as PropStation).use(game.player)
	equal(post.state, HauntedHideSeek.State.COUNTING, "state while counting")
	await get_tree().create_timer(1.3).timeout
	post.peek()
	check(post._count < 0.0, "peeking did not start the count again")
	for one: HauntedHideaway in post.places(): # As they are left after a search.
		one.look()
	post.start_search()
	equal(post.state, HauntedHideSeek.State.SEEKING, "state after counting")
	check(not post.places().any(func(one: HauntedHideaway) -> bool: return one.is_open), "she hides somewhere that stands open")
	await get_tree().create_timer(0.6).timeout
	equal(game.player.station, null, "station after counting")
	equal(post.hidden.room, "nursery", "where she hides first")
	var wrong := post.places().filter(func(one: HauntedHideaway) -> bool: return one != post.hidden)
	(wrong[0] as HauntedHideaway).look()
	equal(post.found, 0, "times found after looking in the wrong place")
	for turn: int in 3:
		if turn > 0:
			post.start_search()
			equal(post.hidden.room, ["nursery", "bathroom", "dolls"][turn], "where she hides")
		var place := post.hidden
		place.look()
		equal(post.found, turn + 1, "times found")
	check(not there.is_rested("pip"), "Pip left before saying goodbye")
	await wait_until(func() -> bool: return there.is_rested("pip"), 25.0, "Pip to be content")
	equal([news.count(&"pip_hides"), news.count(&"pip_found")], [3, 3], "news of the game")
	post.start_search()
	check(post.hidden != null, "she would not play again")


func test_haunted_nursery_every_place_opens() -> void:
	var post := await _go_to("NurseryPost", Vector3(0, 0, 1.2)) as HauntedHideSeek
	if post == null:
		return
	var rooms: Array[String] = []
	for node: Node in get_tree().get_nodes_in_group(HauntedHideaway.GROUP):
		var place := node as HauntedHideaway
		rooms.append(place.room)
		place.look()
		check(place.is_open, place.spot + " did not open")
	equal([rooms.count("nursery"), rooms.count("bathroom"), rooms.count("dolls")], [5, 2, 1], "hiding places in each room")


func test_haunted_nursery_toys() -> void:
	var horse := await _go_to("NurseryHorse", Vector3(1.0, 0, 0))
	if horse == null:
		return
	var saddle := horse.find_children("*", "Seat", true, false)[0] as Seat
	saddle.use(game.player)
	equal(game.player.seat, saddle, "seat in use")
	await get_tree().create_timer(0.4).timeout
	game.player.stand()
	var jack := _prop("NurseryJack") as HauntedJackBox
	jack.pop()
	check(jack.is_out, "he is still in his box")
	var blocks := _prop("NurseryBlocks") as HauntedAlphabet
	blocks.tumble()
	for call: Array in [["NurseryTop", "spin"], ["NurseryTrain", "wind"], ["NurseryMobile", "wind"], ["NurseryMarbles", "go"], ["NurseryPhone", "answer"], ["NurseryTheater", "play"]]:
		_prop(call[0]).call(call[1])
	await get_tree().create_timer(1.5).timeout
	check((_prop("NurseryTop") as HauntedTop).speed > 0.0, "the top is not spinning")
	check((_prop("NurseryTrain") as HauntedTrain).spring > 0.0, "the train is not running")
	equal((_prop("NurseryPhone") as HauntedToyPhone).calls, 1, "calls answered")
	check((_prop("NurseryTheater") as HauntedToyTheater).is_playing, "the play has not begun")
	var board := _prop("NurseryChalkboard") as HauntedChalkboard
	board.draw(Vector2(0.2, 0.2), true)
	board.draw(Vector2(0.5, 0.6))
	equal(board.strokes.size(), 1, "strokes on the board")
	board.rub_out()
	equal(board.strokes.size(), 0, "strokes after rubbing out")


func test_haunted_nursery_dolls() -> void:
	var party := await _go_to("NurseryDollsTea", Vector3(0, 0, 2.4)) as HauntedTeaParty
	if party == null:
		return
	check(not party.is_moved, "your place is free already")
	_handle(party, "Ask her to move").use(game.player)
	check(party.is_moved, "she would not move")
	var chair := party.get_node(^"Seat1") as Seat
	chair.use(game.player)
	equal(game.player.seat, chair, "seat at the table")
	party.pour()
	await wait_until(func() -> bool: return party._full[4], 12.0, "your tea")
	_handle(party, "Drink your tea").use(game.player)
	check(not party._full[4], "the cup is still full")
	game.player.stand()
	var bench := _prop("NurseryDollsHospital") as HauntedDollHospital
	for words: String in ["Fit an arm", "Fit a glass eye", "Try a wig"]:
		_handle(bench, words).use(game.player)
	var saved: Variant = bench.capture()
	check(bench.fitted.arm and bench.fitted.wig == 0 and not String(bench.fitted.eye).is_empty(), "the patient is not whole: %s" % bench.fitted)
	bench.restore(saved)
	var writer := _prop("NurseryDollsWriter") as HauntedAutomaton
	writer.write()
	equal(writer.written, 1, "lines written")
	(_prop("NurseryDollsPocket") as HauntedDummy).ask(3)
	var shelf := _prop("NurseryDollsShelf1") as HauntedDollShelf
	equal(shelf.dolls.size(), 15, "dolls on the big shelves")


func test_haunted_nursery_dollhouse_follows_you() -> void:
	var small := await _go_to("NurseryDollsMiniature", Vector3(0, 0, -1.6)) as HauntedMiniature
	if small == null:
		return
	await wait_until(func() -> bool: return small.is_built, 8.0, "the dollhouse to be furnished")
	await get_tree().create_timer(0.5).timeout
	var at := small.to_local(small._figure.global_position)
	var wanted := game.player.global_position * HauntedMiniature.SCALE
	check(Vector2(at.x - wanted.x, at.z - wanted.z).length() < 0.03, "the figure stands at %s, not %s" % [at, wanted])
	var station := small.find_children("*", "PropStation", true, false)[0] as PropStation
	station.use(game.player)
	for storey: int in 4:
		small.choose(storey)
		equal(small.chosen, storey, "storey lifted")
	await press(&"leave")


func test_haunted_nursery_bathroom() -> void:
	var tub := await _go_to("NurseryBathTub", Vector3(1.4, 0, 0)) as HauntedBathTub
	if tub == null:
		return
	var there := HauntedHouse.of(tub)
	var news: Array[StringName] = []
	there.news.connect(func(what: StringName, _about: Dictionary) -> void: news.append(what))
	var tap := tub._tap
	tap.use(game.player)
	check(tub.running, "the taps are not running")
	await get_tree().create_timer(2.0).timeout
	check(tub.level > 0.02, "no water in the tub")
	tap.use(game.player)
	tub._plug.use(game.player)
	await wait_until(func() -> bool: return tub.level < 0.01, 20.0, "the tub to empty")
	var mirror := _prop("NurseryBathMirror") as HauntedBathMirror
	mirror.fog = 1.0
	mirror.wipe(Vector2(0.5, 0.5))
	check(mirror._is_wiped, "the mirror is still fogged")
	(_prop("NurseryBathToilet") as HauntedToilet).flush()
	equal((_prop("NurseryBathToilet") as HauntedToilet).flushes, 1, "flushes")
	var scale := _prop("NurseryBathScale")
	(scale.find_children("*", "PropStation", true, false)[0] as PropStation).use(game.player)
	await wait_until(func() -> bool: return absf(float(scale.get(&"_shown")) - Player.POUNDS) < 1.0 and bool(scale.get(&"_said")), 8.0, "the scale to weigh you")
	await press(&"leave")
	await wait_until(func() -> bool: return absf(float(scale.get(&"_shown")) - 47.0) < 1.0, 4.0, "the scale to weigh who is left")
	check(news.has(&"weighed"), "nobody heard of it")
	await wait_until(func() -> bool: return absf(float(scale.get(&"_shown"))) < 1.0, 10.0, "the scale to rest")
	var duck := _prop("NurseryBathDuck") as HauntedDuck
	check(duck.places.size() > 4, "the duck has nowhere to go")


## Loads the house and stands the player in front of a prop of this area.
func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_on(LEVEL)
	var prop := _prop(id)
	check(prop != null, "no " + id + " on level %d" % LEVEL)
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(LEVEL) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(3)
	return prop


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node(^"Generated/Props").get_node_or_null(NodePath(id)) as Node3D


func _handle(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == words:
			return node as Interactable
	check(false, "nothing says " + words)
	return null
