extends TestSuite
## The front of the jazz club: the dry goods shop, its secret door, and the hat check.

const PRESSES := 5 # Enough to come round again for anything with stages.


func enter(prop: String) -> Node3D:
	if game == null:
		await start_on(44)
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


## Puts the player on their feet at a place on the floor plan.
func stand(x: float, z: float) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	game.player.place(Vector3(x, game.floors.floor_root.global_position.y + 0.02, z))
	await physics_frames(3)


func held() -> Held:
	return Hands.of(game.player).item


func club() -> Lull:
	return get_tree().get_first_node_in_group(Lull.GROUP) as Lull


func find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


## Starts a prop's station from the front, as a player would.
func start(prop: Node3D) -> PropStation:
	var station := prop.get_node(^"Station") as PropStation
	await use(station, String(prop.name))
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.0, "the station to be ready")
	return station


func answer(number: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = (KEY_1 + number) as Key
		event.physical_keycode = event.keycode
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func again(prop: Node) -> void:
	prop.call(&"restore", JSON.parse_string(JSON.stringify(prop.call(&"capture"))))


func test_jazz_front_secret_door() -> void:
	var door := await enter("FrontSecretDoor") as LullFrontSecretDoor
	await stand(-3.7, 3.45)
	await use(find(door, "Pull the midnight velvet"), "the clean bolt")
	await wait_until(func() -> bool: return door.shelves_open, 2.0, "the shelves")
	await get_tree().create_timer(2.0).timeout
	await stand(-4.35, 3.55)
	await use(find(door, "Knock"), "the steel door")
	await wait_until(func() -> bool: return Captions.is_asking(game), 6.0, "the question")
	var answers: Array = door.get(&"_answers")
	equal(answers.size(), 4, "answers")
	await answer(answers.find(&"tuesday"))
	await wait_until(func() -> bool: return door.door_open, 6.0, "the right word")
	check(club().has_marked("password"), "the board was not told")
	await get_tree().create_timer(2.5).timeout
	# Walk through.
	game.player.yaw = PI / 2.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x < -5.7, 5.0, "a walk through the wall")
	Input.action_release(&"forward")
	await use(find(door, "Close the door"), "the open door")
	check(not door.door_open, "the door did not shut")
	await get_tree().create_timer(2.0).timeout
	await use(find(door, "Open the door"), "the door from inside")
	check(door.door_open and door.shelves_open, "it does not open plainly from inside")
	await get_tree().create_timer(2.5).timeout
	# Silence and a wrong word do as well.
	for given: int in [-1, 3]:
		await stand(-4.35, 3.55)
		door.call(&"_show", true, false, true)
		door.let_in = 3
		await use(find(door, "Knock"), "the steel door")
		await wait_until(func() -> bool: return Captions.is_asking(game), 6.0, "the question")
		if given >= 0:
			await answer(given)
		await wait_until(func() -> bool: return door.door_open, 16.0, "the door after answer %d" % given)
		await get_tree().create_timer(2.0).timeout
	again(door)
	club().throw_lever()
	await wait_until(func() -> bool: return not door.shelves_open and not door.door_open, 3.0, "the shelves to hide the door")
	var charter := game.floors.floor_root.get_node("Generated/Props/FrontQuilt") as Node3D
	check(charter.visible, "the Society has not hung its quilt")


func test_jazz_front_shop_sells_cloth() -> void:
	var cutting := await enter("FrontCutting") as LullFrontCutting
	var wrapping := await enter("FrontWrapping") as LullFrontWrapping
	await stand(0.0, 3.1)
	var station := await start(cutting)
	await press(&"right")
	equal(cutting.kind, 1, "cloth")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return cutting.quarters() >= 6, 5.0, "a yard and a half")
	Input.action_release(&"fire")
	for i: int in LullFrontCutting.SNIPS:
		await press(&"back")
	await wait_until(func() -> bool: return held() != null, 3.0, "the cloth")
	check(not station.in_use(), "still at the counter")
	equal(held().id, &"jazz_cloth", "in hand")
	check(cutting.sold >= 6, "nothing was sold")
	again(cutting)
	equal(cutting.kind, 1, "cloth after a save")
	await stand(-1.72, 3.1)
	await start(wrapping)
	for i: int in 4:
		await press(&"fire")
		await get_tree().create_timer(0.6).timeout
	await wait_until(func() -> bool: return held() != null and held().id == &"jazz_parcel", 3.0, "the parcel")
	again(wrapping)
	equal(wrapping.tied, 1, "parcels")
	held().on_use.call(game.player)
	equal(held().id, &"jazz_cloth", "in the parcel")
	var form := await enter("FrontDressForm") as LullFrontDressForm
	await stand(-3.1, 2.8)
	await use(find(form, ""), "the dress form")
	check(form.dressed >= 0 and held() == null, "the form is not dressed")
	again(form)
	check(form.dressed >= 0, "the form lost its dress")


func test_jazz_front_sews_a_handkerchief() -> void:
	var machine := await enter("FrontSewing") as LullFrontSewingMachine
	await stand(3.4, 2.75)
	await start(machine)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return machine.stitches > 12, 20.0, "some stitches")
	var count := machine.stitches
	again(machine)
	equal(machine.stitches, count, "stitches after a save")
	await wait_until(func() -> bool: return held() != null, 90.0, "the handkerchief")
	Input.action_release(&"fire")
	equal(held().id, &"jazz_handkerchief", "in hand")
	equal(machine.made, 1, "handkerchiefs made")


func test_jazz_front_hat_check() -> void:
	var desk := await enter("FrontHatCheck") as LullFrontHatCheck
	var mirror := await enter("FrontMirror") as LullFrontHatMirror
	var tray := desk.get(&"_tray") as Interactable
	# As a guest: a hat from beside the mirror, a tag, and the hat back.
	await stand(-7.2, 2.3)
	await use((mirror.get(&"_handles") as Array)[1] as Interactable, "a hat on a peg")
	equal(held().id if held() != null else &"", &"jazz_hat", "in hand")
	var hat := String(held().data.hat)
	await stand(-11.9, 3.08)
	await use(tray, "the tray")
	equal(held().id, &"jazz_tag", "in hand")
	equal(desk.mine, hat, "on the nail")
	check(club().has_marked("hat"), "the board was not told")
	again(desk)
	equal(desk.mine, hat, "on the nail after a save")
	await use(tray, "the tray")
	equal(held().id, &"jazz_hat", "in hand")
	Hands.of(game.player).discard()
	# As Dolly: in by the half door, ring, turn away, find the hat, turn away again.
	await stand(-13.1, 3.0)
	await use(find(desk, "Ring for the next tag"), "the bell")
	game.player.yaw = PI / 2.0
	await wait_until(func() -> bool: return desk.order >= 0, 6.0, "a tag")
	var peg := int(LullFrontHatCheck.ORDERS[desk.order][1])
	var worth := int(LullFrontHatCheck.ORDERS[desk.order][2])
	var peg_at := desk.to_global(LullFrontHatCheck.spot(peg))
	await stand(-12.95, peg_at.z)
	await use((desk.get(&"_handles") as Array)[peg] as Interactable, "hat %d" % (peg + 1))
	equal(int(held().data.peg) if held() != null else -1, peg, "hat in hand")
	await stand(-13.1, 3.0)
	await use(tray, "the tray")
	equal(held(), null, "in hand")
	game.player.yaw = PI / 2.0
	await wait_until(func() -> bool: return desk.served == 1, 6.0, "the hat to go")
	equal(desk.tips, worth, "tips")
	again(desk)
	equal(desk.tips, worth, "tips after a save")


## Everything in the shop, the stock room and the foyer can be used several times, and
## remembers how it was left.
func test_jazz_front_everything_answers() -> void:
	await enter("FrontCutting")
	var player := game.player
	for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if not prop.name.begins_with("Front") or prop is LullFrontSecretDoor:
			continue
		player.place(prop.global_position + prop.global_basis.z * 1.0 + Vector3.UP * 0.02 if prop is Node3D else Vector3.ZERO)
		for node: Node in prop.find_children("*", "Interactable", true, false):
			if node is ActivityStation or node is Seat or not is_instance_valid(node):
				continue
			for i: int in PRESSES:
				if is_instance_valid(node) and (node as Interactable).collision_layer != 0:
					(node as Interactable).use(player)
					await physics_frames(2)
		if held() != null:
			Hands.of(player).discard()
		if prop.is_in_group(FloorManager.PERSIST) and prop.has_method(&"capture"):
			var state := JSON.stringify(prop.call(&"capture"))
			again(prop)
			equal(JSON.stringify(prop.call(&"capture")), state, "%s after a save" % prop.name)
		if player.station != null:
			player.station.call(&"leave")
			await physics_frames(3)
	await get_tree().create_timer(3.0).timeout


func test_jazz_front_small_stations() -> void:
	var book := await enter("FrontPatternBook") as LullFrontPatternBook
	await stand(-1.95, 2.35)
	var station := await start(book)
	await press(&"right")
	await get_tree().create_timer(1.0).timeout
	equal(book.spread, 1, "page")
	station.leave()
	var page := await enter("FrontCrossword") as LullFrontCrossword
	await stand(-13.1, 2.05)
	station = await start(page)
	page.letters.clear() # What Dolly had filled in.
	for letter: String in ["l", "u"]:
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
	equal(page.letters.size(), 2, "letters written")
	again(page)
	equal(page.letters.size(), 2, "letters after a save")
	page._at = Vector2i(1, 3)
	page._down = false
	page._move(Vector2i.DOWN)
	page._turn_to_word()
	check(page._down, "writing across where only a word down runs")
	for cell: Vector2i in page._cells:
		page.letters[cell] = page._cells[cell]
	page._at = Vector2i(0, 3)
	page.write("X")
	check(not page.done and Captions.showing(page).contains("One letter"), "a full page with a mistake says nothing")
	page._at = Vector2i(0, 3)
	page.write("S")
	check(page.done, "the crossword is not finished")
	var rub := InputEventKey.new()
	rub.physical_keycode = KEY_BACKSPACE
	rub.pressed = true
	page._pressed(rub)
	equal(page.letters.size(), page._cells.size(), "letters after rubbing out a finished page")
	station.leave()
	var mirror := await enter("FrontMirror") as LullFrontHatMirror
	await stand(-6.55, 2.4)
	station = await start(mirror)
	await press(&"right")
	await press(&"fire")
	await get_tree().create_timer(0.6).timeout
	check(held() != null and held().id == &"jazz_hat", "no hat to wear")
