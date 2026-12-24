extends TestSuite
## The Merrow House's yard, hall, gallery and scaffold, used the way a player would.

const SPIRITS: Array[String] = ["josiah", "adelaide", "ambrose", "tansy", "pip", "odile", "finch"]


func test_haunted_front_door() -> void:
	var front := await _go_to("FrontDoor", Vector3(0, 0, 0.75)) as HauntedFrontDoor
	if front == null:
		return
	check(front.door() != null, "the front door was not found")
	var news := _listen()
	var bell := _prop("FrontHallSpringBell") as HauntedFrontSpringBell
	await use(_with(front.door(), "Knock"), "the knocker")
	check(news.has(&"knock"), "nobody was told of the knock")
	await use(_with(_prop("FrontPull"), "Pull the bell"), "the bell pull")
	await wait_until(func() -> bool: return bell.rings > 0, 3.0, "the bell inside")
	await use(_with(front.door(), "Look through the letter slot"), "the letter slot")
	check(game.player.station != null, "nothing to see through the slot")
	await wait_until(func() -> bool: return front._ghost.is_here(), 3.0, "somebody on the landing")
	await press(&"leave")
	await wait_until(func() -> bool: return not front._ghost.is_here(), 2.0, "the landing to empty")


func test_haunted_front_yard() -> void:
	var gate := await _go_to("FrontYardGateLeft", Vector3(0, 0, 0)) as HauntedFrontLeaf
	if gate == null:
		return
	var other := _prop("FrontYardGateRight") as HauntedFrontLeaf
	game.player.place(gate.global_position + Vector3(1.0, 0, 2.6))
	gate._handle.use(game.player)
	check(gate.moved and other.moved, "the leaves of the gate do not move together")
	var state: Variant = gate.capture()
	gate.go(false, true)
	gate.restore(state)
	check(gate.moved, "the gate was not remembered")
	var moon := _prop("FrontYardMoon") as HauntedFrontMoon
	_with(_prop("FrontYardSwitch"), "Turn off the moon").use(game.player)
	check(not moon.lit, "the moon stayed on")
	var lamp := _prop("FrontYardLamp") as HauntedFrontLamp
	_with(lamp, "Light the lamp").use(game.player)
	check(lamp.capture(), "the lamp did not light")
	var box := _prop("FrontYardLetterbox") as HauntedFrontLetterbox
	check(not box._letters.enabled, "letters can be read through the lid")
	_with(box, "Open the letterbox").use(game.player)
	box._letters.use(game.player)
	check(box._letters.turn(1), "one letter only")
	await press(&"leave")
	var swing := _prop("FrontYardSwing") as HauntedFrontSwing
	swing._seat.use(game.player)
	await wait_until(func() -> bool: return absf(swing.angle) > 0.08, 4.0, "the swing to move")
	game.player.stand()
	for id: String in HauntedFrontKit.data().graves:
		_with(_prop("FrontYardGrave" + id.capitalize()), "Read the stone").use(game.player)
		check(not Captions.showing(game.player).is_empty(), "nothing on the stone of " + id)
	var shade := _prop("FrontShade2") as HauntedFrontShade
	_house().tell(&"knock")
	check(shade.showing, "nobody upstairs heard the knock")


func test_haunted_front_book() -> void:
	var book := await _go_to("FrontHallBook", Vector3(0, 0, 0.7)) as HauntedFrontBook
	if book == null:
		return
	var news := _listen()
	check(_house().is_restless(), "the house begins quiet")
	await use(book._station, "the visitors' book")
	await press(&"interact")
	for letter: String in "Matt":
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.pressed = true
		book._on_pressed(key)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	book._on_pressed(enter)
	equal(_house().memory.get("guest"), "Matt", "name in the book")
	book.choose(1)
	check(not _house().is_restless() and news.has(&"night"), "a quiet night was not kept")
	await press(&"leave")
	check(game.player.station == null, "stuck in the book")
	var service := _prop("FrontHallService") as HauntedFrontService
	for step: int in 3:
		service.turn(1)
		await get_tree().process_frame
	equal(service.page, 0, "sheet after turning round")


func test_haunted_front_wake() -> void:
	var stand := await _go_to("FrontHallCandelabrum", Vector3(0, 0, 1.2)) as HauntedFrontCandelabrum
	if stand == null:
		return
	var news := _listen()
	equal(stand.burning(), 0, "candles at first")
	stand.hold_wake()
	check(not _house().is_at_peace(), "a wake before its time")
	for i: int in SPIRITS.size():
		_house().rest(SPIRITS[i])
		equal(stand.burning(), i + 1, "candles after " + SPIRITS[i])
	await use(_with(stand, "Hold the wake"), "the candelabrum")
	check(_house().is_at_peace() and news.has(&"wake"), "no wake was held")
	stand.show_rested()
	equal(stand.burning(), 7, "candles after coming back")
	var raven := _prop("FrontHallRaven") as HauntedFrontRaven
	raven.ask()
	await wait_until(func() -> bool: return raven._voice.line.ends_with("yes"), 3.0, "the raven to say yes")


func test_haunted_front_hall() -> void:
	var mirror := await _go_to("FrontHallMirror", Vector3(0, 0, 1.3)) as HauntedFrontMirror
	if mirror == null:
		return
	_with(mirror, "Lift the cloth").use(game.player)
	await wait_until(func() -> bool: return mirror._ghost.is_here(), 3.0, "somebody in the glass")
	for piece: Node in mirror._ghost.find_children("*", "VisualInstance3D", true, false):
		equal((piece as VisualInstance3D).layers & game.player.camera.cull_mask, 0, "seen without the mirror")
	var weeds := _prop("FrontHallWeeds") as HauntedFrontWeeds
	weeds.wear(game.player, true)
	check(game.player.camera.has_node(HauntedFrontWeeds.WORN), "the veil is not on")
	weeds.wear(game.player, false)
	var canes := _prop("FrontHallCanes")
	_with(canes, "Take the iron cane").use(game.player)
	check(Hands.has(game.player, "haunted_cane"), "no cane in hand")
	Hands.of(game.player).item.on_use.call(game.player)
	await get_tree().create_timer(0.3).timeout
	_with(canes, "Put the cane back").use(game.player)
	check(not Hands.has(game.player, "haunted_cane"), "the cane is still in hand")
	var crank := _prop("FrontGalleryWindlass") as HauntedFrontWindlass
	var chandelier := _prop("FrontHallChandelier") as HauntedFrontChandelier
	crank.turn()
	await wait_until(func() -> bool: return chandelier._body.position.y < 1.4, 4.0, "the chandelier to come down")
	_with(chandelier, "Light the candles").use(game.player)
	var kept: Variant = chandelier.capture()
	chandelier.set_lit(false)
	chandelier.restore(kept)
	check(chandelier.lit and chandelier.is_low, "the chandelier was not remembered")
	var clock := _prop("FrontHallClock") as HauntedFrontClock
	var before := clock._time
	await get_tree().create_timer(0.5).timeout
	check(clock._time < before, "the clock runs forward")
	var drapes := _prop("FrontHallDrapesEast") as HauntedFrontDrapes
	_with(drapes, "Draw the curtains").use(game.player)
	check(drapes.capture(), "the curtains stayed open")


func test_haunted_front_upstairs() -> void:
	var bust := await _go_to("FrontGalleryBust", Vector3(0, 0, 0), 67) as HauntedFrontTurning
	if bust == null:
		return
	game.player.place(Vector3(-3.0, Building.elevation(67) + 0.02, 8.6), 0.0) # Facing the wall.
	var turns := bust.turned
	bust._turn() # What its timer does every few minutes.
	check(bust.turned > turns, "the bust did not turn")
	var portrait := _prop("FrontGalleryAdelaide") as HauntedFrontPortrait
	game.player.place(Vector3(2.4, Building.elevation(67) + 0.02, 9.2), PI)
	await wait_until(func() -> bool: return portrait.gaze.length() > 0.2, 5.0, "Adelaide to look")
	var pail := _prop("FrontGalleryPail") as HauntedFrontPail
	pail.set_open(true)
	for bite: int in 3:
		pail._bite(game.player)
	check(not pail._food.visible, "the sandwich has no end")
	var hoist := _prop("FrontGalleryHoist") as HauntedFrontHoist
	hoist.send()
	await wait_until(func() -> bool: return hoist.trips == 1, 9.0, "the bucket")
	check(not Captions.showing(game.player).is_empty(), "nothing in the bucket")
	for id: String in ["FrontGalleryRivets", "FrontGalleryHat", "FrontYardSpade"]:
		(_prop(id).find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)


func _go_to(id: String, spot: Vector3, level := 66) -> Node3D:
	await start_game()
	await game.floors.load_floor(level)
	game.elevator.place_at(level)
	var prop := _prop(id)
	if prop != null:
		var ground := Vector3(prop.global_position.x, Building.elevation(level) + 0.02, prop.global_position.z)
		game.player.place(ground + prop.global_basis * spot, prop.global_rotation.y)
		await settle()
	return prop


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


func _house() -> HauntedHouse:
	return HauntedHouse.of(game.floors.floor_root)


func _with(prop: Node, prompt: String) -> Interactable:
	for found: Node in prop.find_children("*", "Interactable", true, false):
		if (found as Interactable).prompt == prompt:
			return found as Interactable
	check(false, "nothing says \"%s\"" % prompt)
	return null


## A list that fills with the names of whatever is told.
func _listen() -> Array[StringName]:
	var heard: Array[StringName] = []
	_house().news.connect(func(what: StringName, _about: Dictionary) -> void: heard.append(what))
	return heard
