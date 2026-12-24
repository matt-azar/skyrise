extends CasinoSuite
## The Chapel of the Eleven Minutes, the foyer of 63 and the Apogee Suite.


func key(code: Key, letter := "") -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func handle_called(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has nothing to “%s”" % [prop.name, prompt])
	return null


## Stands at a place given from the prop, and uses what has this prompt.
func use_at(prop: Node3D, at: Vector3, prompt: String) -> void:
	await stand(prop, at)
	var thing := handle_called(prop, prompt)
	if thing != null:
		await use(thing, prompt)


## Leaves a station, and waits for the camera to come back.
func step_back() -> void:
	await press(&"leave")
	await get_tree().create_timer(0.7).timeout


func kept(prop: Node) -> Variant:
	return JSON.parse_string(JSON.stringify(prop.call(&"capture")))


func test_casino_vows_a_wedding_and_its_bell() -> void:
	var altar := await enter("VowsChapelService") as CasinoVowsService
	var counter := await enter("VowsChapelCounter") as CasinoVowsCounter
	var bell := await enter("VowsChapelBell")
	var about := CasinoVowsProp.notes(altar)
	# The bell alone lights nothing.
	await use_at(bell, Vector3(-0.3, 0, 1.1), "Pull the bell rope")
	check(not Casino.has_star(bell, "vows"), "the bell counted before any wedding")
	# A typed name, and a suggested one.
	await use_at(counter, Vector3(1.55, 0, 0.85), "Type the license")
	await key(KEY_I, "I")
	await key(KEY_D, "d")
	await key(KEY_A, "a")
	await key(KEY_ENTER)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	equal(about.get("left"), "Ida", "the first name")
	equal(about.get("right"), CasinoVowsCounter.RIGHTS[1], "the second name")
	check(game.player.station == null, "still at the machine after the stamp")
	await get_tree().create_timer(0.7).timeout
	await use_at(counter, Vector3(0.9, 0, 0.85), "Two cigar bands")
	await use_at(counter, Vector3(-1.45, 0, 0.85), "Plastic flowers")
	await use_at(counter, Vector3(-0.4, 0, 0.85), "The honest vows")
	await use_at(counter, Vector3(0.28, 0, 0.85), "Ode To Joy")
	await use_at(counter, Vector3(0, 0, 0.85), "The Eleven Minutes")
	equal([about.rings, about.flowers, about.vows, about.music, about.package], [1, 2, 2, 1, 1], "the choices")
	# Something carried may stand on the right.
	await stand(altar, Vector3(0.7, 0, 2.2))
	Hands.of(game.player).take(Held.new(&"test_lamp", "Desk lamp", Vector3.ONE * 0.1))
	await use(altar._places[1], "the right place")
	check(altar._thing != null and Hands.of(game.player).item == null, "the lamp didn't take its place")
	await stand(altar, Vector3(-0.3, 0, 2.1))
	await use(altar._places[0], "the left place")
	check(altar._you, "the player didn't take the hat's place")
	await use_at(altar, Vector3(0, 0, 1.7), "Begin the wedding")
	check(altar.is_running, "nothing began")
	await wait_until(func() -> bool: return altar.task == "candle", 60.0, "Bev to ask for the candle")
	await use_at(altar, Vector3(-1.75, 0, 1.5), "Light the candle")
	await wait_until(func() -> bool: return altar.task == "left", 60.0, "the first question")
	await stand(altar, Vector3(-0.3, 0, 2.1))
	await use(altar._places[0], "the left vow")
	await wait_until(func() -> bool: return altar.task == "right", 40.0, "the second question")
	await stand(altar, Vector3(0.7, 0, 2.2))
	await use(altar._places[1], "the right vow")
	await wait_until(func() -> bool: return altar.task == "rings", 40.0, "the rings")
	await use_at(altar, Vector3(1.75, 0, 1.5), "Give the rings")
	await wait_until(func() -> bool: return bool(about.get("bell", false)), 40.0, "the last words")
	await wait_until(func() -> bool: return not altar.is_running, 40.0, "the end of the wedding")
	await use_at(bell, Vector3(-0.3, 0, 1.1), "Pull the bell rope")
	check(Casino.has_star(bell, "vows"), "the bell lit no star")
	await use_at(altar, Vector3(1.6, 0, 1.4), "Take the bouquet")
	check(Hands.has(altar, "casino_vows_bouquet"), "no bouquet")
	altar._toss(game.player)
	check(Hands.of(game.player).item == null, "the bouquet wasn't thrown")
	await use_at(counter, Vector3(1.55, 0, 0.85), "Take your license")
	check(Hands.has(altar, "casino_vows_license"), "no license to keep")
	# All of it is kept.
	var house := casino()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(house.capture()))
	house.restore({})
	house.restore(saved)
	equal(int(CasinoVowsProp.notes(altar).weddings), 1, "weddings after loading")
	var book := await enter("VowsChapelGuestBook")
	check(book._rows.any(func(row: Array) -> bool: return (row[1] as Label3D).text.begins_with("Ida & ")), "the wedding isn't in the register")


func test_casino_vows_a_wedding_needs_nobody() -> void:
	var altar := await enter("VowsChapelService") as CasinoVowsService
	CasinoVowsProp.notes(altar)["package"] = 0
	await stand(altar, Vector3(0, 0, 3.0))
	altar.begin()
	await wait_until(func() -> bool: return not altar.is_running, 180.0, "Bev to see to everything")
	equal(int(CasinoVowsProp.notes(altar).weddings), 1, "weddings")


func test_casino_vows_photograph() -> void:
	var camera := await enter("VowsChapelCamera")
	var wall := await enter("VowsPassagePhotos") as CasinoVowsPhotos
	await use_at(camera, Vector3(0, 0, 0.9), "Take a photograph")
	await get_tree().create_timer(0.6).timeout
	await press(&"fire")
	await wait_until(func() -> bool: return Hands.has(camera, "casino_vows_photo"), 8.0, "the print")
	check(game.player.station == null, "still behind the camera")
	check(wall._newest.visible, "nothing on the wall")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(casino().capture()))
	casino().restore({})
	check(not wall._newest.visible, "a photograph from another game")
	casino().restore(saved)
	check(wall._newest.visible, "the photograph wasn't kept")


func test_casino_vows_organ() -> void:
	var organ := await enter("VowsChapelOrgan") as CasinoVowsOrgan
	await use_at(organ, Vector3(0, 0, 1.4), "Play the organ")
	var down := InputEventKey.new()
	down.physical_keycode = KEY_Q
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	check(organ.keys.is_down(60) and organ.voice.sounding() == 1, "Q plays no C")
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	check(organ.voice.sounding() == 0, "the note goes on")
	await step_back()
	organ.flip(0)
	var saved: Variant = kept(organ)
	organ.flip(0)
	organ.restore(saved)
	check(organ._down[0], "the tabs weren't kept")
	for i: int in CasinoVowsOrgan.TUNES.size():
		organ.play(i, 1.5)
		await wait_until(func() -> bool: return organ.voice.sounding() > 0, 2.0, "tune %d" % i)
		await wait_until(func() -> bool: return organ.tune < 0, 6.0, "the end of tune %d" % i)
	check(organ.keys._down.is_empty(), "keys stayed down")


func test_casino_vows_suite_answers_its_panel() -> void:
	var panel := await enter("VowsSuitePanel")
	var things := {"Curtains": "VowsSuiteCurtains", "Lights": "VowsSuiteLights", "Fire": "VowsSuitePit", "Bed": "VowsSuiteBed", "Television": "VowsSuiteConsole"}
	for button: String in things:
		var thing := await enter(things[button]) as CasinoVowsProp
		var before := thing.is_working()
		await use_at(panel, Vector3(0, 0, 0.75), button)
		check(thing.is_working() != before, button + " did nothing")
		var saved: Variant = kept(thing)
		thing.work()
		thing.call(&"restore", saved)
		check(thing.is_working() != before, button + " wasn't kept")
	var console := await enter("VowsSuiteConsole")
	await use_at(panel, Vector3(0, 0, 0.75), "Music")
	equal(console.tune, 0, "the record")
	var tub := await enter("VowsSuiteTub")
	await use_at(panel, Vector3(0, 0, 0.75), "Bath")
	check(tub.is_running, "the bath isn't running")
	await use_at(panel, Vector3(0, 0, 0.75), "Everything")


func test_casino_vows_bath() -> void:
	var tub := await enter("VowsSuiteTub")
	await use_at(tub, Vector3(-2.0, 0, -1.55), "Run the bath")
	await use_at(tub, Vector3(-2.45, 0, 0.0), "Pour in the bubble bath")
	await wait_until(func() -> bool: return tub.level >= 1.0 and tub.foam > 0.45, 16.0, "a full bath")
	await use_at(tub, Vector3(-2.45, 0, 0.3), "Start the jets")
	check(tub.jets, "no jets")
	var saved: Variant = kept(tub)
	var seat := tub.get_node(^"Bather1") as Seat
	await stand(tub, Vector3(-2.45, 0, -0.3))
	seat.use(game.player)
	check(game.player.seat == seat, "couldn't get in")
	tub.drain()
	await wait_until(func() -> bool: return game.player.seat == null, 8.0, "being left dry")
	tub.restore(saved)
	check(tub.level == 1.0 and tub.jets, "the bath wasn't kept")


func test_casino_vows_bed_is_put_right() -> void:
	var bed := await enter("VowsSuiteBed")
	await stand(bed, Vector3(1.9, 0, -0.5))
	bed.eat()
	check(bed.eaten and kept(bed)[1], "the chocolate is still there")
	var seat := bed._seats[0] as Seat
	seat.use(game.player)
	bed.work()
	var yaw := game.player.yaw
	await get_tree().create_timer(1.0).timeout
	check(absf(game.player.yaw - yaw) > 0.02, "the bed doesn't carry its sleeper round")
	game.player.stand()
	game.player.place(bed.global_position + Vector3(14, 0.02, -3), -PI / 2.0, 0.0)
	await wait_until(func() -> bool: return not bed.eaten, 15.0, "housekeeping")


func test_casino_vows_room_service() -> void:
	var phone := await enter("VowsSuitePhone")
	var lift := await enter("VowsSuiteDumbwaiter") as CasinoVowsDumbwaiter
	await use_at(phone, Vector3(0, 0, 0.85), "Call room service")
	await wait_until(func() -> bool: return Captions.is_asking(phone), 12.0, "the kitchen")
	await key(KEY_2)
	equal(lift.dish, "shrimp", "the order")
	await step_back()
	await wait_until(func() -> bool: return lift.is_here, 12.0, "the bell")
	await use_at(lift, Vector3(0, 0, 0.9), "Open the hatch")
	await use(lift._take, "the dish")
	check(Hands.has(lift, "casino_vows_dish"), "nothing on the tray")
	for i: int in 3:
		var held := Hands.of(game.player).item
		held.on_use.call(game.player)
	equal(Hands.of(game.player).item.title, "Empty plate", "after three helpings")


func test_casino_vows_bar_and_wardrobe() -> void:
	var bar := await enter("VowsSuiteBar")
	await use_at(bar, Vector3(-0.6, 0, 1.0), "Pour rye")
	await use_at(bar, Vector3(-0.6, 0, 1.0), "Pour rye")
	await use_at(bar, Vector3(-0.6, 0, 1.0), "Pour orange")
	await use_at(bar, Vector3(0.3, 0, 1.0), "Take the glass")
	equal(Hands.of(game.player).item.title, "The Apogee", "two ryes and an orange")
	Hands.of(game.player).discard()
	var wardrobe := await enter("VowsSuiteWardrobe")
	await use_at(wardrobe, Vector3(0, 0, 1.0), "Open the wardrobe")
	await get_tree().create_timer(0.8).timeout
	await use_at(wardrobe, Vector3(0, 0, 1.1), "Take the gold lamé jacket")
	check(Hands.has(wardrobe, "casino_vows_jacket"), "no jacket")
	Hands.of(game.player).item.on_use.call(game.player)
	equal(wardrobe.worn, 2, "the jacket put on")
	var saved: Variant = kept(wardrobe)
	wardrobe.restore([-1, false])
	wardrobe.restore(saved)
	equal(wardrobe.worn, 2, "the jacket after loading")


func test_casino_vows_red_dog() -> void:
	# Ace of clubs is 0, two is 1. Codes a suit apart have the same rank.
	equal(CasinoVowsRedCard.outcome(1, 3, 2), 5, "a gap of one")
	equal(CasinoVowsRedCard.outcome(1, 4, 15), 4, "a gap of two")
	equal(CasinoVowsRedCard.outcome(5, 1, 3), 2, "a gap of three")
	equal(CasinoVowsRedCard.outcome(1, 0, 7), 1, "two and ace")
	equal(CasinoVowsRedCard.outcome(1, 4, 1), -1, "on the edge")
	equal(CasinoVowsRedCard.outcome(1, 2, 9), 0, "neighbors")
	equal(CasinoVowsRedCard.outcome(1, 14, 27), 11, "three of a kind")
	equal(CasinoVowsRedCard.outcome(1, 14, 5), 0, "a pair")
	var table := await enter("VowsSuiteRedcard") as CasinoVowsRedCard
	await use_at(table, Vector3(0.55, 0, 1.25), "Play red dog")
	var before := Casino.chips(table)
	table.deck.assign(range(60).map(func(_i: int) -> int: return 5))
	table.deck.append_array([2, 3, 1] as Array[int]) # Two, then four, then three between.
	await press(&"fire")
	await wait_until(func() -> bool: return table.phase == CasinoVowsRedCard.Phase.RAISE, 5.0, "the choice")
	await key(KEY_1)
	await wait_until(func() -> bool: return table.phase == CasinoVowsRedCard.Phase.BET, 6.0, "the third card")
	equal(Casino.chips(table), before + 100, "a raised ten at 5 to 1")


func test_casino_vows_foyer() -> void:
	var shine := await enter("VowsFoyerShine")
	await use_at(shine, Vector3(0, 0, 1.9), "Shine the shoes")
	for i: int in 18:
		await press(&"left" if i % 2 == 0 else &"right")
	equal(int(kept(shine)), 18, "strokes")
	await step_back()
	var cart := await enter("VowsFoyerCart") as Node3D
	var from := cart.position.x
	await use_at(cart, Vector3(-1.2, 0, -0.1), "Push the cart")
	await get_tree().create_timer(2.5).timeout
	check(cart.position.x > from + 0.6, "the cart didn't roll")
	var saved: Variant = kept(cart)
	var there := cart.position.x
	cart.restore([0.0, false, 0])
	cart.restore(saved)
	check(absf(cart.position.x - there) < 0.01, "the cart didn't stay")
	var rope := await enter("VowsFoyerRope")
	await use_at(rope, Vector3(-0.75, 0, -0.8), "Unhook the rope")
	equal(kept(rope), [false, true], "the ropes")
	var board := await enter("VowsFoyerDirectory")
	await use_at(board, Vector3(0, 0, 1.0), "How to get to 62")
	var phone := await enter("VowsFoyerPhoneA")
	await use_at(phone, Vector3(0, 0, 0.8), "Pick up the house phone")
	await wait_until(func() -> bool: return Captions.is_asking(phone), 10.0, "the front desk")
	await key(KEY_5)
	check(Captions.showing(phone).contains("don't keep one"), "no answer from the desk")
	await step_back()
	var desk := await enter("VowsSuiteDesk")
	await use_at(desk, Vector3(0, 0, 0.9), "Open the drawer")
	desk._take.used.emit(game.player)
	equal(kept(desk), [true, true], "the drawer")
